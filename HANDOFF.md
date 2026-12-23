# 인수인계서 — Parry Pierce

> 2026-12-23 기준. 현재 상태·실행법·규칙·다음 할 일만 담는다. 150줄 안팎을 유지한다.
> 지난 기록과 줄이기 전 전문은 [docs/HANDOFF_HISTORY.md](docs/HANDOFF_HISTORY.md)에 있다. 통째로 읽지 말고 버전·제목으로 검색해 필요한 구간만 읽는다.
> 게임 규칙의 기준은 [docs/RULES.md](docs/RULES.md)다. 이 문서와 어긋나면 RULES.md와 코드를 믿고, 이 문서를 고친다.
> 판단 우선순위: 사용자 최신 결정 → 해당 버전 코드·검사 → 최근 결정 문서 → 일반 규칙·옛 기획.

탄을 패리한 에너지로 거대 병기(콜로서스)에 돌진해 부수는 2D 보스 러시 액션이다. 사거리 무기가 없다.
Godot 4.7.2 stable, GDScript, `gl_compatibility`, 1280×720. 폴더 `C:\AI 작업물\ParryPierce`.
저장소 https://github.com/NeverB0re/parry-pierce (공개, `main`만 사용).

## 현재 상태

2026-11-29 사용자 결정: ChatGPT 작업의 **보스·무대 새 외형은 적용을 철회**한다. 디자인 초안은 마음에 들지만 인게임에서 뭉개짐·깨짐·눌림이 생겼다. 그 밖의 작업은 유지한다.

