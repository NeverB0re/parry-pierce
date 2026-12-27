"""전투용 긴장 편곡 7곡. assets/music/tension/ 에 쓴다. (사용: python design/audio-sf/boss_music.py)"""
from math import pi, sqrt
from pathlib import Path
import sys

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent.parent / "tools"))
from make_arcade_music import RATE, TRACKS, drums, tone

# Pedal note plus four shifts in the upper voice. Keep each boss's original tempo,
# drum pattern, lead instrument and a trace of its rhythmic motif.
ARRANGEMENTS = {
    "observer": (38, [(50, 57, 63), (50, 57, 65), (48, 55, 62), (49, 56, 64)],
                 [0, 3, 6, 8, 11, 14], "radar"),
    "fortress": (40, [(52, 59, 65), (52, 58, 64), (50, 57, 63), (51, 58, 62)],
                 [0, 2, 4, 7, 8, 10, 12, 15], "industrial"),
    "kraken": (42, [(54, 61, 67), (54, 60, 66), (55, 62, 68), (53, 59, 65)],
               [0, 3, 6, 8, 11, 14], "asymmetric"),
    "satellite": (37, [(49, 56, 62), (49, 55, 61), (50, 57, 64), (48, 55, 62)],
                  [0, 3, 7, 10, 14], "orbit"),
    "carrier": (45, [(57, 64, 70), (55, 62, 67), (53, 60, 66), (56, 62, 68)],
                [0, 3, 7, 8, 10, 13], "march"),
    "reactor": (47, [(59, 66, 72), (59, 65, 71), (58, 65, 70), (57, 63, 69)],
                 [0, 2, 3, 6, 8, 9, 11, 14], "pressure"),
    "bird": (44, [(56, 63, 69), (56, 63, 71), (54, 61, 67), (55, 62, 68)],
             [0, 2, 3, 6, 8, 10, 11, 14], "flight"),
}


def compose(name, plan):
    pedal, harmony, bass_steps, character = plan
    bpm, style, _, motif, _, kicks = TRACKS[name]
    step = 60 / (bpm * 4)
    frames = round(16 * 16 * step * RATE)
    bus = np.zeros((frames, 2))
    kick, snare, hat = (np.asarray(v) for v in drums(style))

    def add(at, wave, level, pan=0):
        idx = (round(at * step * RATE) + np.arange(len(wave))) % frames
        stereo = np.array([sqrt((1 - pan) * .5), sqrt((1 + pan) * .5)])
        bus[idx] += wave[:, None] * stereo * level

    def note(at, instrument, midi, length, gain, pan=0):
        frames_for_note = round(step * length * RATE)
        add(at, np.asarray(tone(instrument, midi, frames_for_note)), gain, pan)

    for bar in range(16):
        start = bar * 16
        phrase = bar // 4
        chord = harmony[bar % 4]
        for onset in kicks:
            add(start + onset, kick, .65 if phrase != 2 else .57)
        for onset in (4, 12):
            add(start + onset, snare, .36 if character != "industrial" else .46, .08)
        for onset in (2, 6, 10, 14) if phrase == 0 else (2, 5, 7, 10, 13, 15):
            add(start + onset, hat, .105, -.35 if onset < 8 else .35)
        for i, onset in enumerate(bass_steps):
            next_onset = (bass_steps + [16])[i + 1]
            # Small chromatic climbs increase pressure near phrase boundaries.
            shift = (1 if bar % 4 == 3 and i >= len(bass_steps) - 2 else 0)
            note(start + onset, "bass", pedal + shift, next_onset - onset + .24, .39 if i % 3 == 0 else .31)
        for onset in ((0, 8) if phrase == 2 else (2, 9, 14)):
            for i, midi in enumerate(chord):
                note(start + onset, "stab", midi, 2.5, .058 if i < 2 else .037, (i - 1) * .44)
        # Lead is sparse and has space above it for combat transients.
        for i, (onset, degree) in enumerate(motif):
            if i % 2 and (phrase != 3 or i % 3):
                continue
            midi = chord[degree % 3] + (12 if i % 3 == 0 else 0)
            note(start + onset, style, midi, 1.8 if phrase != 2 else 2.9, .125 if i == 0 else .084, -.22)
        if bar % 4 == 3:
            for onset, level in ((13, .14), (14, .20), (15, .28)):
                add(start + onset, snare, level, .2)
            note(start + 14, "bass", pedal + 6, 2.2, .15)
        if phrase in (1, 3):
            # Low electrical tension texture shifts with the stage's main note.
            duration = round(4 * step * RATE)
            time = np.arange(duration) / RATE
            hz = 440 * 2 ** ((pedal - 69) / 12)
            layer = np.sin(2 * pi * hz * 2.006 * time) * np.sin(pi * time / (duration / RATE)) ** 2
            add(start + 11, layer, .11, .17)

    bus = np.tanh(bus * (.115 / np.sqrt(np.mean(bus ** 2))))
    peak = np.abs(resample_poly(bus, 4, 1, axis=0)).max()
    bus *= min(1.0, 10 ** (-3.0 / 20) / peak)
    sf.write(HERE.parent.parent / f"assets/music/tension/{name}.wav", bus, RATE, subtype="PCM_16")
    print(f"{name}: {bpm} BPM / {frames / RATE:.2f} seconds")


if __name__ == "__main__":
    (HERE / "music").mkdir(exist_ok=True)
    for stage, arrangement in ARRANGEMENTS.items():
        compose(stage, arrangement)
