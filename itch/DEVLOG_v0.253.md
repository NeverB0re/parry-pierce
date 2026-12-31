# Devlog — v0.253 (v0.127 이후 변경점)

> 붙여 넣는 법: itch 대시보드 → *Edit game* → **Devlog** → *Create new post*. 제목과 본문을 붙여 넣고,
> 본문 중간의 `[이미지: ...]` 자리에 `screenshots/` 의 해당 PNG 를 *Insert image* 로 넣는다 (그 줄은 지운다).
> 포스트 종류(Type)는 **Major update**, 태그는 `update`.

---

## English

**Title:** v0.253 — Full pixel-art rework, Stages 6 & 7, purple homing & snipe lasers, Power Core rework, and a 2-stage web demo

A lot has changed since v0.127. Every colossus, bullet, HUD element and menu has been redrawn in one unified pixel-art style. Two new colossi join the route (Core Driller and Steel Bird), the Carrier was rebuilt into a relay battle, every boss's later phase now brings unparryable purple homing bullets and 3-beat purple snipe lasers, and all seven power cores were reworked.

The browser build also changed: as the game grew heavier, later stages started to stutter in browsers, so the web build is now a lightweight **2-stage demo** (Observer and Barrage Fortress). Download the Windows build for all seven colossi at 60fps.

[이미지: 01_title.png]

### Full pixel-art rework and combat feel
- **All seven colossi, every projectile, and the whole UI** now share one pixel grid (720×450 dots at 1440×900) and one palette.
- **Boss hit reactions and 2-stage hit-stop.** Heavy strikes and Reverse Drives compress on impact and release into a visible recoil across all seven bosses, with separate audio and visuals for **Parry Crush** vs **Sync Cleave**.
- **3-beat sniper parries.** Gold snipers now lock onto you with a shrinking reticle: two flashes at an even pace, then parry on the third beat right as the shot fires.
- **Residue energy.** Five perfect parries or perfect evades in a row without taking a hit now restore one shield cell (shown as the five cyan diamonds beside your lives).
- **Intuitive S-Rank grading.** The victory screen now grades **Survival** (hits taken), **Speed** (clear time), and **Style** (combat score per second) individually (`S / A / B / C`), so it's clear why you got your rank.

[이미지: 02_observer_greatsword.png]

### Two new colossi (Stages 6 & 7)

#### Stage 6: The Core Driller
- The entire ceiling is the boss. It shudders and **jolts downward** toward the lava, shrinking the arena until its central drill plunges into the magma.
- Four **radiators** sit recessed into the hull. Breaking one vents exhaust that pushes the whole structure back up.
- Its main laser **divides the arena in two** down the middle while homing lava geysers and snipers fire into your half. Its **suction bore** pulls you under the drill so you have to intercept the downward plunge up close.
- Break all four radiators to **seize the drill** and stop the ceiling for good — then break the overheated drill shell during its fury phase to expose the core.

[이미지: 07_reactor_core_driller.png]

#### Stage 7: The Steel Bird
- A winged dreadnought that roams the upper arena with two lower power cells and two destructible **shoulder pods** (breaking a shoulder pod shocks the boss and silences its snipes and missiles).
- Fires mirrored barrages, homing **purple feathers**, crossing purple beams, 3-beat purple snipe lasers, and chained dive-bomb intercepts.
- Once its chest core is worn down, it flees upward into a **high-speed vertical chase** through burning wakes, sweeping beams, and giant shells that you parry straight into its back and core.

[이미지: 08_steel_bird.png]

### Purple homing bullets & 3-beat purple snipe lasers
- **Purple homing bullets** are glowing violet diamonds that curve toward your ship and cannot be parried. Graze one at the start of a dash to **absorb** it and trigger **Sync** (2× next strike).
- **3-beat purple snipe lasers** track you right up to the moment they fire, so simply moving won't dodge them. Dash on the third beat to absorb the beam and earn **Full Sync** (4× next strike).
- **Perfect Evade Sync is now dedicated to purple attacks** — orange small bullets and gold shots still pass safely during dash invulnerability, without cluttering your screen with sync cues.
- **Live tutorials** now pause and pop up the first time purple homing bullets (Stage 2 Phase 2) and 3-beat purple snipe lasers (Stage 3 Core Phase) appear, and both can be replayed under *Esc → How to Play*.

[이미지: 04_kraken_purple_snipe.png]

### Boss updates (Stages 2–5)
- **Barrage Fortress (Stage 2):** The closed central shutter is now pass-through instead of blocking the middle of the arena, small-bullet density was eased by ~20%, and Phase 2 opens with purple homing volleys.
- **Kraken (Stage 3):** Core phase opens with a 1-shot 3-beat purple snipe laser and adds tentacle purple homing volleys.
- **Barrier Satellite (Stage 4):** Rebuilt with three spinning pixel-art weapon rings and a hexagonal shield; Phase 2 opens with a 2-shot purple snipe laser and orbital purple homing spreads.
- **Carrier (Stage 5):** Rebuilt as a steel-whale carrier with a **relay fight** — one squadron steps forward at a time (Gun, Rush, Veil) before a three-leader finale. Rush squad now aligns into a single thick warning corridor (auto-aiming the leader) or surrounds from three directions, Veil squad fires 2-shot purple snipe lasers and purple volleys, and all three squadrons share a balanced 2-beat signature cadence.