| 대상 | 상태 |
|---|---|
| 보스 1~5·무대 | v0.130의 코드 그리기로 복원 (발사점 포함). 이후 관측자와 탄막 요새는 새 도트 그림으로 교체했다 |
| 유지 | 기체·탄·이펙트 도트, UI·하단 체력바, 오디오, 관측자 저격·배치 탄막·눈 색, 버그 수정 |
| 저격 | 3박자 개편을 관측자에 적용했다(상세 `docs/BOSS_observer.md`, 공통 규칙 RULES.md 3.1). 0.199 플레이에서 **박자는 좋다는 평가**(2026-11-29). 이어서 조준경을 줄이고 선홍색으로 바꿨다(RULES.md 2장 예외). 이 조준경은 0.200에 들어 있고 아직 확인 전이다 |
| 크라켄 저격 | 옛 탄막 곁들임(느린 조준탄 2~3발, 매 탄막)을 관측자와 같은 **단발 저격**으로 대체. 치켜든 두 촉수가 번갈아, **탄막 두 번에 한 번**(사용자 결정 2026-11-30). 겨누는 압박은 줄었고 영역 탄막은 그대로다. 관측자와 달리 박자 중에도 탄막이 계속 나온다. 0.200에 들어 있고 직접 플레이 전 |
| 0.201 | (사용자 요청 2026-11-30~12-01, 플레이 전) ① 저격 소리를 차지음 "우우웅" + 발사음 "뿅"으로 교체. 이어진 요청으로 두 소리의 음량을 올리고 음악 덕킹을 붙였다. "뿅"을 더 경쾌하게 바꾼 안(`3ff075a`)은 평가가 좋지 않아 첫 파형으로 되돌리고 음량만 키웠다. 패리 박자는 "뿅"의 0.255초 뒤라서, 어색하다는 평가가 나오면 소리 시점을 조정한다. 차지음은 `sfx.charge_rate`(= 월드 시간 배율)를 따른다 ② 차지·조준 중 요격 표적에 흐린 네모 조준점 (`player.intercept_marks()`) ③ 저격 조준경을 원형으로 |
| 요새 연발·대형 탄막 | (사용자 요청 2026-12-01, **0.202에 들어 있고 플레이 전**) 연발 저격(2발, 2·3페이즈 3발, `snipe.gd`의 `VOLLEY_GAP` 0.25), 주황 잔탄만 쓰는 `drizzle.gd`, 부채·나선·폭주 확대(`fortress.gd` 상단 상수). 전체 `tests/run.sh` 통과(trace 동일), 자동 종료 캡처로 화면 확인. 낮게 날면 요새 포구(조준선 시작점·발사 섬광)가 화면 위로 벗어난다. 상세 `docs/BOSS_fortress.md` 6장 |
| 모함 저격 | (사용자 요청 2026-12-02, **0.205 부터 포함·플레이 전**) 탄막 편대 `squad_gun.gd` 의 `missiles`(편대장 유도탄)를 `snipe`(편대장 **단발** 저격, `snipe.gd` 재사용)로 대체. 저격 중에는 견제 사격과 다른 모함 패턴이 쉬고(`carrier.gd` `_harass`·`_pick_mode`·`_choose`), 편대장이 부서지면 저격이 접힌다. 편대장 혼자 남았을 때의 강화(유도탄 3발씩)는 없어졌다(단발 결정). 전체 `tests/run.sh` 통과(trace 동일), 자동 종료 캡처로 저격선·락온 조준경 확인. 박자·조준경 위치(편대장이 플레이어에서 540 떨어져 선다)가 읽히는지는 플레이 확인 필요 |
| 주포문 피드백·선 경고 제거 | (사용자 요청 2026-12-01, **0.204 부터 포함·플레이 전**) ① 닫힌 요새 주포문은 완전 차단 + 청록 전력 도관·잠금등·튕김 연출 + 소리 `gate_block`(`fortress.gd` `_draw_gate_lock`) ② 선 모양 궤도 예고는 저격 전용(RULES.md 4장). 부채·나선은 `muzzle_warn` 발광 + 포신 조준(`aim_cannon`). 크라켄 부채에도 적용, 보라 위험 구역은 유지 ③ 부술 수 있는 보조 시스템의 평소 구분은 **요새에만** 적용(다른 보스는 평가 뒤). 전체 `tests/run.sh` 통과(trace 동일), 자동 종료 캡처 확인. 소리의 느낌·포구 예고의 가독성은 플레이 확인 필요. 전투가 길어질 수 있어 요새 체력은 클리어 시간 로그를 보고 조정한다 (2026-12-02 사용자 "2보스가 튼튼하다": 0.204 로그로 열린 딜 속도 초당 5~7, 보조 시스템을 다 부수는 시점 약 30초 → 클리어 약 66~80초라 `BIG_HP`·`ARMOR_HP` 250 → 200 으로 낮춰 약 1분 초중반 목표, **0.205 부터 포함·플레이 전**. 아직 클리어 로그가 없어 플레이 후 재조정) |
| 사운드 보강 | (사용자 요청 2026-12, **0.206.exe 에 포함·듣고 판단하기 전**) ① 패리 불가·근접 예고음을 "삐빅" 하나로 통일(`danger_cue.gd`) ② 메뉴 소리(`ui_sound.gd`) ③ 체력 2/3·1/3 에서 얹히는 음악 겹(`design/audio-sf/boss_layers.py`) ④ 보스 전용음(`sfx_boss.gd`). 규칙은 `docs/SOUND.md`. 남은 제안: 작은 `graze`·`hurt`, 좌우 방향감 (요청 전에는 하지 않는다) |
| 기체·탄·이펙트 새 도트 | (사용자 요청 2026-12-22, **0.206.exe 에 포함·플레이 전**) 승인된 기체 그림과 같은 규격의 탄·폭발·저격 조준경·위험 구역·HUD 기체 표시를 모든 스테이지에 적용했다. 피해·속도·박자는 그대로다. 판정에서 달라진 것은 하나다: 관측자 고리의 시작점이 들썩이는 방패 보석 한가운데를 따라간다(전보다 최대 32유닛 이동, 이에 맞춰 trace 기준을 갱신). 크라켄 분사구 불빛이 발사점보다 14유닛 아래에 있던 것도 맞췄다. 이어서 (사용자 요청) 기체 양옆 총구를 없애고 날개를 뒤로 젖혔고(전후 `design/pixel/ship-dash.png`), 원·호·조준경·예고선·HUD 의 울퉁불퉁한 도트를 확대된 플레이 화면(1920×1104, 줌 0.54·0.459) 기준으로 다듬었다(전후 `design/pixel/ring-before-after.png`, 원 모양은 `tests/test_combat_art.gd` 가 자동 검사). 나머지 보스 몸과 무대는 원래 그림이고, 메뉴·항로도·보스 게이지·터치 조작은 아직 매끈한 벡터 그림이다 |
| 0.206 플레이 의견 반영 | (사용자 요청 2026-12-22, **0.207.exe 에 포함**, 사용자 전체 평가 "아주 괜찮네"(2026-12-23, 항목별 의견은 없음), `d2a4591`~) ① 유도탄은 단순한 금색 물방울, 잔탄은 살짝 어둡게 ② 회피 잔상을 지나간 자리에 촘촘히 남김 ③ 심장에 꽂힌 대검은 상처 안쪽을 가려 박힌 모습으로 ④ 타격감: 세기 4단계 `IMPACT` 표, 멈춤 중에도 이펙트·카메라 진행, 방향 있는 밀림, 보스 반동(그림만), 파편(`main.gd`, `fx.gd` `debris`, `colossus_base.gd` `knock`). 차지·조준 슬로모션에서도 이펙트는 0.5배속보다 느려지지 않는다(`FX_SLOW`, 덧붙인 것) ⑤ 콤보 표시(RULES.md 1장) ⑥ 패리 소리 교체. 비교용 wav 는 `design/audio-parry/`, 게임에는 `3_맑은울림_퍼펙트쨍하게`(기본음 "맑은 울림"은 사용자 확정, PERFECT는 의견을 받아 다시 만든 것) ⑦ 관측자를 기준 도트로 다시 그림(보스 2배 도트 취소). 확인할 것: 타격감의 세기, 멀미, 소리, 콤보 5초. 마지막 반응로 보스는 구상 단계라 건드리지 않는다(사용자 지시) |
| 탄막 요새 새 도트 | (사용자 승인 2026-12-23, **0.208.exe 에 포함·플레이 전**) 승인된 초안을 게임에 적용: 그림 `tools/art/pixel/fortress.js` → `export_fortress.js` → `art/pixel/fortress.png`·`scripts/fortress_dots.gd`, 그리기·연출은 `scripts/colossi/fortress.gd`. 몸 10% 축소에 맞춰 판정·발사점 이동(기체 크기는 그대로). 문 열림 번쩍임 + 코어 맥박(`CORE_BEAT` 0.6), 부순 포대의 전력관·자물쇠 칸 꺼짐. 부술 포대 넷은 그림이 커진 만큼 맞는 범위도 커졌다(`PART_R` 46·50 → 66·72). 공격 시간·피해·체력은 그대로. 이어서 (사용자 요청) 삐져나온 도트·거친 마감·좌우 어긋남을 다듬었다(`eca638d`, 전후 `design/pixel/fortress-check.png`) |
| 관측자 디테일 보강 | (사용자 승인 2026-12-23, **0.209.exe 에 포함·플레이 전**) 디자인·크기·자세·판정·박자는 그대로 두고 그림만 촘촘히 했다: 투구 이마판·숨구멍 불빛, 뼈색 포신, 갈비 틈 불빛, 겹판 배와 뿔 해골 허리띠, 주름관 팔, 방패 귀쇠와 갈매기 홈, 무릎 뿔과 정강이판, 이중 후광. 잠들거나 격파되면 숨구멍·갈비 틈 불빛도 꺼진다(`head_dark`). 전후 `design/pixel/observer-compare.png` |
| UI 재디자인 | (사용자 승인 2026-12-23, **0.210.exe 에 포함·플레이 전**) 메인 메뉴(거인의 무덤, 멀리서 그림자 전투)·옵션·일시정지·항로도·HUD·결과 화면을 도트 화면으로 교체했다. 도구 `scripts/pixel_ui.gd`, 배경 `scripts/title_scene.gd`, 그림 `tools/art/pixel/ui.js` → `export_ui.js`, 시안 `design/pixel/ui-*.png`, 그리는 법은 ART_PIXEL.md 6장. 버튼 기능과 순서는 그대로고 메인 메뉴는 좌우로 고른다(위아래도 동작). 결과 화면에 이전 최고 기록과의 비교를 더했다. 조작법 목록·튜토리얼 안내(표적은 포대)·코어 장착 화면(깎은 보석 구체 코어, 장착 표시는 "E")도 도트로 바꿨다. **코어 그림은 사용자 의견을 아직 못 들었다.** 메인 메뉴 배경은 더 자세히 만들지 않는다(사용자 결정). 전체 테스트 통과(trace 동일), 한국어·영어·작은 창·넓은 화면 캡처 확인 |
| 점수 | (사용자 요청 2026-12-23, **0.210.exe 에 포함·플레이 전**) 콤보 배율·보너스·등급·최고 점수. 규칙은 RULES.md 1장, 값은 `scripts/score.gd`, 전투 중 표시는 `scripts/score_hud.gd`(탄보다 아래층, 평소 흐림). S 기준은 플레이 기록 20판에 대입해 정한 시작값이다. |
| 모바일 제거 | (사용자 요청 2026-12-23) 터치 조작, 모바일 화면 배율, 진동, 모바일 프로젝트 설정과 관련 테스트를 모두 지웠다. Windows와 Web(PC 브라우저) 내보내기는 유지한다. 테스트에서 조준 방향은 `main.aim_test`(Vector2)로 넣는다. 옛 기록 문서와 `docs/art/*touch*.png`는 기록이라 남겼다. |
| 코어 검수 | (사용자 요청 2026-12-23, **제안만 하고 바꾸지 않음**) ① 반사: 설명은 모든 리버스 드라이브인데 실제로는 PERFECT만 발동(`player.gd`) ② 강습: 크라켄·모함 말고는 거의 쓸모없음 ③ 방열: 한 판에 0~3번 맞는 자동 효과라 가장 약함. 사용자 결정 뒤에 고친다. |
| 검증 | 전체 `tests/run.sh` 통과, 보스 대기 화면 6종이 v0.130과 같음(캡처 비교, 크라켄 저격 전), 관측자·크라켄 저격 장면 확인. `audit_rules`의 크라켄 근접+탄 겹침은 이번 변경 전에도 있었다. 직접 플레이는 사용자 확인 전 |
| exe | `ParryPierce0.210.exe`(0.209 + 위 "UI 재디자인"·"점수"·"모바일 제거", "Windows Telemetry") — SHA-256 `1717553a8637e4f94e43b2604a7a63482e55c1fccf2cdf3d89c83d334df0f0f9`. 전체 테스트 통과(trace 동일), 패키지 검사(스테이지 0~5 스모크, 부팅, 묶음 파일로 새 화면 캡처) 통과. 함께 보관: `0.209.exe` |
| 보관 | 철회 전 상태는 로컬 브랜치 `backup/chatgpt-v0.198`(`6ba7728`) |
| Claude 기준점 | `16201a2` (v0.130) = `origin/main` |
| 배포 | GitHub 릴리즈·itch.io 최신은 v0.127 (배포 전 다시 확인) |

