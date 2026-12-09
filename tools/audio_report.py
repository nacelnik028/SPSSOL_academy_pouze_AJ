"""Measure authored PCM, draw spectra and assemble the service-audio listening sample."""

import argparse
import csv
import json
import math
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
GROUPS = ('feedback', 'footstep', 'lab', 'station_sound')


def clip_group(clip):
    return next((group for group in GROUPS if clip.get(group)), 'original')


def read_pcm(path, rate):
    with wave.open(str(path), 'rb') as source:
        if (source.getnchannels(), source.getsampwidth(), source.getframerate()) != (1, 2, rate):
            raise ValueError(f'{path}: expected mono 16-bit PCM at {rate} Hz')
        return source.readframes(source.getnframes())


def db(value):
    return round(20 * math.log10(max(value, 1e-6)), 2)


def measure(clip, samples, rate):
    return {
        'id': clip['id'],
        'duration_ms': 1000 * len(samples) / rate,
        'peak_dbfs': db(np.max(np.abs(samples))),
        'rms_dbfs': db(np.sqrt(np.mean(samples**2))),
        'first_8_dbfs': db(np.max(np.abs(samples[:8]))),
        'last_8_dbfs': db(np.max(np.abs(samples[-8:]))),
        'seam_dbfs': db(abs(samples[0] - samples[-1])) if clip.get('loop', clip['id'] == 'rack') else '',
    }


def spectrogram(path, name, samples, rate):
    size = 512
    hop = 64
    window = np.hanning(size)
    padded = np.pad(samples, (size//2, size//2))
    frames = np.lib.stride_tricks.sliding_window_view(padded, size)[::hop]
    spectrum = np.abs(np.fft.rfft(frames * window)) * (2 / window.sum())
    levels = 20 * np.log10(np.maximum(spectrum, 1e-6))
    colors = np.array([[14, 22, 39], [34, 68, 118], [48, 158, 170], [244, 217, 139]])
    rgb = np.stack([np.interp(levels, [-80, -60, -36, -12], channel) for channel in colors.T], axis=-1)
    plot = Image.fromarray(rgb.transpose(1, 0, 2)[::-1].astype(np.uint8)).resize((640, 256), Image.Resampling.BILINEAR)
    image = Image.new('RGB', (770, 326), '#f7f9fc')
    image.paste(plot, (63, 28))
    draw = ImageDraw.Draw(image)
    draw.text((63, 7), f'{name}   |   spectrum (dBFS)', fill='#18273e')
    for tick in range(5):
        x = 63+160*tick
        y = 284-64*tick
        draw.line((x, 284, x, 288), fill='#53657b')
        draw.line((59, y, 63, y), fill='#53657b')
        draw.text((x, 294), f'{1000*len(samples)/rate*tick/4:.0f} ms', anchor='mt', fill='#34465a')
        draw.text((56, y), f'{rate/2000*tick/4:g} kHz', anchor='rm', fill='#34465a')
    draw.text((713, 28), '-12 dBFS', fill='#34465a')
    draw.text((713, 273), '-80 dBFS', fill='#34465a')
    for y in range(28, 284):
        level = -12 - 68*(y-28)/255
        color = tuple(int(np.interp(level, [-80, -60, -36, -12], channel)) for channel in colors.T)
        draw.line((706, y, 711, y), fill=color)
    image.save(path)


def write_sample(path, clips, rate):
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), 'wb') as output:
        output.setparams((1, 2, rate, 0, 'NONE', 'not compressed'))
        output.writeframesraw(bytes(round(.5*rate)*2))
        print('\nListening sample (onsets in seconds)')
        for group in (*GROUPS, 'original'):
            group_clips = [(clip, pcm) for clip, pcm in clips if clip_group(clip) == group]
            for clip, pcm in group_clips:
                print(f"{output.tell()/rate:6.3f}  {clip['id']}")
                output.writeframesraw(pcm)
                output.writeframesraw(bytes(round(.55*rate)*2))
            if group_clips:
                output.writeframesraw(bytes(round(.65*rate)*2))


