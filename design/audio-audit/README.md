# ParryPierce v0.166 사운드 검토

현재 게임 소스를 기준으로 효과음 33개를 Godot에서 그대로 추출했다. 새 후보 15개는 비교용 폴더에 분리했다. 기존 음원과 게임 재생 코드는 보존했다. 적용 승인 상태는 후보 전부 **미승인**이다. 스킬은 프로젝트 경로에만 추가했고 기존 Superpowers, Godot MCP 설정과 애드온을 보존했다.

## 비교 파일

- [플레이어 A/B WAV](player-ab.wav) · [보스 A/B WAV](boss-ab.wav). 각 묶음은 현재음 → 후보 A → 후보 B(패리만) 순이다. 같은 사건 안에서는 처음 80ms의 RMS를 맞추고, 가장 피크가 큰 테이크에 맞춰 안전 여유를 줬다. 건식 효과음 비교이며, 승인 후 실제 게임에서 후보 게인을 따로 정해야 한다.
- [현재 화면 12컷](evidence/frames.jpg) · [현재 SFX 버스](evidence/sfx.wav) · [현재 Master 믹스](evidence/mix.wav). 스크립트가 기존 입력·충돌 처리와 피드백 콜백을 정해진 상태에서 호출했다. 조작 전 과정을 녹화한 플레이 영상은 아니다.
- [개별 계측 JSON](metrics.json) · [시점과 재생 게인](timing.json) · [청취 파일 타임코드](ab-index.json). 기존 건식 음원은 [current](current/), 새 후보는 [candidates](candidates/)에 있다.

| 청취 파일 | 현재음 시작 → 이후 같은 묶음의 후보 |
|---|---|
| player-ab | 0.00초 금탄 패리 · 2.73초 PERFECT 패리 · 5.46초 일반 돌진 · 7.37초 퍼펙트 회피 · 9.28초 차지 충각 · 11.19초 리버스 적중 · 13.10초 PERFECT 리버스 적중 · 15.01초 피격 |
| boss-ab | 0.00초 저격 예고 · 1.91초 저격 발사 · 3.82초 근접 예고 · 5.73초 요새 주포 · 7.64초 보라 광선 |


## 현재 효과음의 목적과 실제 파형

표의 상승 시간은 Earshot의 5ms RMS 포락선에서 측정한 첫 사건의 상승 시간이다. 중심은 전체 파형의 스펙트럼 에너지 중심으로, 음정과는 다른 값이다. 수치는 게임 게인 적용 전 건식 원본이다. 효과가 겹치는 상황은 아래 실측 표와 함께 봐야 한다.

