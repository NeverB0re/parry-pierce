"""Compose the seven original stereo arcade loops. Run with Python 3, no dependencies."""
from array import array
from functools import lru_cache
from math import exp, pi, sin, sqrt, tanh
from pathlib import Path
from random import Random
import wave

RATE = 32000
BARS = 16
OUT = Path(__file__).resolve().parents[1] / "assets" / "music"
# BPM, instrument, four voiced chords, melody steps with chord tone/octave,
# bass rhythm, kick rhythm. Steps are sixteenths. Each four-bar phrase varies.
TRACKS = {
    "route": (142, "glass", [(45, 57, 60, 64, 71), (41, 57, 60, 64, 69),
                             (48, 55, 60, 64, 67), (43, 55, 59, 62, 69)],
              [(0, 2), (4, 1), (7, 0), (10, 3), (14, 1)], [0, 3, 6, 8, 11, 14], [0, 4, 8, 12]),
    "observer": (158, "pulse", [(50, 62, 65, 69, 72), (46, 58, 62, 65, 69),
                                 (53, 60, 65, 69, 72), (48, 60, 64, 67, 74)],
                 [(0, 0), (2, 2), (4, 1), (7, 2), (9, 3), (12, 2), (14, 4)],
                 [0, 3, 6, 8, 11, 14], [0, 4, 8, 12]),
    "fortress": (168, "steel", [(40, 52, 55, 59, 62), (40, 52, 55, 59, 64),
                                (36, 48, 55, 60, 64), (38, 50, 54, 57, 62)],
                 [(0, 0), (3, 0), (6, 2), (8, 1), (11, 0), (14, 3)],
                 [0, 2, 3, 6, 8, 10, 11, 14], [0, 4, 8, 10, 12]),
    "kraken": (174, "fm", [(42, 54, 57, 61, 64), (45, 57, 61, 64, 68),
                           (43, 55, 59, 62, 69), (44, 56, 59, 63, 66)],
               [(0, 3), (3, 2), (6, 0), (8, 1), (11, 2), (13, 1), (14, 4)],
               [0, 3, 6, 8, 11, 14], [0, 6, 8, 14]),
    "satellite": (156, "glass", [(49, 56, 61, 65, 68), (46, 58, 61, 65, 72),
                                 (42, 54, 58, 61, 65), (44, 56, 60, 63, 70)],
                  [(2, 1), (5, 3), (8, 2), (10, 4), (13, 3), (15, 2)],
                  [0, 2, 6, 10, 14], [0, 4, 10, 12]),
    "carrier": (164, "brass", [(45, 57, 60, 64, 67), (43, 55, 59, 62, 67),
                               (41, 53, 57, 60, 64), (40, 52, 56, 59, 62)],
                [(0, 2), (3, 2), (6, 3), (10, 1), (12, 0), (15, 2)],
                [0, 3, 7, 8, 10, 13], [0, 3, 8, 11, 12]),
    "reactor": (182, "pulse", [(47, 59, 62, 66, 69), (43, 55, 59, 62, 66),
                               (45, 57, 61, 64, 69), (42, 54, 58, 61, 64)],
                 [(0, 0), (1, 1), (3, 2), (5, 3), (7, 1), (8, 4), (10, 3), (12, 2), (15, 1)],
                 [0, 2, 4, 6, 8, 9, 12, 14], [0, 4, 7, 8, 12, 14]),
    "bird": (178, "glass", [(44, 56, 59, 63, 66), (47, 59, 63, 66, 70),
                            (42, 54, 57, 61, 66), (43, 55, 58, 62, 67)],
             [(0, 4), (2, 3), (3, 1), (6, 2), (8, 4), (11, 3), (14, 0)],
             [0, 2, 3, 6, 8, 10, 11, 14], [0, 3, 6, 8, 11, 14]),
}


@lru_cache(maxsize=256)
def tone(style, note, length):
    freq = 440 * 2 ** ((note - 69) / 12)
    out = array("f")
    for i in range(length):
        t = i / RATE
        p = 2 * pi * freq * t
        env = min(t / 0.004, 1, (length - 1 - i) / (RATE * 0.035))
        # Band-limited pulse/saw harmonics keep the chip edge without aliasing.
        pulse = sin(p) + 0.32 * sin(3 * p) + 0.17 * sin(5 * p)
        if style == "stab":
            s = (pulse + 0.32 * sin(p * 2) + 0.20 * sin(p * 2.012)) * exp(-t * 13)
        elif style == "glass":
            s = (0.7 * pulse + 0.35 * sin(p * 2.01) + 0.16 * sin(p * 3.97)) * exp(-t * 9)
        elif style == "fm":
            s = sin(p + 1.35 * exp(-t * 9) * sin(p * 2.01)) * exp(-t * 7.0)
        elif style == "brass":
            s = (sin(p) + exp(-t * 4) * (0.48 * sin(2 * p) + 0.26 * sin(3 * p))) * exp(-t * 3.5)
        elif style == "steel":
            s = (pulse + 0.30 * sin(p * 2.75) + 0.20 * sin(p * 4.12)) * exp(-t * 9)
        elif style == "bass":
            upper = 0.53 * sin(2 * p) + 0.35 * sin(3 * p) + 0.23 * sin(4 * p) + 0.14 * sin(5 * p)
            s = tanh(1.5 * sin(p) + upper * (0.45 + 0.55 * exp(-t * 16))) * exp(-t * 6)
        else:
            s = (pulse + 0.27 * sin(p * 2)) * exp(-t * 7)
        out.append(s * env)
    return out


