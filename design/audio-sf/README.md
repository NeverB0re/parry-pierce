# ParryPierce SF 전투 사운드 시안

금탄이 실드에 닿아 방전하고, 에너지가 실드 안에 잠긴다는 설정으로 제작한 별도 승인용 파일이다. 기체와 보스 공격도 실제 사건의 재질을 먼저 정했다. 모든 음원은 합성이다. 게임 사운드와 스테이지별 기존 음악은 보존했다. [전투 음향 기획](../AUDIO_PLAN.md) · [패리 제작 명세](../PARRY_AUDIO_PLAN.md)

v0.171 적용 승인 범위는 에너지장형 일반·PERFECT 패리와 보스곡 긴장 편곡 6곡이다. Windows 내장 팩에서 기존 전환, 루프, 패리 재생 횟수를 검사했다. 나머지 효과음은 비교용 후보로 보관한다.

## 먼저 들을 파일

- [패리 비교](parry-ab.wav). 0.00초부터 일반, 4.20초부터 PERFECT. 각각 초기 코드 재합성 → 현재음 → 실드 잠금형 → 에너지장형 순서다. 음색 비교용으로 처음 50ms RMS를 맞췄다.
- [관측자 전투 믹스 시안](observer-combat-demo.wav). 긴장 편곡 위에 저격 예고→포성→일반 패리→반격 적중, 회피와 요격, PERFECT 패리→강타를 배치했다. 실제 플레이 녹화가 아닌, 사건을 따라 소리를 배치한 예시다. 일반 패리 1.48초, PERFECT 6.54초.
- [보스곡 비교](music-ab.wav). 각 보스별로 현재곡 약 4.5초 → 긴장 편곡 약 4.5초. 같은 보스 안에서 구간 LUFS를 맞췄다. 아래의 개별 WAV에는 16마디 전곡이 있다.
- [플레이어 효과음 모음](player-cues.wav) · [보스와 상태 효과음 모음](boss-cues.wav). 각 후보 재생 시작 시간은 아래 표에 있다. 효과음 모음의 레벨은 상황별 구분을 위한 제안값이다.

## 패리 시안

| 시안 | 일반 / PERFECT | 재질 |
|---|---|---|
| 실드 잠금형 | [일반](sfx/parry-shield.wav) / [PERFECT](sfx/perfect-parry-shield.wav) | 접촉 방전과 단단한 공명이 짧게 울린 뒤 에너지가 잠기는 소리 |
| 에너지장형 | [일반](sfx/parry-field.wav) / [PERFECT](sfx/perfect-parry-field.wav) | 같은 접촉 뒤 에너지장이 흔들렸다 잠기는 전기성 꼬리를 조금 더 남긴 소리 |

두 PERFECT 파일 모두 저음 타격을 따로 얹지 않았다. 실드 잠금형의 전체 에너지 중심은 일반 2.14kHz, PERFECT 3.02kHz다. 상황별 게인을 넣으면 PERFECT의 첫 50ms RMS가 일반보다 약 3.8dB 높다. A/B 파일은 음색 선택을 위해 이 레벨 차이를 제거했고 전투 믹스 시안에는 레벨 차이를 반영했다.

초기 비교음은 Git의 v0.163 직전 사운드 소스(ae714ea)를 고정 시드로 재합성했다. 현재음은 v0.166 검토 때 추출한 WAV이며 이 합성 레시피는 v0.171 적용 직전 소스와 같았다. 두 기준의 PERFECT는 당시 합성 레이어와 게인으로 재구성했다. 실제 게임에서 적용되는 랜덤 피치 차이는 비교에서 뺐다.

## 보스곡 긴장 편곡

기존 템포와 리듬의 성격을 이어가며 반복 저음, 반음 이동, 불안정한 상부 화음과 프레이즈 말미의 드럼으로 압박감을 더했다. 리드를 성기게 배치해 패리 방전과 경고음이 들어올 공간을 뒀다.

