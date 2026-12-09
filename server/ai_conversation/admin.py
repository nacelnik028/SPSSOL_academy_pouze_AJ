"""Generate a class code and a separate teacher usage token on the server."""
import argparse
from decimal import Decimal, InvalidOperation

from .config import Settings
from .store import Registry


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    actions = parser.add_subparsers(dest="action", required=True)
    create = actions.add_parser("create-class")
    create.add_argument("--name", required=True)
    create.add_argument("--daily-limit-czk", default="300")
    args = parser.parse_args()
    cfg = Settings()
    try:
        code, teacher = Registry(cfg.database, cfg.zone).create_class(args.name, Decimal(args.daily_limit_czk))
    except (InvalidOperation, ValueError) as err:
        parser.error(str(err))
    print(f"Kód třídy: {code}\nToken učitele (pro nastavení a statistiky): {teacher}")


if __name__ == "__main__":
    main()
