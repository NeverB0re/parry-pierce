# 인수인계서 — Parry Pierce

> 2026-12-24 기준. 현재 상태·실행법·규칙·다음 할 일만 담는다. 150줄 안팎을 유지한다.
> 지난 기록과 줄이기 전 전문은 [docs/HANDOFF_HISTORY.md](docs/HANDOFF_HISTORY.md)에 있다. 통째로 읽지 말고 버전·제목으로 검색해 필요한 구간만 읽는다.
> 게임 규칙의 기준은 [docs/RULES.md](docs/RULES.md)다. 이 문서와 어긋나면 RULES.md와 코드를 믿고, 이 문서를 고친다.
> 판단 우선순위: 사용자 최신 결정 → 해당 버전 코드·검사 → 최근 결정 문서 → 일반 규칙·옛 기획.

탄을 패리한 에너지로 거대 병기(콜로서스)에 돌진해 부수는 2D 보스 러시 액션이다. 사거리 무기가 없다.
Godot 4.7.2 stable, GDScript, `gl_compatibility`, 기본 창 1440×900. 폴더 `C:\AI 작업물\ParryPierce`.
저장소 https://github.com/NeverB0re/parry-pierce (공개, `main`만 사용).

## 현재 상태

| 대상 | 상태 |
|---|---|
| 최신 시험판 | `ParryPierce0.218.exe` ("Windows Telemetry", `--export-release`). SHA-256 `4f56d700f96cbeb2994bcc733fbe1841f04cac413dabdf179be656c867f4b698`. 전체 테스트·패키지 검사·exe 실행·저격 조준경(전투와 튜토리얼) 캡처 통과. 함께 보관: `0.217.exe` |
| 0.218에서 바뀐 것 (플레이 전) | 저격 패리: 조준경이 맞물리는 순간의 앞뒤(3박 -0.03 ~ +0.09초)에 누르면 PERFECT. 전에는 3박 -0.01 ~ +0.06초라 보고 누르면 늦어서 맞았다. 탄이 패리 범위에 닿은 뒤 0.075초 동안 몸으로 파고든다(`projectiles.gd`의 `SNIPE_SETTLE`). 박자·발사 시각·다른 공격의 패리 판정은 그대로. 돌진 무적은 저격탄이 패리 범위에 닿은 순간부터 통과로 친다. 조준경은 더 크게 시작한다(시작 반지름 130 → 170, `RING_FROM`. 튜토리얼 그림은 자리가 좁아 그대로). 조준경 색: 1박·2박은 밝은 선홍으로 번쩍이고 3박에 맞물릴 때만 금색 (전에는 세 박자 모두 노랗게 번쩍여 언제 누를지 헷갈렸다) |
| 0.217에서 바뀐 것 | 0.216 플레이 의견 반영. ① 모든 보스의 근접 경고를 은은하게 (공용 `melee_warn.gd`, 요새 압착의 정지선·화살은 `press.gd`) ② 크라켄 저격은 끊을 수 없다. 전에는 방어막·코어 어디를 때려도 끊겼다. 다른 보스는 원래대로 쏘는 시스템을 직접 때려야 끊긴다 ③ 저격 조준경이 박자마다 90도씩 꺾이며 세 단계로 작아진다 (`snipe.gd`의 `lock_stage`, 박자·소리는 그대로) ④ 크라켄이 뚝뚝 끊겨 보이던 것: 성능 문제가 아니라(자동 측정 60fps 유지, 한 프레임 4~6ms) 느린 움직임이 도트 한 칸씩 넘어가 그림이 초당 25~29번만 바뀐 탓. 몸 전체를 매끄럽게 떠다니게 해 59~60번이 됐다 (`kraken.gd`의 `_apply_recoil`). 부위끼리의 움직임은 규격대로 한 칸 단위 |
| 0.216에서 바뀐 것 | ① 크라켄을 승인된 강철 오징어(D안) 도트 그림으로 교체. 눈꺼풀 없는 눈알이 플레이어를 따라 본다 ② 촉수 대기·근접공격 모션을 둥근 곡선으로 고침(내려치기·추격의 직각 꺾임 제거). 박자·피해·속도는 그대로, 휘두르는 촉수 모양은 조금 달라졌다. 화면 곡선은 `kraken.gd`의 `arm_path`, 판정은 척추 `spines` ③ 메인 화면 배경이 멈춰 있던 것을 고침(`title_scene.step`을 부르는 곳이 없었다). 거인 숨쉬기, 파란 잔광 돌진, 밀려남 ④ 촉수 마디를 곧은 윤곽으로 다듬고, 촉수 판정·요격 표시였던 금빛 테두리를 없앴다(금색은 패리 색). 크라켄 근접 예고는 빨간 빗금 구역과 촉수 위 경고선, 요격 가능 표시는 공용 붉은 조준점이 맡는다 ⑤ 촉수가 짧아질 때 첫 마디가 어깨 원판 위로 튀어나오던 것을 고침(`kraken.gd`의 `SOCKET`) |
| 0.215에서 바뀐 것 (플레이 전) | ① 틀을 관측자·크라켄·결계 위성·모함으로 넓혔다. 크게 달라진 곳은 크라켄(빈 시간에 금색 저격 한 발, 긴 공백 없음, 전보다 촘촘함)과 모함(돌격이 오래 빠지지 않음). 전후 수치는 틀 문서 7장. 반응로는 제외 ② 요격할 공격이 경로에 있으면 조준선이 무제한 사거리를 보여 준다(전에는 고정·사거리는 되는데 표시만 짧았다). **크라켄이 너무 바쁘지 않은지 플레이로 확인해야 한다** |
| 0.214에서 바뀐 것 | [패턴 설계 틀](docs/DESIGN_pattern_framework.md)(초안)을 탄막 요새에 시험. 코드 `colossus_base.gd`의 `pick_move`, `fortress.gd`의 `CYCLE`. 플레이 평가: "느낌이 괜찮네", "새로운 패턴 규칙이 꽤 잘 돌아가는거 같아". 요새 클리어 시간은 따로 의견 없음 |
| 알려진 간헐 실패 | `test_rules`의 "carrier jam: hitting the leader ends its snipe and the squad's turn". 난수에 따라 60번 중 5번쯤 실패하고 0.213에서도 같다. 원인 미확인, 이 항목만 실패하면 다시 돌려 확인한다 |
| 0.212에서 바뀐 것 (플레이 전) | 0.211은 "아주 맘에 들어" 평가. 일반 돌진·일반 패리 드라이브 사거리 +30%(약 730 / 1250px, 속도만 올리고 시간은 그대로), 저격 남은 발수 점 삭제, PERFECT 드라이브·완전 동조 일격으로 저격 끊기, 조준선 3 → 2도트, 가까운 저격탄은 포구에서 가속해 튀어나온다(닿는 박자는 그대로). 전체 테스트 통과. 전투 기록(trace)은 사거리 변경 때문에 새로 만들었다(속도를 되돌리면 예전 기록과 같다) |
| 0.213에서 바뀐 것 (플레이 전) | 기체 푸른 분사가 회전·낙하 중에 몸통 가운데에서 나오던 것을 고쳤다. 원인은 이동 꼬리가 기체 중심의 경로를 따라간 것. 이제 노즐에서 뿜긴 자취(`exhaust_path`)를 그리고, 낙하를 줄이는 동안은 굵은 역추진 불꽃(`RETRO`)이 나온다. 공격 돌진 꼬리는 그대로 |
| 플레이 의견 대기 | 0.212·0.213·0.215·0.217·0.218: 위 항목. 0.211: 요새 클리어 시간. 0.208~0.210: 탄막 요새·관측자 새 도트, 도트 UI, 점수, 코어 그림. 그 전 것 중 의견이 없는 것: 요새 연발·대형 탄막, 모함 편대장 저격, 요새 체력 200(목표 약 1분 초중반) |
| 결정 대기 (코어 검수) | ① 반사: 설명은 모든 리버스 드라이브인데 실제로는 PERFECT만 발동(`player.gd`) ② 강습: 크라켄·모함 말고는 거의 쓸모없음 ③ 방열: 한 판에 0~3번 맞는 자동 효과라 가장 약함. **제안만 했다. 사용자 결정 뒤에 고친다** |
| 도트 그림이 된 것 | 기체, 탄, 이펙트, 공격 예고, 관측자, 탄막 요새, 크라켄, UI 전체, 코어 |
| 아직 코드 그리기 | 결계 위성, 모함, 반응로, 무대 배경 (v0.130의 원래 외형) |
| 저격 | 관측자·크라켄·모함은 단발, 요새는 연발(2~3발). 규칙 RULES.md 3.1, 코드 `snipe.gd`. 박자(`BEAT` 0.38)는 좋다는 평가라 유지한다 |
| 타격감·콤보·점수 | 세기 4단계 `IMPACT` 표(`main.gd`), 콤보·점수 규칙 RULES.md 1장, 값 `score.gd`. S 기준은 플레이 기록 20판으로 정한 시작값 |
| 모바일 | 폐기. 터치 코드도 모두 지웠다. Windows와 Web(PC 브라우저) 내보내기만 남긴다 |
| 배포 | GitHub 릴리즈·itch.io 최신은 v0.127 (배포 전 다시 확인). `origin/main` = `16201a2` (v0.130) |
| 보관 브랜치 (로컬) | `archive/before-cleanup-2026-12-23` = 폴더 정리 직전 전체, `backup/chatgpt-v0.198` = 철회한 보스·무대 새 외형 |

