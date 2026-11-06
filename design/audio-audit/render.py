"""Render sample-free auditions through procedural-sfx with fixed seeds and true-peak headroom."""
from pathlib import Path
import sys

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT.parent.parent / ".agents/skills/procedural-sfx/scripts"))
import recipes
from sfxkit import SR, reseed

TAKES = {
    "parry-A": ("parry_a", {}), "parry-B": ("parry_b", {}),
    "perfect-parry-A": ("parry_a", {"perfect": True}),
    "perfect-parry-B": ("parry_b", {"perfect": True}),
    "dash-A": ("dash_a", {}), "evade-A": ("dash_a", {"perfect": True}),
    "charge-hit-A": ("hit_a", {}), "drive-hit-A": ("hit_a", {"heavy": True}),
    "perfect-drive-hit-A": ("hit_a", {"heavy": True, "perfect": True}),
    "hurt-A": ("hurt_a", {}),
    "sniper-warn-A": ("warning_a", {}), "melee-warn-A": ("warning_a", {"sniper": False}),
    "sniper-fire-A": ("shot_a", {}), "cannon-fire-A": ("shot_a", {"cannon": True}),
    "beam-fire-A": ("beam_a", {}),
}

if __name__ == "__main__":
    bank = recipes.load([str(ROOT / "recipes.py")])
    (ROOT / "candidates").mkdir(exist_ok=True)
    for name, (recipe, args) in TAKES.items():
        reseed(3867)
        take = recipes.call(bank, recipe, args)
        peak = np.abs(resample_poly(take, 4, 1)).max()
        take *= (10 ** (-2.1 / 20)) / peak
        sf.write(ROOT / f"candidates/{name}.wav", take, SR, subtype="PCM_24")
    print(f"Rendered {len(TAKES)} candidates through procedural-sfx")
