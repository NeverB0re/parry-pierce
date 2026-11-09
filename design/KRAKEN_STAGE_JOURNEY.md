# 크라켄 전투 여정과 에셋 제작 기획

2026-11-09 · 3스테이지 시각 방향 및 v0.175 무대 연결.

작은 기체가 거대한 적의 공격을 기회로 바꿔 부위를 해체한다. 크라켄에서는 **끊은 촉수 → 꺼진 연결선 → 사라진 방어판 → 노릴 외눈 → 획득한 강습 코어**가 눈으로 이어져야 한다. 이 한 스테이지에서 진입·전투·보상까지 기준을 세운 뒤 결계 위성과 모함에 적용한다.

## 네 장면의 목표

| 장면 | 현재 게임 캡처에서 보이는 것 | 제작할 시각 단서 | 장면 검수 |
|---|---|---|---|
| 1. 진입 | [전체](../docs/art/kraken-journey-wide.png). 거대한 외형은 드러나지만 공용 벽면은 크라켄의 장소라는 단서가 약하다. | 깊은 정비 갱도. 먼 상단 교량, 어두운 외곽 기둥, 가운데의 큰 저대비 면. 용암 경계와 기존 발판만 조종에 필요한 밝기를 준다. | 전체 화면에서 보스의 세로 크기, 발판과 바닥 위험을 구별한다. 전투 줌에서 장식이 촉수 끝을 가리지 않는다. |
| 2. 촉수 절단 | [절단 확대](../docs/art/kraken-journey-damage-close.png). 떨어지는 마디, 단선, 방어판 빈자리는 존재한다. 끊긴 뿌리와 빈 판이 같은 사건이라는 단서는 짧다. | 기존 절단 이벤트를 기준으로 절단부가 먼저 밝아지고, 대응하는 연결선과 판이 짧게 반응한 뒤 꺼진다. 남은 연결선과 판에는 기존 정상 상태를 유지한다. | 숫자나 설명을 가리고 봐도 어느 촉수를 끊었고 어떤 판이 빠졌는지 읽는다. 절단 잔광은 진홍 요격 경고와 구분한다. |
| 3. 외눈 노출 | [최종 코어 노출](../docs/art/kraken-journey-exposed.png). 하단 문구는 선명하지만 넓은 화면에서 다음 표적은 작은 외눈이다. | 판이 빠져 실루엣이 간결해진 외눈에 시선을 모은다. 공격 가능 상태에서는 눈의 안쪽 면과 윤곽을 짧게 강조하고 하단 바 문구가 이를 확인한다. | 판이 없는 외눈과 최종 코어 노출을 다른 상태로 읽는다. 방어막 파괴 연출을 최종 타격 가능 이벤트와 혼동하지 않는다. |
| 4. 코어 획득 | [첫 격파 보상](../docs/art/kraken-journey-reward.png). 강습 코어 이름이 기록·남은 실드와 같은 줄에 들어 있다. | 첫 격파 결과에 강습 코어의 이름과 고유 실루엣을 주 정보로 배치한다. 외눈의 원형과 끊긴 사슬 두 마디를 간결한 후보로 비교한다. 같은 상징을 항로도 노드의 획득 표시와 코어 장착 화면에 재사용한다. | 처음 얻은 보상과 재전투 결과를 구분한다. 한·영 기본 창과 작은 창에서 획득 내용과 다음 행동이 먼저 읽힌다. |

진입 캡처는 전체 배치를 보기 위한 고정 카메라다. 절단·노출은 독립적으로 만든 비교 상태라 하나의 연속 플레이 기록과는 구분한다. 보상 캡처는 저장을 끈 임시 프로필에서 실제 승리 처리 경로를 호출했고, 크라켄의 첫 격파 보상으로 강습 코어가 들어온 것을 확인했다.

## 제작 순서

