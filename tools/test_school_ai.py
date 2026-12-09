"""Exercise two classes and a second server over loopback HTTPS, using fake only."""
import argparse
from contextlib import contextmanager
import json
import os
from pathlib import Path
import socket
import ssl
import subprocess
import sys
import tempfile
import time
from urllib.error import HTTPError, URLError
from urllib.request import HTTPSHandler, ProxyHandler, Request, build_opener

ROOT = Path(__file__).resolve().parents[1]


def port():
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        return sock.getsockname()[1]


def request(url, context, route, token="", payload=None):
    headers = {"Authorization": f"Bearer {token}"} if token else {}
    if payload is not None:
        headers["Content-Type"] = "application/json"
    query = Request(url + route, headers=headers, data=json.dumps(payload).encode() if payload is not None else None)
    try:
        opener = build_opener(ProxyHandler({}), HTTPSHandler(context=context))
        with opener.open(query, timeout=3) as response:
            return response.status, json.load(response)
    except HTTPError as error:
        with error:
            return error.code, json.load(error)


def tls_fixture(openssl, folder, log_directory):
    # Test trust lives in the temporary directory, independent of device trust.
    extensions = folder / "server.ext"
    extensions.write_text(
        "subjectAltName=DNS:localhost,IP:127.0.0.1\nextendedKeyUsage=serverAuth\n"
        "basicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature,keyEncipherment\n"
        "authorityKeyIdentifier=keyid\nsubjectKeyIdentifier=hash\n")
    with (log_directory / "openssl.log").open("wb") as log:
        for args in [
            ("req", "-x509", "-newkey", "rsa:2048", "-nodes", "-days", "2",
             "-subj", "/CN=Academy fixture CA", "-keyout", "ca.key", "-out", "ca.pem",
             "-addext", "basicConstraints=critical,CA:TRUE,pathlen:0",
             "-addext", "keyUsage=critical,keyCertSign,cRLSign"),
            ("req", "-newkey", "rsa:2048", "-nodes", "-subj", "/CN=localhost",
             "-keyout", "privkey.pem", "-out", "server.csr"),
            ("x509", "-req", "-in", "server.csr", "-CA", "ca.pem", "-CAkey", "ca.key",
             "-CAcreateserial", "-out", "fullchain.pem", "-days", "2", "-extfile", "server.ext"),
        ]:
            subprocess.run([openssl, *args], cwd=folder, stdout=log, stderr=subprocess.STDOUT, check=True, timeout=15)
    return ssl.create_default_context(cafile=folder / "ca.pem")


def create_class(env, name):
    output = subprocess.check_output(
        [sys.executable, "-m", "ai_conversation.admin", "create-class", "--name", name, "--daily-limit-czk", "300"],
        cwd=ROOT / "server", env=env, encoding="utf-8", timeout=15)
    code, teacher = (line.split(": ", 1)[1] for line in output.splitlines())
    return {"name": name, "code": code, "teacher": teacher}


@contextmanager
def server(env, folder, listen_port, url, context, version, logfile):
    command = [sys.executable, "-m", "uvicorn", "ai_conversation.api:create_app", "--factory",
               "--host", "127.0.0.1", "--port", str(listen_port), "--no-proxy-headers", "--no-access-log",
               "--ssl-certfile", str(folder / "fullchain.pem"), "--ssl-keyfile", str(folder / "privkey.pem")]
    with logfile.open("wb") as log:
        process = subprocess.Popen(command, cwd=ROOT / "server", env=env, stdout=log, stderr=subprocess.STDOUT)
        last_error = None
        try:
            deadline = time.monotonic() + 12
            while time.monotonic() < deadline and process.poll() is None:
                try:
                    status, health = request(url, context, "/v1/health")
                    assert status == 200 and {key: health.get(key) for key in ("ok", "protocol", "content_version", "provider")} == {"ok": True, "protocol": 1, "content_version": version, "provider": "fake"} and len(str(health.get("content_sha256", ""))) == 64
                    break
                except URLError as error:
                    last_error = error.reason
                    time.sleep(0.2)
            else:
                raise RuntimeError(f"Health check failed ({last_error}). See {logfile}")
            yield
        finally:
            if process.poll() is None:
                process.terminate()
                process.wait(timeout=10)