| 계열 | 큐 | 언제, 무엇을 알리는가 | 현재 신호 | 길이 / 상승 / 중심 |
|---|---|---|---|---|
| 패리 | [parry](current/parry.wav) | 금탄이 패리 반경에 걸린 틱, 돌진 패리에서도 사용 | 비정수 금속 배음과 계단식 잡음 | 150ms / 2ms / 1,627Hz |
| 패리 | [parry_weight](current/parry_weight.wav) | PERFECT 접촉에서 parry와 동시 | 하강하는 저역 몸통 | 230ms / 3ms / 102Hz |
| 패리 | [parry_minor](current/parry_minor.wav) | 잔탄 흡수 및 반사 코어의 반사 확인 | 매우 짧은 하강 스윕, 호출 단계 −12/−6dB | 58ms / 3ms / 1,115Hz |
| 회피·이동 | [dash](current/dash.wav) | 일반 돌진 시작, 돌진 패리 겹층 | 상승 스윕, 중반에 최대 | 150ms / 58ms / 702Hz |
| 회피·이동 | [dash_big](current/dash_big.wav) | 차지·출격·적 휘두르기 시작 | 긴 상승 스윕을 서로 다른 사건에 공유 | 270ms / 99ms / 893Hz |
| 회피·이동 | [sync](current/sync.wav) | 퍼펙트 회피 성립, 완전 동조, 동조 적중 | 상승 음계, 강한 동조에 perfect 추가 | 420ms / 2ms / 2,744Hz |
| 회피·이동 | [drive_launch](current/drive_launch.wav) | 패리 조준을 풀고 리버스 드라이브가 출발 | 상승 스윕, 적중보다 완만한 상승 | 220ms / 83ms / 1,070Hz |
| 회피·이동 | [charged](current/charged.wav) | 차지 완료 링과 동시 | 두 음, 접촉 없이 준비 완료 전달 | 180ms / 2ms / 1,317Hz |
| 충각·요격 | [hit_light](current/hit_light.wav) | 일반 돌진 적중, 일부 반사 적중 | 짧은 전자 클릭과 중저역, 40ms 내 반복 제한 | 105ms / 0ms / 462Hz |
| 충각·요격 | [hit_charge](current/hit_charge.wav) | 차지 적중, 요격의 보조층 | 짧은 접촉과 하강 몸통 | 240ms / 1ms / 201Hz |
| 충각·요격 | [hit_drive](current/hit_drive.wav) | 일반 리버스 드라이브 적중 | 차지보다 더 낮고 긴 몸통 | 310ms / 3ms / 143Hz |
| 충각·요격 | [hit_perfect](current/hit_perfect.wav) | PERFECT 리버스나 완전 동조 강습 적중 | 저역이 가장 길고 별도 겹층이 붙음 | 450ms / 3ms / 108Hz |
| 충각·요격 | [intercept](current/intercept.wav) | 적 근접 패턴을 요격한 접촉 틱 | 금속성 전자 반동, 차지 받침 동반 | 310ms / 0ms / 187Hz |
| 실패·회복 | [deflect](current/deflect.wav) | 근접 받아내기와 방어막에 튕긴 순간 | 낮은 짧은 반동 | 130ms / 0ms / 302Hz |
| 실패·회복 | [graze](current/graze.wav) | 잔탄으로 과열 게이지가 쌓인 순간 | 짧은 하강 긁힘, 셀이 깨지면 hurt | 85ms / 3ms / 1,454Hz |
| 실패·회복 | [hurt](current/hurt.wav) | 본체 피격·실드 손실 틱과 적색 플래시 | 하강 스윕과 잡음 | 250ms / 4ms / 810Hz |
| 실패·회복 | [heal](current/heal.wav) | 과열 한 칸 회복 | 상승 펄스 세 음 | 260ms / 2ms / 1,246Hz |
| 실패·회복 | [land](current/land.wav) | 스턴 회복, 재출격, 잔해 착지 | 짧은 저역 접촉을 공유 | 150ms / 5ms / 147Hz |
| 보스 | [melee_warn](current/melee_warn.wav) | 근접 경고가 false에서 true로 바뀔 때 | 낮은 두 음. 경고 상태가 이어지면 재호출 안 함 | 190ms / 2ms / 507Hz |
| 보스 | [sniper_warn](current/sniper_warn.wav) | 관측자 백금색 경고 구간 진입 | 두 펄스 간격 45ms, 화면의 두 점멸 간격은 80ms | 135ms / 2ms / 1,504Hz |
| 보스 | [sniper_fire](current/sniper_fire.wav) | 실제 저격탄 생성과 포구 섬광 | 빠른 어택과 하강 몸통 | 230ms / 0ms / 273Hz |
| 보스 | [bolt](current/bolt.wav) | 보통 탄 발사 및 용암 분출 | 짧은 하강 레이저, 80ms 내 반복 제한 | 85ms / 4ms / 634Hz |
| 보스 | [cannon_fire](current/cannon_fire.wav) | 요새 주포 탄 생성 | 낮은 압력음, 작은 stomp 겹층 | 570ms / 2ms / 86Hz |
| 보스 | [carrier_fire](current/carrier_fire.wav) | 모함 포탄 발사 | 더 낮은 몸통. 도착 폭발은 stomp | 430ms / 6ms / 72Hz |
| 보스 | [beam](current/beam.wav) | 보라 광선·고리·벽 활성화 | 낮은 전기 스윕. 신호 상승이 길다 | 480ms / 208ms / 630Hz |
| 보스 | [stomp](current/stomp.wav) | 내려치기·프레스 정지선·함포 폭발·용암 추락 등 | 긴 저역 몸통. 여러 사건에서 재사용 | 600ms / 3ms / 77Hz |
| 상태·전환 | [crack](current/crack.wav) | 외장·코어 손상 단계 전환 | 짧은 전자 파열과 낮은 몸통 | 290ms / 0ms / 250Hz |
| 상태·전환 | [break](current/break.wav) | 부위 파괴·용암 낙하·강한 드라이브의 겹층 | 거친 저역 파열 | 440ms / 3ms / 116Hz |
| 상태·전환 | [open](current/open.wav) | 개방 시작·특정 개방 상태 진입 | 상승 펄스 계단 | 640ms / 2ms / 1,509Hz |
| 상태·전환 | [perfect](current/perfect.wav) | 코어 노출 완료, 강한 드라이브·동조, 승리의 보조층 | 상승 음계 세 음. 금탄 PERFECT 접촉에는 parry_weight 사용 | 280ms / 2ms / 1,790Hz |
| 상태·전환 | [win](current/win.wav) | 코어 파괴와 승리 연출 | 상승 팡파르 | 1180ms / 2ms / 1,333Hz |
| 상태·전환 | [defeat](current/defeat.wav) | 기체 손실 후 전투음 페이드 시작 | 하강 음계 | 620ms / 2ms / 338Hz |
| 상태·전환 | [jump](current/jump.wav) | FTL 도약 시작 | 느리게 차오르는 전자 스윕 | 1450ms / 250ms / 694Hz |


