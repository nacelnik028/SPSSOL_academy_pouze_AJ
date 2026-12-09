"""Own procedural PCM sounds. No downloaded samples, models or runtime tools."""
import argparse
import hashlib
import io
import json
import math
from pathlib import Path
import random
import struct
import wave

ROOT = Path(__file__).resolve().parents[1]
RATE = 16000
ORIGINAL = [('rack', 1.0), ('step', .16), ('door', .5), ('cable_on', .11),
            ('cable_off', .09), ('disk', .23), ('tester', .09)]
# Notes are (onset, duration, frequency, gain). Each cue has its own seed.
FEEDBACK = [
    ('ok', .220, -13, 42101, [(0, .128, 660, .83), (.077, .143, 990, 1)], 0),
    ('retry', .200, -19, 42102, [(0, .118, 440, 1), (.072, .128, 370, .78)], 0),
    ('submitted', .100, -19, 42103, [(0, .100, 505, .7)], .36),
    ('guide_step', .055, -22, 42104, [(0, .055, 910, .65)], .23),
    ('task_done', .500, -12, 42105, [(0, .18, 523.25, .75), (.12, .21, 659.25, .85),
                                    (.25, .25, 783.99, 1)], 0),
    ('finished', 1.250, -11, 42106, [(0, 1.24, 392, .74), (.028, 1.21, 493.88, .61),
                                    (.057, 1.19, 587.33, .49), (.090, 1.16, 784, .24)], 0),
    ('ticket', .300, -16, 42107, [(0, .155, 523.25, 1), (.104, .196, 659.25, .69)], 0),
    ('code_run', .080, -21, 42501, [(0, .080, 790, .8)], .22),
    ('vr_hover', .020, -31, 42601, [(0, .020, 1150, .48)], .15),
    ('vr_key', .050, -26, 42602, [(0, .050, 630, .6)], .40),
]

# A shoe contact followed by a softer toe. Each floor has its own filtered
# friction and ground resonances (Hz, relative amplitude, decay in seconds).
FOOTSTEPS = [
    ('step_hard', .148, -13, 42201, .44, .75, .020, [(136,.45,.032),(364,.30,.024),(940,.16,.011)]),
    ('step_vinyl', .147, -15, 42202, .23, .62, .017, [(119,.55,.025),(274,.24,.019),(670,.10,.016)]),
    ('step_raised', .178, -13, 42203, .34, .45, .018, [(74,.83,.051),(149,.38,.043),(315,.20,.025)]),
    ('step_carpet', .126, -19, 42204, .10, .46, .024, [(91,.34,.020),(178,.12,.014)]),
    ('step_wood', .160, -14, 42205, .29, .52, .018, [(168,.67,.037),(322,.41,.028),(608,.21,.023)]),
]
POWER = [('power_on', .230, -15, 42302, True), ('power_off', .265, -16, 42303, False)]
TESTER = [
    ('tester_ok', .206, -18, 42304, [(0,.084,1060,1),(.106,.100,1240,.87)], 0),
    ('tester_fault', .132, -23, 42305, [(0,.132,650,1)], 0),
]
# Sparse in-room foley, with independent resonances and contact noise.
# (duration, peak dBFS, seed, [onset / Hz / gain / damping],
#  [onset / duration / gain]). No sustained noise or voices.
STATION_SOUNDS = [
    ('station_bell', .67, -19, 42801,
     [(0, 1735, 1, .16), (0, 2599, .26, .10), (.003, 3693, .14, .07)],
     [(0, .023, .30)]),
    ('station_tray', .52, -19, 42802,
     [(.009, 301, .65, .044), (.027, 522, .27, .033), (.26, 287, .46, .043)],
     [(0, .073, .42), (.079, .14, .31), (.25, .056, .26)]),
    ('station_crockery', .47, -21, 42803,
     [(0, 1146, .65, .06), (0, 1854, .51, .068), (.19, 1596, .41, .05), (.19, 2655, .19, .055)],
     [(0, .027, .25), (.19, .026, .22)]),
]