- **내보내기는 `APPDATA`를 바꾸지 않고 실행한다.** 테스트용으로 돌려 두면 내보내기 템플릿을 못 찾아 실패한다. 내보낸 뒤 새로 생긴 `docs/**/*.png.import`(추적 안 됨)만 지운다.
- 패키지 검사: `<콘솔 exe> --headless --main-pack <새 exe> -s <smoke.gd 복사본의 절대 경로> -- --stage=N` (이때는 `APPDATA`를 돌려도 된다). 배포 exe에 `-s`를 직접 주면 끝나지 않는다.
- 2026-12-23 폴더 정리: 쓰지 않는 원화·옛 문서·옛 캡처·이전 음악을 지웠다. 무엇이 어디로 합쳐졌고 어떻게 되찾는지는 [이력 문서](docs/HANDOFF_HISTORY.md) 맨 앞에 있다.
- 관측자 어깨포 그림은 고정이라 저격 조준선이 포신 방향과 다르게 나갈 수 있다. 포신 회전은 사용자 결정 전에는 하지 않는다.

### 스테이지 (`scripts/stages.gd`, 월드맵 9칸+목적지 중 6개 제작)
1 관측자 `observer` · 2 탄막 요새 `fortress` · 3 크라켄 `kraken` · 4 결계 위성 `satellite`(플레이어 평가 최고) · 5 모함 `carrier` · 6 반응로(가칭) `reactor`. 스크립트는 `scripts/colossi/`.