## 화면·음향 시점

Windows Godot 4.7.2에서 기존 메인 씬, 보스 스크립트와 SFX 음성 풀을 실행했다. 금탄·피격·회피는 검사 위치에 탄을 놓고 기존 충돌 경로를 실행했다. 충각은 실제 표적을 조회하고 적중 콜백을 호출했다. 저격, 요새 주포, 모함 광선은 기존 공격 스크립트로 진행했다. 표시 프레임은 Godot의 첫 렌더 완료에서 캡처했다. 효과음 시작은 별도 SFX 버스의 PCM에서 1ms 포락선으로 검출했다.

| 사건 | 기존 음성 | 렌더까지 | 음원 검출 − 렌더 시점의 오디오 버퍼 |
|---|---|---:|---:|
| parry | parry | 2.69ms | +0.50ms |
| perfect_parry | parry_weight, parry | 3.02ms | +0.50ms |
| dash_parry | parry, parry, dash | 2.89ms | +0.48ms |
| evade | dash, sync | 2.85ms | +0.88ms |
| charge_hit | hit_charge | 2.99ms | +0.52ms |
| drive_hit | hit_drive | 1.82ms | +0.50ms |
| perfect_drive_hit | hit_perfect, perfect, break, perfect | 3.35ms | +0.50ms |
| hurt | hurt | 2.21ms | +0.92ms |
| sniper_warn | sniper_warn | 1.65ms | +0.75ms |
| sniper_fire | sniper_fire | 2.56ms | -10.15ms |
| cannon_fire | stomp, cannon_fire | 3.55ms | +0.56ms |
| beam_fire | beam | 3.43ms | +3.12ms |


재생 요청과 첫 화면은 12개 모두 같은 엔진 프레임에 관측됐다. 렌더 시점과 오디오 버퍼는 서로 다른 시계이며 오디오 블록 단위로 양자화된다. 따라서 위 수치는 화면과 스피커의 물리적 지연을 뜻하지 않는다. 후보는 승인 전이므로 실제 플레이 경로에서 재생한 기록은 없다. 비교 파일에서는 같은 사건 위치에서 원본과 후보를 분리해 들을 수 있다. 현재 재현에 포함되지 않은 보스 공격과 효과음은 소스 경로만 확인했다.

## 후보와 우선 검토 사항

| 후보 | 새로 만든 의도 | 상승 / −30dB 잔향 / 중심 | 다음 결정 |
|---|---|---|---|
| [parry-A](candidates/parry-A.wav) | 중역 중심의 마른 접촉 | 3ms / 103ms / 729Hz | 일반 패리 첫 비교 후보 |
| [parry-B](candidates/parry-B.wav) | 높은 금속 배음과 조금 더 긴 울림 | 1ms / 124ms / 1,199Hz | 밀집 탄막에서 A와 구분 비교 |
| [perfect-parry-A](candidates/perfect-parry-A.wav) | A의 접촉에 같은 순간 저역 추가 | 2ms / 136ms / 245Hz | 일반 A와 한 쌍으로 비교 |
| [perfect-parry-B](candidates/perfect-parry-B.wav) | B의 금속 꼬리와 낮은 충격 | 1ms / 176ms / 281Hz | 일반 B와 한 쌍으로 비교 |
| [dash-A](candidates/dash-A.wav) | 초기 공기 절단과 약한 엔진 상승 | 9ms / 115ms / 2,309Hz | 이동 시작을 더 빨리 전달 |
| [evade-A](candidates/evade-A.wav) | 회피 성립 순간에 얇고 빠른 전기 스냅 | 5ms / 157ms / 1,558Hz | 일반 회피의 독립 신호로 비교 |
| [charge-hit-A](candidates/charge-hit-A.wav) | 짧은 파열 뒤 중저역과 파편 | 2ms / 128ms / 200Hz | 일반 충각은 기존, 차지와 구분 비교 |
| [drive-hit-A](candidates/drive-hit-A.wav) | 차지보다 긴 하강 충격 | 3ms / 235ms / 140Hz | 보스 근접 공격음과 중저역 겹침 확인 |
| [perfect-drive-hit-A](candidates/perfect-drive-hit-A.wav) | 강한 접촉과 저역을 한 후보에 합성 | 3ms / 322ms / 115Hz | 겹층 감소 방향의 비교용 |
| [hurt-A](candidates/hurt-A.wav) | 떨어지는 거친 전자 신호 | 4ms / 196ms / 302Hz | 성공 타격과 구분되는지 비교 |
| [sniper-warn-A](candidates/sniper-warn-A.wav) | 80ms 간격 두 펄스로 경고 구간 표기 | 1ms / 54ms / 1,128Hz | 화면 점멸과 펄스 간격 비교 |
| [melee-warn-A](candidates/melee-warn-A.wav) | 낮은 두 펄스로 근접 경고 구분 | 1ms / 115ms / 374Hz | 근접 연계에서는 장면 검증 추가 필요 |
| [sniper-fire-A](candidates/sniper-fire-A.wav) | 짧은 포구 크랙과 급한 감쇠 | 1ms / 113ms / 243Hz | 포성보다 패리 신호가 앞으로 오는지 비교 |
| [cannon-fire-A](candidates/cannon-fire-A.wav) | 더 낮은 포성, 꼬리를 짧게 정리 | 3ms / 249ms / 100Hz | 일반 사격과 구분 확인 |
| [beam-fire-A](candidates/beam-fire-A.wav) | 시작 스파크와 지속 전기층 | 5ms / 433ms / 149Hz | 발사 순간 인지 및 패리음과의 구분 비교 |


