# 관측자·1스테이지 이미지 생성 원본

2026-11-03. 내장 `image_gen`으로 승인된 `docs/art/observer-parts-v1.png`, `observer-silhouette-v1.png`를 참조해 제작했다. 모두 `transparent_background=true`다. 아래 PNG는 생성 원본이며 런타임 셀·알파·피벗은 오프라인 도구에서 정리한다.

- 보스: `tools/art/export_observer.gd` → `art/original/observer/`와 `frames.json`.
- 배경·경계: `tools/art/export_observer_stage.gd` → `art/original/observer_stage/`.
- 실제 연결·검증: `docs/ART_observer_v0138.md`.
- 생성 원본의 빛 번짐·미세 잡음은 정리 과정에서 제거하며 큰 색면과 이진 알파로 통일한다. 최종 상태·분할·피벗은 생성 그림에서 추측하지 않고 코드 좌표에 등록한다.

## upper-source.png — 상체·포대

```text
Use case: stylized-concept.
Asset type: a SINGLE production modular pixel-art SPRITE ATLAS for the approved Observer boss. Input1 is the approved PART/STATE and material contrast reference; Input2 is identity/proportion reference. Preserve their low-detail warm ancient robot-knight design. Do not copy any board, text or background.
Make exactly FOUR equal columns and TWO equal rows (8 cells), wide landscape sheet, ALL background and spacing genuinely TRANSPARENT. Each part isolated, centered within its own cell with generous gutter. No words, borders, labels, shadows on background, arrows, diagrams or assembled character. Consistent front-view orthographic sprite lighting from upper left, flat chunky pixel clusters, 6-8 solid colors, no gradients or noisy details.
ROW 1:
Cell1: ONE detached front-facing horned HELMET including both long pale horns and dark rectangular visor. Match reference teal helmet; visor must be EMPTY and DARK, NO EYES (eyes animated separately). No neck, chest or halo. Two horns span about twice helmet cap width.
Cell2: ONE detached front-facing TORSO ARMOR from collar down to waist. Broad dark muted teal chest, cream collar strip, simple large radial chest panels, narrower dark abdominal plates and waist. A dark EMPTY heart socket at horizontal center, about 42% down the torso height, sized about a third torso width. NO RUBY, no core, no legs, no shoulder caps, arms, guns or head. Chest panels are static non-destructible decoration, not a separate shield.
Cell3: ONE full cream/beige SHOULDER PAULDRON, isolated front view, shallow domed cap with concave open underside matching reference. Muted aged beige, slightly LOWER brightness and saturation than turret shells. No gun, pedestal or spikes. Intact shoulder cap.
Cell4: ONE compact dark teal horizontal TURRET PEDESTAL, low wide oval/rectangular stepped platform, no gun or shoulder. It is a separate piece under the gun.
ROW 2:
Cell1: ONE clean NORMAL CANNON HOUSING AND BARREL pointing EXACTLY HORIZONTALLY RIGHT for runtime rotation. Low compact pale warm cream housing to left, short cylindrical barrel extending right, small orange/dark muzzle at its rightmost end. No pedestal, shoulder or external effects. Housing's rotation center is near its left-third; bore line runs horizontally through it. Body brighter and more saturated than pauldron. Not a rocket launcher or missile.
Cell2: SAME exact cannon and dimensions/orientation as preceding cell, but DAMAGED: one broad dark diagonal crack/scorch across housing. Barrel intact and functional, small chipped cream edge. NO flames.
Cell3: ONE destroyed CANNON REMNANT only: compact dark navy broken housing, short jagged stump, NO full barrel and NO bright muzzle, dark/desaturated, NO pedestal or shoulder. Same style and attachment idea.
Cell4: ONE HEART-SHAPED DARK METAL SOCKET BEZEL/frame, front view. Thick muted teal/dark border following the heart shape, empty TRANSPARENT heart center, sparse aged beige retaining clips. No red ruby, no chest, no glow.
Palette: deepest #172b3a, body shadow #233b49, muted teal #385965 and #63858a; pauldron #a89c83 and #c4b99f; destructible gun upper faces #f1deb6 and small #fff0cd; muted orange only inside muzzle. Preserve bright gun versus muted shoulder distinction. NO red target outlines, cyan edges, purple lights or new equipment. This is a clean sprite atlas, not concept presentation.
```

