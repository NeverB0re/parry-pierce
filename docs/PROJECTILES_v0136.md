# 첫 구형 유도탄 확정·꼬리 개선 — v0.136

2026-11-03. 사용자가 다시 첨부한 **처음 구형 시안**을 최종 선택했다. 복잡한 내부 무늬·번개·불꽃 시안과 후속 세 가지 모션 비교는 진행하지 않는다. 선택한 단순한 황금색 구체, 주황 테두리, 우상단의 작은 반사광, 짧은 곡선 꼬리를 게임에 연결한다.

![사용자가 확정한 기준](art/homing-selected-reference.png)

## 실제 표시

- 본체는 회전시키지 않는다. 완전한 구형에 고정된 표면 반사광이므로, 속도에 따라 눈동자처럼 도는 문제를 피하고 꼬리로 이동 방향을 보여 준다. 추가 표면 무늬나 맥동을 넣지 않았다.
- 유도탄만 실제 지나온 위치를 최대 12개, 약 72 월드 픽셀까지 보관한다. 반사 직후 이력을 초기화하고, 빠른 반환탄도 짧은 꼬리를 유지한다. 속도·선회·수명·피해·판정·발사 수는 변경하지 않았다.
- 주탄·잔탄 꼬리의 시작 불투명도를 각각 0.24→0.82, 0.18→0.72로 높이고 폭·길이를 조금 늘렸다. 끝은 가늘고 투명하게 사라진다. 어두운 받침을 함께 그려 밝은 바탕에서도 구분한다. 튜토리얼도 맞췄다.
- 모든 꼬리는 여전히 한 삼각형 메시 명령으로 모은다. 인덱스를 한 번 확보하고, 수천 발의 일반 탄에는 위치 이력을 만들지 않는다. 잔탄의 별 모양, 주탄의 금색, 반환탄의 청록색은 유지한다.

| 종류 | 기본 줌 0.54에서 본체 너비 |
|---|---|
| 잔탄 | 약 10.8px |
| 주탄·용융물 | 약 20.8px |
| 구형 유도탄 | 약 30.2px |
| 패리 가능한 대구경 주탄 | 약 45.4px |

순서는 잔탄 < 주탄 < 유도탄 < 대구경 주탄이다. 기존 물방울의 가로 약 36.3px보다 가로를 줄이고 세로를 맞춰 구형으로 정리했다. 보스 전용 짤뚱한 추진 미사일·배경 기믹탄·보스 몸체는 이번 범위에 포함하지 않는다.

## 원본과 재현

- 내장 `image_gen`의 이미지 편집으로 **선택한 사용자 첨부를 참조**해 본체만 제작했다. 후속 구형 시안을 새 기준으로 삼지 않았다.
- 생성 원본: `art/source/combat/homing-round-source.png`.
- 오프라인 정리: `tools/art/export_homing_round.gd`. 32×32 셀, 28×28 사용 영역, 6색, 이진 알파, 중심 피벗이다. 꼬리는 PNG에 굽지 않고 이동 이력으로 그린다.
- 런타임: `art/original/combat/homing_round.png`, `return_homing_round.png`. `CombatArt.projectile`의 유도탄 매핑만 바꾸고 시작 시 캐시 수는 56장을 유지한다. 이전 A 본체·원본은 이력으로 보관한다.

실제 생성 프롬프트:

```text
Use case: precise-object-edit. Input image is the SELECTED and APPROVED design reference. Extract and faithfully redraw ONLY the circular homing projectile BODY from the attached pixel art design, as a clean transparent-background production sprite. Preserve its original appearance closely: a simple round yellow-orange body, narrow orange/red-orange shadow rim and thin very dark outline; small ivory highlight at the upper right. Low-detail chunky pixel art with flat colors. Approximately 24 by 24 logical-pixel circle centered in a square canvas with ample transparent margin. Round symmetrical outer silhouette. The upper-right highlight is a surface reflection, never an eye or central pupil. Do not reinterpret as a sun, bomb or fireball. Remove the entire brown curved tail (will be animated by the game separately), all background, title frame and Korean text. Output ONLY one circle body, no tail, no effects, no particles, no glow, no text, no gradients, no extra variants. Transparent background with crisp alpha. Do not include the tail stub. Keep the approved simple shape and subdued threat level.
```

## 렌더 검토

![명암·기본 줌·조준 줌·밀집](art/projectile-visibility-v0136.png)

![반응로 배경의 실제 클래스 렌더](art/projectile-reactor-v0136-combat.png)

`tests/capture/projectile_revision.gd`와 `combat_stages.gd`로 재현한다. 유도탄의 꼬리도 실제 조향을 진행한 위치 기록을 배치해 그렸다. 비교용 정지 연출이며 자연 플레이 기록·체감 시인성 검증은 아니다.

## 검증

- 최종 `tests/run.sh` 통과: 규칙, 아군 21,369 확인, 공용 아트 203 확인, 6스테이지·터치 스모크. **트레이스 같음**. `logs/homing136-suite-final.log`.
- 공용 아트 검사에는 구형·반환형 알파, 크기 순서, 수명이 다한 앞 탄 뒤의 이력 압축, 실제 방문 위치만 기록하는지, 반사·제거·초기화, 빠른 반환탄의 꼬리 길이 제한을 포함했다.
- `Windows Telemetry`의 `ParryPierce0.136.exe`를 내보냈다. 프로젝트 경로를 주지 않고 `logs/`에서 내장 패키지를 읽어 아군·설정·메인 씬 **21,376 확인**, 공용 아트·소스 제외 **206 확인**, 모두 FAILS 0. 패키지 반응로 600프레임 스모크 통과.
- 스모크 종료 시 기존에도 보이던 ObjectDB 종료 경고가 8건 있었다. 이 경고를 이번 변경으로 해결한 것으로 보고하지 않는다.
- 자동 종료 렌더 캡처로 명암·축소·배경을 검토했다. 실제 플레이에서 꼬리가 충분히 선명하고 자연스러운지는 후속 사용자 피드백이 필요하다.
- 최신 로컬 실행 파일은 0.135와 0.136 두 개다. 원격 푸시·릴리즈·업로드는 하지 않았다.

2,500발 `_draw` CPU 확인: 기존 v0.135 약 1.48ms, 초기 변경 약 2.57ms, 인덱스 확보 후 약 2.25ms였다. 어두운 받침과 선명한 꼬리 때문에 명령 생성 비용은 증가한다. 별도 GPU·웹·전체 프레임 성능으로 확대 해석하지 않는다. 공용 입자 효과는 변경하지 않았다.
