# 관측자 부품 분리 1차

> 후속: 이 시안의 부품은 [v0.138](../ART_observer_v0138.md)에 게임 연결했다. 마지막 사용자 피드백에 따라 어깨를 줄이고 하체를 용암에 잠기게 했으며, 휴면 직립/활성 전투 준비 자세로 구분했다. 아래 '연결 전' 내용은 시안 당시 이력이다.

2026-11-03. 잔탄 확대(v0.137) 후 1스테이지 아트 작업을 재개했다. 승인된 [전체 실루엣](observer-silhouette-v1.md)의 다음 단위인 **머리·흉갑·코어·어깨 장갑·독립 포대와 상태 구분**을 구체화했다. 아직 관측자 런타임 에셋을 교체한 단계는 아니다.

![부품 분리와 상태 비교](observer-parts-v1.png)

## 이번에 정리한 구조

- 머리는 같은 형태의 휴면/각성 비교다. 제작 시 머리 외장과 눈을 분리해 현재 시선 추적·까딱임·각성 밝기를 보존한다.
- 흉갑과 하트 코어를 분리한다. 시작부터 코어를 장착해 보여 주며 가슴 문·개방 단계를 추가하지 않는다. **청록색 방사 흉갑은 고정 장식이며, 체력에 따라 떨어지는 기존 12개 장갑은 붉은 보석의 바깥 면**이다. 시안의 분할 수를 코드의 장갑 수로 오해하지 않는다.
- 어깨 장갑은 완결된 한 부품, 그 위의 포대는 별도 받침·포가·포신으로 구분한다. 좌우 2기만 유지한다. 정상/손상은 포신이 남고, 파괴 후에는 어두운 받침·짧은 잔해만 남는다.
- 사용자 추가 지시를 반영해 **비파괴 어깨 장갑은 탁한 베이지, 파괴 가능한 포대는 더 밝고 선명한 크림색**으로 조정했다. 붉은 표적 윤곽이나 발광을 상시 추가하지 않는다. 파괴된 포좌는 어둡고 채도가 낮다.
- 배경·비파괴 몸체보다 상호작용 대상이 선명해야 한다는 공통 원칙을 `docs/RULES.md` 2장과 제작 기획서 3장에 기록했다. 새 기능·새 파괴 부위를 만드는 의미는 아니다.

## 게임에 연결할 좌표와 레이어

| 부품 | 현재 코드 기준 | 제작 시 보존할 내용 |
|---|---|---|
| 머리·눈 | 목 `(0,-2380)`, 눈 `(-62,-2605)/(62,-2605)` | 목 기준 기울임·시선 추적·휴면/각성 밝기를 분리 |
| 흉갑·코어 | `HEART_POS=(0,-1790)`, `HEART_S=165`, `HEART_IN=0.58`, `PLATE_N=12` | 코어 빈자리 위에 별도 보석·기존 12면 손상 표시를 배치 |
| 어깨 장갑 | `SHOULDERS=(-470,-2260)/(470,-2260)` | 비파괴 몸체이며 파괴 후에도 남음 |
| 독립 포대 | `cannon_base`, `MUZZLES=(-640,-2470)/(640,-2470)` | 포구·`part_pos`·표적 경로를 유지하며 그림 받침을 위에 배치 |
| 상태 | `part_hp`, `part_alive`, `wake_k`, `cannon_glow` | 현재 상태값을 사용하며 별도 체력·공격 조건을 추가하지 않음 |

첫 투명 부품 정리에서는 공통 4월드 단위/원본 1픽셀을 출발점으로 검토한다. 머리 외장 320×224, 흉갑 320×384 정도의 셀이 후보이며 **아직 등록된 셀·알파·피벗 사양이 아니다**. 셀 크기를 정하기 위해 게임 좌표를 움직이지 않는다. 포구 좌표·목 피벗·코어 중심은 코드에서 읽어 내보내기 메타데이터로 기록한다.

기존 그리기 순서(헤일로→망토·다리→흉갑·코어→팔·방패·어깨포→머리→떠다니는 검→표적 표시)를 유지한다. 헤일로 렌즈 16개, 방패 보라 링, 떠다니는 대검의 예고·요격·쳐냄·코어에 꽂힘은 이후 부품화 대상이며 제거하지 않는다.

## 검토 범위와 다음 제작 단위

시안의 부품 분리, 어깨 위 장착, 파괴 가능한 포대의 상대적 명도, 정상/손상/파괴 차이와 글자를 검토했다. 이 비교표는 투명 런타임 아틀라스나 실제 줌·애니메이션 검증 결과가 아니다. 다음 제작 단위는 이 구성의 투명 부품과 눈·코어 오버레이를 정리하고 기존 피벗에 배치한 1스테이지 렌더 검수다. 방패·대검·헤일로·팔다리는 그다음 단위로 이어간다.

내장 `image_gen`으로 승인된 실루엣을 참조해 생성하고, 사용자 추가 지시에 따라 재질 대비와 손상 표시를 편집했다. 실제 프롬프트:

### 부품 분리

