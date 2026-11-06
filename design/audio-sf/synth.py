"""ParryPierce SF audition candidates. Uses procedural-sfx, with no recorded samples."""
from pathlib import Path
import sys

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent.parent / ".agents/skills/procedural-sfx/scripts"))
from sfxkit import SR, bp, env_ad, env_exp, hp, lp, noise, reseed, sat, sweep, t_


def modes(d, frequencies, tau, drift=0.0):
    t = t_(d)
    phase_time = t + drift * .012 * (1 - np.exp(-t / .012))
    return sum(amp * np.sin(2 * np.pi * freq * phase_time) * env_ad(d, .0008, tau * decay)
               for freq, amp, decay in frequencies)


def pulse(d, low, high, tau, air=0.0, rise=.002):
    t = t_(d)
    field = sweep(low, high, d, .42)
    return env_ad(d, rise, tau) * (field + air * bp(noise(d), 470, 6500)
                                  + .14 * np.sin(2 * np.pi * 77 * t) * field)


def shield(perfect=False, field=False):
    # A high-energy spark, resonant shield deformation, then the field seals.
    d = (.29 if perfect else .22) if field else (.24 if perfect else .18)
    crack = bp(noise(d), 1750, 11300) * env_ad(d, .00045, .0033)
    partials = [(1300, .39, .78), (2010, .66, 1), (3015, .48, .80), (4610, .31, .56)]
    if perfect:
        partials = [(1360, .37, .75), (2220, .65, .93), (3305, .61, 1), (5010, .45, .78), (6510, .16, .55)]
    ring = modes(d, partials, (.038 if perfect else .029) * (1.32 if field else 1), -.15 if field else -.06)
    lock = pulse(d, 3240 if perfect else 2400, 1430 if perfect else 1100, .027 if field else .014, .32)
    sparkle = hp(noise(d), 4300) * env_ad(d, .002, .023) if perfect else 0
    return sat(.65 * crack + ring + (.48 if field else .26) * lock + .16 * sparkle, 1.40)


def impact(d, weight, edge, tail, debris=.28):
    spark = bp(noise(d), 1280, 10000) * env_ad(d, .0005, .004)
    face = modes(d, [(edge, .50, 1), (edge * 1.61, .27, .75), (edge * 2.43, .19, .56)], .026, .08)
    body = sweep(weight * 1.9, weight * .64, d, .22) * env_ad(d, .003, tail)
    dust = bp(noise(d), 170, 2700) * env_ad(d, .006, tail * .83)
    return sat(.56 * spark + face + .75 * body + debris * dust, 1.7)


def thrust(d, f0, f1, force=.35):
    ion = pulse(d, f0, f1, d / 3.5, .24, .007)
    air = bp(noise(d), 540, 5900) * env_ad(d, .007, d / 4.5)
    return sat(force * ion + .48 * air, 1.35)


def signal(d, frequencies, spacing=.058):
    output = np.zeros(round(d * SR))
    for i, freq in enumerate(frequencies):
        offset = round(spacing * i * SR)
        length = (len(output) - offset) / SR
        output[offset:] += modes(length, [(freq, .74, 1), (freq * 1.98, .15, .62)], .038)
    return output


def discharge(d, power=1.0):
    t = t_(d)
    crack = hp(noise(d), 2300) * env_ad(d, .0008, .007)
    field = sweep(210 * power, 130 * power, d, .5) + .34 * sweep(440 * power, 290 * power, d)
    field *= (1 + .31 * np.sin(2 * np.pi * 48 * t)) * env_ad(d, .004, d / 3.5)
    return sat(.65 * crack + .60 * field, 1.6)


