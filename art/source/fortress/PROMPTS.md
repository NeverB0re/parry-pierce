# 탄막 요새 — 전체 상태 시안

2026-11-04 / FT-01~08 전체 설계 참고. 내장 image_gen, 단순 남청 배경. 입력1=기존 요새 closed 실제 배치, 입력2=기존 요새 open 실제 에너지 주포, 입력3=승인된 관측자 재질·도트 스타일. 기존 플레이 HUD·배경 기둥을 복사하지 않는다.

## 정확한 생성 프롬프트

```text
Create ONE wide landscape pixel-art boss concept comparison sheet for the existing game Parry Pierce. Reference image 1 is the CURRENT FORTRESS CLOSED in-game rendering: use its three-tier stepped silhouette and component layout, not its crude rendering. Reference image 2 is the same CURRENT FORTRESS OPEN: follow the energy weapon mechanism and placement. Reference image 3 is the already approved OBSERVER boss: use ONLY its warm, charming, crisp low-detail pixel material language and deep navy outlines, NOT its humanoid knight anatomy, sword, shield, halo, scenery or UI.

Show TWO equally sized full-body views of the SAME mobile gun citadel side by side, left CLOSED and right OPEN. Only small labels CLOSED and OPEN. Plain deep navy background, no frame, no UI, no bullets or player or battle effects. The fortress is tall, roughly width-to-height 0.70, three broad stepped armored storeys rising from a heavy tracked undercarriage, topped by a low bridge, two short smokestacks and several subdued rear gun towers. Almost straight front elevation with a very small amount of right-side and top ledge depth. Keep the whole fortress visible with comfortable margins. It is a fortress vehicle, not a humanoid robot, not a squat tank, not a spaceship. Restrained chunky pixel clusters with 3-5 solid shades per material, crisp intentional dark outlines, modest detail, clean silhouette. No painterly blur, no microscopic rivet noise, no gradients or huge glow.

Match the existing layout: exactly TWO small destructible tracking turrets, one on each outer side of the upper/third storey, and exactly TWO small destructible homing pods on the outer left/right edges of the middle/second storey. These four attachments are compact relative to the massive non-destructible body. In the middle/second storey centered at about 55 percent of the entire height is ONE main weapon shutter, only about 22 percent of total fortress width and about 12 percent of total height. This is NOT a conventional long cannon: the two thick shutter doors slide sideways to reveal a compact OCTAGONAL ENERGY CHAMBER, eight simple trapezoidal armor segments around a warm orange diamond energy crystal. In CLOSED view the two shutters meet and hide the energy chamber; in OPEN view the shutters slide sideways and the chamber becomes visible. Same precise scale, structure and positions in both views. No additional main reactor above or below it. The upper central vent is just a dim dark furnace grille, never a second glowing core. The roof has a small dark rotary emitter and a few amber bridge windows. Small repetitive defense gun details on the tier ledges, understated.

Body palette is aged iron with muted blue-teal shadows and restrained rusty brown/ochre edge wear, deep navy linework, quieter and darker than active targets. Four destructible attachments and selected edges of the main shutter are slightly brighter aged cream/copper, so interaction is readable. The open main energy chamber is the clearest focal point, but its glow stays small and contained. Minimal warm furnace slits between tiers, no all-over yellow lights. Large calm armor surfaces keep the existing gold/orange/purple combat projectiles readable in later gameplay. The tracked base is partly in shadow with readable broad tread blocks, no lava covering the tracks in this neutral concept sheet. No new arms, melee barrel, missile projectile, extra weapon mechanic, warning symbols or action arrows. Prioritize the modest warm arcade pixel character of reference 3 while retaining the existing fortress identity from references 1 and 2.
```

결과는 아래 원본에 보관했다. 이 이미지는 상태/재질 참고이며 최종 스프라이트/판정으로 사용하지 않는다.

| 원본 | 생성 결과 ID | 검토 |
|---|---|---|
| concept-v1.png | exec-2bacb892-2513-464b-9ca7-0ef38f17a315 | 첫 전체 시안. 아래 보조 부위가 원형 포탑처럼 보여 구분 수정 |
| concept-v2.png | exec-16f37617-8c8b-4033-a3ec-f2ea96c43e4c | 직사각 해치 포드로 구분. 실제 코드보다 높은 포드 위치 보정 필요 |
| concept-v3.png | exec-e0e2bdf7-e76b-4e8b-8885-42bb27858070 | 현재 검토안. 포드를 주포 아래쪽으로 내려 기존 배치 관계에 가깝게 보정 |

세 원본은 1536×1024 RGB이며 배경 포함 컨셉 시트다. 런타임 투명 스프라이트로 간주하지 않는다. 실제 치수/피벗/좌표는 부품 내보내기 때 명세의 코드 좌표에 등록한다. 해시·치수는 `design/asset_files.csv`에서 확인한다. 게임 아트 연결·실제 새 그림 전투 검증·사용자 디자인 승인은 아직이다.

## 1차 결과와 포드 구분 수정

좌표 검토 후 추가 수정: 코드의 SILOS 중심은 주포 중심보다170world 아래다. 2차 시안의 포드가 주포보다 위에 있어, 1536×1024 시안에서 약85px 내리는 추가 편집을 한다. 정확한 프롬프트:

