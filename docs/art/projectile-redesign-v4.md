# 탄 디자인 재검토 v4 — 방향성과 위험감

> 이후 v0.135 실제 적용 피드백으로 사용자가 물방울형을 다시 바꾸고 **완전한 구형 4안 비교**를 요청했다. 최신 디자인 검토는 [구형 유도탄 시안](homing-sphere-options-v1.md)을 따른다. 아래 A 선택 기록은 당시 이력이며 현재 새 디자인은 선택 대기다.

2026-11-03 추가 피드백 반영. **형태 비교 시안이며 게임에 적용하지 않았다.**

> 공통 탄과 A 유도탄은 이후 v0.135에 적용했다. [적용 보고서](../PROJECTILES_v0135.md). 보스 전용 미사일은 계속 보류한다. 아래 그림은 선택 당시 시안이다.

## 최신 사용자 결정

- 공통 유도탄은 **A 물방울 탄두형**을 선택했다. 노란 중심·붉은 주황 외곽과 짧은 곡선 꼬리를 유지한다.
- 기믹 거대탄은 **D의 탄두 방향**을 바탕으로, 금이 간 외피 대신 **짤뚱한 실제 미사일/고폭탄두 + 불꽃 추진**으로 정리한다. 균열은 필수가 아니다.
- 이 미사일은 **해당 보스 전용 탄**이다. 공통 탄 디자인 검토에서 분리하고, **제작은 보스 아트 작업 때까지 보류**한다. 배경에서 날아와 터진 뒤 주탄을 흩뿌리는 역할을 참고한다.
- 현재 대응 기믹은 모함의 `carrier_shell.gd`다. 패리 가능한 요새 대구경 주탄은 이 전용 기믹탄과 구분한다.
- 아래 비교표·균열 표현은 선택 전 시안 이력이다. 이후 미사일 수정 그림을 새로 만들거나 게임에 적용하지 않았다.

![탄 디자인 v4](projectile-redesign-v4.png)

## 유지·수정 기준

유도탄의 노란 중심·붉은 주황 외곽은 사용자가 좋아한 배색이므로 유지한다. 완전 구형일 필요가 없으며, 방향성과 추적성이 더 느껴져야 한다는 최신 지시를 반영해 실루엣을 비교한다. v2에서 B를 고른 결정은 배색·장식 절제의 출발점으로 남기되, 완전한 원형이라는 제약은 최신 지시로 풀렸다.

기믹 거대탄은 v3의 넓적한 3면 캡슐이 상자처럼 보이고 위험감이 부족하다는 피드백을 반영했다. 더 입체적인 폭탄·탄두 외형, 내부 압력과 임박한 폭발을 나타내는 보라 균열로 제안한다. 배경에서 터져 금색 주탄을 퍼뜨리는 역할은 유지한다.

## 비교안

| 안 | 형태 | 의도 |
|---|---|---|
| 유도탄 A | 작은 물방울 탄두, 앞이 뾰족하고 뒤가 가늘어짐 | 추가 장식 없이 본체와 짧은 곡선 꼬리로 진행·조향 방향 표시 |
| 유도탄 B | 조금 긴 탄두, 작게 뒤로 뻗은 꼬리날개 | 유도 무기라는 인상을 더 직접적으로 전달 |
| 기믹탄 C | 구형 외피와 불규칙한 보라 균열 | 곧 터질 에너지가 안에서 압력을 가하는 폭탄 |
| 기믹탄 D | 묵직한 타원형 중폭탄 탄두와 균열 | 보급 상자 대신 실제 위험한 포탄의 실루엣 |

추천은 **유도탄 A + 기믹탄 D**다. A는 장식 수를 늘리지 않고 방향을 만들며, D는 배경에서 날아오는 중폭탄이라는 역할을 더 분명하게 보여 준다. 선택 전 제안이며 네 종류를 모두 게임에 추가하는 계획이 아니다.

잔탄·주탄은 v3 방향을 유지한다. 꼬리는 짧고 뒤로 갈수록 가늘고 옅게 한다. 회전 예시 일부에 생성된 탄 앞쪽 잔선은 후속 편집으로 제거했다. 유도탄 본체의 노란색은 패리 가능 신호로 유지하며, 붉은 주황은 몸체 음영으로 사용한다. 진홍 근접 경고선으로 바꾸지 않는다.

기믹탄에는 큰 보라 후광·회전 고리·미세 패널을 추가하지 않는다. 접근 → 균열 확대 → 주탄 확산의 흐름을 그림으로 비교한다. 그림 속 발사탄 수는 패턴 수치 변경 지시가 아니다. 요새의 패리 가능한 대구경 주탄과는 계속 역할을 구분한다.

## 제작과 검토 범위

