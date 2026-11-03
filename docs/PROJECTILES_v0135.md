# 공통 탄·꼬리 적용 — v0.135

선택한 잔탄·주탄·A형 유도탄과 자연스러운 꼬리를 게임에 연결했다. 보스 전용 짤뚱한 추진 미사일은 기존 결정대로 보스 아트 단계까지 보류한다.

## 표시 기준과 연결

| 용도 | 표시 | 기본 줌 0.54의 본체 외곽 너비 |
|---|---|---|
| 잔탄 | 주황 네 갈래 별, 매우 짧고 약한 꼬리 | 약 10.8px |
| 주탄·용융물 | 같은 금색 원형 본체, 밝은 심 | 약 20.8px |
| 유도탄 | A 물방울 탄두, 노란 중심·붉은 주황 외곽 | 약 36.3px, 세로 약 25.9px |
| 패리 가능한 대구경 주탄 | 같은 금색 원형을 확대 | 약 45.4px |

이 너비는 PNG 사용 영역과 표시 배율로 계산한 어두운 받침 포함 크기다. 명암·회전에 따라 실제 읽히는 밝은 부분은 더 작다. 잔탄보다 주탄이 약 1.9배 넓다. 용융물의 포물선·종류 분류는 유지하고 외형만 주탄과 통일했다. 요새 대구경 주탄도 금색을 유지하되 외곽 장식을 덜었다. 모함 배경 기믹탄은 변경하지 않았다.

유도탄은 실제 속도 방향을 향해 회전한다. 그림 전용 `wake_dir`가 최근 방향을 약간 늦게 따라가 짧은 꼬리를 휘게 한다. 반사되면 방향 이력을 초기화해 예전 꼬리가 반대쪽으로 튀지 않게 한다. 반환탄은 같은 알파·형태를 청록색으로 표시한다.

직사각형 다중 선 꼬리를 끝으로 갈수록 가늘고 투명해지는 삼각형 메시로 바꿨다. 유도탄만 짧은 곡선 구간을 사용한다. 모든 꼬리는 한 번의 삼각형 배열 명령으로 모아 그리며, 탄마다 노드를 만들지 않는다. 반복문 안의 임시 인덱스 배열도 제거했다. 튜토리얼의 주탄·잔탄·대구경 탄도 같은 형태와 상대 크기, 가늘어지는 꼬리로 맞췄다.

## 에셋과 재현

- 원본: `art/source/combat/homing-a-source.png`, 내장 이미지 생성 도구로 v4 A를 참고해 본체만 제작했다.
- 내보내기: `tools/art/export_homing_a.gd`의 크롭·최근접 샘플링·6색·이진 알파·색 대응. 32×32 셀, 사용 영역 28×20, 피벗 (16,16), 오른쪽이 전방이다.
- 런타임: `art/original/combat/homing_a.png`, `return_homing_a.png`. 기존 54장과 합쳐 56장을 시작 시 캐시한다. 사용처는 `CombatArt.projectile`이며 공통 탄의 외형을 매핑한다.
- 시안·원본은 실행 패키지에서 제외한다. 원래 이미지와 프롬프트 기록은 보관한다.

### 실제 본체 제작 프롬프트

```text
Use case: stylized-concept. Create ONE transparent-background production pixel-art sprite of the selected HOMING A projectile in the TOP LEFT panel of the reference board. Reference board is style and identity guide only. Output just one isolated projectile BODY facing RIGHT, no sheet, no labels, no background. Compact directional teardrop energy warhead about 1.4 times wide to high, built for a 28x20 logical-pixel shape. Rounded broad middle, integrated softly pointed nose to the right, narrowing rear at left. No fins, no appended arrow, no spikes, no rings, no metal parts. Bright yellow/gold body at least half the colored surface, warm ember red-orange outer shading band and dark navy backing edge. Small ivory round core shifted just slightly forward but center still bright. Four or five flat colors, coarse stepped pixel clusters, no gradients, no texture noise. No external glow. DO NOT DRAW ANY TAIL, flames, motion lines, particles, wisps, or anything ahead of the nose. Sprite body only with ample transparent margin. Do not include any other content from reference. This will rotate to its velocity direction in the actual game.
```

## 렌더 검토

![명암·실제 줌·회전·밀집](art/projectile-visibility-v0135.png)

![반응로 실제 클래스 렌더](art/projectile-reactor-v0135-combat.png)

`tests/capture/projectile_revision.gd`는 실제 런타임 탄을 기본 줌 0.54 / 조준 줌 0.459와 남청·밝은 회색 바탕에서 렌더한다. 방향을 바꾼 유도탄, 반환형, 밀집 잔탄·주탄을 포함한다. `combat_stages.gd`로 반응로 배경에서도 확인했다. 비교를 위해 배치·정지한 캡처이며 자연 플레이 기록은 아니다.

## 검증

- 전체 `tests/run.sh`: 규칙·아군·공용 아트, 6스테이지와 터치 스모크 모두 통과. **트레이스 같음**. 로그 `logs/projectile135-suite.log`.
- `tests/test_combat_art.gd`: 56장·알파·색, 실제 매핑의 본체 크기 순서, A형 비율·반환형 알파, 꼬리 방향 지연·반사 초기화·삭제·배열 압축·초기화까지 **196 확인, FAILS 0**.
- 2,500발의 `_draw` 명령 생성 CPU 중간값은 같은 장치에서 기존 약 1.34ms, 최종 약 1.43ms였다. 첫 구현 약 2.06ms에서 반복 임시 배열을 줄였다. GPU·웹·전체 프레임 성능의 증거로 확대하지 않는다. 공용 입자 코드는 변경하지 않았다.
- 속도·추적·수명·탄 수·피해·판정 반지름·무적·흡수·반사 규칙은 유지했다. 꼬리의 지연 방향은 그림에만 사용한다.

## 패키지

Windows Telemetry `ParryPierce0.135.exe` 내보내기 성공. exe를 직접 실행하지 않고 프로젝트 루트와 분리한 `logs/`에서 `--main-pack`으로 검사했다. 아군·설정·메인 씬 21,376 확인, 공통 아트·제외 항목 198 확인 모두 FAILS 0. 내장 패키지의 반응로 600프레임 스모크도 통과했다. 원격 푸시·릴리즈·업로드는 하지 않았다.
