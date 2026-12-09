"""Kontrast světlých nápisů proti okolí na snímcích z tests/conversation_captures.gd.

python tools/measure_sign_contrast.py <složka před> <složka po> [--variant pc-forward_plus] [--min-area 400]

Grafický test ukládá do summary-<renderer>.json obdélníky nápisů na obrazovce
(klíč "labels": pohled -> první řádek textu -> [x0, y0, x1, y1]). Pro každý nápis
a pohled vypíše poměr 98. percentilu jasu (písmo) k mediánu jasu (okolí) ve výřezu,
stejně jako zpráva 01/02. Obdélník bere ze složky „po“ (geometrie nápisů se nemění).
Zakrytí jiným objektem test nezjišťuje; malé výřezy (pod --min-area pixelů) vynechá.

--quad změří jen uvnitř čtyřúhelníku textu (klíč "label_quads" ze souhrnu „po“) na obou
snímcích: šikmo viděná cedule se porovná se svou deskou, ne se stěnou kolem (jen nápisy, které
mají v obou souhrnech stejnou polohu).

--own-rects vezme obdélníky z obou souhrnů zvlášť a páruje nápisy podle prvního řádku textu
(přesunutý nebo nově podložený nápis se porovná se svou starou polohou); --alias "starý=nový"
spáruje přejmenovaný nápis (např. "PŘÍSTUPOVÉ PRACOVIŠTĚ / 05=5 · PŘÍSTUPOVÉ PRACOVIŠTĚ").
"""
import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

RENDERERS = {
    'pc-forward_plus': 'forward_plus',
    'pc-gl_compatibility': 'gl_compatibility',
    'pico-gl_compatibility': 'gl_compatibility-pico',
}


def luminance(path):
    a = np.asarray(Image.open(path).convert('RGB'), dtype=np.float32)
    return 0.2126 * a[..., 0] + 0.7152 * a[..., 1] + 0.0722 * a[..., 2]


def contrast(lum, rect):
    x0, y0, x1, y1 = rect
    crop = lum[y0:y1, x0:x1]
    if crop.size == 0:
        return None
    return float(np.percentile(crop, 98) / max(np.median(crop), 1.0))


def quad_contrast(lum, quad):
    mask = Image.new('L', (lum.shape[1], lum.shape[0]), 0)
    ImageDraw.Draw(mask).polygon([tuple(p) for p in quad], fill=255)
    inside = lum[np.asarray(mask) > 0]
    if inside.size < 50:
        return None
    return float(np.percentile(inside, 98) / max(np.median(inside), 1.0))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('before')
    parser.add_argument('after')
    parser.add_argument('--variant', default='pc-forward_plus', choices=sorted(RENDERERS))
    parser.add_argument('--min-area', type=int, default=400)
    parser.add_argument('--views', default='', help='jen tyto pohledy (čárkou)')
    parser.add_argument('--own-rects', action='store_true', help='obdélníky z obou souhrnů, párování podle textu')
    parser.add_argument('--quad', action='store_true', help='jen uvnitř čtyřúhelníku textu (label_quads)')
    parser.add_argument('--alias', action='append', default=[], help='starý=nový první řádek nápisu')
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding='utf-8')
    before, after = Path(args.before), Path(args.after)
    summary = json.loads((after / f'summary-{RENDERERS[args.variant]}.json').read_text(encoding='utf-8'))
    wanted = {v.strip() for v in args.views.split(',') if v.strip()}
    if args.own_rects:
        own_rects(args, before, after)
        return
    if args.quad:
        quads(args, before, after)
        return
    print(f'| Pohled | Nápis | Před | Po | Změna |')
    print('|---|---|---:|---:|---:|')
    for view, labels in sorted(summary.get('labels', {}).items()):
        if wanted and view not in wanted:
            continue
        old_path = before / f'{view}-{args.variant}.png'
        new_path = after / f'{view}-{args.variant}.png'
        if not old_path.exists() or not new_path.exists():
            continue
        old, new = luminance(old_path), luminance(new_path)
        for text, rect in sorted(labels.items()):
            if (rect[2] - rect[0]) * (rect[3] - rect[1]) < args.min_area:
                continue
            a, b = contrast(old, rect), contrast(new, rect)
            if a is None or b is None:
                continue
            print(f'| {view} | {text} | {a:.2f} | {b:.2f} | {b - a:+.2f} |')


def quads(args, before, after):
    """Contrast inside the text quad of the 'after' summary, on both images."""
    old_summary = json.loads((before / f'summary-{RENDERERS[args.variant]}.json').read_text(encoding='utf-8'))
    new_summary = json.loads((after / f'summary-{RENDERERS[args.variant]}.json').read_text(encoding='utf-8'))
    wanted = {v.strip() for v in args.views.split(',') if v.strip()}
    print('| Pohled | Nápis | Před | Po | Změna |')
    print('|---|---|---:|---:|---:|')
    for view, labels in sorted(new_summary.get('label_quads', {}).items()):
        if wanted and view not in wanted:
            continue
        old_path = before / f'{view}-{args.variant}.png'
        new_path = after / f'{view}-{args.variant}.png'
        if not old_path.exists() or not new_path.exists():
            continue
        same_place = old_summary.get('labels', {}).get(view, {})
        old_lum, new_lum = luminance(old_path), luminance(new_path)
        for key, quad in sorted(labels.items()):
            if key not in same_place:
                continue
            a, b = quad_contrast(old_lum, quad), quad_contrast(new_lum, quad)
            if a is None or b is None:
                continue
            print(f'| {view} | {key.rsplit(" @", 1)[0]} | {a:.2f} | {b:.2f} | {b - a:+.2f} |')


def own_rects(args, before, after):
    """Each image with its own rectangles; labels matched by their first line."""
    renamed = dict(a.split('=', 1) for a in args.alias)
    old_summary = json.loads((before / f'summary-{RENDERERS[args.variant]}.json').read_text(encoding='utf-8'))
    new_summary = json.loads((after / f'summary-{RENDERERS[args.variant]}.json').read_text(encoding='utf-8'))
    wanted = {v.strip() for v in args.views.split(',') if v.strip()}
    print('| Pohled | Nápis | Před | Po | Změna |')
    print('|---|---|---:|---:|---:|')
    for view, labels in sorted(new_summary.get('labels', {}).items()):
        if wanted and view not in wanted:
            continue
        old_path = before / f'{view}-{args.variant}.png'
        new_path = after / f'{view}-{args.variant}.png'
        if not old_path.exists() or not new_path.exists():
            continue
        old_lum, new_lum = luminance(old_path), luminance(new_path)
        old_labels = old_summary.get('labels', {}).get(view, {})
        old_by_text = {}
        for key, rect in old_labels.items():
            text = key.rsplit(' @', 1)[0]
            old_by_text.setdefault(renamed.get(text, text), rect)
        for key, rect in sorted(labels.items()):
            text = key.rsplit(' @', 1)[0]
            # The same text at the same place first (two labels may share a text).
            old_rect = old_labels.get(key, old_by_text.get(text))
            if old_rect is None:
                continue
            if min((r[2] - r[0]) * (r[3] - r[1]) for r in (rect, old_rect)) < args.min_area:
                continue
            a, b = contrast(old_lum, old_rect), contrast(new_lum, rect)
            if a is None or b is None:
                continue
            print(f'| {view} | {text} | {a:.2f} | {b:.2f} | {b - a:+.2f} |')


if __name__ == '__main__':
    main()