```text
Edit ONLY the vertical placement of the four small rectangular homing hatch pods in this 1536x1024 CLOSED/OPEN fortress sheet. Preserve absolutely everything else: both fortress shapes, all colors and pixel style, upper tracking turrets, body seams, bridge, tracks, main shutter and energy chamber, labels and background. In each fortress the two SMALL RECTANGULAR side pods currently have centers around image y=455, slightly above the main shutter/core center at y=495. Move each of those rectangular pods DOWN about 85 image pixels, so their centers are at y=540, about45 pixels BELOW the center of the main shutter/core. They must stay on the exact same left and right vertical mounting rails, in the lower portion of the middle storey, immediately above the ledge at y=590. Restore the plain mounting rails at their old positions. Keep their small size, rectangular closed hatch design and cream top edges unchanged. Four pods total, two per fortress. No duplicate pods at the old positions. Both CLOSED and OPEN views must use identical corrected pod positions. Do not move the upper round turrets or anything else.
```

원본 `concept-v1.png` (`exec-2bacb892-2513-464b-9ca7-0ef38f17a315.png`). 3단 실루엣·같은 닫힘/열림·팔각 에너지실은 유지됐으나 아래쪽 포드가 원형 포탑처럼 나와 구분 수정한다. 편집 대상은 이 원본 한 장이다. 정확한 편집 프롬프트:

```text
Edit this existing pixel-art fortress CLOSED/OPEN comparison sheet with ONE targeted change only. Preserve the exact composition, same two fortress silhouettes, dimensions, stepped body, palette, pixel density, tracked bases, roof, upper turrets, central shutters/energy core, labels and plain navy background. On EACH fortress there are two SMALL cream-rimmed ROUND attachments at the far outer left and right of the MIDDLE storey, horizontally level with the main central shutter. These LOWER two attachments are supposed to be homing projectile pods, not round gun turrets. Replace only those lower attachments, four replacements total across both views, with compact VERTICAL RECTANGULAR armored hatch pods: muted teal sides, slightly brighter aged cream top/side edge, one clear horizontal split hatch seam and a small dark recessed launch opening. The pod should be about the same small footprint as the original lower round attachment, a little taller than wide, mounted flush to the outside middle-storey wall. Closed tidy hatch, no missiles protruding, no firing effects, no new glow. Keep the TWO UPPER small tracking turrets round and completely unchanged. This shape difference must make upper tracking guns versus lower homing pods immediately distinguishable without adding detail. Change nothing else. Keep crisp warm simple pixel clusters and deep navy outlines.
```

## 부품 원본 — 2026-11-04

내장 `image_gen` 사용, `transparent_background=true`. 본체/가동부/주포 각각 `concept-v3.png`를 참조했다. 정확한3개 요청 인수는 `PART_PROMPTS.json`; 주포 시트 수정 요청은 `WEAPON_DAMAGE_PROMPT.txt`다. 프롬프트 파일과 이미지가 제작 이력을 구성한다.

| 원본 | 생성 결과 ID | 역할 |
|---|---|---|
| body-source.png | exec-a855c07c-9f62-47c4-afb5-09668ba84ac5 | 층별 본체·함교·궤도/바퀴·굴뚝/뒤탑 |
| mechanisms-source.png | exec-d6676223-6c2d-43ec-8a0e-55dfd13e1ccd | 포탑/포신·포드/해치 정상/손상/파괴 |
| weapon-source-v1.png | exec-12931abe-2a23-409f-a743-d28d8d58582e | 첫 주포 시트, 손상 셔터 구분 약함. 보존용 |
| weapon-source.png | exec-847a8d07-5ce9-4926-bcd4-43f1a0395fdd | 수정된 손상 셔터, 현재 내보내기 입력 |

모두2열×4행 투명 원본이다. 크기/알파/해시는 `design/asset_files.csv`. `tools/art/export_fortress.gd`에서 셀·최근접 배율·팔레트·알파·외곽을 정합하고 결정의 분리 잡점을 제거한다. 원본 좌표를 게임 판정으로 사용하지 않는다. 정상/손상 실루엣과 파괴 부착점은 등록 시 정합하며,8장 장갑은 실제 보스 다각형으로 오프라인 분할한다. 게임 연결 전이며 상세한 부품/검수 결과는 `design/FORTRESS_ART.md`를 따른다.

## 뒤편 포대 보정 — 2026-11-04

사용자 피드백으로 양 끝 뒤편 포대를 머리/받침으로 분리했다. 내장 image_gen, `transparent_background=true`, 참조 `body-source.png`와 `concept-v3.png`. 정확한 요청은 `REAR_GUN_PROMPT.txt`, 생성 원본은 `rear-gun-source-v2.png` (`exec-f1c04eaf-55ee-4b78-922e-529612a6fdd9`). 이 원본만2열×1행이며 기존 원본의2열×4행과 구분한다. 원본 비율을 유지해 내보낸 `rear_tower.png`와 `rear_gun.png`를 별도 조립하며, 세로 받침 길이가 머리/포신 비율을 바꾸지 않는다. 원래 일체형은 `body-source.png`에 보존한다. 수정 전 조립도도 `docs/art/fortress-parts-assembly-before-rearfix.png`에 보존한다.


## 뒤편 포대 회전 분리 — 2026-11-05

내장 image_gen, 투명 배경, 참조 `rear-gun-source-v2.png`. 생성 원본 `rear-articulation-source.png` (`exec-92ee82e0-a9ec-46c3-96c3-b296f2a274c6`), 정확한 요청은 `REAR_ARTICULATION_PROMPT.txt`다.2열×1행의 고정 포미/수평 단일 포신을 분리해 원본 비율로 등록했다. 포미는 `rear_gun.png`, 회전 포신은 새 `rear_barrel.png`. 좌우 회전축과 실제 발사는 런타임 상태가 소유한다. 이전 원본은 모두 보존한다. 유압 구조는 기존 `piston.png`의 실린더/로드/끝부품을 코드에서 나누어 쓰며 새 이미지를 생성하지 않았다.