| 보스 | 현재 → 시안 시작 | 편곡의 의도 |
|---|---:|---|
| [관측자](music/observer-tension.wav) | 0.00초 → 4.80초 | 고정 베이스 위에 반음이 오가는 감시 리프 |
| [탄막 요새](music/fortress-tension.wav) | 9.60초 → 14.40초 | 규칙적으로 밀어붙이는 산업 리듬과 저음 |
| [크라켄](music/kraken-tension.wav) | 19.20초 → 24.00초 | 3·3·2의 엇박과 비틀리는 FM 리프 |
| [결계 위성](music/satellite-tension.wav) | 28.80초 → 33.60초 | 좁게 움직이는 화음과 차가운 전자 잔향 |
| [모함](music/carrier-tension.wav) | 38.40초 → 43.20초 | 당김음 행진과 짧게 응답하는 신스 |
| [반응로](music/reactor-tension.wav) | 48.00초 → 52.80초 | 촘촘한 저음 펄스와 프레이즈 끝의 불안정한 상승 |


## 나머지 상황별 후보

| 모음 | 시작 | 개별 파일 | 어떤 사건의 소리인가 |
|---|---:|---|---|
| 플레이어 | 0.00초 | [dash-parry-air](sfx/dash-parry-air.wav) | 돌진 패리의 청록 링에 붙이는 얇은 공기 결 |
| 플레이어 | 1.55초 | [absorb](sfx/absorb.wav) | 잔탄 하나가 실드로 빨려 들어가는 짧은 전기 클릭 |
| 플레이어 | 3.10초 | [reflect](sfx/reflect.wav) | 반사 코어가 잔탄을 바깥으로 튕기는 소리 |
| 플레이어 | 4.65초 | [dash](sfx/dash.wav) | 기체가 옆으로 공기를 베는 짧은 추진음 |
| 플레이어 | 6.20초 | [evade](sfx/evade.wav) | 탄이 기체 옆으로 스치며 동조가 성립하는 얇은 잔전기 |
| 플레이어 | 7.75초 | [full-sync](sfx/full-sync.wav) | 흡수 가능한 보라 에너지가 기체 쪽으로 빨려 모임 |
| 플레이어 | 9.30초 | [charge-ready](sfx/charge-ready.wav) | 차지 완료 순간 구동 장치가 잠기는 짧은 신호 |
| 플레이어 | 10.85초 | [charge-launch](sfx/charge-launch.wav) | 축전 에너지가 기체를 밀어내는 중형 추진 |
| 플레이어 | 12.40초 | [drive-launch](sfx/drive-launch.wav) | 잡아둔 탄 에너지를 뒤로 방출하며 기체가 발진 |
| 플레이어 | 13.95초 | [hit-light](sfx/hit-light.wav) | 선체가 표면을 치고 작은 장갑 조각이 튀는 충각 |
| 플레이어 | 15.50초 | [hit-charge](sfx/hit-charge.wav) | 차지 강습이 장갑에 균열을 만드는 짧은 충격 |
| 플레이어 | 17.05초 | [hit-drive](sfx/hit-drive.wav) | 리버스 드라이브가 외장을 뚫고 지나가는 충격 |
| 플레이어 | 18.60초 | [hit-perfect-drive](sfx/hit-perfect-drive.wav) | 강화된 리버스가 부위를 관통할 때의 큰 파열 |
| 플레이어 | 20.15초 | [intercept](sfx/intercept.wav) | 적의 구동부가 부딪히고 공격이 꺾이는 반동 |
| 플레이어 | 21.70초 | [blocked](sfx/blocked.wav) | 공격이 보호장에 튕기는 빈 반동 |
| 플레이어 | 23.25초 | [graze](sfx/graze.wav) | 잔탄이 외장을 긁으며 과열 수치가 오르는 소리 |
| 플레이어 | 24.80초 | [hurt](sfx/hurt.wav) | 실드가 깨지며 기체의 방어 계통이 잠깐 불안정해짐 |
| 플레이어 | 26.35초 | [recover](sfx/recover.wav) | 과열이나 스턴 뒤 조종 계통 복귀 확인 |
| 보스·상태 | 0.00초 | [bolt](sfx/bolt.wav) | 적의 소형 에너지탄 발사 |
| 보스·상태 | 1.55초 | [sniper-lock](sfx/sniper-lock.wav) | 관측자 조준이 잠기며 두 번 표시되는 신호 |
| 보스·상태 | 3.10초 | [sniper-fire](sfx/sniper-fire.wav) | 고압 에너지탄이 포구를 통과하는 날카로운 발사 |
| 보스·상태 | 4.65초 | [melee-warn](sfx/melee-warn.wav) | 대검·촉수·압착판 구동부가 힘을 받아 굳는 경고 |
| 보스·상태 | 6.20초 | [melee-swing](sfx/melee-swing.wav) | 대형 팔이나 촉수가 공기를 가르는 동작 |
| 보스·상태 | 7.75초 | [stomp](sfx/stomp.wav) | 압착판이나 촉수가 정지선에 부딪히는 충격 |
| 보스·상태 | 9.30초 | [cannon-fire](sfx/cannon-fire.wav) | 탄막 요새 주포의 포구 방전과 짧은 압력파 |
| 보스·상태 | 10.85초 | [carrier-fire](sfx/carrier-fire.wav) | 멀리 있는 모함 함포의 낮은 포구 충격 |
| 보스·상태 | 12.40초 | [beam-fire](sfx/beam-fire.wav) | 보라 광선이 켜지는 즉시 방전하고 뒤에 전기장이 남음 |
| 보스·상태 | 13.95초 | [barrier-ring](sfx/barrier-ring.wav) | 보라 고리·벽이 생기는 짧은 파동과 전하 |
| 보스·상태 | 15.50초 | [part-crack](sfx/part-crack.wav) | 외장에 금이 가는 순간 얇게 파열 |
| 보스·상태 | 17.05초 | [part-break](sfx/part-break.wav) | 부위가 분리될 때 외장이 무너지고 파편이 잦아듦 |
| 보스·상태 | 18.60초 | [core-opening](sfx/core-opening.wav) | 무거운 잠금 장치가 풀리고 기계가 열리기 시작 |
| 보스·상태 | 20.15초 | [core-exposed](sfx/core-exposed.wav) | 실제로 코어가 열렸다는 짧고 밝은 전자 신호 |
| 보스·상태 | 21.70초 | [lava](sfx/lava.wav) | 기체가 용암에 닿아 충격과 증기가 솟음 |
| 보스·상태 | 23.25초 | [landing](sfx/landing.wav) | 재출격이나 잔해가 표면에 닿음 |
| 보스·상태 | 24.80초 | [victory](sfx/victory.wav) | 코어가 깨진 뒤 전장에 남는 밝은 종료 신호 |
| 보스·상태 | 26.35초 | [defeat](sfx/defeat.wav) | 기체 전원이 차례로 끊김 |
| 보스·상태 | 27.90초 | [ftl](sfx/ftl.wav) | 도약 장치가 에너지를 모아 전장을 가르는 전환 |


## 검증과 재생성

procedural-sfx의 노이즈, 필터, 포락선과 스윕을 사용해 효과음 41개를 만들었다. 보스곡 6개는 기존 합성기의 악기와 리듬을 이용한 별도 편곡이다. Earshot 0.4의 로컬 계측으로 개별 파일과 비교 WAV의 피크, 어택과 주파수 분포를 확인했다. 관측자 전투 시안은 −1.9 dBTP, 검출된 클립 샘플은 0개다. 실제 플레이에서의 체감 평가는 남아 있다.

[Earshot 계측값](metrics.json) · [전체 재생 시각](audition-index.json). 기존 오디오 검토에 사용한 Python 환경에서 `python synth.py`, `python boss_music.py`, `python audition.py --earshot-root <Earshot 소스 경로>` 순으로 시안을 다시 만들 수 있다. 초기 비교용 WAV는 reference 폴더에 들어 있다. 출력은 이 승인용 폴더로 제한한다.