def run(args, folder, log_directory):
    main_port, other_port, offline_port = port(), port(), port()
    assert len({main_port, other_port, offline_port}) == 3
    first, second = f"https://127.0.0.1:{main_port}", f"https://127.0.0.1:{other_port}"
    catalogue = ROOT / "data/english/conversations.json"
    version = json.loads(catalogue.read_bytes())["content_version"]
    context = tls_fixture(args.openssl, folder, log_directory)
    common = os.environ | {"ACADEMY_AI_PROVIDER": "fake", "PYTHONUTF8": "1", "ACADEMY_AI_CATALOGUE": str(catalogue)}
    for name in ("ANTHROPIC_API_KEY", "ACADEMY_AI_DEBUG_TEXT", "ACADEMY_AI_PRICING"):
        common.pop(name, None)
    school = common | {"ACADEMY_AI_DB": str(folder / "school.sqlite3")}
    other = common | {"ACADEMY_AI_DB": str(folder / "other.sqlite3")}
    classes = [create_class(school, "3.B"), create_class(school, "4.A"), create_class(other, "1.A")]
    fixture = {"first": first, "second": second, "offline": f"https://127.0.0.1:{offline_port}", "classes": classes}
    (folder / "classes.json").write_text(json.dumps(fixture), encoding="utf-8")
    with (
        server(school, folder, main_port, first, context, version, log_directory / "school.log"),
        server(other, folder, other_port, second, context, version, log_directory / "second-server.log"),
    ):
        assert request(first.replace("127.0.0.1","localhost"), context, "/v1/health")[0] == 200
        try:
            with socket.create_connection(("127.0.0.1", main_port), timeout=2) as connection:
                with context.wrap_socket(connection, server_hostname="wrong-academy.test"):
                    pass
        except ssl.SSLCertVerificationError:
            pass
        else:
            raise RuntimeError("TLS accepted a name absent from the certificate")
        print("HTTPS: verified CA and localhost name, wrong name rejected", flush=True)
        run_log = log_directory / "godot-lesson.log"
        with run_log.open("wb") as output:
            result = subprocess.run(
                [str(args.godot), "--headless", "--path", str(ROOT), "--script", "tests/ai_school_lesson.gd"],
                env=common | {"ACADEMY_SCHOOL_FIXTURE_DIR": folder.as_posix()},
                stdout=output, stderr=subprocess.STDOUT, timeout=60)
        lines = run_log.read_text(encoding="utf-8", errors="replace")
        print(lines.rstrip())
        assert result.returncode == 0 and "AI SCHOOL:" in lines and "ERROR:" not in lines
        for url, credentials in zip((first, first, second), classes, strict=True):
            status, usage = request(url, context, "/v1/usage", credentials["teacher"])
            assert status == 200 and usage["class"] == credentials["name"] and usage["turns"] == 1, usage
        print("Three classes: one turn billed to each correct class", flush=True)
    # Same HTTPS origin, same permanent database, a newly started process.
    with server(school, folder, main_port, first, context, version, log_directory / "restarted-server.log"):
        for credentials in classes[:2]:
            status, usage = request(first, context, "/v1/usage", credentials["teacher"])
            assert status == 200 and usage["class"] == credentials["name"] and usage["turns"] == 1
            status, session = request(first, context, "/v1/session", payload={
                "class_code": credentials["code"], "device_id": "0123456789abcdef0123456789abcdef", "game_version": "2.4.1",
            })
            assert status == 200 and session["max_turns"] == 12
    print("Server restart: same address, class codes, tokens, usage and 12-turn limit", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True)
    parser.add_argument("--openssl", default="openssl")
    parser.add_argument("--log-directory", type=Path, default=ROOT / "test-output/ai-school")
    args = parser.parse_args()
    args.godot = args.godot.resolve(strict=True)
    args.log_directory.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="ai-school-", dir=args.log_directory.resolve()) as temporary:
        run(args, Path(temporary), args.log_directory.resolve())