[이미지: 06_carrier_squadrons.png]

### Power Core rework (7 cores · 2 slots)
Every colossus now grants a distinct power core, and clearing Stage 4 unlocks a **second core slot** so you can combine builds:
1. **Breakthrough Core** *(Observer)* — Dash-Parry grants unlimited Reverse Drive range and sends the parried shot back.
2. **Reflect Core** *(Barrage Fortress)* — Reverse Drive reflects nearby bullets toward the target (wider range & higher cap on PERFECT Drive).
3. **Assault Core** *(Kraken)* — Charge Strikes and intercepts trigger a follow-up shockwave; chained intercepts hit harder.
4. **Sync Core** *(Barrier Satellite)* — Sync lasts longer and synced hits clear nearby small bullets.
5. **Wingman Core** *(Carrier)* — A wingman orbits you continuously in combat; PERFECT Parry empowers its fire.
6. **Thermal Core** *(Core Driller)* — At full shields and full residue energy, your next heavy strike triggers a thermal blast that burns nearby small bullets and adds damage.
7. **Gale Core** *(Steel Bird)* — Heavy strikes push nearby small bullets away; Drives and intercepts speed up your next Charge.

[이미지: 10_power_cores.png]

### Web 2-stage demo vs Windows build
- The **Web (HTML5)** build is now a lightweight **2-stage demo** (Stages 1–2, ~15.8 MB) so it loads quickly and runs smoothly in the browser.
- The **Windows** download includes all **7 colossi**, all **7 power cores**, and locked 60fps performance.

Thanks for playing! This is the biggest update Parry Pierce has had so far — tell me how the new bosses, purple attacks, and 2-core builds feel.

---

## 한국어

**제목:** v0.253 — 전 보스 도트 리워크, 6·7스테이지 추가, 보라 유도탄·저격 광선, 코어 리워크 2.0, 웹 2스테이지 데모

v0.127 이후 아주 많은 것이 바뀌었습니다. 일곱 콜로서스 전체와 탄막·HUD·메뉴를 하나의 통일된 도트 규격으로 다시 그렸고, 새 보스 둘(지핵 굴착기·강철 새)이 합류했습니다. 모함은 편대 차륜전으로 개편했고, 모든 보스의 후반 페이즈에 보라 유도탄과 3박자 저격 보라 광선을 도입했으며, 동력 코어 일곱 종도 전면 재설계했습니다.

브라우저판도 바뀌었습니다. 콘텐츠가 늘면서 후반 보스가 웹 환경에서 버거워졌기 때문에, 웹판은 가볍게 즐길 수 있는 **1~2스테이지 데모**(관측자·탄막 요새)로 줄였습니다. 전체 일곱 보스와 쾌적한 60fps 플레이는 Windows 다운로드판에서 즐겨 주세요.

[이미지: 01_title.png]

### 통일 도트 리워크와 타격감
- **일곱 콜로서스, 모든 탄, UI 전체**가 하나의 도트 규격(1440×900 기준 720×450칸)과 공용 팔레트를 씁니다.
- **보스 피격 리액션과 2단 히트스톱.** 강한 일격이 박히면 잠시 압축 떨림을 거친 뒤 묵직한 반동으로 터지며, **패리 분쇄**와 **동조 절단**의 타격음·연출을 서로 다르게 분리했습니다.
- **3박자 저격 패리.** 금탄 저격은 줄어드는 조준경이 두 번 번쩍인 뒤 세 번째 박자, 발사음과 동시에 패리해 받아칩니다.
- **잔류 에너지.** 피격 없이 퍼펙트 패리·퍼펙트 회피를 다섯 번 연속 성공하면 실드 셀 한 칸이 회복됩니다(목숨 옆 청록 마름모 다섯 칸).
- **직관 S랭크 시스템.** 결과창에서 **생존(피격)·속도(시간)·기교(초당 전투 점수)** 세 축의 등급(`S / A / B / C`)을 각각 보여 주어 왜 그 등급을 받았는지 바로 알 수 있습니다.

[이미지: 02_observer_greatsword.png]

### 새 콜로서스 둘 (6·7스테이지)

#### 6스테이지: 지핵 굴착기
- 천장 전체가 보스입니다. 몸이 부르르 떨다 **한 단씩 용암으로 덜컹 내려앉으며** 전장을 좁혀 옵니다.
- 선체에 박힌 **방열판 네 장** 중 하나를 부수면 비상 배기로 몸통이 크게 밀려 올라갑니다.
- 중앙 **양분 광선**이 전장을 둘로 가르는 동안 용암 유도탄과 저격이 날아오고, **흡입 굴착**은 드릴 아래로 기체를 끌어들여 근접 요격을 요구합니다.
- 방열판 넷을 다 부수면 **드릴이 멎으며 하강이 멈추고**, 발악 페이즈 동안 달아오른 드릴 껍질을 깨뜨리면 노심이 열립니다.