# Each entry documents the physical source and the review gain in dB relative to its raw peak.
# Gains are preview choices, not game settings.
TAKES = {
    "parry-shield": ("금탄이 실드에 접촉해 잠기는 섬광과 짧은 공명", -3, lambda: shield()),
    "perfect-parry-shield": ("같은 실드가 더 밝고 세게 공명하는 PERFECT", 0, lambda: shield(True)),
    "parry-field": ("에너지장이 흔들리다가 잠기는 소리를 더 강조한 패리", -3, lambda: shield(field=True)),
    "perfect-parry-field": ("에너지장형 PERFECT의 더 밝은 방전", 0, lambda: shield(True, True)),
    "dash-parry-air": ("돌진 패리의 청록 링에 붙이는 얇은 공기 결", -12, lambda: thrust(.085, 310, 1100)),
    "absorb": ("잔탄 하나가 실드로 빨려 들어가는 짧은 전기 클릭", -16, lambda: pulse(.065, 1950, 650, .014, .25)),
    "reflect": ("반사 코어가 잔탄을 바깥으로 튕기는 소리", -13, lambda: pulse(.075, 1050, 1770, .017, .29)),
    "dash": ("기체가 옆으로 공기를 베는 짧은 추진음", -9, lambda: thrust(.13, 220, 1110)),
    "evade": ("탄이 기체 옆으로 스치며 동조가 성립하는 얇은 잔전기", -8, lambda: pulse(.16, 740, 1860, .033, .50)),
    "full-sync": ("흡수 가능한 보라 에너지가 기체 쪽으로 빨려 모임", -6, lambda: thrust(.29, 330, 2280, .78)),
    "charge-ready": ("차지 완료 순간 구동 장치가 잠기는 짧은 신호", -9, lambda: signal(.16, [740, 1280], .044)),
    "charge-launch": ("축전 에너지가 기체를 밀어내는 중형 추진", -7, lambda: thrust(.20, 145, 1040, .76)),
    "drive-launch": ("잡아둔 탄 에너지를 뒤로 방출하며 기체가 발진", -6, lambda: thrust(.22, 240, 1680, .80)),
    "hit-light": ("선체가 표면을 치고 작은 장갑 조각이 튀는 충각", -11, lambda: impact(.11, 280, 1330, .023, .20)),
    "hit-charge": ("차지 강습이 장갑에 균열을 만드는 짧은 충격", -6, lambda: impact(.24, 175, 1090, .044)),
    "hit-drive": ("리버스 드라이브가 외장을 뚫고 지나가는 충격", -4, lambda: impact(.31, 133, 1470, .057, .40)),
    "hit-perfect-drive": ("강화된 리버스가 부위를 관통할 때의 큰 파열", -2, lambda: impact(.45, 100, 1920, .081, .51)),
    "intercept": ("적의 구동부가 부딪히고 공격이 꺾이는 반동", -5, lambda: impact(.26, 220, 1530, .049, .43)),
    "blocked": ("공격이 보호장에 튕기는 빈 반동", -11, lambda: impact(.13, 210, 475, .025, .16)),
    "graze": ("잔탄이 외장을 긁으며 과열 수치가 오르는 소리", -14, lambda: pulse(.09, 810, 330, .017, 1.1)),
    "hurt": ("실드가 깨지며 기체의 방어 계통이 잠깐 불안정해짐", -5, lambda: pulse(.24, 1250, 240, .063, .68, .001)),
    "recover": ("과열이나 스턴 뒤 조종 계통 복귀 확인", -13, lambda: signal(.17, [610, 890], .061)),
    "bolt": ("적의 소형 에너지탄 발사", -16, lambda: pulse(.09, 1120, 400, .018, .25)),
    "sniper-lock": ("관측자 조준이 잠기며 두 번 표시되는 신호", -8, lambda: signal(.145, [1010, 1480], .080)),
    "sniper-fire": ("고압 에너지탄이 포구를 통과하는 날카로운 발사", -6, lambda: impact(.20, 245, 1550, .032, .34)),
    "melee-warn": ("대검·촉수·압착판 구동부가 힘을 받아 굳는 경고", -9, lambda: signal(.19, [392, 512], .066)),
    "melee-swing": ("대형 팔이나 촉수가 공기를 가르는 동작", -9, lambda: thrust(.26, 106, 560, .38)),
    "stomp": ("압착판이나 촉수가 정지선에 부딪히는 충격", -8, lambda: impact(.36, 87, 550, .068, .40)),
    "cannon-fire": ("탄막 요새 주포의 포구 방전과 짧은 압력파", -6, lambda: impact(.43, 109, 820, .080, .48)),
    "carrier-fire": ("멀리 있는 모함 함포의 낮은 포구 충격", -9, lambda: impact(.36, 88, 590, .070, .43)),
    "beam-fire": ("보라 광선이 켜지는 즉시 방전하고 뒤에 전기장이 남음", -8, lambda: discharge(.50)),
    "barrier-ring": ("보라 고리·벽이 생기는 짧은 파동과 전하", -12, lambda: discharge(.26, 1.4)),
    "part-crack": ("외장에 금이 가는 순간 얇게 파열", -10, lambda: impact(.15, 234, 1900, .028, .60)),
    "part-break": ("부위가 분리될 때 외장이 무너지고 파편이 잦아듦", -7, lambda: impact(.51, 115, 1250, .090, .76)),
    "core-opening": ("무거운 잠금 장치가 풀리고 기계가 열리기 시작", -10, lambda: thrust(.36, 172, 503, .69)),
    "core-exposed": ("실제로 코어가 열렸다는 짧고 밝은 전자 신호", -8, lambda: signal(.24, [616, 964, 1320], .057)),
    "lava": ("기체가 용암에 닿아 충격과 증기가 솟음", -9, lambda: impact(.42, 80, 460, .079, .94)),
    "landing": ("재출격이나 잔해가 표면에 닿음", -14, lambda: impact(.15, 134, 630, .026, .20)),
    "victory": ("코어가 깨진 뒤 전장에 남는 밝은 종료 신호", -6, lambda: signal(.73, [523, 784, 1047, 1568], .114)),
    "defeat": ("기체 전원이 차례로 끊김", -7, lambda: signal(.52, [590, 412, 245], .104)),
    "ftl": ("도약 장치가 에너지를 모아 전장을 가르는 전환", -7, lambda: thrust(1.25, 59, 910, .83)),
}


def main():
    (HERE / "sfx").mkdir(exist_ok=True)
    for seed, (name, (_, _, build)) in enumerate(TAKES.items(), 7393):
        # Normal/PERFECT versions of a palette use the same transient seed.
        reseed(7393 if "parry" in name and name != "dash-parry-air" else seed)
        x = np.array(build(), dtype=float)
        x[:24] *= np.linspace(0, 1, 24)
        x[-480:] *= np.linspace(1, 0, 480)
        x *= 10 ** (-2.1 / 20) / np.abs(resample_poly(x, 4, 1)).max()
        sf.write(HERE / f"sfx/{name}.wav", x, SR, subtype="PCM_24")
    print(f"{len(TAKES)} SF audition cues")


if __name__ == "__main__":
    main()
