# Parry Pierce

적의 탄을 **패리**한 에너지로 거대 병기 콜로서스에 돌진해 부수는 2D 보스 러시 액션. 사거리 무기는 없다.
Windows PC, 키보드·마우스 전용이다. 화면은 720×450 도트 규격으로 그리고, 소리와 음악은 직접 합성한다.

- 바로 플레이: [Releases](../../releases)에서 Windows 실행 파일을 받는다. itch.io 배포 방법은 [itch/UPLOAD.md](itch/UPLOAD.md).
- 소스 실행: Godot **4.7**에서 이 폴더(`project.godot`)를 열고 F5.

## 조작

| 입력 | 동작 |
|---|---|
| 마우스 | 기체가 향하는 방향. 위로 두면 활공, 아래로 두면 빨리 떨어진다 |
| 좌클릭 | **돌진**. 처음 0.16초는 탄을 통과한다. 표적에 닿으면 약한 타격 |
| 좌클릭 꾹 | **차지 강습**. 강한 공격 돌진이며 근접 공격을 **요격**한다 |
| 우클릭 / Space 꾹 | **패리**. 탄을 받으면 느려진 시간에 조준하고, 놓으면 **리버스 드라이브**(가장 강한 일격) |
| R / Esc | 재시작 / 일시정지 메뉴 |

색으로 읽는다: 금색은 패리할 수 있는 탄, 주황은 잔탄, 보라는 패리 불가, 진홍은 근접(요격 가능), 청록은 플레이어.

## 진행

항로도에서 스테이지를 골라 콜로서스를 하나씩 처리한다. 처음 처리할 때마다 동력 코어를 얻고, 장착한 코어만 작동한다.
공격을 이어 가면 콤보 배율이 오르고, 콤보·시간·남은 실드·PERFECT 패리로 점수와 등급이 정해진다.

1 관측자 · 2 탄막 요새 · 3 크라켄 · 4 결계 위성 · 5 모함 · 6 반응로(구상 단계)

## 문서

| 알고 싶은 것 | 문서 |
|---|---|
| 지금 상태, 할 일, 작업 규칙 | [HANDOFF.md](HANDOFF.md) |
| 게임 규칙 (기준) | [docs/RULES.md](docs/RULES.md) |
| 그림 규격 / 소리 | [docs/ART_PIXEL.md](docs/ART_PIXEL.md) / [docs/SOUND.md](docs/SOUND.md) |
| 보스 설계 원칙 / 아직 안 만든 보스 | [docs/DESIGN_boss_principles.md](docs/DESIGN_boss_principles.md) / [docs/PLAN_colossi.md](docs/PLAN_colossi.md) |
| 패턴 설계 틀 (초안, 탄막 요새에서 시험 중) | [docs/DESIGN_pattern_framework.md](docs/DESIGN_pattern_framework.md) |
| 보스별 기획 | [관측자](docs/BOSS_observer.md) · [탄막 요새](docs/BOSS_fortress.md) · [결계 위성](docs/BOSS_satellite.md) · [모함](docs/BOSS_carrier.md) · [반응로](docs/BOSS_capacitor.md) |
| 코어 / 세계관 / 용어 | [docs/PLAN_upgrade.md](docs/PLAN_upgrade.md) / [docs/STORY.md](docs/STORY.md) / [docs/GLOSSARY.md](docs/GLOSSARY.md) |
| 지난 기록, 정리한 문서 찾기 | [docs/HANDOFF_HISTORY.md](docs/HANDOFF_HISTORY.md) |
| 그림·글꼴 출처 | [art/CREDITS.md](art/CREDITS.md) |

## 폴더

| 폴더 | 내용 |
|---|---|
| `scripts/` | 게임 코드. `main.gd`(루프·판정), `player.gd`, `colossus_base.gd`, `colossi/`(보스), `attacks/`(공격), `score.gd`, `pixel_ui.gd` |
| `art/pixel/`, `assets/` | 게임이 읽는 도트 그림 / 글꼴과 음악 |
| `tools/art/pixel/`, `design/` | 도트 그림을 만드는 스크립트 / 승인된 시안과 소리 제작 스크립트 |
| `tests/` | 규칙·화면·소리 테스트, `tests/capture/`는 화면 캡처 |
| `itch/` | itch.io 배포 자료 |
| `logs/` | 시험판의 플레이 기록 (저장소에 올리지 않는다) |

## 개발

- 테스트: `GODOT=<Godot 콘솔 실행 파일> bash tests/run.sh`. 창 없이 전부 돌고, 마지막에 동작 궤적을 `tests/golden/trace.txt`와 비교한다. 동작을 일부러 바꿨을 때만 `--update-trace`로 기준을 갱신한다.
- 배포 빌드에서 디버그 키와 플레이 기록은 꺼져 있다. `-- --debug` / `-- --telemetry`로 켠다.
- 디버그 키: F1 정보 표시 · F2 무적 · F3 공격 정지 · F4 코어 단계로 · F5 반속 · F6 튜토리얼 기록 초기화 · F7 코어 모두 얻기 · F8 진행 초기화(저장 삭제)
- 빌드: `godot --headless --path . --export-release "Windows Desktop" ParryPierce.exe`