### 외형
관측자·탄막 요새·크라켄은 도트 시트(`art/pixel/`), 나머지 보스와 무대는 `scripts/colossi/*.gd`·`background.gd`·`ground.gd`의 코드 그리기다. 새 그림은 초안을 보여 주고 승인받은 뒤, 확대된 플레이 화면(1920×1104, 줌 0.54·0.459)에서 확인하고 적용한다.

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
- **새 그림은 모두 [도트 규격](docs/ART_PIXEL.md)을 따른다**: 기본 창 1440×900에서 720×450 도트, 공용 팔레트, 모든 도트가 같은 크기(보스도 2배로 하지 않는다). 매끈한 벡터 그림은 쓰지 않는다.
- 그림을 고치면 `node tools/art/pixel/check.js`로 검수하고 `export_{observer,fortress,fx,ui}.js`로 다시 내보낸다. 원·호·굵은 선·화살촉은 `dot_fx.gd` 도구로만 그린다(규격 4장). 도트 판에 그릴 때 지킬 것은 규격 6장에 있다.
- 승인된 디자인은 요청 없이 바꾸지 않는다. 메인 메뉴 배경은 더 자세히 만들지 않는다. 전투 HUD는 작게, 탄 아래층에, 평소엔 흐리게 둔다.

### 시험판·Git
- 새 시험판은 **사용자가 요청·승인할 때만.** 파츠 수정마다 만들지 않는다. 번호 exe는 **최신 2개만** 보관한다.
- 빌드 시: 다음 번호를 현재 파일·버전에서 정해 `config/version`만 올리고(`export_presets.cfg` 버전은 유지), `tests/run.sh` 통과 후 별도 위치에 export → 내장 에셋·실행·전투 캡처 확인 → 최종 경로로 옮긴다. 이전 exe의 검증 결과를 인용하지 않는다.
- 프리셋: 인계 문서의 최신 절차는 `Windows Desktop`(PCK 내장), 이전 작업 규칙은 플레이 기록이 켜지는 `Windows Telemetry`를 썼다. 빌드 전 용도를 확인한다. 1.0은 정식 출시용이다(0.99 → 0.101 식 정수 증가).
- 기능 단위 로컬 커밋. **원격 푸시는 큰 기능이 완성되고 실행 검증을 통과한 안정판에서만.** (옛 「매번 푸시」 규칙을 대체한다.)
- 커밋 메시지 `v0.XXX: 영어 요약` / `docs: 요약`, 공동 작성자 줄은 자기 이름으로.
- **커밋 금지:** `아이디어노트.txt`, `새 텍스트 문서.txt`, `.claude/`. `git add -A` 금지, 파일을 지정한다. 이 사용자 파일은 지우지 않는다.
- 줄바꿈은 LF. 편집 앵커는 CRLF·탭에 주의. `docs/`·`design/`·`logs/`는 `.gdignore`가 있어 Godot이 가져오지 않는다.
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