## body-source.png — 팔다리·무기

```text
Use case: stylized-concept.
Asset type: ONE coherent production modular BODY/WEAPON sprite atlas for the Observer robot-knight, using the supplied approved silhouette for identity and proportions. Same chunky low-detail warm pixel art as reference, front-view orthographic game sprites, dark muted teal metal with sparse worn beige edges, 6-8 flat colors per part, no smooth gradients, grain, texture noise or tiny rivets.
Exactly FOUR equal columns by TWO equal rows, each item centered within its own equal cell with generous TRANSPARENT gutters; background genuinely transparent. NO text, headings, frames, board, floor, whole character, arrows or particles.
TOP ROW left to right:
1. UPPER ARM armor segment pointing vertically DOWN, long rounded dark teal capsule armor, width about half length, joint attachment at top/bottom, one broad teal lit face, muted beige tiny cuff.
2. FOREARM armor segment pointing vertically DOWN, slightly narrower and longer than upper arm, broad teal plate with sparse muted beige wrist cuff, no hand or elbow.
3. THIGH armor pointing vertically DOWN, broad short tapered teal plate with a muted beige small lower edge, squat armored machine-thigh shape, no hip or knee.
4. SHIN armor pointing vertically DOWN, long slightly tapered dark teal plate with a clear broad front face and muted beige ankle cuff, no foot.
BOTTOM ROW:
1. ONE right OPEN mechanical HAND, front view palm facing viewer, wrist at bottom, 4 simple chunky fingers and thumb, relaxed curved palm as in the approved sword-controlling hand. No weapon, no arm. No tiny finger joints.
2. ONE BOOT, frontal armored mechanical foot with wide dark flat sole, rounded stepped toe and simple teal top, sparse muted beige ankle cuff. No leg.
3. ONE TOWER SHIELD exactly as reference: tall rectangular dark teal shield with clipped/cut corners, muted aged cream rim and dark plain inset. NO PURPLE CRYSTAL: leave a dark EMPTY central socket so the game draws the charging gem independently. No hand/arm or glow. Shield is not destructible, so cream rim should be quieter and darker than pale bright turret shells in the reference. Symmetric shield silhouette.
4. ONE FLOATING GREATSWORD, entire straight sword pointing DOWN. Short dark handle at TOP, aged cream pommel and horizontal crossguard, long broad desaturated gray/cream straight blade tapering to a pointed bottom tip, dark central fuller. Match reference ancient military sword. No red outline, no purple blade, no glowing center, no sparks or hand.
Each part isolated and unattached, complete silhouette and margin, consistent large pixel grid. No objects crossing cell boundaries. Keep non-destructible armor lower contrast and less saturated than player shots and destructible cannon shells.
```

## detail-source.png — 망토·관절·헤일로·코어