def drums(style):
    rng = Random(87)
    samples = [array("f") for _ in range(3)]
    phase = low = previous = 0.0
    for i in range(int(RATE * 0.24)):
        t = i / RATE
        phase += 2 * pi * (53 + 138 * exp(-t * 41)) / RATE
        noise = rng.uniform(-1, 1)
        low += (noise - low) * 0.22
        env = min(t * 1200, 1, (0.24 - t) * 60)
        click = (noise - low) * 0.30 * exp(-t * 220)
        samples[0].append(env * (tanh(1.8 * sin(phase)) * exp(-t * 14) + click))
        ring = 0.25 * sin(2 * pi * (389 if style == "steel" else 175) * t) * exp(-t * 34)
        samples[1].append(env * ((noise - low) * 0.85 * exp(-t * 25) + ring))
        samples[2].append(env * (noise - previous) * 0.5 * exp(-t * 65))
        previous = noise
    return samples


def render(name, settings):
    bpm, style, chords, motif, bass_steps, kicks = settings
    step = 60 / (bpm * 4)
    frames = round(BARS * 16 * step * RATE)
    left, right = (array("f", [0]) * frames for _ in range(2))
    kick, snare, hat = drums(style)

    def mix(pos, sound, gain, pan=0.0):
        start = round(pos * step * RATE)
        lg, rg = gain * sqrt((1 - pan) * 0.5), gain * sqrt((1 + pan) * 0.5)
        for j, value in enumerate(sound):
            i = (start + j) % frames
            left[i] += value * lg
            right[i] += value * rg

    def note(pos, instrument, midi, steps, gain, pan=0.0):
        mix(pos, tone(instrument, midi, round(steps * step * RATE)), gain, pan)

    for bar in range(BARS):
        start = bar * 16
        root, *chord = chords[bar % len(chords)]
        phrase = bar // 4
        # Offbeat chord stabs and occasional fills leave space for the kick.
        for onset in ((2, 6, 10, 14) if style != "fm" else (2, 5, 10, 13)):
            for i, midi in enumerate(chord[:3]):
                note(start + onset, "stab", midi, 2.3, 0.088 if onset in (2, 10) else 0.057, (i - 1) * 0.46)
        for i, onset in enumerate(bass_steps):
            next_step = (bass_steps + [16])[i + 1]
            midi = root if i % 4 < 2 else (chord[2] - 12 if i % 4 == 2 else root + 12)
            note(start + onset, "bass", midi, next_step - onset + 0.18, 0.40 if i % 4 == 0 else 0.31)
        for onset in kicks:
            mix(start + onset, kick, 0.61 if name != "route" else 0.48)
        for onset in (4, 12):
            mix(start + onset, snare, 0.45 if name != "route" else 0.35, 0.08)
        for onset in (2, 6, 10, 14):
            mix(start + onset + (0.14 if name in {"kraken", "carrier"} else 0), hat, 0.15, (-1) ** (onset // 4) * 0.42)
        for onset in ((3, 7, 11, 15) if phrase in (1, 3) else (7, 15)):
            mix(start + onset, hat, 0.13, 0.52)
        if bar % 4 == 3:
            for onset, velocity in ((13, 0.14), (14, 0.20), (15, 0.29)):
                mix(start + onset, snare, velocity, -0.22)
        for i, (onset, degree) in enumerate(motif):
            if phrase == 2 and i % 2 and bar % 2 == 0:
                continue
            next_step = (motif + [(16, 0)])[i + 1][0]
            midi = chord[degree % 4] + (12 if degree >= 4 else 0)
            if bar % 4 == 3 and i >= len(motif) - 2:
                midi = chord[0] + (12 if phrase != 3 else 0)
            length = min(5.0, next_step - onset + 1.1)
            gain = 0.21 if i == 0 else 0.148
            note(start + onset, style, midi, length, gain, -0.22)
            note(start + onset + 3, style, midi, length, gain * 0.16, 0.66)
            if phrase == 3 and i in (0, 2):
                note(start + onset, "glass", midi + 12, 3.2, 0.043, 0.42)

    # Small, fixed loudness range across scenes. Keep headroom for effects.
    rms = sqrt(sum(l * l + r * r for l, r in zip(left, right)) / (2 * frames))
    scale = (0.112 if name == "route" else 0.125) / rms
    pcm = array("h")
    for l, r in zip(left, right):
        pcm.extend((round(tanh(l * scale) * 32767), round(tanh(r * scale) * 32767)))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setparams((2, 2, RATE, frames, "NONE", ""))
        file.writeframes(pcm.tobytes())
    print(f"{name:10} {frames / RATE:5.2f}s / {bpm} BPM / seam {abs(left[-1]-left[0]):.5f}")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for track, composition in TRACKS.items():
        render(track, composition)