- **내보내기는 `APPDATA`를 바꾸지 않고 실행한다.** 테스트용으로 돌려 두면 내보내기 템플릿을 못 찾아 실패한다. 내보낸 뒤 새로 생긴 `docs/**/*.png.import`(추적 안 됨)만 지운다.
- 패키지 검사: `<콘솔 exe> --headless --main-pack <새 exe> -s <smoke.gd 복사본의 절대 경로> -- --stage=N` (이때는 `APPDATA`를 돌려도 된다). 배포 exe에 `-s`를 직접 주면 끝나지 않는다.
- 새 보스·무대 원화와 PNG(`art/source/`, `art/original/{observer,fortress,kraken,satellite,carrier,*_stage}/`), `scripts/*_art.gd` 중 보스·무대용, `tools/art/`의 추출기는 **지우지 않고 남겼다.** 게임은 읽지 않지만 exe에는 포함될 수 있다.
- 새 외형을 검사하던 테스트 7개는 삭제했다(백업 브랜치에 있음). `tests/capture/`의 새 외형용 캡처는 이제 동작하지 않을 수 있다.
- 관측자 어깨포 그림은 고정이라 저격 조준선이 포신 방향과 다르게 나갈 수 있다. 포신 회전은 사용자 결정 전에는 하지 않는다.