내장 `image_gen` 사용. v3 이미지를 팔레트·스타일 참고로 입력해 새 v4 비교표를 만들고, 작은 유도탄의 앞쪽 잔선만 후속 편집했다. 형태·색·글자·꼬리 방향을 시각 검토했다. 실제 셀·카메라 줌·애니메이션·판정 정합성·자연 플레이 시인성을 검증한 자료는 아니다. 게임 코드·런타임 에셋·버전·빌드는 변경하지 않았으므로 실행 테스트는 하지 않았다.

### 최초 생성 프롬프트

```text
Use case: stylized-concept. Create a NEW revision-4 pixel-art discussion board for Parry Pierce using attached v3 ONLY as palette, UI and warm low-detail pixel style reference. This is a concept exploration, NOT final runtime assets and NOT a screenshot. User likes homing colors but rejects its perfectly spherical silhouette and rejects the giant gray capsule as flat, box-like, insufficiently dangerous. Preserve SHORT tapered restrained tails and good screen readability. No rectangular uniform-width trails.
Landscape dark navy board, cream Korean headings, coarse crisp stepped pixel clusters, only 4-6 flat colors per object. Large readable shapes and generous negative space. Title exactly "탄 디자인 시안 v4 · 방향성과 위험감".
Two major rows, each with TWO alternative designs.
TOP title "유도탄 · 노란 중심 + 붉은 주황 외곽 유지".
Top LEFT label "A · 물방울 탄두형". Draw a compact asymmetrical energy bullet pointing RIGHT: forward end has a soft POINT integral to the body, broad bright yellow body, small round ivory core shifted forward, ember red-orange outer band, darker orange shading behind. Rear narrows into the short curved tail. Silhouette about 1.35 wide to 1 high, NOT a perfect circle, NOT a round orb with an added arrow. NO detached ornaments or fins. The body should suggest an aggressive steering teardrop or small dart made of energy. Show one enlarged example and three smaller poses banking toward a cream interceptor at distinct angles, with short curved fading tails behind. No trajectory arrows or targeting rings. Yellow body remains at least half of colored area, no all-red projectile.
Top RIGHT label "B · 짧은 유도탄형". Same yellow and ember red-orange palette but slightly more elongated compact warhead about 1.6 wide to 1 high, pointed ivory-yellow nose, orange-red rear, TWO very small swept-back rear fins integrated into silhouette, no windows or mechanical panels. Simple cartoon missile-energy hybrid, not a spaceship or a long missile. One enlarged example plus three small banking poses with short curved tapering tails. Gold-yellow still prominent.
BOTTOM title "기믹 거대탄 · 배경에서 터져 주탄 확산".
Bottom LEFT label "C · 균열 폭탄형". Design a truly spherical ominous energy BOMB, equal width and height, dark obsidian-blue/purple shell, just three or four broad irregular chunky shell plates. ONE branching jagged violet fissure reveals a restrained intense pale-violet inner energy seam. Ominous sense of pressure and impending detonation. NOT flat, NOT a container, NOT a storage crate, NO three-way neat packaging seams, NO central latch, NO metal box panels. No gold energy core, no cyan, no red melee-warning lines. Minimal external glow, no surrounding rings, no spikes, no skull or lettering. Show intact bomb and same bomb swelling/cracking just before burst, then ONLY five simple gold round main shots with ivory cores spreading away from a few dark shell fragments. No blinding purple explosion cloud. Keep this sequence quiet and readable.
Bottom RIGHT label "D · 중폭탄 탄두형". Different alternative: a bulky OVAL BOMB WARHEAD aimed diagonally down-right, about 1.4 long to 1 thick, clear rounded pointed nose and rounded shoulders, dark desaturated steel-violet body, one jagged violet fissure across nose/side, tiny dark collar at rear. No fins, no broad box facets, no latch, no stripes, no panel microdetail. Looks like dangerous heavy ordnance rather than a box. Show intact plus cracked imminent burst plus five gold main shots radiating from broken dark casing. Both C and D are BACKGROUND gimmicks, lower overall brightness than real emitted gold bullets, they are not parryable gold projectiles.
Tiny footer "잔탄·주탄 유지 / 꼬리는 짧고 가늘게 / 시안 검토용". Keep each variant internally consistent. TWO homing alternatives and TWO bomb alternatives only; do not portray them as four additional runtime types. Do not reuse the v3 flat three-panel shell. Restrained chunky retro pixel art, information hierarchy over decoration.
```

### 잔선 정리 프롬프트

```text
Use case: precise-object-edit. Make ONE surgical correction to this exact pixel art v4 discussion board. Preserve every Korean word, layout, object shape, palette, size, background, borders, and lower bomb panels unchanged. In the top row's SIX SMALL BANKING PROJECTILE POSES (three in A and three in B), REMOVE every thin brown filament/whisker that extends FORWARD from the bright pointed nose toward the player. A projectile has only ONE SHORT CURVED TAPERED TAIL BEHIND its orange/red rear. The nose faces the cream player ship; nothing extends ahead of that nose. Preserve the short tapered rear tails and their curves exactly. Do not add particles, outlines, glow, arrows, labels, or other changes.
```
