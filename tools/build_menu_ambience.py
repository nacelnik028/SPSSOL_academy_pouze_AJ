"""Original procedural menu ambience. No downloaded samples, models or tools.

A seamless 32 s loop: four soft pad chords with circular crossfades, a sub
layer, a slow brightness LFO and sparse pentatonic "data" plucks with a
wrapped echo. Deterministic (fixed seed) so the file reproduces byte for byte.
"""
import hashlib
import json
from pathlib import Path
import random
import wave

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
RATE = 22050
SECONDS = 32
SEED = 2026
FRAMES = RATE * SECONDS


def note(name: str) -> float:
    order = {'C': -9, 'D': -7, 'E': -5, 'F': -4, 'G': -2, 'A': 0, 'B': 2}
    octave = int(name[-1])
    return 440.0 * 2 ** ((order[name[0]] + (octave - 4) * 12) / 12)


CHORDS = [
    ['A2', 'E3', 'G3', 'B3', 'C4'],   # Am9
    ['F2', 'C3', 'E3', 'A3', 'G4'],   # Fmaj9
    ['C3', 'G3', 'B3', 'E4', 'D4'],   # Cmaj9
    ['E2', 'B2', 'D3', 'G3', 'A3'],   # Em7(add11)
]
PLUCKS = ['A4', 'C5', 'D5', 'E5', 'G5', 'A5']


def envelope(local: np.ndarray, length: float, fade: float) -> np.ndarray:
    rise = np.sin(np.pi / 2 * np.clip(local / fade, 0, 1)) ** 2
    fall = np.cos(np.pi / 2 * np.clip((local - length) / fade, 0, 1)) ** 2
    return np.where(local < length, rise, fall) * (local < length + fade)


def build():
    t = np.arange(FRAMES) / RATE
    mix = np.zeros(FRAMES)
    segment, fade = SECONDS / len(CHORDS), 2.0
    # Brightness LFO with a period that divides the loop (16 s).
    bright = 0.55 + 0.45 * np.sin(2 * np.pi * t / 16.0)
    for index, chord in enumerate(CHORDS):
        # Local time is continuous across the loop point for every chord.
        local = np.mod(t - index * segment, SECONDS)
        gain = envelope(local, segment, fade)
        for voice, name in enumerate(chord):
            frequency = note(name)
            for cents in (-4, 0, 4):
                f = frequency * 2 ** (cents / 1200)
                phase = 2 * np.pi * f * local + voice * 0.7
                mix += gain * (np.sin(phase) + 0.14 * bright * np.sin(2 * phase)) * 0.045
        root = note(chord[0]) / 2
        mix += gain * np.sin(2 * np.pi * root * local) * 0.11
    rng = random.Random(SEED)
    plucks = np.zeros(FRAMES)
    decay = int(RATE * 1.6)
    tail = np.arange(decay) / RATE
    for _ in range(26):
        start = rng.randrange(FRAMES)
        f = note(rng.choice(PLUCKS))
        shape = np.sin(2 * np.pi * f * tail) * np.exp(-tail * 3.2) * (1 - np.exp(-tail * 300))
        level = rng.uniform(0.05, 0.11)
        index = (start + np.arange(decay)) % FRAMES
        np.add.at(plucks, index, shape * level)
    echo = plucks.copy()
    for tap, feedback in ((0.375, 0.38), (0.75, 0.16), (1.125, 0.07)):
        echo += np.roll(plucks, int(RATE * tap)) * feedback
    mix += echo
    mix *= 0.62 / np.max(np.abs(mix))
    samples = np.round(np.clip(mix, -1, 1) * 32767).astype('<i2')
    target = ROOT / 'assets/audio/ambient'
    target.mkdir(parents=True, exist_ok=True)
    path = target / 'menu_ambience.wav'
    with wave.open(str(path), 'wb') as output:
        output.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        output.writeframes(samples.tobytes())
    manifest = dict(version=1, generator='tools/build_menu_ambience.py', seed=SEED,
                    origin='Original procedural synthesis for SPŠSOL Academy', license='CC0-1.0',
                    sample_rate=RATE, clips=[dict(id='menu', path='res://' + path.relative_to(ROOT).as_posix(),
                                                  duration=SECONDS, frames=FRAMES, loop=True,
                                                  sha256=hashlib.sha256(path.read_bytes()).hexdigest())])
    (ROOT / 'data/ambient_audio.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(f'Menu ambience: {SECONDS} s seamless loop, {FRAMES} frames')


if __name__ == '__main__':
    build()