[이미지: 07_reactor_core_driller.png]

#### 7스테이지: 강철 새
- 상공을 누비는 거대 날개 병기입니다. 하단 동력셀 둘과 파괴할 수 있는 **어깨 포대 둘**(부수면 고정 충격 피해 + 저격·미사일 봉쇄)을 지녔습니다.
- 대칭 탄막, **보라 깃털 유도탄**, 교차 광선, 3박자 저격 보라 광선, 연속 급강하 요격이 몰아칩니다.
- 가슴 코어를 깎아 내리면 위로 도주하며, 불타는 항적과 횡단 광선을 뚫고 거대 금탄을 받아쳐 꿰뚫는 **고속 상공 추격전**이 이어집니다.

[이미지: 08_steel_bird.png]

### 보라 유도탄 & 3박자 저격 보라 광선
- **보라 유도탄**은 기체 쪽으로 휘어 날아오는 패리 불가 마름모 탄입니다. 돌진 초반 무적으로 스치듯 피하면 **탄을 흡수하고 동조**(다음 일격 2배)를 얻습니다.
- **3박자 저격 보라 광선**은 발사 직전까지 조준이 따라와 단순 이동으로는 피할 수 없습니다. 세 번째 박자에 맞춰 돌진하면 광선을 흡수하고 **완전 동조**(다음 일격 4배)를 얻습니다.
- **퍼펙트 회피 동조는 이제 보라 공격 전용**입니다. 잔탄·금탄은 돌진 무적으로 통과만 하며, 동조 알림이 불필요하게 울리지 않습니다.
- 보라 유도탄(2스테이지 2P)과 보라 저격 광선(3스테이지 코어 페이즈)이 **처음 나올 때 자동으로 멈추며 튜토리얼 창**이 뜹니다. *Esc → 조작법*에서 언제든 다시 볼 수 있습니다.

[이미지: 04_kraken_purple_snipe.png]

### 기존 보스 개편 (2~5스테이지)
- **탄막 요새 (2스테이지):** 닫힌 중앙 주포문이 이제 길을 막지 않고 그대로 통과되며, 잔탄 밀도를 약 20% 낮추고 2페이즈에 보라 유도탄 포격을 더했습니다.
- **크라켄 (3스테이지):** 코어 페이즈 진입 첫 공격으로 외눈 3박자 저격 보라 광선 1발이 나오고, 촉수 끝 보라 유도탄 산개가 추가되었습니다.
- **결계 위성 (4스테이지):** 입체로 도는 3겹 도트 궤도 고리와 육각 벌집 결계로 새로 그렸습니다. 2페이즈에 2연발 저격 보라 광선과 궤도 보라 유도탄이 해금됩니다.
- **모함 (5스테이지):** 강철 고래 모함과 **편대 차륜전**(탄막 → 돌격 → 결계 → 편대장 셋 결승)으로 개편했습니다. 돌격 편대는 굵은 한 줄 통합 예고(대장기 자동 조준)와 3방향 포위 돌격으로 다듬었고, 결계 편대는 2연발 저격 보라 광선과 보라 유도탄을 씁니다.

[이미지: 06_carrier_squadrons.png]

### 동력 코어 리워크 (7종 · 2칸 장착)
보스마다 개성 있는 전용 코어를 얻고, 4스테이지를 깨면 **2번째 장착 칸**이 열려 조합을 짤 수 있습니다.
1. **돌파 코어** *(관측자)* — 돌진패리 시 리버스 드라이브 사거리 무제한 + 막은 탄 반사.
2. **반사 코어** *(탄막 요새)* — 리버스 드라이브 중 주변 탄 반사 (PERFECT 시 범위·개수 증가).
3. **강습 코어** *(크라켄)* — 차지 강습·요격 적중 시 2단 충격파, 연속 요격할수록 피해 증가.
4. **동조 코어** *(결계 위성)* — 동조 유지 시간 연장 + 동조 적중 시 주변 잔탄 소거.
5. **호위기 코어** *(모함)* — 전투 중 호위기 상시 지원 사격, PERFECT 패리 시 강화 사격.
6. **축열 코어** *(지핵 굴착기)* — 풀 실드 + 잔류 에너지 만충 시 열파 폭발로 잔탄 소각 + 추가 피해.
7. **질풍 코어** *(강철 새)* — 강한 일격 적중 시 주변 잔탄 밀어내기 + 드라이브·요격 후 빠른 차지.

[이미지: 10_power_cores.png]

### 웹 2스테이지 데모와 Windows판
- **웹(HTML5)** 판은 브라우저에서 빠르게 열리고 끊기지 않도록 **1~2스테이지 데모**(약 15.8 MB)로 구성했습니다.
- **Windows** 다운로드판은 **일곱 보스 전체**와 **코어 일곱 종**, 쾌적한 60fps 플레이를 담았습니다.

플레이해 주셔서 고맙습니다! 지금까지 중 가장 큰 업데이트입니다. 새 보스들과 보라 패턴, 2코어 조합이 어땠는지 알려 주세요.