def speech_comparison(rows):
    import av

    voice_gain_db = -2.0  # ConversationSpeech.gd
    background_gain_db = -19.0  # RoomTone.gd, Environment at 100%
    quietest = None
    paths = sorted((ROOT/'assets/audio/conversation').glob('*.mp3'))
    if not paths:
        raise SystemExit('No classroom 04 speech clips found')
    for path in paths:
        with av.open(str(path)) as source:
            samples = np.concatenate([frame.to_ndarray().astype(np.float64).ravel()
                                      for frame in source.decode(audio=0)])
        clip = (db(np.sqrt(np.mean(samples**2)))+voice_gain_db, path.name)
        quietest = clip if quietest is None else min(quietest, clip)
    voice_level, name = quietest
    results = {'speech_clips': len(paths), 'quietest': name, 'speech_player_rms_dbfs': voice_level, 'station_sounds': []}
    for key in ('station_bell', 'station_tray', 'station_crockery'):
        level = rows[key]['rms_dbfs']+background_gain_db
        margin = round(voice_level-level, 2)
        results['station_sounds'].append({'id': key, 'station_rms_dbfs': level, 'speech_margin_db_before_stop': margin})
        if margin < 18:
            raise SystemExit(f'Speech margin is below 18 dB: {key} ({margin:.2f} dB)')
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--report-dir', type=Path, required=True)
    parser.add_argument('--sample', type=Path, default=ROOT/'test-output/zvuky/ukazka.wav')
    parser.add_argument('--speech-comparison', action='store_true', help='Measure classroom speech with PyAV')
    args = parser.parse_args()
    manifest = json.loads((ROOT/'data/service_audio.json').read_text(encoding='utf-8'))
    rate = manifest['sample_rate']
    args.report_dir.mkdir(parents=True, exist_ok=True)
    clips = []
    rows = []
    for clip in manifest['clips']:
        pcm = read_pcm(ROOT/clip['path'].removeprefix('res://'), rate)
        clips.append((clip, pcm))
        samples = np.frombuffer(pcm, dtype='<i2').astype(np.float64) / 32768
        rows.append(measure(clip, samples, rate))
        spectrogram(args.report_dir/f"{clip['id']}.png", clip['id'], samples, rate)
    with (args.report_dir/'mereni.csv').open('w', newline='', encoding='utf-8') as report:
        writer = csv.DictWriter(report, fieldnames=rows[0].keys())
        writer.writeheader()
        writer.writerows(rows)
    print('id             ms   peak      RMS    start      end     seam  (dBFS)')
    for row in rows:
        print('{id:11} {duration_ms:5.0f} {peak_dbfs:6.2f} {rms_dbfs:8.2f} {first_8_dbfs:8.2f} {last_8_dbfs:8.2f} {seam_dbfs:>8}'.format(**row))
    write_sample(args.sample, clips, rate)

    levels = {row['id']: row for row in rows}
    for clip, _ in clips:
        if clip_group(clip) == 'original':
            continue
        row = levels[clip['id']]
        if row['peak_dbfs'] > -6:
            raise SystemExit(f"Peak outside the new clip limit: {clip['id']}")
        if clip.get('loop'):
            if row['seam_dbfs'] > -38:
                raise SystemExit(f"Seam outside the new loop limit: {clip['id']}")
        elif max(row['first_8_dbfs'], row['last_8_dbfs']) > -44:
            raise SystemExit(f"Level or fade outside the new clip limits: {clip['id']}")
    for success, fault in [('ok','retry'), ('tester_ok','tester_fault')]:
        for field in ('rms_dbfs', 'peak_dbfs'):
            difference = levels[success][field] - levels[fault][field]
            if difference < 3:
                raise SystemExit(f'{fault} must be at least 3 dB below {success} ({field}: {difference:.2f} dB)')
    if args.speech_comparison:
        comparison = speech_comparison(levels)
        (args.report_dir/'pomer-hlasu.json').write_text(json.dumps(comparison, indent=2)+'\n', encoding='utf-8')
        print(json.dumps(comparison, indent=2))


if __name__ == '__main__':
    main()
