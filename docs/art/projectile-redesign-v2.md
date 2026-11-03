# 탄 디자인 재검토 v2 — 적용 전 시안

2026-11-03 사용자 피드백에 따른 검토용 시안이다. **승인 대기이며 게임에 적용하지 않았다.**

> 후속 결정: 사용자가 유도탄 B안과 붉은 주황 배색, 배경 기믹용 거대탄의 별도 디자인을 요청했다. 최신 검토는 [v3 수정 시안](projectile-redesign-v3.md)을 따른다. 아래 A 추천·거대탄 공통 원형은 v2 당시 제안이다.

![탄 디자인 시안](projectile-redesign-v2.png)

## 사용자가 요청한 방향

- 직사각형 탄꼬리를 자연스러운 형태로 바꾸되 화면을 어지럽히지 않는다.
- 탄 종류가 지나치게 많아 보이는 디자인을 통일한다.
- 크기는 잔탄 < 주탄 < 유도탄 < 거대탄으로 읽혀야 하며, 주탄을 잔탄보다 확실하게 크게 보이게 한다.
- 복잡한 장식을 줄이고 유도탄의 추적 성격이 보여야 한다.
- 게임 적용 전에 시안을 보고 상의한다.

## 시안 제안

기본 디자인 계열은 작은 주황 별 / 금색 원형 주탄 / 방향성이 있는 금색 유도탄의 셋이다. 거대탄은 주탄을 확대한 같은 계열로 다룬다. 용융물은 기존 포물선 동작을 유지하되 별도의 울퉁불퉁한 탄체 디자인을 늘리지 않는 방향이다. 기능이나 탄종을 삭제하는 제안이 아니다.

주탄·유도탄·거대탄은 둥근 밝은 심, 금색 몸, 어두운 받침을 공유한다. 회전 고리·돌출 날·장갑 분할은 줄인다. 아군 반환형도 같은 형태를 청백·청록으로 표시하며 새로운 장식을 덧붙이지 않는다. 기존 금색/주황/보라/진홍/청록 색 규칙은 유지한다.

꼬리는 몸체 뒤에서 시작해 뒤로 갈수록 폭과 밝기를 낮추는 짧은 도트 혜성 형태다. 잔탄 꼬리는 특히 짧고 약하게 둔다. 유도탄은 회전한 흔적이 잠깐 남는 짧은 곡선으로 조향을 보여 준다. 긴 리본·입자 다발·앞을 향한 꼬리는 피한다. 실제 구현의 길이·잔상 유지 시간·밀도는 승인 뒤 실제 줌과 탄막에서 조정한다.

유도탄 A는 작은 앞쪽 방향 쐐기 + 곡선 꼬리, B는 별도 돌출 없이 앞쪽으로 치우친 밝은 면 + 곡선 꼬리다. **서로 대안이며 동시에 새 탄종으로 추가하지 않는다.** 제안은 A다. B보다 진행 방향 단서가 명확하고, 기존 유도탄의 복잡한 회전 장식을 줄일 수 있다.

이미지의 상대 크기와 중간 밀집 장면은 디자인 의도를 비교하는 생성 시안이다. 최종 픽셀 치수·판정과의 정합성·실제 카메라 줌·자연 플레이 시인성을 검증한 자료가 아니다. 시안 선택 뒤 기존 판정과 보이는 본체의 관계를 확인하며 구체화한다.

## 제작 기록

내장 `image_gen` 사용, 불투명 남청 배경. 참고 입력은 `combat-reactor-v0134-combat.png`이며 팔레트·작은 기체와 탄의 대비 참고용이다. 게임 코드·런타임 PNG·버전·빌드는 변경하지 않았다. 아래는 실제 생성 프롬프트다.

```text
Use case: stylized-concept. Create a polished design DISCUSSION BOARD, NOT a screenshot and NOT final game assets, for Parry Pierce projectile redesign. Reference image is the existing game only for palette, low-detail pixel style, cream player silhouette, and dark background; replace the projectile designs with simpler ones. Landscape board with dark navy #172B3A background, warm cream typography, generous empty space. Crisp coarse pixel art with limited flat colors and stepped contours. Korean title exactly "탄 디자인 시안 · 게임 적용 전".
Top half: ONE unified projectile family, four equally spaced columns, all traveling RIGHT. Labels exactly "잔탄", "주탄", "유도탄", "거대탄", in that order. Smallest to largest BODY sizes clearly 1 : 2 : 2.8 : 4, shared scale across columns. Draw each large enough to review contours, but keep the size hierarchy honest.
잔탄: tiny ORANGE four-point star, exactly four sharp short arms, pale yellow center, NO halo, tiny faint tapered tail.
주탄: much larger than the star, simple GOLD ROUND orb, round ivory-white core, one gold body band, one dark navy edge, no metal casing, no lobes, no extra ring. Short natural comet tail tapering smoothly in stepped pixel clusters from near the back of body into a fine faint point. Tail lower brightness than body, maximum length 1.5 body diameters.
유도탄: SAME gold round-orb visual language, moderately larger body than main, only a small forward directional gold wedge and a gently curving tapered short tail indicate steering. Clearly a homing energy orb, NOT a satellite, NOT a missile spaceship. No orbiting objects, no detached fins, no rotating rings. White core remains ROUND.
거대탄: SAME simple gold round orb as main at larger size, same 3 color bands, modest stronger rim only. NO armor plates, blades, spikes, decorative concentric rings or a huge bloom cloud. Short tapered tail, no huge visual effects.
Every tail attaches behind the orb, narrows toward the rear and fades out. NO rectangular streaks, NO constant-width beams, no tail pointing forward, no particle confetti.
Middle strip titled "밀집 상황에서의 구분": a quiet representative field on navy with about sixteen tiny orange stars, three clearly larger round gold main shots, one gold homing orb turning along a short curved tail toward a small cream interceptor with a blue-white outline. Plenty of clear gaps; tails subtle and short, player remains most distinct. This is an illustrative readability sketch, not a measured runtime preview.
Bottom strip titled "유도탄 방향 표시 비교": two isolated options, modest size and same base orb, labels "A · 작은 방향 쐐기" and "B · 둥근 몸체 + 앞쪽 밝은 면". A uses a tiny forward wedge with curved tapered tail, B has NO appendages and just a slightly offset forward white highlight inside same round gold body plus same curved tapered tail. These are ALTERNATIVES, never show both as extra runtime types. Show two successive steering orientations for each, no targeting lines. No purple or red hazards on this board, no cyan enemy bullets, no lens flares, no smooth vector outlines, no complex microdetails. Warm restrained arcade pixel art, prioritize information hierarchy and clean screen space.
```
