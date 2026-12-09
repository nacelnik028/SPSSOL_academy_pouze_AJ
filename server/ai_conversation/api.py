"""Local school relay. Deploy the same app behind trusted HTTPS after school approval."""
import asyncio
from contextlib import asynccontextmanager
import gzip
import json
import logging
from time import perf_counter

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse, Response

from .config import Settings
from .dialogue import (
    MAX_TURNS, Catalogue, Dialogue, Start, Turn, INJECTION, RUDE, czech, goal_status,
    has_personal_data, outcome, proof, transform_finish, transform_turn, verify_history,
)
from .provider import Claude, FINISH_OUTPUT, LocalDemo, ProviderError, TURN_OUTPUT, Usage
from .store import AccessError, Registry

LOG = logging.getLogger("academy.ai")
ERRORS = {"invalid_code":401, "unauthorized":401, "session_expired":401, "invalid_scenario":400,
          "invalid_state":409, "conversation_done":409, "turn_busy":409, "limit_reached":429, "rate_limit":429,
          "turn_refused":422, "reply_english":422, "reply_politely":422,
          "provider_timeout":504, "provider_rate_limit":503, "provider_unavailable":503,
          "provider_connection":503, "invalid_response":502, "provider_error":502}


def error(code, status=None):
    return JSONResponse({"error":code}, status_code=status or ERRORS.get(code,400))


def bearer(request):
    prefix, _, token = request.headers.get("authorization","").partition(" ")
    if prefix.lower() != "bearer" or not 1 <= len(token) <= 400:
        raise AccessError("unauthorized")
    return token


def accepts_gzip(header):
    """Accept-Encoding allows gzip (Godot's HTTPRequest sends "gzip, deflate"); q=0 refuses it."""
    quality = {}
    for item in header.lower().split(","):
        name, *params = [part.strip() for part in item.split(";")]
        value = next((param[2:] for param in params if param.startswith("q=")), "1")
        try:
            quality[name] = float(value)
        except ValueError:
            quality[name] = 0.0
    return quality.get("gzip", quality.get("*", 0.0)) > 0