1. **무대 구성 시안.** [정비 갱도 v1](../docs/art/kraken-shaft-concept-v1.png)의 위쪽은 전체, 아래쪽은 전투 거리다. 깊이와 명도 배치의 방향을 채택할 후보로 둔다. 생성 이미지가 바꾼 보스 크기·외곽 기둥 간격·장식 위치는 실제 게임 좌표의 기준으로 쓰지 않는다.
2. **환경 부품 제작과 등록.** 먼 갱도 벽, 상단 교량 실루엣, 중간층 수직 리브, 좌우 벽/천장 마감, 발판 상판·몸체 순서로 나눈다. 용암은 기존 동적 표면 위에 낮은 대비의 가장자리 장식만 검토한다. 배경은 현재 시차와 카메라에 맞추고 발판 윗면·경기장 경계·용암 판정은 기존 좌표를 기준으로 한다. 3스테이지에서만 테마를 켜고 1·2스테이지와 궤도 무대의 복귀를 확인한다.
3. **절단과 외눈 노출 검수.** 같은 무대에 정상·절단·방어판 붕괴·최종 코어 노출을 나란히 렌더한다. 일반/작은 창, 진입/전투 거리, 밀집 탄막에서 기체·주탄·잔탄·요격 표지의 대비를 본다. 연결선의 반응이나 외눈 강조가 필요하면 기존 사건의 표시만 다듬는다.
4. **보상과 항로도.** 강습 코어 상징의 작은 크기 시안부터 만들고, 결과·획득 노드·장착 화면 순으로 연결한다. 첫 획득·재클리어·기존 저장 세 경우를 검수한다. 실제 장착 효과와 다음 스테이지 선택은 현재 상태를 사용한다.
5. **다음 보스.** 크라켄의 네 장면이 한 흐름으로 읽히면 결계 위성의 잠김·균열·개방·코어 보상에 같은 기준을 적용한다.

## 무대 적용 결과 v0.175

원본 시트를 먼 벽·교량·리브·경계 벽·천장 보·발판 여섯 장으로 분리했다. 원본의 반투명 번짐을 걷고 역할별 팔레트와 여백을 고정했다. 먼 배경과 중간 기둥은 기존 시차 레이어를 사용한다. 벽과 천장은 경기장 경계에 맞추고 발판은 기존 상판 좌표, 가라앉기와 균열 표시를 공유한다. 용암의 열기, 표면 움직임과 피격 좌표는 코드에서 정한다. [제작 원본과 정확한 프롬프트](../art/source/kraken_stage/PROMPTS.md)

- [진입 전체](../docs/art/kraken-vshaft-wide.png) · [전투 거리](../docs/art/kraken-vshaft-combat.png) · [밀집 비교](../docs/art/kraken-vshaft-dense.png)
- [촉수 절단](../docs/art/kraken-vshaft-damage-close.png) · [최종 노출](../docs/art/kraken-vshaft-exposed.png) · [시작 발판](../docs/art/kraken-vshaft-shaft-platform.png)

밀집 장면은 배경 대비를 확인하기 위해 탄을 배치한 비교 상태다. 시안보다 벽과 용암의 간격이 좁아 보이는 전체 컷은 실제 경기장 좌표와 검수용 줌의 결과다. 다음에는 무대 안에서 절단부, 끊기는 선, 사라지는 방어판이 한 사건으로 읽히는지 확인한다.

## 시안 출처와 재현

환경 시안은 내장 image_gen으로 제작했다. 참조는 [크라켄 전체](../docs/art/kraken-v0159-wide.png)와 v0.170 실제 렌더의 전투 장면 `logs/render-baseline-v0170/stage-3.png`다. 불투명 배경을 사용했다. 런타임용 분리 부품이 아닌 구성 검토용 이미지다.

```text
Create a single environment ART-DIRECTION concept board for Parry Pierce stage 3, Kraken, using the TWO provided actual game screenshots as reference. Two equal wide 16:9 panels stacked vertically, no labels, no borders except narrow dark separator. Top panel: full boss and arena entrance, preserve exactly the screenshot's camera scale, boss, player, floor height and playable horizontal bounds. Bottom panel: existing close combat view, preserve Kraken silhouette, eye, claws and wires and reserve large quiet space behind combat paths, preserve the small player and combat color codes. Paint ONLY the stage environment to communicate an original maintenance shaft that once housed this mechanical abyssal machine: very large layered slate and petrol-gray recesses, two dark outer vertical structural ribs, a sparse distant bridge silhouette high in the shaft, low-contrast mineral exhaust haze made of clean flat stepped pixel clusters. Dim muted rust metal and slate outside the center, amber restricted to the already existing narrow lava edge at the base. The center behind the dark teal limbs is a quiet slightly lighter slate plane, each large shape cleanly bounded, with subdued values so cream joints, orange bullets, gold highlights, and eye stay dominant. Dark grounded late-16-bit arcade pixel graphics, deliberate crisp clustered pixels, no dither or gritty weathering, no busy pipes, no new platforms or obstacles, no glowing fixtures, no purple decorations, no extra creatures or symbols, no new UI or typography. This is a stage environment concept, not a new boss design or an atlas. The result must feel vertical, vast, and easy to read at normal play distance.
```

기준 장면은 `tests/capture/kraken_study.gd -- --tag=journey --states=wide,damage-close,exposed,journey-reward`로 재현할 수 있다. 캡처 로그에는 기존 GLES3 MSAA 미지원 및 종료 리소스 정리 경고가 남았다.