def original_frames(key, duration):
    rng = random.Random(42051)
    frames = []
    for index in range(round(duration * RATE)):
        t = index / RATE
        noise = rng.uniform(-1, 1)
        if key == 'rack':
            # Integer frequencies close the loop at precisely one second.
            value = .13*math.sin(math.tau*80*t)+.07*math.sin(math.tau*120*t)+.025*math.sin(math.tau*337*t)
        elif key == 'door':
            value = (.12*math.sin(math.tau*140*t)+.04*noise)*math.sin(math.pi*t/duration)**.5
        elif key == 'step':
            value = (.18*noise+.24*math.sin(math.tau*95*t))*math.exp(-t*30)
        elif key == 'disk':
            value = .22*noise*math.exp(-t*16)+.12*math.sin(math.tau*430*t)*math.exp(-t*35)
        elif key == 'tester':
            value = .12*math.sin(math.tau*1000*t)
        else:
            value = .35*noise*math.exp(-t*80)+.12*math.sin(math.tau*(700 if key=='cable_on' else 420)*t)*math.exp(-t*50)
        if key != 'rack': value *= min(1, t/.004, (duration-t)/.012)
        frames.append(round(max(-1, min(1, value))*32767))
    return frames


def fade(t, seconds):
    return math.sin(math.pi/2 * min(1.0, t/seconds)) ** 2


def feedback_frames(duration, peak_db, seed, notes, tap):
    rng = random.Random(seed)
    samples = [0.0] * round(duration * RATE)
    for start, length, hz, gain in notes:
        start_sample = round(start * RATE)
        count = min(round(length * RATE), len(samples) - start_sample)
        frequency = math.tau * hz * rng.uniform(.998, 1.002)
        color = rng.uniform(.10, .15)
        for index in range(count):
            t = index / RATE
            angle = frequency * t
            envelope = fade(t, .010) * fade((count-1-index)/RATE, min(.15, length*.28))
            decay = math.exp(-t / min(.36, length*.42))
            tone = math.sin(angle) + color*math.sin(2*angle) + .025*math.sin(3*angle)
            samples[start_sample+index] += gain * envelope * decay * tone
    if tap:
        filtered = 0.0
        tap_length = min(duration, .035)
        for index in range(round(tap_length * RATE)):
            t = index / RATE
            filtered += .28 * (rng.uniform(-1, 1) - filtered)
            envelope = fade(t, .005) * fade(tap_length-t, .010) * math.exp(-t/.013)
            samples[index] += tap * envelope * filtered
    scale = 32767 * 10**(peak_db/20) / max(map(abs, samples))
    return [round(sample * scale) for sample in samples]


def footstep_frames(duration, peak_db, seed, cutoff, grit, friction_decay, resonances):
    rng = random.Random(seed)
    samples = [0.0] * round(duration * RATE)
    for onset, strength in [(0, 1.0), (.035, .38)]:
        start = round(onset * RATE)
        noise = 0.0
        for index in range(start, len(samples)):
            t = (index - start) / RATE
            noise += cutoff * (rng.uniform(-1, 1) - noise)
            friction = grit * noise * math.exp(-t / friction_decay)
            body = sum(gain * math.sin(math.tau * hz * t) * math.exp(-t / decay)
                       for hz, gain, decay in resonances)
            samples[index] += strength * fade(t, .005) * (friction + body)
    samples = [value * fade((len(samples)-1-index)/RATE, .032) for index, value in enumerate(samples)]
    scale = 32767 * 10**(peak_db/20) / max(map(abs, samples))
    return [round(sample * scale) for sample in samples]


def switch_fan(duration, seed):
    rng = random.Random(seed)
    bands = [(hz, rng.uniform(0, math.tau), gain) for hz, gain in
             [(78,.40),(113,.19),(144,.15),(226,.09),(278,.06),(316,.04),(362,.03),(479,.02)]]
    samples = []
    for index in range(round(duration*RATE)):
        t = index/RATE
        hum = sum(gain*math.sin(math.tau*hz*t+phase) for hz, phase, gain in bands)
        samples.append(hum * (.93 + .07*math.cos(math.tau*t/2)))
    scale = 32767*10**(-15/20)/max(map(abs,samples))
    return [round(value*scale) for value in samples]


def power_frames(duration, peak_db, seed, on):
    rng = random.Random(seed)
    samples = []
    noise = 0.0
    for index in range(round(duration*RATE)):
        t = index/RATE
        noise += .36*(rng.uniform(-1,1)-noise)
        click = (.75*noise+.25*math.sin(math.tau*630*t))*fade(t,.005)*math.exp(-t/.013)
        start, sweep = (56, 190) if on else (103, -185)
        rotor = math.sin(math.tau*(start*t + .5*sweep*t*t))
        envelope = fade(t,.045)*math.exp(-t/(.17 if on else .088))
        samples.append((click+.38*rotor*envelope)*fade(duration-t,.034))
    scale = 32767*10**(peak_db/20)/max(map(abs,samples))
    return [round(value*scale) for value in samples]


