"""Kontrast textu karet panelu 04 na snímcích z tests/conversation_captures.gd.

python tools/measure_conversation_contrast.py docs/ui-review/2026-11-25-konverzace/captures [--min 3.0]

Souhrn summary-<renderer>.json obsahuje pro každý pohled čtyřúhelníky textu karet ("label_quads").
Stejně jako tools/measure_sign_contrast.py --quad počítá poměr 98. percentilu jasu (písmo)
k mediánu jasu (deska karty) uvnitř čtyřúhelníku textu. Vypíše nejnižší hodnotu v každém pohledu
a celkové minimum; s --min vrátí chybu, když je některá karta pod hranicí.
"""
import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from measure_sign_contrast import luminance, quad_contrast  # noqa: E402


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('folder', type=Path)
    parser.add_argument('--min', type=float, default=0.0)
    args = parser.parse_args()
    worst = None
    failed = []
    for summary_path in sorted(args.folder.glob('summary-*.json')):
        summary = json.loads(summary_path.read_text(encoding='utf-8'))
        for view, quads in sorted(summary.get('label_quads', {}).items()):
            image = args.folder / f'{view}.png'
            if not image.exists():
                continue
            lum = luminance(image)
            values = {text: quad_contrast(lum, quad) for text, quad in quads.items()}
            values = {text: value for text, value in values.items() if value is not None}
            if not values:
                continue
            text, low = min(values.items(), key=lambda kv: kv[1])
            print(f'{view}: {len(values)} karet, nejnižší {low:.2f} („{text[:40]}“)')
            worst = low if worst is None else min(worst, low)
            failed += [(view, t, v) for t, v in values.items() if v < args.min]
    print(f'Celkové minimum: {worst:.2f}' if worst is not None else 'Žádné karty k měření.')
    for view, text, value in failed:
        print(f'POD HRANICÍ {args.min}: {view} „{text[:40]}“ {value:.2f}')
    sys.exit(1 if failed else 0)


if __name__ == '__main__':
    main()