```text
Use case: stylized-concept.
Create ONE modular PART BREAKDOWN AND STATE STUDY BOARD for the Observer boss in the supplied approved silhouette reference. This continues that SAME boss, no redesign. Preserve its chunky warm low-detail pixel art, desaturated teal/navy metal, sparse aged cream edges, horned helmet, exposed heart, dark cloak. The user explicitly requires TWO separate compact turrets sitting ON TOP OF complete shoulder armor, not cannons emerging from inside the shoulder.
This is the next production-planning review, not a finished registered runtime atlas. Landscape composition. Deep navy quiet background, clean cream Korean captions. A grid of 4 clearly separated regions with generous space.
Title exactly "관측자 · 부품 분리 1차".
Region upper left heading "머리 · 휴면 / 각성": two IDENTICAL front-facing helmets side by side, same size and silhouette and pixel alignment, cream two short horns, dark visor. Left has black/off eyes, right has only two small amber eyes. The head is detached from body, no neck/body, no head redesign.
Region upper right heading "흉갑 · 코어는 별도": a broad dark teal front-facing chest housing, neutral dark central socket LEFT EMPTY, plus separated heart-cut ruby core drawn beside it. The heart is a SEPARATE overlay piece, not permanently painted into the chest. Keep a restrained 12-facet feeling in core geometry, no closed chest door, no regular square 3x3 armor. Chest should keep simple broad armor planes; small cream collar accent only, no neon seams, no lights everywhere.
Region lower left heading "어깨 장갑 / 독립 포대": THREE separated coordinated illustrations: (1) complete cream shoulder pauldron alone, shaped as approved; (2) complete low pedestal + compact turret housing and short barrel alone, muzzle forward/up and outward, does not include shoulder armor; (3) small ASSEMBLED side/front view showing turret pedestal RESTING ABOVE the pauldron, clear dark contact shadow/gap, no hole through shoulder. Use a small neutral cream assembly connector arrow in this region only if helpful. The turret in all views is the same low compact unit with dark teal base, cream casing, orange muzzle interior. Avoid bright glow.
Region lower right heading "포대 · 정상 / 손상 / 파괴": three SAME-size matching turret states across a row. Normal: clean muted housing and intact barrel. Damaged: same silhouette and mounting with one broad small crack/scorch patch, barrel remains and no flames. Destroyed: only the low base and short dark broken remnant remain, NO working barrel, no bright muzzle light, shoulder plate beneath remains intact. Consistent lighting and perspective. The housing shell should not look like another shoulder socket.
A narrow bottom assembly strip shows a smaller frontal upper-body assembly ONLY of the same boss (head, torso, heart and BOTH shoulder-top turrets, no shield or sword necessary because excluded from this first batch). The core is visibly present from the start. Avoid illustrative arrows, socket markers or UI on this assembled view.
Footer exactly "부품·상태 검토용 / 게임 적용 전".
All art warm coarse stepped pixel clusters, flat 4-6 broad colors per part, consistent left/top light. No smooth vector panels pretending to be pixel art, no fine texture noise, no tiny rivets, no circuitry, no arrows on weapons, no attack effects, no permanent red target outlines, no cyan outlines, no purple body lights, no new equipment or enemy types. Turret damage states and off/on eye changes must be easy to compare. Do not change boss proportions or make the chest a new circular shield.
```

### 파괴 가능 부위의 재질 대비

```text
Use case: lighting-weather / precise-object-edit. Edit this exact Observer modular parts board to make DESTRUCTIBLE TURRETS visually distinguishable from NON-DESTRUCTIBLE SHOULDER ARMOR, per the user's new global art direction. Preserve the entire composition, title, ALL Korean captions and typography, helmet states, chest/core geometry, all part shapes, barrel lengths and mounting positions, and bottom assembly. Do not redesign anything.
Change ONLY material values of shoulder armor and turrets, consistently in every isolated part, assembly, and normal/damaged/destroyed state.
The intact cream SHOULDER PAULDRONS are non-destructible decorative armor: make them one modest shade darker and slightly less saturated, a muted aged beige/light gray with restrained edge light. Do not remove the cream material identity or turn them dark navy.
The separate DESTRUCTIBLE TURRETS ABOVE them should have slightly brighter pale warm ivory upper faces and clearer warm cream/gold material color than the pauldron below, while maintaining dark teal bases and crisp dark contact separation. This is a modest material-value distinction, NOT a dramatic powerup. No emissive glow, aura, sparkles, special outline, red targeting stroke, arrow, hazard stripes, or new lights. Keep small orange muzzle interiors subdued, not giant orange glowing caps. Add no effects and change no shapes. Normal and damaged turret body should remain recognizable as an interactable target; damaged retains its broad crack. The destroyed state should remain a DARK, DESATURATED EMPTY PEDESTAL/SHORT BROKEN REMNANT, clearly inactive, with no bright cream housing or muzzle left; underlying shoulder remains intact and muted.
In the small bottom assembled upper-body view, both turrets should read slightly brighter than their shoulder armor. Background and body stay unchanged, lower contrast than parts. Preserve the original warm coarse low-detail pixel art and exact text. No extra labels.
```

### 손상 표시 보강

```text
Use case: precise-object-edit. Preserve this entire exact Observer parts board, all typography, layout, palette, geometry, muted NONDESTRUCTIBLE beige shoulder plates, brighter DESTRUCTIBLE cream turret housings, off/on eyes, torso/core and bottom assembled view. Change ONLY the MIDDLE "손상" turret in the LOWER RIGHT state-comparison panel.
Make its DAMAGE clearly visible: ONE coarse dark diagonal cracked/scorched patch crossing the top/front cream housing, approximately 3-4 logical pixels wide, with a slightly chipped outer cream edge. Keep the same intact barrel, low pedestal, same mounting and recognizably functional shape. No new missing barrel, fire, spark, glow, particles or warning outline. The normal turret at left must stay clean; destroyed pedestal at right must stay dark and barrel-less. Damaged state should have obvious broad low-detail damage at thumbnail size but remain brighter than the shoulder plate below it. Do NOT change its silhouette overall, just one crack and scorch patch. Do not touch any other panel, color, part or text.
```