### 스테이지 (`scripts/stages.gd`, 월드맵 9칸+목적지 중 6개 제작)
1 관측자 `observer` · 2 탄막 요새 `fortress` · 3 크라켄 `kraken` · 4 결계 위성 `satellite`(플레이어 평가 최고) · 5 모함 `carrier` · 6 반응로(가칭) `reactor`. 스크립트는 `scripts/colossi/`.

### 외형
보스와 무대는 `scripts/colossi/*.gd`, `background.gd`, `ground.gd`의 코드 그리기다. 새 그림을 다시 시도하면 1280×720·전투 줌 0.54배에서 먼저 확인받는다.

## 실행과 테스트

PowerShell. 다른 컴퓨터에서는 설치 경로를 먼저 확인한다. `APPDATA`를 로그 폴더로 돌려 사용자 세이브·설정을 보호한다.

```powershell
Set-Location -LiteralPath 'C:\AI 작업물\ParryPierce'
$godotExe = 'C:\Users\JMS\Documents\Godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
$auditDir = (New-Item -ItemType Directory -Force 'logs/observer-handoff-check').FullName
$env:APPDATA = (New-Item -ItemType Directory -Force (Join-Path $auditDir 'appdata')).FullName
& $godotExe --headless --path . --import   # 새 checkout·PNG 변경 뒤. 끝난 뒤 테스트
if ($LASTEXITCODE -ne 0) { throw 'Godot import failed' }
foreach ($testName in @('test_rules', 'test_observer_motion', 'smoke')) {
    $logPath = Join-Path $auditDir "$testName.console"
    & $godotExe --headless --path . --script "tests/$testName.gd" *> $logPath
    $exitCode = $LASTEXITCODE
    Get-Content -LiteralPath $logPath -Tail 8
    if ($exitCode -ne 0 -or (Select-String -LiteralPath $logPath -Pattern 'SCRIPT ERROR|Parse Error|Compile Error|^FAIL  |FAILS [1-9]' -Quiet)) { throw "Test failed $testName" }
}
$tracePath = Join-Path $auditDir 'trace.txt'
& $godotExe --headless --path . --script tests/trace.gd -- "--out=$tracePath"
if ($LASTEXITCODE -ne 0) { throw 'Trace runner failed' }
if ((Get-FileHash -LiteralPath $tracePath).Hash -ne (Get-FileHash -LiteralPath 'tests/golden/trace.txt').Hash) { throw 'Trace differs from golden' }
```