1. 0.218(저격 패리 타이밍·조준경 크기와 색), 0.217(은은한 근접 경고·세 단계 저격 조준경·크라켄 움직임)과 0.215(패턴 틀) 플레이 의견을 받아 반영한다 (위 "플레이 의견 대기"). 틀을 RULES에 넣을지는 사용자 결정을 기다린다 (틀 문서 10장). 관측자의 기다림 예외는 그대로 두기로 했다 (2026-12-24).
2. 코어 세 개(반사·강습·방열)는 사용자 결정 뒤에 고친다.
3. 저격 확장: 결계 위성은 나중에 결정(그대로 두기를 권함), 반응로는 제외. 다른 보스에 붙일 때는 `sniper_muzzle`·`cannon_origin`으로 발사점을 잇는다(`kraken.gd` 참고).

### 보류 (재개 요청 전에는 시작하지 않는다)
- 반응로 보스 리디자인.
- 보스 전용 짤뚱한 불꽃 추진 미사일(보스 제작 때까지). 관측자 어깨 독립 포대 옛 시안의 미적용 기록은 현재 기계 거인과 대조해 읽는다.

### 반응로 대기 항목 (v0.130 시점 기록, 현재도 유효한지 확인 — 상세는 이력 5·6장)
- 사용자 답 대기: 플레이 피드백(N=5 클리어 시간, 미로 난이도, 웹 성능), 가칭 확정(반응로·방열 코어·N=5), itch 재업로드·스크린샷·릴리즈. 클리어 기록 없음, 로그만으로 수치를 바꾸지 않는다.
- 확인 필요: 미로 화면 점유가 RULES.md 7장 상한(30~40%)을 넘음 / 지형 탄 「패리 불가」 결정 기록과 현재 패리 흡수 동작의 불일치.

## 참고 문서
문서 목록은 [README.md](README.md)의 「문서」 표에 있다. 새 문서를 만들기 전에 그 표의 문서에 넣을 수 있는지 먼저 본다. 버전별 보고서는 따로 만들지 않고 이력 문서에 적는다.

## 이 문서 갱신 방법
- 기능 하나가 끝나면 「현재 상태」와 「다음 할 일」을 **덮어써서** 갱신한다.
- 지난 내용·버전별 기록은 `docs/HANDOFF_HISTORY.md` 상단 머리말 아래에 추가한다. 여기에 이력을 쌓지 않는다.
