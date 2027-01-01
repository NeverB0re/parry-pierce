# Devlog — v0.258 (v0.254 이후 변경점)

> 붙여 넣는 법: itch 대시보드 → *Edit game* → **Devlog** → *Create new post*. 제목과 본문을 붙여 넣고,
> 본문 중간의 `[이미지: ...]` 자리에 최신 스크린샷 PNG 를 *Insert image* 로 넣는다 (그 줄은 지운다).
> 포스트 종류(Type)는 **Major update**, 태그는 `update`.

---

## English

**Title:** v0.258 — Pixel-art biome backgrounds, visual depth overhaul, wider arenas, geometric danmaku rework, and readable snipers

This update focuses on combat readability, visual atmosphere, and the feel of bullet patterns from Stage 1 all the way through Stage 7. Every stage now has its own pixel-art backdrop, arenas are wider, boss silhouettes sit cleanly behind active targets and bullets, and scattered small-bullet sprays have been rebuilt into continuous geometric patterns with tighter difficulty-scaled pacing.

[이미지: devlog_01_bird_storm.png]

### Four pixel-art biome backgrounds & visual depth hierarchy
- **Prototype vector backdrops are gone.** Every route zone now uses a dedicated outlineless, low-contrast pixel-art background with Bayer dithering and subtle parallax so bullets and weak points always read first:
  - **Foundry Ruins** *(Stages 1–3, per-stage atmospheric tint)* — cathedral arches, distant dim magma falls, and scale-cue towers.
  - **Orbital Space** *(Stages 4–5)* — dithered nebula, blue planet horizon, and broken orbital rings.
  - **Subterranean Shaft** *(Stage 6)* — vertical coolant pipes, catwalks, and geothermal louver slits.
  - **Twilight Storm** *(Stage 7)* — layered storm cumulonimbus cloud sea and distant lightning spires.
- **Foreground vs. midground separation across all 7 colossi.** Passive boss hulls are subtly recessed behind active weak points, projectiles, and attack telegraphs while keeping their heavy dark-iron outlines and menace intact. Steel Bird's 14 wing barrels/shoulder pods and Kraken's joint highlights were also cleaned up for sharper mid-fight legibility.

[이미지: devlog_02_fortress_overload.png]

### Wider arenas & Carrier giant beam consistency
- **Arena width expanded from 2300px to 2900px (`±1450`)** across Stages 1–5 and 7, giving more room to read patterns and curve around colossi. Stage 6 (*Core Driller*) intentionally keeps its tighter `±1150` subterranean shaft to preserve the crushing-ceiling pressure.
- **Open proximity borders.** Side walls now glow gently only when you fly near the arena edge instead of boxing in the sky, and projectile bounds were extended to match the wider field.
- **Carrier giant purple cannon beam unified.** Just like every other purple beam in the game, dashing through the Carrier's giant main cannon on timing now triggers **Full Sync (4×)** and dissolves the beam.

### Continuous geometric danmaku & tighter pacing
- **Structured bullet geometry instead of scattered noise.** Random jitter and dual-speed smearing have been replaced with readable, continuous geometric formations while keeping gold parry fuel and purple sync cadence intact:
  - **Steel Bird:** 4-arm continuous twin ribbon spirals (`Phase 2`) and dual-crossing V-feather curtains (`Phase 1`).
  - **Barrage Fortress:** 6-petal rotating lotus mandalas (`Reactor Overload`) and symmetric lotus-petal core bursts (`Big Gun`, zero random angle/speed scatter).
  - **Shared Fans (Stages 1, 2, 6):** V-chevron spearhead formations with the parryable gold bolt leading right at the tip.
  - **Kraken:** 4-lobe continuous abyssal flower waves with the four gold bolts aligned to the crests, plus V-chevron tentacle sweeps.
  - **Barrier Satellite / Carrier / Core Driller:** 6-petal hex rings, 8-point flak starbursts, and crisp weaving wedge grids.
- **Difficulty-scaled pacing & fairness guards.** Trimmed unnecessary empty-field waits along the Stage 1 → 7 curve (keeping Observer approachable for newcomers while eliminating long dead-air gaps on Fortress, Kraken, Core Driller, and Steel Bird), and added phase-transition guards so debut purple attacks never overlap an active gold snipe or press.

[이미지: devlog_03_kraken_ring.png]

### Sniper readability & beginner polish (v0.255–v0.256)
- **Gold sniper sightlines** are now bright, outlineless dashed laser sights so new players no longer mistake them for an incoming laser beam attack (while purple snipe lasers keep their solid violet warning line).
- **Clearer 3-beat timing on both gold and purple snipers:** slightly more forgiving `0.42s` beat cadence, an outer reticle preview right before Beat 1, and a crisp inner target ring showing the exact parry/evade moment without cluttered icons above the reticle.
- **Softer Charge Strike hover & narrower regular auto-aim cone** (intercept auto-aim stays at 100%) so Dash feels naturally distinct from Charge.

Thanks for playing and sending feedback! Both the **Windows full build (all 7 colossi)** and the **Web 2-stage demo (Stages 1–2)** are updated to `v0.258`.

---

## 한국어

**제목:** v0.258 — 4구역 도트 배경, 시각적 위계 개편, 전장 폭 확장, 기하학 탄막 리워크 & 저격 시인성 개선