- 종료 코드 0만 믿지 말고 성공 마커(`FAILS 0`, `smoke ok`, `stages ok`)를 확인한다. import와 테스트는 동시에 돌리지 않는다.
- 의도하지 않은 실패를 없애려고 golden만 갱신하지 않는다.

Git Bash:

```bash
GODOT="C:/Users/JMS/Documents/Godot/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
GODOT="$GODOT" bash tests/run.sh                  # 전체: 규칙, 스테이지 0~5 스모크, 골든 트레이스
GODOT="$GODOT" bash tests/run.sh --update-trace   # 의도한 동작 변경에서만
"$GODOT" --headless --path . -s "$(pwd -W)/tests/audit_rules.gd"  # 규칙 점검 약 2분. 0이 아니면 위반 또는 RULES.md 9장 예외
```

- 보스 대기 화면 캡처(창, 자동 종료): `tests/capture/bosses.gd -- --notutorial --notitle --out=<폴더>`. 배포 명령·디버그 키·플레이 기록은 이력 문서 「7. 명령어」를 본다.

## 작업 규칙과 금지 사항

### 소통·판단
- 답변·진행 안내·코드 주석·문서는 한국어, 커밋 메시지는 영어.
- **사용자가 요청하기 전에는 새 작업을 시작하지 않는다.** 대기 항목과 `아이디어노트.txt` 메모는 지시가 아니다.
- 새 콘텐츠는 RULES.md 안에서 만든다. 예외는 구현 전에 결정을 받아 9장에 적는다. 옛 지시와 규칙이 부딪치면 짚어서 묻는다.
- 재미·체감 판단은 사용자 몫이다(직접 플레이, 로그, 말로 피드백).
- 작업 종료 시 남은 사용 한도와 추가 크레딧을 실제 조회값으로 적는다.

### 코드·실행
- `C:\AI 작업물\CLAUDE.md`를 따른다: 가정을 드러내고 묻기, 요청만큼 단순하게, 무관한 코드 금지, 성공 기준 확인. 주변 코드의 이름·주석·관용구를 따른다.
- 화면 문구는 `Loc.t("한국어 원문")` + `scripts/loc.gd`의 `EN` 표. 영어에서도 버튼이 화면 밖으로 나가면 안 된다. 설명문은 간결하게, 정확한 피해 수치·픽셀 범위는 뺀다.
- `config/name="Parry Pierce (prototype)"`은 **바꾸지 않는다**(저장 폴더 이름).
- **PC 대상. 모바일 계획은 폐기, 관련 코드도 제거됨** — 터치·모바일 코드·모바일 때문의 아트/입력 제한을 추가하지 않는다.
- 실험·테스트는 `--headless`만. 게임 exe도 실행해 보지 않는다. 예외는 자동 종료되는 `tests/capture/*.gd`와, 요청받은 새 빌드의 실행 검증이다.
- 테스트·캡처 스크립트는 `persist=false` Profile, 텔레메트리 끔. 사용자 저장·로그를 지우지 않는다.