```text
Use case: stylized-concept.
Asset type: ONE final modular detail sprite atlas for the SAME approved Observer ancient robot knight. Reference is identity/style only, no boards or text.
Exactly THREE equal columns TWO equal rows, generous transparent spacing and genuinely transparent background. SIX isolated sprites, no labels or grid lines. Same warm low-detail chunky pixel art, broad stepped pixel clusters, no gradients, microtexture, rivets or bright glows.
TOP ROW:
1. Dark navy/charcoal CLOAK hanging down, wide shoulders at top, broad tapering/ragged hem at bottom, two or three broad fold shades, no head/body/limbs. Long enough to hang behind torso to knees, silhouette like reference. No glowing trim.
2. ONE neutral dark teal circular mechanical JOINT disk, simple muted gray-teal rim and plain dark inset, no lights, no eye or pupil.
3. ONE curved HALO RING SEGMENT: horizontal gently upward arch, dark teal segmented machine metal, thin muted beige/silver edge, about six times wider than thick. No lens node, no light or glow. No full ring.
BOTTOM ROW:
1. ONE clenched mechanical FIST with wrist at bottom, dark teal with 4 broad simple knuckles, open palm not shown. For shield grip. No weapon or arm.
2. ONE inactive octagonal HALO LENS NODE, small dark teal octagonal housing, muted gray edge, dark empty center (light drawn by game). Not an eye, no bright center, no glow.
3. ONE front-facing RED HEART-CUT ENERGY GEM with symmetric heart-shaped outside, small ivory/warm amber INNER heart, about 12 broad ruby facets around it. This is the exposed chest heart from the reference, no metal bezel or chest. Flat ruby/brick reds with subtle warm highlights, no fire, glow or particles. Preserve clear heart notch and downward point. No circular jewel, no 3x3 squares. The game will split its 12 exterior facets to match existing armor state.
Keep dark non-destructible pieces restrained; heart core is clearer and warmer because it is interactable. All sprites centered, intact, no contact between cells, flat 6-8 solid colors per sprite.
```

## environment-source.png — 1스테이지 배경·경계

```text
Use case: stylized-concept.
Asset type: ONE coherent modular BACKGROUND/BOUNDARY sprite atlas for the first-stage industrial ruin surrounding the approved Observer boss. Reference is style/context only: DO NOT draw the boss, player, weapons, bullets or UI.
Exactly THREE equal columns and TWO equal rows, SIX separate isolated modular objects, generous transparent gutters, genuinely transparent background, no text/grid/labels/arrows. Warm simple coarse pixel art, flat 4-6 broad colors per part, quiet large industrial forms, NO noisy pipes, rivets, clutter, windows everywhere, orange glowing lights or purple/cyan lights. Objects must not resemble enemies, turrets or targets.
TOP ROW:
1. One distant ruined industrial SPIRE / pillar, tall dark blue silhouette with simple stepped crown and two broad recessed panel shapes. Faint desaturated blue shades only.
2. One large ancient INDUSTRIAL ARCH with two tall narrow upright pillars and broad curved lintel, central opening TRANSPARENT, low-detail dark navy/teal stone-metal. Entire arch intact in cell, no floor.
3. One thin HANGING CHAIN/cable with a few large simple links and small plain end weight. Tall and narrow, very dark navy gray, no glow.
BOTTOM ROW:
1. One vertical repeatable WALL PANEL module, dark industrial rectangular pilaster with two or three broad seams, simple bevel, flat ends suitable for vertical stacking. No lamps or hazard stripes.
2. One horizontal CEILING BEAM module, wide shallow metal lintel, broad stepped plates and restrained dark seams, flat left/right ends for repetition, no hanging spikes.
3. One small STARTING PLATFORM SLAB, simple low trapezoidal warm gray metal slab with slightly clearer muted silver upper edge and dark underside. No support column, no flame or background. Platform is physically interactable and should be modestly more readable than background modules, but no gold/yellow or special effects.
Background objects 1-5 palette must be dark and desaturated: #0d1c27, #152b37, #1e3744, #294652, sparse #35515c only. Platform 6 can use restrained neutral #344b55 #52666b #7d8983 on its top edge. Large flat pixel clusters, no gradients/texture grain or bloom. Do not include lava; game draws its animated hazard surface separately. No new props, enemies or mechanics.
```


## v0.139 — 손목 등록·선명도 수정 (2026-11-04)

내장 `image_gen`, 투명 배경. 기존 원본은 보존한다. `hands-source.png`는 사용자가 첨부한 첫 시안과 `body-source.png`를 참조했다. `body-sharp-source.png`는 기존 `body-source.png`를 편집했다. 새 원본을 `tools/art/export_observer.gd`에서 다시 샘플링하며 몸체 셀의 각 축을 두 배로 한다. 손목 피벗은 `scripts/observer_art.gd`의 정규화 좌표다.

