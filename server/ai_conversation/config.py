"""Local paths and prices, independent from the client."""
from dataclasses import dataclass, field
from decimal import Decimal, ROUND_UP
import json
import os
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


@dataclass(frozen=True)
class Pricing:
    model: str
    usd_czk: Decimal
    input_usd_mtok: Decimal
    output_usd_mtok: Decimal
    cache_write_5m_usd_mtok: Decimal
    cache_write_1h_usd_mtok: Decimal
    cache_read_usd_mtok: Decimal
    unstated_fallback_usd_mtok: Decimal

    @classmethod
    def load(cls, path: Path):
        raw = json.loads(path.read_text(encoding="utf-8"))
        value = cls(**{name: (value if name == "model" else Decimal(value)) for name, value in raw.items()})
        if value.model != "claude-opus-5-5" or any(not x.is_finite() or x <= 0 for x in vars(value).values() if isinstance(x, Decimal)):
            raise ValueError("Unexpected model or invalid price configuration")
        return value

    def charge(self, usage):
        # Money is measured in millionths of a CZK. Rates are per million tokens.
        if usage.model and usage.model != self.model:
            unit = self.unstated_fallback_usd_mtok * usage.tokens
        else:
            unit = (
                usage.input * self.input_usd_mtok + usage.output * self.output_usd_mtok
                + usage.write_5m * self.cache_write_5m_usd_mtok + usage.write_1h * self.cache_write_1h_usd_mtok
                + usage.read * self.cache_read_usd_mtok
            )
        return int((self.usd_czk * unit).to_integral_value(rounding=ROUND_UP))

    def reserve(self, max_output: int):
        # Conservative ceiling with room for a second provider attempt and fallback billing.
        return int((self.usd_czk * (11000 + max_output) * max(self.cache_write_1h_usd_mtok, self.unstated_fallback_usd_mtok)).to_integral_value(rounding=ROUND_UP))


def content_folder():
    """Složka učitele obsah/04-konverzace, stejná jako vedle hry. ACADEMY_AI_CONTENT ji přesune,
    prázdná hodnota ji vypne (jen vestavěný katalog)."""
    raw = os.getenv("ACADEMY_AI_CONTENT")
    if raw is not None:
        return Path(raw) if raw.strip() else None
    folder = ROOT / "obsah" / "04-konverzace"
    return folder if folder.is_dir() else None


@dataclass(frozen=True)
class Settings:
    database: Path = field(default_factory=lambda: Path(os.getenv("ACADEMY_AI_DB", HERE / "var" / "academy.sqlite3")))
    catalogue: Path = field(default_factory=lambda: Path(os.getenv("ACADEMY_AI_CATALOGUE", ROOT / "data/english/conversations.json")))
    content: Path | None = field(default_factory=content_folder)
    # Seconds between checks of the content folder (on /v1/health).
    content_refresh: float = 5.0
    pricing: Pricing = field(default_factory=lambda: Pricing.load(Path(os.getenv("ACADEMY_AI_PRICING", HERE / "pricing.json"))))
    zone: str = "Europe/Prague"
    timeout: float = 7.0
    rate: int = 30
    # Local development is offline by default. The real provider is a deliberate deployment action.
    provider: str = field(default_factory=lambda: os.getenv("ACADEMY_AI_PROVIDER", "fake"))
    debug_text: bool = field(default_factory=lambda: os.getenv("ACADEMY_AI_DEBUG_TEXT") == "1")