### 아트
- **새 그림은 모두 [도트 규격](docs/ART_PIXEL.md)을 따른다** (2026-12-22): 전투 화면 640×360 도트, 공용 팔레트. 보스도 같은 크기의 도트로 그린다(2배 규칙은 취소). **관측자는 새 도트 그림으로 게임에 들어갔다** (`scripts/colossi/observer.gd` 그리기 부분, 판정·박자는 그대로). **기체·탄·이펙트·공격 예고도 모두 새 도트로 바뀌었다** (`scripts/dot_fx.gd`, 도트 판 `scripts/dot_layer.gd`). 옛 `sprites.gd`·`effect_art.gd`는 지웠고, 옛 그림 `art/original/player|combat|effects`는 게임에서 쓰지 않지만 파일은 남겨 두었다. 그림을 고치면 `node tools/art/pixel/check.js`로 검수하고, 관측자는 `export_observer.js`, 나머지는 `export_fx.js`로 다시 내보낸다. 원·호·굵은 선·화살촉은 `dot_fx.gd` 도구로만 그린다(규격 4장). 도트 판에 그릴 때 지킬 것(가는 선의 투명도, `viewport/transparent_background`)은 규격 문서 6장에 있다.
- 관측자를 뺀 보스와 무대 외형은 원래 코드 그리기를 유지한다(2026-11-29). 철회 전 아트 제작 기준은 이력 문서와 백업 브랜치에 있다.

### 시험판·Git
- 새 시험판은 **사용자가 요청·승인할 때만.** 파츠 수정마다 만들지 않는다. 번호 exe는 **최신 2개만** 보관한다.
- 빌드 시: 다음 번호를 현재 파일·버전에서 정해 `config/version`만 올리고(`export_presets.cfg` 버전은 유지), `tests/run.sh` 통과 후 별도 위치에 export → 내장 에셋·실행·전투 캡처 확인 → 최종 경로로 옮긴다. 이전 exe의 검증 결과를 인용하지 않는다.
- 프리셋: 인계 문서의 최신 절차는 `Windows Desktop`(PCK 내장), 이전 작업 규칙은 플레이 기록이 켜지는 `Windows Telemetry`를 썼다. 빌드 전 용도를 확인한다. 1.0은 정식 출시용이다(0.99 → 0.101 식 정수 증가).
- 기능 단위 로컬 커밋. **원격 푸시는 큰 기능이 완성되고 실행 검증을 통과한 안정판에서만.** (옛 「매번 푸시」 규칙을 대체한다.)
- 커밋 메시지 `v0.XXX: 영어 요약` / `docs: 요약`, 공동 작성자 줄은 자기 이름으로.
- **커밋 금지:** `아이디어노트.txt`, `새 텍스트 문서.txt`, `.claude/`. `git add -A` 금지, 파일을 지정한다. 이 사용자 파일은 지우지 않는다.
- 줄바꿈은 LF. 편집 앵커는 CRLF·탭에 주의. `docs/art/*.png.import` 정리는 생성된 sidecar만 대상으로 한다.
- GitHub 릴리즈·itch 배포는 요청 또는 큰 변화 때만, 외부 공개이므로 먼저 확인받는다.