이번 업데이트는 1스테이지부터 7스테이지까지 전투 가독성, 무대 분위기, 탄막의 조형미와 템포를 전반적으로 끌어올리는 데 집중했습니다. 프로토타입 벡터 배경을 4구역 전용 도트 배경으로 교체했고, 전장을 넓혔으며, 무질서하게 흩어지던 잔탄 패턴들을 연속 기하학 탄막으로 재설계했습니다.

[이미지: devlog_01_bird_storm.png]

### 4구역 저대비 도트 배경 & 시각적 위계 분리
- **프로토타입 배경을 4구역 전용 도트 배경으로 전면 교체했습니다.** 검은 외곽선 없는 저대비 Bayer 디더링과 미세 패럴랙스로 탄막과 약점이 항상 가장 먼저 눈에 띄도록 설계했습니다:
  - **폐허 용광로** *(1~3스테이지, 스테이지별 색조 변주)* — 거대 아치와 먼 용암 폭포, 스케일 기준 탑.
  - **궤도 우주** *(4~5스테이지)* — 디더 성운, 푸른 행성 곡면, 부서진 궤도 고리.
  - **지핵 수직갱** *(6스테이지)* — 수직 냉각 파이프와 정비 통로, 지열 환기창.
  - **폭풍권 적란운** *(7스테이지)* — 겹겹이 쌓인 황혼 폭풍 구름바다와 먼 피뢰탑.
- **전 7보스 중경·전경 깊이 분리.** 보스의 중후한 검은 외곽선과 위압감은 유지하면서 비표적 선체를 살짝 뒤로 물려 약점·탄막·예고가 또렷하게 드러나도록 조정했고, 강철 새의 14포신·어깨포와 크라켄 관절의 시각 노이즈를 정리했습니다.

[이미지: devlog_02_fortress_overload.png]

### 전장 폭 확장 & 모함 거대 빔 규칙 통일
- **1~5·7스테이지 전장 폭을 `2300px → 2900px(±1450)`으로 확장했습니다.** 넓은 공간에서 탄막을 읽고 기동할 여유가 생겼으며, 6스테이지(*지핵 굴착기*)는 좁아지는 수직갱의 압박감을 살리기 위해 기존 `±1150`을 유지합니다.
- **개방형 근접 경계.** 좌우 벽을 꽉 막은 선 대신 가장자리에 가까이 갈 때만 은은히 빛나는 경계로 바꾸고, 탄 소멸 경계(`KILL_X`)도 넓어진 전장에 맞춰 확장했습니다.
- **모함 거대 보라 주포 빔 통일.** 다른 모든 보라 광선과 똑같이, 모함의 거대 주포 빔도 타이밍 맞춰 돌진 회피하면 **완전 동조(4배)**와 함께 광선이 소멸합니다.

### 연속 기하학 탄막 리워크 & 난이도 커브 템포
- **무질서한 산란 대신 질서와 형상이 느껴지는 연속 탄막으로 개편했습니다.** 금탄(패리 연료)과 보라탄(동조 연료)의 수량·박자는 그대로 유지합니다:
  - **강철 새:** 4줄기 연속 쌍둥이 리본 나선(`2P`)과 화면 중앙·외곽을 동시에 수놓는 양갈래 교차 V-깃털 커튼(`1P`).
  - **탄막 요새:** 6엽 연속 회전 연꽃 만다라(`반응로 폭주`)와 난수를 제거한 대칭 연꽃잎 호(`코어 포대`).
  - **공용 부채 (1·2·6스테이지):** 패리 대상 금탄이 최선단에 서는 V자 화살촉 대형.
  - **크라켄:** 금탄 4발이 꼭짓점을 이끄는 4엽 연속 해성 파동 고리와 V자 촉수 물결.
  - **결계 위성 · 모함 · 지핵 굴착기:** 6엽 육각 고리, 8각 대공 화관, 엉킴 없이 교차 하강하는 4발 쐐기 격자.
- **난이도 커브별 템포 압축 & 공정성 가드.** 1스테이지 관측자의 입문 여유는 살리면서 후반부로 갈수록 불필요한 빈 필드 대기를 줄여(크라켄·요새·굴착기·강철 새의 긴 공백 해소) 전투 몰입도를 높였고, 페이즈 전환 첫 보라 패턴이 진행 중인 금탄 저격·프레스와 동시에 겹치지 않도록 가드를 추가했습니다.

[이미지: devlog_03_kraken_ring.png]

### 저격 시인성 & 초보 조작 보완 (v0.255~v0.256)
- **금탄 저격 조준선**을 공격 레이저로 오해하지 않도록 외곽선 없는 선명한 금빛 점선 레이저 사이트로 교체했습니다 (보라 저격 광선은 가는 보라 실선 유지).
- **금탄·보라 저격 공통 3박자 타이밍 보강:** 박자를 `0.42초`로 살짝 여유 있게 조정하고, 1박 전 바깥 조준경 사전 예고와 안쪽 기준 원을 더해 소리와 눈 모두로 정확한 패리/회피 순간을 읽을 수 있습니다.
- **차지 강습 공중 정지 완화 및 일반 표적 오토에임 각 축소**(요격 오토에임은 100% 유지)로 회피용 돌진과 차지 강습의 역할을 더 자연스럽게 분리했습니다.

플레이해 주시고 피드백 보내 주셔서 고맙습니다! **Windows 전체판(7보스)**과 **웹 2스테이지 데모(1~2스테이지)** 모두 `v0.258`로 업데이트되었습니다.
