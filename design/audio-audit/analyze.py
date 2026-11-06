"""Measure current/candidate WAVs using earshot, and assemble level-matched auditions."""
import argparse
import json
from pathlib import Path
import sys

import numpy as np
import soundfile as sf
from PIL import Image, ImageDraw
from scipy.signal import resample_poly

ROOT = Path(__file__).resolve().parent
RATE = 48_000
CUT = int(.08 * RATE)
MATCH_CEILING = 10 ** (-2 / 20)


def read(path):
    data, rate = sf.read(path, dtype="float64", always_2d=True)
    return resample_poly(data, RATE, rate, axis=0) if rate != RATE else data


def stereo(data):
    return np.repeat(data, 2, axis=1) if data.shape[1] == 1 else data


def rms(x):
    return np.sqrt(np.mean(x * x))


def db(value):
    return round(float(20 * np.log10(max(value, 1e-9))), 2)


def find_onset(x, event):
    # First sustained activity in the isolated SFX bus near the dispatch block.
    dispatch = event["dispatch_sample"]
    start = max(0, dispatch - 1024)
    block = x[start:dispatch + 4608]
    envelope = np.sqrt(np.convolve(np.max(np.abs(block), axis=1) ** 2,
                                  np.ones(48) / 48, mode="valid"))
    above = np.flatnonzero(envelope > 0.005)
    if len(above) == 0:
        raise ValueError(f"No bus onset around {event['event']}")
    return start + int(above[0])


def ab_track(name, groups, current, candidates, offsets):
    pieces, index = [], []
    pos = 0
    for event, candidates_for_event in groups.items():
        base = stereo(current[event])
        sequence = [("current", base)] + [(key, stereo(candidates[key])) for key in candidates_for_event]
        # One comparison level per group, preserving relative envelope within a take.
        target_rms = min(rms(take[:CUT]) * MATCH_CEILING / np.max(np.abs(resample_poly(take, 4, 1, axis=0)))
                         for _, take in sequence)
        target_rms = min(target_rms, 0.17)
        for label, take in sequence:
            gain = target_rms / rms(take[:CUT])
            tail = max(0, int(.82 * RATE) - len(take))
            index.append({"event": event, "take": label, "start_s": round(pos / RATE, 3),
                          "gain_db": db(gain), "rms_80ms_dbfs": db(target_rms)})
            pieces.append(np.pad(take * gain, ((0, tail), (0, 0))))
            pos += len(take) + tail
        pieces.append(np.zeros((int(.27 * RATE), 2)))
        pos += len(pieces[-1])
    sf.write(ROOT / f"{name}.wav", np.concatenate(pieces), RATE, subtype="PCM_24")
    offsets[name] = index


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--earshot-root", required=True)
    args = parser.parse_args()
    sys.path.insert(0, str(Path(args.earshot_root).resolve()))
    from earshot import api

    runtime = json.loads((ROOT / "evidence/runtime.json").read_text())
    if runtime["mismatches"] or runtime["buffer_frames"]:
        raise ValueError("Runtime fixture must finish without mismatches or capture overruns.")
    current = {p.stem: read(p) for p in sorted((ROOT / "current").glob("*.wav"))}
    candidates = {p.stem: read(p) for p in sorted((ROOT / "candidates").glob("*.wav"))}
    assert len(current) == 33 and len(candidates) == 15
    mixer = read(ROOT / "evidence/mix.wav")
    sfx = read(ROOT / "evidence/sfx.wav")
    music = {p.stem: read(p) for p in sorted((ROOT.parent.parent / "assets/music").glob("*.wav"))}
    metrics = {}
    for group, sounds in (("current", current), ("candidates", candidates), ("music", music),
                          ("runtime", {"mix": mixer, "sfx_bus": sfx})):
        metrics[group] = {}
        for name, take in sounds.items():
            entry = api.measure(stereo(take), light=True)
            entry["rms_80ms_dbfs"] = db(rms(take[:CUT]))
            metrics[group][name] = entry

    offsets, timing, scenes = {}, [], {}
    image = Image.new("RGB", (960, 4 * 208), "#171c25")
    labels = ImageDraw.Draw(image)
    for i, event in enumerate(runtime["events"]):
        name = event["event"]
        onset = find_onset(sfx, event)
        duration = .148 if name == "sniper_warn" else .72
        scenes[name] = sfx[onset:onset + round(duration * RATE)].copy()
        # Retain a clean audition boundary when a window ends before the next event.
        scenes[name][-240:] *= np.linspace(1, 0, 240)[:, None]
        row = {"event": name, "dispatch_ms": round(event["dispatch_ms"], 2),
               "dispatch_frame": event["dispatch_frame"], "first_render_frame": event["draw_frame"],
               "draw_minus_dispatch_ms": round(event["draw_ms"] - event["dispatch_ms"], 2),
               "onset_minus_draw_buffer_ms": round((onset - event["draw_sample"]) * 1000 / RATE, 2),
               "voices": event["voices"]}
        timing.append(row)
        x, y = (i % 3) * 320, (i // 3) * 208
        frame = Image.open(ROOT / f"evidence/{name}.png").convert("RGB")
        image.paste(frame.resize((320, 180), Image.Resampling.LANCZOS), (x, y))
        labels.text((x + 8, y + 187), f"{name}  {event['dispatch_ms']/1000:.3f}s", fill="white")

    def trimmed(name, adjustment):
        gain = 10 ** ((runtime["cues"][name]["trim_db"] + adjustment) / 20)
        return current[name] * gain

    scenes["dash"] = trimmed("dash", -4)
    scenes["melee_warn"] = trimmed("melee_warn", 0)
    ab_track("player-ab", {"parry": ["parry-A", "parry-B"],
                           "perfect_parry": ["perfect-parry-A", "perfect-parry-B"],
                           "dash": ["dash-A"], "evade": ["evade-A"],
                           "charge_hit": ["charge-hit-A"], "drive_hit": ["drive-hit-A"],
                           "perfect_drive_hit": ["perfect-drive-hit-A"], "hurt": ["hurt-A"]}, scenes, candidates, offsets)
    ab_track("boss-ab", {"sniper_warn": ["sniper-warn-A"], "sniper_fire": ["sniper-fire-A"],
                         "melee_warn": ["melee-warn-A"], "cannon_fire": ["cannon-fire-A"],
                         "beam_fire": ["beam-fire-A"]}, scenes, candidates, offsets)

    image.save(ROOT / "evidence/frames.jpg", quality=90)
    for filename, data in (("metrics", metrics), ("timing", timing), ("ab-index", offsets)):
        (ROOT / f"{filename}.json").write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("Earshot measured", {group: len(values) for group, values in metrics.items()})
    print("Runtime frames and SFX onsets", len(timing))
    print("Mix", {k: metrics["runtime"]["mix"].get(k) for k in ("lufs", "true_peak_dbtp", "clipped_samples")})
    for row in timing:
        print(row["event"], row["draw_minus_dispatch_ms"], row["onset_minus_draw_buffer_ms"])


if __name__ == "__main__":
    main()