### 설계 원칙 (상세: RULES.md, [DESIGN_boss_principles.md](docs/DESIGN_boss_principles.md))
- 색: 금=패리 가능, 주황=잔탄, 보라=패리 불가, 진홍=근접, 청백·청록=플레이어, 붉은 선=표적. **근접 경고가 보이면 요격된다.**
- 보라+근접, 보라 둘은 겹치지 않는다. 동시 패턴 1~2개. **멍때림 금지** — 탄막 양이 줄지 않는지 확인한다.
- 보이는 위협 ≫ 실제 판정. 대기 모션은 판정·표적·발사점을 건드리지 않는다. 모든 보스가 「특정 행동 → 딜타임」을 답습하지 않는다.
- 탄막은 영역을 채우고 겨누는 사격은 보스당 하나. 호 공격 예고는 흐릿한 점선(`arc_trace`) — 진한 빨간 화살표·잔상 예고 금지.
- 패턴은 덜기보다 합친다. 보스 체력은 클리어 시간 × 측정 딜 속도로 정한다. 「높이=진행도, 반동 고도 유지」 개념은 폐기(재제안 금지).

### 코드 구조·함정
- 새 패턴·보스 작업 전에 이력 문서 「4. 코드 구조」를 읽는다(공격 모듈 인터페이스, 함께 고칠 파일, 테스트 함정).
- 핵심: `main.gd`(루프·판정), `player.gd`, `colossus_base.gd`, `attacks/attack.gd`. 기획은 코드보다 먼저 `docs/BOSS_*.md`.

## 다음 할 일

사용자의 새 요청부터 확인한다.

1. 차지음의 느낌과 박자, 요격 조준점, 원형 조준경(`snipe.gd`의 `RING_FROM` 130, `RING_TO` 38, `LOCK_COLOR`)과 크라켄 저격은 0.201 플레이 피드백을 기다린다. 크라켄은 박자 중에 다른 금탄이 패리를 가로채는지 본다. 박자 값(`BEAT` 0.38·`LAG` 0.035·`TRACK` 0.86)은 좋다는 평가를 받았으니 유지한다.
2. 요새 연발·대형 탄막은 플레이 피드백을 기다린다: 박자감, 0.25초 간격, 탄막 밀도(3페이즈 폭주가 가장 빽빽), 클리어 시간(연속 돌진으로 딜이 늘 수 있다. 체력은 로그를 보고 조정). 부채에 가끔 딸리는 유도탄은 그대로 두었다. 남은 확장(**대체**, 영역 탄막은 줄이지 않음): 모함은 2026-12-02 적용됨(아래 표) / 결계 위성 = 나중에 결정(그대로 두기를 권함) / 반응로 = 제외. 연발은 RULES.md 3.1 의 규칙(드라이브 뒤 0.25초)을 따른다. 다른 보스는 `sniper_muzzle`·`cannon_origin`을 만들어 발사점을 잇는다(`kraken.gd` 참고).

### 보류 (재개 요청 전에는 시작하지 않는다)
- 반응로 보스 리디자인.
- 보스 전용 짤뚱한 불꽃 추진 미사일(보스 제작 때까지). 관측자 어깨 독립 포대 옛 시안의 미적용 기록은 현재 기계 거인과 대조해 읽는다.

### 반응로 대기 항목 (v0.130 시점 기록, 현재도 유효한지 확인 — 상세는 이력 5·6장)
- 사용자 답 대기: 플레이 피드백(N=5 클리어 시간, 미로 난이도, 웹 성능), 가칭 확정(반응로·방열 코어·N=5), itch 재업로드·스크린샷·릴리즈. 클리어 기록 없음, 로그만으로 수치를 바꾸지 않는다.
- 확인 필요: 미로 화면 점유가 RULES.md 7장 상한(30~40%)을 넘음 / 지형 탄 「패리 불가」 결정 기록과 현재 패리 흡수 동작의 불일치.
- 낡은 문서: `README.md`, `docs/DESIGN.md`, RULES.md 머리말 버전, `export_presets.cfg` 버전.

## 참고 문서
[RULES](docs/RULES.md) · [보스 설계 원칙](docs/DESIGN_boss_principles.md) · [관측자 기획](docs/BOSS_observer.md)(옛 외형·UI는 코드와 대조) · [반응로 기획](docs/BOSS_capacitor.md) · [사운드](docs/SOUND.md) · [스토리](docs/STORY.md) · [용어](docs/GLOSSARY.md) · [이력](docs/HANDOFF_HISTORY.md)

## 이 문서 갱신 방법
- 기능 하나가 끝나면 「현재 상태」와 「다음 할 일」을 **덮어써서** 갱신한다.
- 지난 내용·버전별 기록은 `docs/HANDOFF_HISTORY.md` 상단 머리말 아래에 추가한다. 여기에 이력을 쌓지 않는다.