1. **중첩부터 따로 판단한다.** 돌진 패리 한 번에서 parry 두 음성이 같은 틱에 재생됐다. PERFECT 리버스 적중에서는 hit_perfect, break와 perfect 두 음성까지 네 층이 겹쳤다. 음원 교체 후에도 같은 호출 구조면 레벨 경쟁이 남는다. 후보와 별도로 한 접촉에 한 어택을 두는 적용안을 검토할 수 있다.
2. **게임 시점과 음원 상승 시간을 구분한다.** 광선은 올바른 이벤트에서 시작하지만 기존 파일의 상승이 208ms다. beam-fire-A의 측정값은 5ms다. 일반 돌진도 58ms에서 후보 9ms로 줄었다. 이동음은 스윕 성격을 일부 남겨 적중음과 구분했다.
3. **패리 후보의 무게와 명료도를 비교한다.** 현재 금탄 패리는 1,627Hz 중심에 124ms 감쇠다. 후보 A는 더 낮고 마르게, B는 그보다 밝고 금속 꼬리가 남게 설계했다. 두 안 모두 접촉 후 별도 상승 멜로디를 얹지 않는다. 후보의 레트로 질감과 선호는 청취로 결정한다.
4. **피크와 분류를 점검한다.** 차지와 일반 리버스는 스펙트럼 중심이 각각 201Hz, 143Hz로, 큰 타격의 무게는 나뉘지만 파형의 구조가 유사하다. 일반·PERFECT 후보에서 몸통과 어택을 따로 조정했다. 현재 BGM과 SFX는 독립 버스이고, 중요 행동은 BGM을 잠깐 낮춘다. 일반 발사와 작은 타격은 각각 80/40ms 재생 간격 제한을 가진다. 12개 풀에서 우선순위가 낮은 음성부터 교체한다.

이 재현의 Windows Master는 **-15.8 LUFS**, 최고 **-0.9 dBTP**, 클립 샘플 **0**이었다. 약 11초 길이의 통제된 장면이므로 장시간 전투 목표값과 비교할 수 없다. 건식 전투곡 6개는 -16.8~-16.5 LUFS, 항로도는 -17.6 LUFS였다. bgm.wav는 기존 비교용으로 별도 계측했다. 모든 후보 원본의 최고치는 -2.1 dBTP 이하로 맞췄다.

## 도구와 검증 범위

프로젝트와 사용자 경로에서 Awesome Gamedev의 audio-design, godot-audio 설치본을 찾지 못해 원본 가이드를 읽었다. [audio-design](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/tree/main/skills/disciplines/audio-design) · [godot-audio](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/tree/main/skills/godot/godot-audio)

[earshot](https://github.com/Leonxlnx/earshot)과 [procedural-sfx](https://github.com/bianbianzhu/procedural-sfx)는 프로젝트의 .agents/skills에 추가했다. 후보는 procedural-sfx의 필터·스윕·노이즈·포락선·새 레시피 로더를 사용한 샘플 없는 합성이다. Earshot 0.4.0의 로컬 measure API로 33개 원본, 15개 후보, 음악 8개, 런타임 믹스·SFX 버스를 분석했다. CLAP·AST 분류와 사람의 실제 청취는 하지 않았다. 이번 검증은 신호 수치, 이벤트 추적, 화면 캡처와 PCM 캡처 기준이다.

다시 측정할 때는 Godot에서 `-s design/audio-audit/capture.gd`로 그래픽 창을 사용한다. 프로젝트 내 procedural-sfx 스킬의 requirements와 Earshot의 DSP 의존성을 설치한 Python으로 `render.py`와 `analyze.py --earshot-root <earshot 소스 경로>`를 실행한다. `render.py`는 candidates만 재생성한다. `capture.gd`는 검토본 current와 evidence를 갱신한다. 게임 런타임 리소스에서는 이 폴더를 .gdignore로 제외한다.