### hands-source.png — 실제 프롬프트

```text
Production game sprite atlas, TWO isolated armored robot hands, exactly TWO equal columns ONE row, transparent background, no text. Reference1 approved knight defines HAND POSES. Reference2 defines muted blue teal metal armor and beige cuffs. Crisp moderately fine pixel art, clean geometric clusters and strong clear contours, NO noisy surface texture, NO blur, NO gradients, no huge coarse pixels. LEFT CELL: the knight's anatomical RIGHT hand resting and gripping OVER the TOP of its shield, front view. Three or four clearly separated armored fingers hanging DOWN over an invisible horizontal shield rim, knuckles above them, wrist emerging toward UPPER RIGHT, beige cuff at upper right. Draw ONLY the hand with cuff, NO shield or forearm. RIGHT CELL: anatomical LEFT hand palm up, relaxed reaching outward toward SCREEN RIGHT, slight three quarter view exactly like reference1. Wrist enters from LEFT at mid-height, beige cuff at leftmost end; gently cupped palm extends right and four short relaxed fingers curve upward/outward right, thumb upper left of palm. Palm-up side/three-quarter orientation, NOT palm facing viewer with fingers upright. ONLY hand and cuff. Both sprites centered in their own cell with generous transparent padding. Use 6 solid tones: outline #172b3a, shadow #233b49, body #385965, face #4b6b75, highlight #63858a, cuff #c4b99f. Crisp intentional dark gaps between fingers, simple readable silhouette, warm friendly ancient robot knight. No glow, weapon, shield, arm, background, shadows or text.
```

### body-sharp-source.png — 실제 프롬프트

```text
Edit this existing production robot knight parts atlas. KEEP the exact FOUR columns TWO rows layout, exact part positions, shapes, poses and front orthographic view, transparent background. Improve the clarity to CLEAN CRISP pixel art with slightly finer contour pixels and broad FLAT SOLID COLOR surfaces. Remove ALL mottled texture, rough weathering, speckles, dithering, blurry gradients, material grain and stray colored fringe. Especially the shield teal field must be one perfectly flat muted teal panel plus one broad geometric darker shadow, clean thick solid cream border, empty dark diamond socket. Arms and legs use 3-4 broad sharply divided flat teal polygons, no internal noise. Keep simple readable dark seams. All cream areas flat pale warm beige. Keep the exact existing individual parts in their cells: row1 upper arm, forearm, thigh, shin; row2 open hand, boot, tall empty-socket shield, downward sword. Keep clear dark silhouette outlines, warm small-scale pixel game aesthetic, no added microdetail. Use strictly flat colors: #172b3a outline, #233b49 shadow, #385965 midtone, #63858a light face, #a89c83 beige shadow, #c4b99f beige, #f1deb6 light; tiny sword guard orange. NO gradients, NO noise, NO dither, NO glow, NO text or borders. Actual alpha transparent background.
```


## v0.140 — 기존 원본의 등록·재질 폴리싱

새 이미지 생성은 하지 않았다. `tools/art/export_observer.gd`에서 원본 셀의 가장 큰 연결 도형을 남겨 분리된 생성 찌꺼기를 정리하고, 흉갑의 주황 생성 잔여물과 투명 픽셀의 색 보정을 바로잡았다. 코드의 푸른 테두리 빛·관절 톤도 조정했다. 기존 생성 원본·프롬프트·주요 셀 해상도는 보존한다. 검수 자료는 `docs/ART_observer_v0140.md`다.


## v0.141 — 외장 윤곽선 통일

새 이미지 생성 없이 기존 원본의 오프라인 내보내기에 짙은 남청 안쪽 윤곽을 추가했다. 알파·셀·등록 피벗은 유지한다. 관절을 갑옷보다 먼저 그리는 레이어 수정도 포함한다. `docs/ART_observer_v0141.md` 참조.
