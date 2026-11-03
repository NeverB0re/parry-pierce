# 전투 이펙트 생성 기록

후속 v0.136: `homing-round-source.png`는 사용자가 다시 첨부한 첫 구형 시안을 내장 이미지 편집 도구로 참조한 본체다. 실제 프롬프트·32셀·6색 정리는 `docs/PROJECTILES_v0136.md`, `tools/art/export_homing_round.gd`에 있다.

후속 v0.135: `homing-a-source.png`의 실제 제작 프롬프트와 셀·색 정리 기록은 `docs/PROJECTILES_v0135.md`에 있다. 내장 도구로 v4 A 시안을 참고해 만들었고, 꼬리는 그리지 않은 본체 원본이다.

2026-11-03, 내장 `image_gen` 도구, 모두 `transparent_background=true`.
참조 이미지 입력 없이 기존 승인 방향을 텍스트로 설명했다. 아래는 실제 생성 프롬프트다.
최종 런타임 셀은 `../../original/combat/`, 정리는 `../../../tools/art/export_combat.gd`로 재현한다.
생성 시트 자체는 셀 위치·알파·팔레트·애니메이션 정합성을 보장하지 않으므로 그대로 게임에서 읽지 않는다.

## explosions-source.png

```text
Use case: stylized-concept. Production sprite sheet for Parry Pierce, warm simple chunky pixel art arcade spaceship boss game. Transparent background. Exactly three horizontal rows, exactly eleven evenly spaced square cells in each row, all centers registered, no labels, no borders, no text. Row1: eleven successive frames of one orange fire explosion: tiny white flash, opening cream star, bright orange compact fire ball, expanding lobed orange cloud, largest orange cloud, broken embers, darker brick-orange fragments, sparse smoke/embers, sparse tiny embers, two faint gray smoke wisps, nearly empty final two pixels. Row2: nine successive frames of an orange expanding shockwave ring followed by two EMPTY transparent cells. Row3: nine successive frames of a cyan/teal expanding energy ring followed by two EMPTY transparent cells. Each ring begins tiny and grows across same fixed cell; center stays transparent, breaks into short angular arcs and disappears by final frame. Strong stepped edges, 4 to 6 flat colors per effect, no soft gradients, no huge bloom, coarse pixels, no fine noise. Animation progress left to right, no duplicated static repeated frames. Keep generous transparent separation so each frame can be cropped. Overall wide landscape sheet about 3.67:1 ratio. These are actual runtime effect assets; silhouette readability and clean alpha are paramount.
```

원본 2079×756. 실제 행 중심 y=140/370/610, 11등분 열. 고리 중앙 잡음은 투명 처리했다.

## combat-source.png

```text
Use case: stylized-concept. Production 2D pixel art sprite atlas for warm cozy retro spaceship arcade game Parry Pierce. Transparent background, exactly FIVE columns FOUR rows, twenty separate equally sized square cells with ample empty gutters; sprites centered, no labels, no lettering, no frames. Flat 5-color chunky pixel clusters, very simple low detail, crisp stepped silhouettes, dark navy edge then bright color interior for readability. Row1 left to right: GOLD ROUND ENERGY BULLET white round core (not star); gold molten round blob white core with brick-orange irregular crust; ORANGE SMALL FOUR POINT STAR bullet (exactly 4 thin arms, no rays and no halo); gold homing round orb white core with four separated orange orbit tabs; large round GOLD HEAVY SHELL white center and segmented gold metallic ring. Row2: cyan round return bullet white core; cyan molten return blob; small CYAN FOUR POINT STAR; cyan homing round orb and orbit tabs; large round cyan heavy shell. Row3: horizontal PURPLE energy beam tile, full width left to right connected purple band with very pale lavender thin core and dark navy edges; purple beam end cap facing right; purple lattice cross intersection; crimson WARNING TRIANGLE white exclamation inside dark inset; red L-shaped aim corner, thick readable. Row4: white thin angular impact flash; cyan shield-deflection curved crescent; gray-blue metal debris shard; rounded dark blue-gray smoke puff; cyan faceted recovered-energy crystal with white middle. All sprites isolated. Bullet round bodies never shaped like starbursts. Orange star strictly small and FOUR pointed, gold rounds contrast by geometry. No massive glow, no gradients, no noise. Think 24x24 logical pixel art per cell enlarged by nearest neighbor. Canvas square-ish five by four grid.
```

원본 1402×1122. 생성 결과의 실제 열 경계 0/295/565/830/1105/1402, 행 0/300/578/838/1122.
각 사용 영역을 정규화했다. 보라 경고는 붉은 픽셀을 보라로, 흡수 입자는 중성 명도로 변형했다.

## overlays-source.png

```text
Use case: stylized-concept. Small 2D pixel art game effect sprites, transparent background. Exactly three equal square cells in one horizontal row. Cell1: sparse branching three-pronged dark navy fracture with a few warm cream light leaks along the branches, no surrounding object, no circle, just a broken Y-shaped lightning crack. Cell2: a more damaged version of same fracture with five branching navy angular cracks and small cream-orange light leaking through them, transparent gaps, no surrounding object. Cell3: a compact circular muzzle charge energy halo of white/gray pixels, center fully empty, several short broken arcs and four tiny inward energy streaks. Coarse low-detail 24x24 logical pixels enlarged, stepped edges, 3-5 flat colors, clean alpha, no text, no glow clouds, no background, ample space between cells. These are actual game overlays to place over existing boss core drawings. Their silhouette must be simple and usable at tiny screen sizes.
```

원본을 3등분하고 48px 셀로 정리했다. 충전 중앙은 비워 포구가 보이게 했다.
