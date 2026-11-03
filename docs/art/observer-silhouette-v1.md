# 관측자 전체 실루엣 1차 시안

2026-11-03. 추천 작업 순서 진행 승인 후 제작한 **보스 형태 검토용 시안**이다. 관측자 런타임 아트·판정·좌표는 아직 변경하지 않았다.

![관측자 전체 실루엣](observer-silhouette-v1.png)

## 확정 지시와 제안의 구분

사용자가 승인한 기존 전투 방향의 남청·청록 금속과 크림 가장자리, 헤일로 기사·큰 방패·떠다니는 대검·노출 하트 코어를 구체화했다. **최신 사용자 지시: 포는 어깨 속에서 나오지 않고 어깨 장갑 위에 올려진 포대여야 한다.** 따라서 완결된 어깨 장갑 위에 낮은 회전 받침, 포가·포신이 따로 보이도록 수정했다. 본체와 우하단 상세에 같은 배치를 반영했다.

나머지 전신 비율·장갑 면·머리와 망토의 구체적인 생김새는 이 시안에서 제안하는 내용이다. 휴면의 꺼진 눈과 각성의 작은 황색 눈을 비교했다. 배경 기둥은 대비 참고용이며 환경 에셋을 완성한 결과가 아니다.

## 게임 연결 시 지킬 구조

- 어깨포는 좌우 2기이며 파괴 가능한 외부 시스템이다. 장갑 위의 독립 포대 형태로 부품을 분리한다. 새 포대 형상에 맞춰 발사점·표적 피벗의 그림 좌표를 정리하되, 그림 때문에 기존 판정·발사 경로를 임의로 바꾸지 않는다.
- 가슴 코어는 시작부터 보인다. 가슴 문을 새로 만들지 않는다. 실제 현재 코드 `observer.gd`의 코어 바깥 면은 **12개(PLATE_N=12)**다. 예전 기획서의 3×3 장갑 표현보다 현재 코드를 기준으로 부품화한다. 이 생성 시안은 장갑 조각 수·렌즈 수·픽셀 피벗이 등록된 최종 제작 도면이 아니다.
- 헤일로 렌즈는 실제 코드의 16개를 유지한다. 각 노드·곡선 구간의 배치는 실제 좌표와 맞춘다.
- 오른손은 빈손으로 대검을 조종하며, 대검은 손에 쥐지 않고 따로 떠 있다. 왼손의 큰 탑 방패는 보라 동심원을 발생시킨다.
- 체력·공략은 코어·어깨포와 기존 공격을 따른다. 새 부위·무기·공격을 추가하지 않는다.
- 평상시 보스 전체에 붉은 표적 윤곽이나 진홍 근접 예고를 그리지 않는다. 보스 표면은 탄과 플레이어보다 낮은 명도·채도로 맞춘다.

다음 제작 단위는 머리·흉갑·코어와 어깨 장갑/독립 포대의 분리, 방패·대검·헤일로의 피벗·레이어 정리다. 대표 배경과 실제 카메라 구도에서 함께 맞춰야 한다. 이 그림은 전체가 보이는 개념도여서 실제 줌·전투 시인성의 검증 결과가 아니다.

후속 진행: [부품 분리 1차](observer-parts-v1.md). 사용자 추가 지시인 상호작용·파괴 가능 부위의 명도/채도 차이를 적용해 포대와 비파괴 어깨 장갑도 구분했다. 보스 런타임 연결 전이다.

## 제작 도구와 프롬프트

내장 `image_gen` 사용. 기존 승인 이미지 `observer-gameplay-direction-v1.png`는 정체성·그림체 참고, `player-v0133-combat.png`는 원형의 부품·구도 참고였다. 이후 어깨 위 포대로 편집하고 상세 설명 두 곳을 짧은 한국어로 정리했다.

### 최초 제작

