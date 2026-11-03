# 구형 유도탄 비교 시안 v1

> 후속 결정: 이 4안은 위험감이 과하다는 피드백으로 미채택이다. 사용자가 다시 첨부한 **첫 단순 구형 시안**을 확정했고, [v0.136](../PROJECTILES_v0136.md)에 연결했다. 아래 추천·선택 대기는 당시 이력이다.

2026-11-03, v0.135 실플레이 피드백 이후 **디자인 전면 재검토**. 게임 적용 전 시안이다.

![구형 유도탄 4안](homing-sphere-options-v1.png)

## 최신 사용자 요청

기존 A 물방울 유도탄은 실제로 보니 고정된 씨앗·눈동자처럼 느껴지고 회전이 어색하다는 피드백을 받았다. 사용자가 최종적으로 **완전한 구형으로 디자인을 바꾸고 여러 안을 비교**하도록 요청했다. 물방울·씨앗·타원 탄두의 수정·애니메이션 초안은 채택하지 않는다.

주탄과 차이가 나면서 강해 보이거나 속도감·방향감이 느껴져야 한다. 기존 선호 배색인 노란색과 붉은 주황을 유지하고, 구의 내부 무늬로 성격을 비교한다. 외부 날개·돌출 화살표·복잡한 회전 고리는 추가하지 않는다.

| 번호 | 디자인 | 의도와 다음 검토점 |
|---|---|---|
| 1 열핵형 | 넓은 노란 열덩어리와 밝은 열점 | 묵직한 위력. 최종 작은 셀에서는 잘게 보이는 부분을 줄여야 한다. |
| 2 유선형 | 앞쪽 밝은 면과 그쪽으로 모이는 큰 흐름 | 원형을 유지하면서 진행·추적 방향을 표현. 현재 추천안. |
| 3 회전형 | 표면을 감싸는 굵은 에너지 띠 | 내부 띠가 흘러 회전하는 애니메이션과 연결하기 좋다. |
| 4 전격형 | 굵고 적은 번개형 광맥 | 날카롭고 빠른 인상. 작은 크기에서도 무늬가 소실되지 않도록 단순화해야 한다. |

네 안은 선택지이며 모두를 새 탄종으로 추가하는 계획이 아니다. 큰 본체는 무늬 검토용 확대 그림, 작은 복제는 축소 인상 참고다. 주탄 기준과 최종 표시 크기·셀·카메라 배율이 정합된 실제 렌더 검수표는 아니다.

## 남아 있는 실제 적용 개선

- 꼬리는 지연된 방향값의 가상 곡선 대신 **실제로 지나온 위치 기록**을 따라가게 한다.
- 유도탄에 고정 이미지의 각도 회전만 보이는 느낌을 줄이고, 선택한 구형 무늬에 맞춘 회전·흐름 애니메이션을 만든다.
- 주탄·잔탄 꼬리가 지나치게 흐리다는 피드백을 반영한다. 선명한 중심과 어두운 받침 등으로 명암 대비를 보강하되 화면을 어지럽히지 않게 길이·폭·겹침을 확인한다.
- 위 내용은 유지되는 요청이다. **이번 턴에는 최종 구형 시안 비교 요청에 따라 런타임 변경을 진행하지 않았다.** 현재 실행 파일은 v0.135이고 물방울형이 그대로 남아 있다. 디자인 선택 뒤 함께 적용·검증한다.
- 속도·추적 성능·판정·피해를 조정하는 요청으로 확대하지 않는다. 보스 전용 기믹 미사일과 관측자 아트는 별도 작업이다.

## 제작 기록

내장 `image_gen`으로 신규 비교표를 생성했다. 형태·무늬·배색·글자를 시각 검토했다. 실제 애니메이션·카메라·플레이 시인성을 검증한 자료는 아니다. 코드·런타임 에셋·버전·빌드는 변경하지 않아 실행 테스트는 하지 않았다. 실제 생성 프롬프트:

```text
Use case: stylized-concept. Create a NEW 4-option HOMING PROJECTILE DESIGN COMPARISON BOARD for a warm coarse-pixel arcade spaceship game. The user rejected teardrop, seed, eyeball, missile and oval shapes. EVERY candidate MUST HAVE A PERFECTLY ROUND SPHERICAL OUTER BODY, SAME DIAMETER, no nose, fins, points, tail stub or lopsided silhouette. No eyes, pupils, iris rings, gemstones, mechanical casings or tiny noisy details. This is a static concept review, NOT a screenshot, not verified animation.
Landscape dark navy #172B3A board, restrained cream Korean type, generous negative space. Title exactly "구형 유도탄 · 디자인 비교 시안". Small top reference strip labeled "주탄 기준": one SMALL SIMPLE GOLD ROUND bullet with a soft broad ivory center, gold band and dark edge. All FOUR homing candidates below are moderately larger than this reference, same relative scale.
Four large panels in a 2x2 grid. In every panel show ONE enlarged circle for pattern review, plus TWO smaller copies to its right moving toward a tiny cream interceptor, with only short tapered curved tails BEHIND the spheres. No lines ahead of body, no targeting lines, no arrow widgets, no particle clouds. The player has a thin cyan-white edge. Enemy homing body palette retains substantial YELLOW/GOLD plus warm RED-ORANGE shading and dark navy support. Red is ember-red surface shading, not a crimson melee-warning outline. Flat stepped pixel clusters, 4-6 colors per body, not smooth gradient.
Panel1 heading exactly "1 · 열핵형". A strong dangerous round energy ball: outer red-orange mantle, a LARGE broad molten yellow inner mass and broad angular ivory heat patches. Feels like a dense hot miniature sun. NO small circular dot as pupil, no concentric eye rings. Symmetrical round shape; heat clustered in large simple pieces. Tail is short warm ember with brighter narrow core.
Panel2 heading exactly "2 · 유선형". A perfectly circular ball with direction INSIDE it: its leading/right hemisphere has a broad yellow-ivory CRESCENT of compressed energy, trailing/left hemisphere is deeper orange-red. Two thick curved yellow flow streaks INSIDE the circle sweep toward the bright leading edge. No protruding point. Direction should be readable despite round silhouette. Tail is a clean SHORT CURVED COMET TRAIL behind the dark rear, tapered and bright enough to see without a halo cloud.
Panel3 heading exactly "3 · 회전형". A perfectly round red-orange orb with TWO OR THREE BROAD yellow swirling S-shaped energy bands wrapping its surface, suggesting axial spinning. No central pupil or tight spiral bullseye, no external orbit ring, no detached arcs. Maintain strong gold presence and round outline. Tail short, curved, simple; internal pattern should look easy to animate by rolling the bands.
Panel4 heading exactly "4 · 전격형". A perfectly round dense orange-red energy sphere with TWO broad jagged GOLD/IVORY lightning-shaped fissures INSIDE its surface. The strongest branch leans toward the right/front to suggest aggressive movement. Big simple zigzag clusters, no tiny electric scribbles, no sparks outside the circle, no target-like center. Yellow cracks and broad gold lit areas retain the parryable color identity. Short tapered warm tail.
All four candidates should look like related HOMING ENEMY ENERGY SHOTS, distinct from the simple gold main reference. Use the same small-copy body diameter across all four panels. Let differences come from internal motif and red/yellow balance, never different outer geometry. Footer exactly "완전한 구형 본체 / 내부 무늬·꼬리로 성격 구분 / 게임 적용 전". No other text, no invented stats. Cute restrained warm retro pixel art, clear threat and motion cues, no glossy 3D rendering.
```
