"""Preview the next SFX approval batch against the same approved boss music."""
import argparse
import json
from pathlib import Path
import sys

import numpy as np

from audition import CEILING, RATE, db, level, mix_at, peak, read, stereo, write
from synth import HERE

AUDIT = HERE.parent / "audio-audit"
STOCK = AUDIT / "current"
# Each row has the stage, candidate ID, current cues with call-site gains,
# and shared lead-in cues. Positive call gains are already multiplied by CALL_K.
SCENES = [
    ("observer", "dash", [("dash", -4)], [(0.49, "bolt", -4)]),
    ("observer", "evade", [("sync", -8)], [(0.49, "bolt", -4), (0.68, "dash", -4)]),
    ("fortress", "hit-light", [("hit_light", 0)], [(0.59, "dash", -4)]),
    ("fortress", "hit-charge", [("hit_charge", 1.5)], [(0.36, "charged", -2), (0.56, "dash_big", 0)]),
    ("fortress", "hit-drive", [("hit_drive", 1.5)], [(0.55, "drive_launch", -2)]),
    ("fortress", "hit-perfect-drive", [("hit_perfect", 3), ("perfect", 0), ("break", 2), ("perfect", 0)],
     [(0.55, "drive_launch", 2)]),
    ("kraken", "intercept", [("intercept", 2), ("hit_charge", -8), ("stomp", 1)],
     [(0.32, "melee_warn", 0), (0.59, "dash_big", 0)]),
]

TAKE_SECONDS = 2.30
CONTACT = .88


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--earshot-root", required=True)
    args = parser.parse_args()
    sys.path.insert(0, str(Path(args.earshot_root).resolve()))
    from earshot import api

    runtime = json.loads((AUDIT / "evidence/runtime.json").read_text(encoding="utf-8"))

    def stock(cue, call_db):
        trim = runtime["cues"][cue]["trim_db"]
        return read(STOCK / f"{cue}.wav") * 10 ** ((trim + call_db) / 20)

    items, timings = [], []
    for i, (stage, candidate, original, lead_in) in enumerate(SCENES):
        frames = round(TAKE_SECONDS * RATE)
        start = (i % 4) * round(1.45 * RATE)
        music = read(HERE / f"music/{stage}-tension.wav")
        bed = music[start:start + frames].copy() * 10 ** (-5 / 20)
        bed[:2400] *= np.linspace(0, 1, 2400)[:, None]
        bed[-9600:] *= np.linspace(1, 0, 9600)[:, None]
        for at, cue, call_db in lead_in:
            mix_at(bed, stock(cue, call_db), at)
        original_clips = [stock(cue, call_db) for cue, call_db in original]
        before = np.zeros((max(len(take) for take in original_clips), 2))
        for take in original_clips:
            before[:len(take)] += stereo(take)
        after = stereo(read(HERE / f"sfx/{candidate}.wav"))
        # Match early RMS so a louder take cannot win the timbre comparison by gain alone.
        after *= level(before, 80) / level(after, 80)
        pair = []
        for take in (before, after):
            full = bed.copy()
            mix_at(full, take, CONTACT)
            pair.append(full)
        gain = min(1.0, CEILING / max(peak(full) for full in pair))
        pair = [full * gain for full in pair]
        beginning = i * (2 * TAKE_SECONDS + .70)
        timings.append({"id": candidate, "stage": stage, "current_s": round(beginning, 2),
                        "candidate_s": round(beginning + TAKE_SECONDS + .35, 2),
                        "contact_after_s": CONTACT, "same_pair_gain_db": db(gain),
                        "contact_rms_80ms_dbfs": db(level(before, 80) * gain)})
        gap = np.zeros((round(.35 * RATE), 2))
        items.extend((pair[0], gap, pair[1], gap))

    path = HERE / "combat-effects-ab.wav"
    write(path.name, np.concatenate(items))
    measurements = api.measure(read(path), light=True)
    assert measurements["clipped_samples"] == 0 and measurements["true_peak_dbtp"] <= -1.5
    (HERE / "combat-effects-ab.json").write_text(
        json.dumps({"pairs": timings, "metrics": measurements}, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8")
    print(f"{len(timings)} matched pairs, true peak {measurements['true_peak_dbtp']} dBTP")


if __name__ == "__main__":
    main()