```text
Use case: stylized-concept. Create ONE coherent first whole-body silhouette design board for the OBSERVER boss of Parry Pierce. Image1 is the USER-APPROVED warm pixel art gameplay direction, preserve this identity. Image2 is the prototype runtime composition and anatomy reference only; do not copy its smooth vector rendering. This is DESIGN REVIEW ONLY, not runtime art. Do not invent a different boss or alternate equipment. No A/B/C redesign variants.
Landscape navy concept board, title in Korean exactly "관측자 · 전체 실루엣 1차 시안". Warm simple coarse pixel art, large stepped contours, four to six broad material shades, no fine texture noise, no tiny rivets.
Left roughly 70%: one FULL BODY ancient autonomous knight-machine standing above a modest dark industrial plinth. Show head, feet, arms and entire circular halo with generous margins. Large broad dark desaturated teal/navy chest armor, a few aged cream shoulder and edge panels, short pale horn-like helmet tips as in approved reference, small narrow amber eye slit in a dark faceplate, dark cloak behind body. Small paired shoulder cannons, clearly TWO and only these are destructible outer systems. A large red/amber faceted HEART CUT CORE is visibly exposed in a chest socket FROM THE START, surrounded by twelve broad dark armor facets rather than a closed chest door. Core should read clearly but not blanket the whole chest with glow.
Behind head: ONE broad circular segmented halo with SIXTEEN simple lens nodes, all muted when idle. The halo is an emission ring, not decorative purple lighting. Along body LEFT: large tall tower shield gripped by left hand, dim muted VIOLET central crystal (unparryable ring emitter). Along body RIGHT: ONE huge straight broad greatsword FLOATING separately in the air, point DOWN at rest, with a clear visible gap from the empty controlling right hand. Sword must NOT be held. Blade is plain aged cream/steel, dark inset, no red warning lines or purple blade at idle. Sword about half to two-thirds of body height, shield covers side from shoulder to shin. Keep distinctive scale and clear body/weapon/halo silhouette. NO new drones, extra guns, wings, tentacles or background missiles.
Right roughly 30%: three simple closeup studies of THE SAME design: "휴면 / 각성" head pair with dim/off eyes versus small amber eyes, "노출된 하트 코어" heart socket with broad faceted armor, "부품과 색 분리" small shield crystal and shoulder muzzle showing muted violet shield versus amber muzzle. These are illustrations of states, not new variants. Tiny cream interceptor near the giant's shin solely for scale, same simple slim swept-wing craft as reference, no new player redesign.
Small footer exactly "보스·배경 제작 기준 검토용 · 게임 적용 전". Background: flat low-contrast navy with only faint far industrial columns at edges, no lava spectacle, no starfields or busy machinery. Colors: #172B3A deepest edge, #2C4654 shaded metal, #63858A teal midtone, sparse #F1DEB6 cream edges, muted brick-red heart facets, small amber lights. Keep most boss surface medium/dark so gold bullets and player effects will remain brighter. No permanent red target outline. No red hatching or attack telegraphs in this idle silhouette study. Soft welcoming chunky sci-fi pixel style but colossal weight and aged military-machine presence.
```

### 사용자 피드백: 어깨 위 포대

```text
Use case: precise-object-edit. Edit ONLY the shoulder cannon mounting on this exact Observer silhouette board. Preserve title, all typography, full boss proportions, heart core, helmet, halo, tower shield, floating sword, hands, cloak, legs, palette, board layout and player scale icon.
The user says the cannons emerging from INSIDE the shoulders look awkward. Replace BOTH with CLEARLY SEPARATE TURRETS MOUNTED ON TOP OF THE SHOULDER ARMOR. Each shoulder pauldron is a complete continuous armored cap. Above its upper surface sits a visible low dark teal rectangular/round swivel pedestal and a compact cream/teal gun housing, then a short cream cylindrical barrel pointing slightly upward and outward. The base RESTS ON TOP of the shoulder armor; the barrel DOES NOT penetrate the armor, does not come out of a shoulder socket, and no circular hole surrounds the barrel in the shoulder. Make a small clear shadow/gap between gun housing and underlying pauldron so the mounting reads at small scale. Two turrets total, one above each shoulder. Keep them compact and low-detail, 4-6 flat pixel colors, warm small orange muzzle interior, no glowing effects.
Apply the SAME mounting design consistently in the large central figure and the lower-right shoulder cannon detail. That detail should visibly show gun pedestal on top of a separate pauldron. If shoulder edges appear in other closeups, keep them consistent. Do not add new guns, extra equipment, rails, recoil tubes, firing effects, rivets or text. Change nothing else.
```

### 상세 설명 정리

```text
Use case: text-localization / precise-object-edit. Preserve this entire image EXACTLY: boss, top-mounted shoulder turrets, layout, colors, all other labels, all artwork. Change ONLY the two small captions at the very bottom of the bottom-right detail panel. Replace the caption below the shield with exactly "타워 실드 · 보라 링". Replace the caption below the shoulder turret with exactly "어깨 위 포대 · 좌우 2기". These short neutral Korean captions must be clean and readable. Do not mention parryable or un-parryable in these captions. Do not change any other part of the image.
```