def station_frames(duration, peak_db, seed, tones, contacts):
    rng = random.Random(seed)
    samples = [0.0] * round(duration * RATE)
    for start, hz, gain, decay in tones:
        onset = round(start * RATE)
        for index in range(onset, len(samples)):
            t = (index - onset) / RATE
            samples[index] += gain * math.sin(math.tau * hz * t) * fade(t, .003) * math.exp(-t / decay)
    for start, length, gain in contacts:
        onset = round(start * RATE)
        filtered = 0.0
        for offset in range(round(length * RATE)):
            t = offset / RATE
            filtered += .21 * (rng.uniform(-1, 1) - filtered)
            samples[onset + offset] += gain * filtered * fade(t, .006) * fade(length - t, .018)
    scale = 32767 * 10**(peak_db/20) / max(map(abs, samples))
    return [round(sample * scale * fade((len(samples)-1-index)/RATE, .04))
            for index, sample in enumerate(samples)]


def wav_bytes(frames):
    buffer = io.BytesIO()
    with wave.open(buffer, 'wb') as output:
        output.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        output.writeframes(struct.pack(f'<{len(frames)}h', *frames))
    return buffer.getvalue()


USED = {'step', 'ok', 'retry', 'submitted', 'task_done', 'finished', 'vr_hover', 'vr_key',
        'step_hard', 'step_vinyl', 'step_carpet', 'step_wood', 'station_bell', 'station_tray', 'station_crockery'}


def build(check=False):
    manifest = dict(version=1, generator='tools/build_service_audio.py', seed=42051,
                    origin='Original procedural synthesis for IT Support Simulator',
                    license='CC0-1.0', sample_rate=RATE, clips=[])
    different = []
    generated = [(key, duration, original_frames(key, duration), {}) for key, duration in ORIGINAL]
    generated += [(key, duration, feedback_frames(duration, peak, seed, notes, tap),
                   dict(feedback=True, seed=seed)) for key, duration, peak, seed, notes, tap in FEEDBACK]
    generated += [(key, settings[0], footstep_frames(*settings), dict(footstep=True, seed=settings[2]))
                  for key, *settings in FOOTSTEPS]
    generated += [('switch_fan', 2.0, switch_fan(2.0, 42301), dict(lab=True, loop=True, seed=42301))]
    generated += [(key, duration, power_frames(duration, peak, seed, on), dict(lab=True, seed=seed))
                  for key, duration, peak, seed, on in POWER]
    generated += [(key, duration, feedback_frames(duration, peak, seed, notes, tap), dict(lab=True, seed=seed))
                  for key, duration, peak, seed, notes, tap in TESTER]
    generated += [(key, duration, station_frames(duration, peak, seed, tones, contacts), dict(station_sound=True, seed=seed))
                  for key, duration, peak, seed, tones, contacts in STATION_SOUNDS]
    # SPŠSOL Academy – Angličtina uses only the sounds of room 04 and the VR panel;
    # the clips of the other rooms keep their seeds but are not written.
    generated = [entry for entry in generated if entry[0] in USED]
    for key, duration, frames, metadata in generated:
        relative = f'assets/audio/service/{key}.wav'
        path = ROOT / relative
        data = wav_bytes(frames)
        if check:
            if not path.is_file() or path.read_bytes() != data:
                different.append(relative)
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            if not path.is_file() or path.read_bytes() != data:
                path.write_bytes(data)
        manifest['clips'].append(dict(id=key, path='res://'+relative, duration=duration,
                                      frames=len(frames), sha256=hashlib.sha256(data).hexdigest(), **metadata))
    path = ROOT / 'data/service_audio.json'
    if check:
        if not path.is_file() or json.loads(path.read_text(encoding='utf-8')) != manifest:
            different.append('data/service_audio.json')
        if different:
            raise SystemExit('Service audio differs: ' + ', '.join(different))
    else:
        path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    print(f'Service audio: {len(generated)} deterministic clips' + (' verified' if check else ''))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='Verify the manifest and WAV files without writing')
    build(parser.parse_args().check)
