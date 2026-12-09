"""Persist credentials and aggregate counters. Dialogue stays with the client."""
from contextlib import contextmanager
from datetime import datetime, time, timedelta
from decimal import Decimal
import base64
import binascii
import hashlib
import hmac
import json
from pathlib import Path
import secrets
import sqlite3
from zoneinfo import ZoneInfo


class AccessError(Exception):
    def __init__(self, code: str):
        self.code = code


def canonical(value) -> bytes:
    return json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode("utf-8")


def b64(value: bytes) -> str:
    return base64.urlsafe_b64encode(value).decode("ascii").rstrip("=")


def unb64(value: str) -> bytes:
    return base64.b64decode(value + "=" * (-len(value) % 4), altchars=b"-_", validate=True)


class Registry:
    def __init__(self, path: Path, zone: str):
        self.path = path
        self.zone = ZoneInfo(zone)
        path.parent.mkdir(parents=True, exist_ok=True)
        with self.write() as db:
            db.execute("CREATE TABLE IF NOT EXISTS settings (name TEXT PRIMARY KEY, value BLOB NOT NULL)")
            db.execute("INSERT OR IGNORE INTO settings VALUES ('hmac',?)", (secrets.token_bytes(32),))
            self.key = db.execute("SELECT value FROM settings WHERE name='hmac'").fetchone()[0]
            db.execute("""CREATE TABLE IF NOT EXISTS classes (
                id TEXT PRIMARY KEY, name TEXT NOT NULL, code TEXT UNIQUE NOT NULL,
                teacher TEXT UNIQUE NOT NULL, budget INTEGER NOT NULL)""")
            db.execute("""CREATE TABLE IF NOT EXISTS charges (
                id INTEGER PRIMARY KEY, class_id TEXT NOT NULL, device TEXT NOT NULL, day TEXT NOT NULL,
                created REAL NOT NULL, kind TEXT NOT NULL, amount INTEGER NOT NULL)""")
            db.execute("CREATE INDEX IF NOT EXISTS costs_by_day ON charges (class_id, day)")
            db.execute("CREATE INDEX IF NOT EXISTS rate_by_device ON charges (device, created)")

    @contextmanager
    def write(self):
        db = sqlite3.connect(self.path, timeout=2)
        db.row_factory = sqlite3.Row
        try:
            db.execute("BEGIN IMMEDIATE")
            with db:
                yield db
        finally:
            db.close()

    def sign(self, purpose: str, data: bytes) -> str:
        return b64(hmac.digest(self.key, purpose.encode() + b"\0" + data, hashlib.sha256))

    def create_class(self, name: str, daily: Decimal):
        if not name.strip() or len(name) > 60 or not daily.is_finite() or not Decimal("1") <= daily <= Decimal("100000"):
            raise ValueError("Neplatný název třídy nebo limit")
        code, teacher = secrets.token_urlsafe(12), secrets.token_urlsafe(32)
        with self.write() as db:
            db.execute("INSERT INTO classes VALUES (?,?,?,?,?)", (
                secrets.token_hex(12), name, self.sign("class", code.encode()),
                self.sign("teacher", teacher.encode()), int(daily * 1_000_000),
            ))
        return code, teacher

    def match_class(self, category: str, code: str):
        column = "code" if category == "class" else "teacher"
        with self.write() as db:
            row = db.execute(f"SELECT * FROM classes WHERE {column}=?", (self.sign(category, code.encode()),)).fetchone()
        if row is None:
            raise AccessError("invalid_code" if category == "class" else "unauthorized")
        return row

    def now(self):
        return datetime.now(self.zone)

    def new_session(self, code: str, device: str):
        row = self.match_class("class", code)
        now = self.now()
        expiry = int(datetime.combine(now.date() + timedelta(days=1), time(), tzinfo=self.zone).timestamp())
        details = {"class_id": row["id"], "device": device, "exp": expiry, "nonce": secrets.token_hex(8)}
        encoded = b64(canonical(details))
        return f"{encoded}.{self.sign('session', encoded.encode())}", expiry, row["budget"]

    def open_session(self, token: str):
        try:
            encoded, mac = token.split(".")
            if not hmac.compare_digest(mac, self.sign("session", encoded.encode())):
                raise ValueError
            details = json.loads(unb64(encoded))
            if self.now().timestamp() >= details["exp"]:
                raise AccessError("session_expired")
            return details
        except (binascii.Error, UnicodeError, ValueError, TypeError, KeyError):
            raise AccessError("unauthorized") from None

    def reserve(self, session, kind: str, estimate: int, rate: int):
        now = self.now()
        day, epoch = now.date().isoformat(), now.timestamp()
        with self.write() as db:
            current = db.execute("SELECT budget FROM classes WHERE id=?", (session["class_id"],)).fetchone()
            if current is None:
                raise AccessError("unauthorized")
            if kind == "turn":
                used = db.execute("SELECT count(*) FROM charges WHERE device=? AND kind='turn' AND created>?",
                                  (session["device"], epoch-60)).fetchone()[0]
                if used >= rate:
                    raise AccessError("rate_limit")
            spent = db.execute("SELECT coalesce(sum(amount),0) FROM charges WHERE class_id=? AND day=?",
                               (session["class_id"], day)).fetchone()[0]
            if spent + estimate > current["budget"]:
                raise AccessError("limit_reached")
            return db.execute("INSERT INTO charges (class_id,device,day,created,kind,amount) VALUES (?,?,?,?,?,?)",
                              (session["class_id"], session["device"], day, epoch, kind, estimate)).lastrowid

    def settle(self, reservation: int, charge: int):
        with self.write() as db:
            db.execute("UPDATE charges SET amount=? WHERE id=?", (charge, reservation))

    def usage(self, teacher: str):
        row = self.match_class("teacher", teacher)
        day = self.now().date().isoformat()
        with self.write() as db:
            amount, turns = db.execute("""SELECT coalesce(sum(amount),0), coalesce(sum(kind='turn'),0)
                     FROM charges WHERE class_id=? AND day=?""", (row["id"], day)).fetchone()
        return {"class":row["name"], "day":day, "turns":turns, "estimated_czk":amount / 1_000_000,
                "daily_limit_czk":row["budget"] / 1_000_000}
