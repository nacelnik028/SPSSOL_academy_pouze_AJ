"""Claude Messages adapter. Requests and failures are never logged with their bodies."""
import asyncio
from dataclasses import dataclass
import json
import os

import anthropic

from .store import canonical

FALLBACK_BETA = "server-side-fallback-2026-07-01"
TURN_OUTPUT = 700
FINISH_OUTPUT = 1000


def obj(**properties):
    return {"type":"object", "properties":properties, "required":list(properties), "additionalProperties":False}


TEXT = {"type":"string"}
TOPICS = {"type":"array", "items":TEXT}
TURN_SCHEMA = obj(npc_reply=TEXT, npc_reply_cs=TEXT, result={"type":"string","enum":["correct","note","wrong","unclear"]},
                  feedback_cs=TEXT, topics=TOPICS, goals_done={"type":"array", "items":obj(id=TEXT, evidence=TEXT)},
                  conversation_done={"type":"boolean"})
FINISH_SCHEMA = obj(summary_cs=TEXT, topics=TOPICS, suggestions={"type":"array", "items":obj(id=TEXT, advice_cs=TEXT, example_en=TEXT)})


@dataclass(frozen=True)
class Usage:
    model: str = ""
    input: int = 0
    output: int = 0
    write_5m: int = 0
    write_1h: int = 0
    read: int = 0

    @property
    def tokens(self):
        return self.input + self.output + self.write_5m + self.write_1h + self.read

    @classmethod
    def from_response(cls, response):
        raw = response.usage
        cache = getattr(raw, "cache_creation", None)
        created = getattr(raw, "cache_creation_input_tokens", 0) or 0
        hour = getattr(cache, "ephemeral_1h_input_tokens", 0) or 0
        return cls(response.model, raw.input_tokens, raw.output_tokens, max(0, created-hour),
                   hour, getattr(raw, "cache_read_input_tokens", 0) or 0)


class ProviderError(Exception):
    def __init__(self, code, *, uncertain=False, usage=Usage()):
        self.code = code
        self.uncertain = uncertain
        self.usage = usage


class Claude:
    def __init__(self, model, client=None):
        self.model = model
        self.owns_client = client is None
        self.client = client if client is not None else anthropic.AsyncAnthropic(
            api_key=os.environ["ANTHROPIC_API_KEY"], max_retries=0, timeout=6.8, open_telemetry=False,
        )

    async def close(self):
        if self.owns_client:
            await self.client.close()

    async def call(self, stable, variable, *, finish=False):
        schema, cap = (FINISH_SCHEMA, FINISH_OUTPUT) if finish else (TURN_SCHEMA, TURN_OUTPUT)
        params = dict(
            model=self.model, max_tokens=cap, betas=[FALLBACK_BETA], fallbacks="default",
            system=[{"type":"text", "text":stable, "cache_control":{"type":"ephemeral"}}],
            messages=[{"role":"user", "content":canonical(variable).decode()}],
            output_config={"effort":"low", "format":{"type":"json_schema", "schema":schema}},
        )
        for attempt in range(2):
            try:
                response = await self.client.beta.messages.create(**params)
                break
            except anthropic.RateLimitError:
                # Retrying a throttle immediately wastes the remaining deadline.
                raise ProviderError("provider_rate_limit") from None
            except anthropic.APITimeoutError:
                # It can already be billed even if we did not receive the response.
                raise ProviderError("provider_timeout", uncertain=True) from None
            except anthropic.APIConnectionError:
                if attempt:
                    raise ProviderError("provider_connection", uncertain=True) from None
            except anthropic.InternalServerError:
                if attempt:
                    raise ProviderError("provider_unavailable") from None
            except anthropic.APIError:
                raise ProviderError("provider_error") from None
            await asyncio.sleep(0.12)
        usage = Usage.from_response(response)
        if response.stop_reason == "refusal":
            raise ProviderError("refusal", usage=usage)
        if response.stop_reason != "end_turn":
            raise ProviderError("invalid_response", usage=usage)
        try:
            text = "".join(block.text for block in response.content if block.type == "text")
            return json.loads(text), usage
        except (ValueError, AttributeError, TypeError):
            raise ProviderError("invalid_response", usage=usage) from None


class LocalDemo:
    """Offline server for connection checks and a deterministic walk through the interface."""
    async def close(self):
        pass

    async def call(self, stable, variable, *, finish=False):
        if finish:
            return {"summary_cs":"Místní zkouška rozhraní doběhla. Obsah replik zde hodnotí testovací pravidla.",
                    "topics":[], "suggestions":[]}, Usage()
        return {
            "npc_reply":"All right. Is there anything else you need?",
            "npc_reply_cs":"Dobře. Potřebujete ještě něco?",
            "result":"note", "feedback_cs":"Tento server běží ve zkušebním režimu.",
            "topics":[], "goals_done":[], "conversation_done":False,
        }, Usage()
