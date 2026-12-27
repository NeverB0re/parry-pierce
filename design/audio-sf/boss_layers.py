"""전투 음악의 겹: 보스 체력이 줄면 원래 곡 위에 얹힌다. (외부 라이브러리 없이 실행)

rise = 체력 2/3 아래. 16분 하이햇, 옥타브 베이스, 약한 스네어 → 빨라진 느낌
peak = 체력 1/3 아래. 화음을 훑는 아르페지오, 센 스네어, 크래시 → 마지막 고비
길이는 원래 곡(16마디)의 꼭 절반이라 같이 시작하면 계속 맞물린다. 모노 22,050 Hz.

사용: python design/audio-sf/boss_layers.py
"""
import re
import sys
import wave
from array import array
from math import exp, tanh
from pathlib import Path
from random import Random

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import make_arcade_music as arcade  # noqa: E402

arcade.RATE = RATE = 22050
BARS = 8
CEILING = 0.26        # 원래 곡 최고점(-3 dB)과 겹쳐도 넘치지 않는 크기 (웹에는 리미터가 없다)
RMS = {"rise": 0.050, "peak": 0.062}

# boss_music.py 의 편곡표를 그대로 쓴다 (numpy 없이 표만 읽는다)
source = (HERE / "boss_music.py").read_text(encoding="utf-8")
ARRANGEMENTS = eval(re.search(r"ARRANGEMENTS = (\{.*?\n\})", source, re.S)[1])

# 보스마다 훑는 순서와 쉬는 칸이 다르다 (None = 쉼, 숫자 = 화음의 몇 번째 음, 3 이상 = 한 옥타브 위)
ARPS = {
    "observer": [0, 1, 2, 3, None, 2, 1, None, 0, 2, 3, 4, None, 3, 2, 1],
    "fortress": [0, 0, None, 2, 0, 0, None, 3, 0, 0, None, 2, 1, 1, 2, 3],
    "kraken": [3, 2, 0, None, 4, 2, 0, None, 3, 1, 0, 4, None, 2, 1, 0],
    "satellite": [0, None, 3, None, 1, 4, None, 2, None, 5, 3, None, 1, None, 4, 2],
    "carrier": [0, None, 1, 2, 3, None, 3, None, 2, None, 2, 1, 3, None, 4, None],
    "reactor": [0, 3, 1, 4, 2, 5, 1, 4, 0, 3, 1, 4, 2, 5, 3, 4],
    "bird": [5, 3, 1, 4, 2, 0, 3, None, 5, 4, 2, 3, 1, 0, 2, 4],
}


def crash():
    rng, low, out = Random(31), 0.0, array("f")
    for i in range(int(RATE * 1.1)):
        t = i / RATE
        noise = rng.uniform(-1, 1)
        low += (noise - low) * 0.35
        out.append((noise - low) * min(1.0, t * 900) * exp(-t * 4.2))
    return out


def compose(stage, layer, frames):
    pedal, harmony, bass_steps, _ = ARRANGEMENTS[stage]
    style = arcade.TRACKS[stage][1]
    step = frames / (BARS * 16)
    bus = array("d", [0.0]) * frames
    _, snare, hat = arcade.drums(style)

    def add(at, sound, level):
        start = round(at * step)
        for j, value in enumerate(sound):
            bus[(start + j) % frames] += value * level

    def note(at, instrument, midi, length, level):
        add(at, arcade.tone(instrument, midi, round(step * length)), level)

    for bar in range(BARS):
        start, chord = bar * 16, harmony[bar % 4]
        turn = bar % 4 == 3
        if layer == "rise":
            for i in range(16):
                add(start + i, hat, 0.62 if i % 4 == 2 else (0.40 if i % 2 == 0 else 0.26))
            for i in range(0, 16, 2):
                climb = i // 4 if turn and i >= 8 else 0
                note(start + i, "bass", pedal + (12 if i % 4 else 24) + climb, 1.5, 0.34 if i in bass_steps else 0.24)
            for i in (7, 10, 15):
                add(start + i, snare, 0.22)
        else:
            for i, degree in enumerate(ARPS[stage]):
                if degree is not None:
                    midi = chord[degree % 3] + 12 * (degree // 3) + (12 if bar >= 4 and i >= 8 else 0)
                    note(start + i, style, midi, 1.7, 0.42 if i % 4 == 0 else 0.30)
            for i in (4, 12):
                add(start + i, snare, 0.62)
            if turn:
                for i, level in ((8, 0.25), (10, 0.32), (13, 0.42), (14, 0.5), (15, 0.6)):
                    add(start + i, snare, level)
            if bar % 4 == 0:
                add(start, CRASH, 0.55)

    gain = RMS[layer] / (sum(v * v for v in bus) / frames) ** 0.5
    return array("h", (round(32767 * CEILING * tanh(v * gain / CEILING)) for v in bus))


CRASH = crash()

if __name__ == "__main__":
    out = ROOT / "assets/music/layers"
    out.mkdir(exist_ok=True)
    for stage in ARRANGEMENTS:
        with wave.open(str(ROOT / f"assets/music/tension/{stage}.wav")) as base:
            half = base.getnframes() / base.getframerate() / 2
        for layer in RMS:
            samples = compose(stage, layer, round(half * RATE))
            with wave.open(str(out / f"{stage}-{layer}.wav"), "wb") as f:
                f.setnchannels(1)
                f.setsampwidth(2)
                f.setframerate(RATE)
                f.writeframes(samples.tobytes())
            rms = (sum(v * v for v in samples) / len(samples)) ** 0.5 / 32768
            print(f"{stage}-{layer}: {len(samples) / RATE:.3f}s rms {rms:.3f} peak {max(map(abs, samples)) / 32768:.2f}")