def create_app(config: Settings | None = None, provider=None):
    cfg = config or Settings()
    if not LOG.handlers and not logging.getLogger().handlers:
        handler = logging.StreamHandler()
        handler.setFormatter(logging.Formatter("%(asctime)s %(levelname)s %(message)s"))
        LOG.addHandler(handler)
        LOG.setLevel(logging.DEBUG if cfg.debug_text else logging.INFO)
    registry = Registry(cfg.database,cfg.zone)
    catalogue = Catalogue(cfg.catalogue,cfg.content,cfg.content_refresh)
    if provider is None:
        if cfg.provider == "claude":
            provider = Claude(cfg.pricing.model)
        elif cfg.provider == "fake":
            provider = LocalDemo()
        else:
            raise ValueError("Unknown dialogue provider")

    @asynccontextmanager
    async def lifespan(_app):
        yield
        await provider.close()

    app = FastAPI(lifespan=lifespan,docs_url=None,redoc_url=None,openapi_url=None)
    in_flight_turns: set[tuple] = set()

    @app.middleware("http")
    async def transport(request: Request, next_handler):
        if request.url.scheme != "https" and (
            request.url.hostname not in {"localhost","127.0.0.1","::1"}
            or not request.client or request.client.host not in {"127.0.0.1","::1"}
        ):
            return error("https_required",403)
        length = request.headers.get("content-length")
        if length and (not length.isdecimal() or int(length) > 44000):
            return error("request_too_large",413)
        response = await next_handler(request)
        response.headers["Cache-Control"] = "no-store"
        return response

    @app.exception_handler(RequestValidationError)
    async def bad_request(_request, _exc):
        return error("invalid_request",422)

    @app.exception_handler(AccessError)
    async def bad_access(_request, exc):
        return error(exc.code)

    @app.get("/v1/health")
    async def health():
        # The teacher may change obsah/04-konverzace while the server runs. The client
        # offers AI only when the version and the folder fingerprint equal its own.
        catalogue.refresh()
        return {"ok":True, "protocol":1, "content_version":catalogue.version, "content_sha256":catalogue.fingerprint,
                "provider":"fake" if isinstance(provider,LocalDemo) else "claude"}

    @app.post("/v1/session")
    async def new_session(body: Start):
        token, expiry, budget = registry.new_session(body.class_code,body.device_id)
        return {"token":token,"expires_at":expiry,"daily_limit_czk":budget/1_000_000,
                "turns_per_minute":cfg.rate,"max_turns":MAX_TURNS}

    @app.get("/v1/usage")
    async def usage(request: Request):
        return registry.usage(bearer(request))

    @app.get("/v1/content")
    async def content(request: Request):
        # The edition AI on PICO downloads the teacher folder obsah/04-konverzace with the
        # class token, so every headset plays what the server plays. Files and fingerprint
        # come from the same reading (Catalogue.use); [] = the built-in catalogue.
        registry.open_session(bearer(request))
        catalogue.refresh()
        files = catalogue.files()
        body = json.dumps({"content_version":catalogue.version, "content_sha256":catalogue.fingerprint, "files":files},
                          ensure_ascii=False, separators=(",",":")).encode("utf-8")
        # Never the texts: the folder is not personal data, but the log stays operational.
        LOG.info("content_download files=%d sha256=%s",len(files),catalogue.fingerprint[:12])
        if not accepts_gzip(request.headers.get("accept-encoding","")):
            return Response(body,media_type="application/json")
        return Response(gzip.compress(body,compresslevel=6,mtime=0),media_type="application/json",
                        headers={"Content-Encoding":"gzip","Vary":"Accept-Encoding"})

    async def ask(session, scene, variable, finish=False, reservation=None):
        kind = "finish" if finish else "turn"
        if reservation is None:
            reservation = registry.reserve(session,kind,cfg.pricing.reserve(FINISH_OUTPUT),cfg.rate)
        usage = Usage()
        failed = None
        started = perf_counter()
        keep_reservation = False
        try:
            async with asyncio.timeout(cfg.timeout):
                result, usage = await provider.call(catalogue.prompt(scene,finish=finish),variable,finish=finish)
            return result
        except TimeoutError:
            failed = ProviderError("provider_timeout",uncertain=True)
            keep_reservation = True
            raise failed from None
        except ProviderError as exc:
            failed = exc
            usage = exc.usage
            keep_reservation = exc.uncertain
            raise
        except asyncio.CancelledError:
            keep_reservation = True
            raise
        finally:
            cost = cfg.pricing.charge(usage)
            if not keep_reservation:
                registry.settle(reservation,cost)
            LOG.info("inference kind=%s class=%s device=%s scenario=%s tokens=%d cache_read=%d cost_czk=%.6f duration_ms=%d result=%s",
                     kind,session["class_id"],session["device"],scene.item["id"],usage.tokens,usage.read,cost/1e6,
                     round((perf_counter()-started)*1000),failed.code if failed else "ok")

    def context(data, token):
        session = registry.open_session(token)
        scene = catalogue.scene(data)
        # The content the scene comes from signs the next state as well.
        stamp = catalogue.stamp
        history, done = verify_history(data,session,registry,stamp)
        return session, scene, history, done, stamp

    @app.post("/v1/turn")
    async def turn(body: Turn, request: Request):
        try:
            session, scene, history, done, stamp = context(body,bearer(request))
        except ValueError as exc:
            return error(str(exc))
        number = len(history)//2 + 1
        if number > MAX_TURNS or outcome(goal_status(scene,done)) == "splněno":
            return error("conversation_done")
        text = body.student_text.strip()
        if has_personal_data(text,[scene.card.get(k,"") for k in ("name","surname")]):
            return error("private_data")
        if cfg.debug_text:
            LOG.debug("explicitly enabled local student text: %r",text)
        if not text or INJECTION.search(text):
            return error("turn_refused")
        if czech(text):
            return error("reply_english")
        if RUDE.search(text):
            return error("reply_politely")
        # Two requests based on the same confirmed state may not both start
        # inference. This holds no dialogue text after a response or failure.
        key = (session["class_id"], session["device"], body.conversation_id, body.variant, body.state_proof)
        if key in in_flight_turns:
            return error("turn_busy")
        in_flight_turns.add(key)
        try:
            reservation = registry.reserve(session,"turn",cfg.pricing.reserve(TURN_OUTPUT),cfg.rate)
            raw = await ask(session,scene,{"history":history,"completed_goals":[item["id"] for item in done],"student_turn":text},
                            reservation=reservation)
            result = transform_turn(raw,catalogue,scene,text,history,done,number)
        except ProviderError as exc:
            return error("turn_refused" if exc.code == "refusal" else exc.code)
        finally:
            in_flight_turns.discard(key)
        done += result["goals_done"]
        history.extend([{"role":"student","text":text},{"role":"npc","text":result["npc_reply"]}])
        rows = goal_status(scene,done)
        result.update(goal_state=rows, turn=number, conversation_done=(outcome(rows)=="splněno" or number==MAX_TURNS),
                      state_proof=proof(registry,session,body,history,done,stamp))
        LOG.info("turn class=%s device=%s scenario=%s result=%s",session["class_id"],session["device"],scene.item["id"],result["result"])
        return result

    @app.post("/v1/finish")
    async def finish(body: Dialogue, request: Request):
        try:
            session, scene, history, done, _stamp = context(body,bearer(request))
        except ValueError as exc:
            return error(str(exc))
        rows = goal_status(scene,done)
        summary = {"outcome":outcome(rows),"goal_state":rows,"summary_cs":"","topics":[],"suggestions":{}}
        if history:
            try:
                raw = await ask(session,scene,{"history":history,"verified_goal_state":rows},finish=True)
                summary.update(transform_finish(raw,catalogue,rows))
            except (AccessError,ProviderError):
                pass
        return summary

    return app
