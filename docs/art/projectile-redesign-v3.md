# 탄 디자인 재검토 v3 — 유도탄 B·기믹 거대탄

2026-11-03 사용자 수정 지시 반영. **유도탄 B 선택과 거대탄의 기믹 역할은 사용자 지시이며, 아래 구체적인 수정 그림은 검토용이다. 게임에 적용하지 않았다.**

> 후속 피드백: 유도탄 배색은 유지하면서 구형 제약을 풀고 방향·추적성을 강화한다. 거대탄은 상자 같은 외형을 바꾸고 위험감을 높인다. 최신 형태 비교는 [v4 시안](projectile-redesign-v4.md)을 따른다.

![탄 디자인 수정 시안](projectile-redesign-v3.png)

## 반영한 결정

- 유도탄은 v2의 B안: 돌출 쐐기 없이 둥근 몸체, 진행 방향으로 치우친 밝은 면, 짧게 휘는 꼬리.
- 노란색을 유지하면서 외곽을 붉은 주황으로 바꿔 주탄보다 위험해 보이게 한다. 노란 본체가 남아 패리 가능 계열로 읽혀야 한다. 진홍 근접 경고처럼 몸 전체에 붉은 윤곽을 두르지 않는다.
- 거대탄은 주탄의 단순 확대 대신 배경에서 터져 주탄을 퍼뜨리는 패리 불가 기믹으로 구별한다. 금색일 필요가 없다는 사용자 지시를 반영했다.
- 잔탄·주탄과 짧게 가늘어지고 옅어지는 꼬리 방향은 v2를 이어간다. 크기 순서는 잔탄 < 주탄 < 유도탄 < 기믹 거대탄이다.

## 거대탄 디자인 제안

짙은 회청 금속의 넓은 3면 외피와 작은 보라 이음부를 가진 분열 캡슐. 노란 발광 심 대신 닫힌 외피를 보여 주고, 열릴 때 외피 사이에서 금색 주탄이 나온다. 접근 → 개방 → 주탄 확산의 세 단계로 역할을 전달한다. 보라색은 패리 불가라는 기존 색 언어와 이어지도록 제한적으로 사용한다. 직접 피해·퍼펙트 회피 흡수 가능 여부 등의 판정은 이 외형 시안에서 추가로 결정하지 않는다.

장식·기계 세부는 세 면과 결합부 정도로 제한한다. 배경 캡슐의 명도·채도는 실제 날아오는 금색 주탄과 플레이어보다 낮게 둔다. 큰 보라 후광이나 여러 겹 회전 고리는 추가하지 않는다.

## 현재 코드와의 대응

현재 `scripts/attacks/carrier_shell.gd`에는 직접 탄 충돌 대신 배경 원근 이동 후 폭발하여 탄을 만드는 기믹이 있다. 이 시안의 거대탄 역할은 이쪽에 대응한다. 현재 폭발의 탄 수·구성·속도를 이 그림의 개수로 변경하지 않는다.

별도로 `scripts/attacks/big_gun.gd`는 패리 가능한 `Projectiles.Kind.SHELL`을 사용한다. 같은 '대구경/거대탄' 표현이 쓰여도 역할이 다르므로, 향후 적용 시 배경 기믹용 외형을 패리 가능한 요새 포탄에 일괄 적용하지 않는다. 이쪽은 금색 패리 신호를 유지한다. 지금은 두 기믹의 코드·수치·이미지를 모두 변경하지 않았다.

## 검토 범위

생성 시안의 형태·배색·연출 흐름을 확인했다. 셀 정렬, 실제 줌, 탄 판정과 외형 크기의 정합성, 실제 플레이 시인성은 아직 검증한 결과가 아니다. 버전·빌드·런타임 에셋 변경은 없다.

내장 `image_gen` 도구로 v2 보드를 편집했고 별도 v3 파일로 보관했다. 실제 편집 프롬프트:

```text
Use case: precise-object-edit / stylized-concept. Revise the attached Parry Pierce projectile discussion board into version 3. This remains a concept board, NOT a runtime screenshot. Preserve the warm restrained coarse pixel art, navy background, cream Korean typography, four-column top comparison, sparse density example, and small orange star / simple gold main orb from the reference. Keep tapered short low-brightness tails; avoid rectangular constant-width streaks.
Title exactly "탄 디자인 시안 v3 · 게임 적용 전".
Top labels exactly "잔탄", "주탄", "유도탄", "기믹 거대탄".
Column 1 small orange four-point star unchanged. Column 2 gold round main shot unchanged, clearly bigger than small star.
Column 3 HOMING: adopt option B from bottom right of reference. Perfectly round energy orb, NO forward arrow, NO wedge, NO fins, NO orbit rings, NO protrusions. White-ivory round highlight slightly toward travel direction, substantial clearly YELLOW/gold inner body, outermost body band warmer RED-ORANGE/brick red indicating increased threat. About half the visible colored body stays YELLOW. Red is a warm ember-red shaded rim inside dark navy backing, NOT a crimson warning outline, NOT solid red. Curved short tapered ember-colored tail indicates steering. Moderately larger than main shot, silhouette still very simple.
Column 4 GIMMICK GIANT: replace oversized gold orb completely with a DIFFERENT design: a large simple squat rounded dark steel fragmentation capsule, 3 broad blue-gray metal panels, a single thin muted VIOLET split seam and a small dull lavender central latch. Closed solid shell, no bright yellow/gold/white energy core. No fins, no blades, no orbiting rings, no huge purple glow, no red warning stripes, no cyan lights. It is a background object carrying main bullets that opens and scatters them, NOT an ordinary direct-hit bullet. Clearly larger than homing orb, low detail, low saturation shell and restrained purple seam, so playable gold bullets and player stand out.
Middle strip label exactly "밀집 상황에서의 구분". Keep sparse orange small stars, larger simple gold main shots, cream interceptor blue-white outline. Replace old gold pointed homing orb with new ROUND yellow-core red-orange-rim homing B following a short curved tapered tail toward the ship. NO protruding wedge. Add one faint small steel capsule far in background near top right with NO gold glow. Generous safe negative space, no visual noise.
Replace bottom A/B comparison with TWO explanatory panels.
Bottom left title exactly "유도탄 · B안 + 붉은 주황 외곽". Show three separated homing B orbs at different turning orientations with short curved tails, all circular, all yellow inner body plus ember red-orange rim. Same size, no extra ornaments. Small three color swatches ivory / yellow / red-orange only.
Bottom right title exactly "기믹 거대탄 · 분열 캡슐". Three-step storyboard with text "접근", "개방", "주탄 확산". Closed gray-purple capsule -> same capsule opening along 3 seams, not a fireball -> 4 or 5 simple gold round main shots with ivory centers spread away, empty shell behind. Show the capsule stays on a dim background plane; emitted main shots are bright gold and clear. Only a few fragments, no confetti or massive fireball. The giant object itself is NOT gold. Preserve simple cohesive pixel art and excellent legibility. No mechanical microdetails. All Korean labels clean and correctly spelled.
```
