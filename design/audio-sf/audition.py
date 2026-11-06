"""Make the approval reels and measure the candidate clips with the local Earshot DSP."""
import argparse
import json
from pathlib import Path
import sys

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

from synth import HERE, TAKES

RATE = 48000
ROOT = HERE.parent.parent
CEILING = 10 ** (-1.5 / 20)


def read(path, rate=RATE):
    x, original = sf.read(path, always_2d=True)
    return resample_poly(x, rate, original, axis=0) if original != rate else x


def stereo(x):
    return np.repeat(x, 2, axis=1) if x.shape[1] == 1 else x


def db(value):
    return round(float(20 * np.log10(max(value, 1e-9))), 2)


def peak(x):
    return np.abs(resample_poly(x, 4, 1, axis=0)).max()


def level(x, ms):
    return np.sqrt(np.mean(x[:round(ms / 1000 * RATE)] ** 2))


def mix_at(x, y, seconds):
    start = round(seconds * RATE)
    size = min(len(y), len(x) - start)
    x[start:start + size] += stereo(y[:size])


def write(path, x, rate=RATE):
    x *= min(1.0, CEILING / peak(x))
    sf.write(HERE / path, x, rate, subtype="PCM_16")


def joined(x, y):
    out = np.zeros((max(len(x), len(y)), 2))
    out[:len(x)] += stereo(x)
    out[:len(y)] += stereo(y)
    return out


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--earshot-root", required=True)
    args = parser.parse_args()
    sys.path.insert(0, str(Path(args.earshot_root).resolve()))
    from earshot import api

    clips = {name: read(HERE / f"sfx/{name}.wav") for name in TAKES}
    assert len(clips) == len(TAKES)
    music_files = sorted((HERE / "music").glob("*.wav"))
    assert len(music_files) == 6
    music = {p.stem.removesuffix("-tension"): read(p) for p in music_files}
    legacy_parry = read(HERE / "reference/v0163-parry.wav")
    legacy_perfect = read(HERE / "reference/v0163-perfect.wav")
    current_parry = read(HERE.parent / "audio-audit/current/parry.wav")
    current_weight = read(HERE.parent / "audio-audit/current/parry_weight.wav")
    # Runtime relative voice levels reconstructed without random pitch.
    legacy_stack = joined(legacy_parry * 10 ** (-3.3 / 20), legacy_perfect * 10 ** (-4.6 / 20))
    current_stack = joined(current_parry * 10 ** (-1 / 20), current_weight * 10 ** (-7.5 / 20))
    index = {}
    result = {"sfx": {}, "music": {}, "preview": {}}

    def reel(path, items, spacing=1.0, sample_rate=RATE):
        frames = round(spacing * sample_rate)
        x = np.zeros((frames * len(items), 2))
        entries = []
        for i, (name, take) in enumerate(items):
            start = i * frames
            x[start:start + len(take)] = stereo(take)
            entries.append({"id": name, "time_s": round(start / sample_rate, 3)})
        index[path] = entries
        write(path, x, sample_rate)

    parry_groups = [
        [("initial-normal", legacy_parry), ("current-normal", current_parry),
         ("parry-shield", clips["parry-shield"]), ("parry-field", clips["parry-field"])],
        [("initial-perfect", legacy_stack), ("current-perfect", current_stack),
         ("perfect-parry-shield", clips["perfect-parry-shield"]),
         ("perfect-parry-field", clips["perfect-parry-field"])],
    ]
    # Match all eight takes over the first 50 ms for timbre comparison.
    parry_items = [item for group in parry_groups for item in group]
    match = min(.19, min(level(take, 50) * CEILING / peak(take) for _, take in parry_items))
    reel("parry-ab.wav", [(name, take * (match / level(take, 50))) for name, take in parry_items], 1.05)

    player = list(TAKES)[4:22]
    boss = list(TAKES)[22:]
    for path, group in (("player-cues.wav", player), ("boss-cues.wav", boss)):
        reel(path, [(key, clips[key] * 10 ** (TAKES[key][1] / 20)) for key in group], 1.55)

    music_items = []
    for stage in ("observer", "fortress", "kraken", "satellite", "carrier", "reactor"):
        old = read(ROOT / f"assets/music/{stage}.wav")[:round(4.5 * RATE)]
        new = music[stage][:len(old)]
        raw = [(f"{stage}-current", old), (f"{stage}-tension", new)]
        lufs = [api.measure(x, light=True)["lufs"] for _, x in raw]
        target = min(lufs)
        for (name, take), loudness in zip(raw, lufs):
            take = take * 10 ** ((target - loudness) / 20)
            take[:480] *= np.linspace(0, 1, 480)[:, None]
            take[-4800:] *= np.linspace(1, 0, 4800)[:, None]
            music_items.append((name, resample_poly(take, 2, 3, axis=0)))
    reel("music-ab.wav", music_items, 4.8, 32000)

    # Illustrative timeline, not a gameplay recording. The .16 s warning and
    # ~.22 s travel mirror the Observer's nominal launch timings.
    fight_events = [
        (1.10, "sniper-lock"), (1.26, "sniper-fire"), (1.48, "parry-shield"),
        (1.86, "drive-launch"), (2.14, "hit-drive"), (3.11, "bolt"), (3.24, "dash"),
        (3.33, "evade"), (4.15, "melee-warn"), (4.74, "charge-ready"),
        (4.97, "charge-launch"), (5.16, "intercept"), (6.16, "sniper-lock"),
        (6.32, "sniper-fire"), (6.54, "perfect-parry-shield"), (6.92, "drive-launch"),
        (7.17, "hit-perfect-drive"), (7.26, "part-break"),
    ]
    bed = music["observer"][:round(8.5 * RATE)].copy() * 10 ** (-5.0 / 20)
    bed[:480] *= np.linspace(0, 1, 480)[:, None]
    bed[-14400:] *= np.linspace(1, 0, 14400)[:, None]
    duck = np.ones(len(bed))
    for seconds, key in fight_events:
        if key.startswith(("parry", "perfect-parry", "hit-", "intercept")):
            start = round(seconds * RATE)
            env = np.concatenate((np.linspace(1, .69, 240), np.full(3360, .69), np.linspace(.69, 1, 4800)))
            duck[start:start + len(env)] = np.minimum(duck[start:start + len(env)], env)
    bed *= duck[:, None]
    fight = bed.copy()
    for seconds, key in fight_events:
        mix_at(fight, clips[key] * 10 ** (TAKES[key][1] / 20), seconds)
    write("observer-combat-demo.wav", fight)
    index["observer-combat-demo.wav"] = [{"time_s": t, "id": key} for t, key in fight_events]

    for name, x in clips.items():
        result["sfx"][name] = api.measure(stereo(x), light=True)
        result["sfx"][name]["first_50ms_rms_dbfs"] = db(level(x, 50))
        result["sfx"][name]["preview_first_50ms_rms_dbfs"] = db(level(x, 50)) + TAKES[name][1]
    for name, x in music.items():
        result["music"][name] = api.measure(x, light=True)
        result["music"][name]["seam_step"] = float(np.max(np.abs(x[-1] - x[0])))
    for path in index:
        result["preview"][path] = api.measure(read(HERE / path), light=True)
    for filename, data in (("metrics.json", result), ("audition-index.json", index)):
        (HERE / filename).write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Measured {len(clips)} SFX, {len(music)} tracks, {len(index)} review reels")
    for name in ["parry-shield", "perfect-parry-shield", "parry-field", "perfect-parry-field", "beam-fire"]:
        m = result["sfx"][name]
        print(name, m["attack_ms"], m["centroid_hz"], m["preview_first_50ms_rms_dbfs"])
    print("Mix true peak", result["preview"]["observer-combat-demo.wav"]["true_peak_dbtp"])


if __name__ == "__main__":
    main()
