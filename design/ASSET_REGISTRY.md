# 에셋 등록부

2026-11-05 범위 변경: 사용자 지시로 모바일 출시·터치 UI 후속 제작/검수·Android 배포를 폐기했다. 아래 과거 제작/검수 기록의 모바일 항목은 이력이며 향후 요구가 아니다. PC에 모바일 배율/입력 영역/품질 제한을 적용하지 않는다. Windows/Web 및 PC 작은 창 대응은 유지한다.

기준: 실제 로더·보스 코드, 2026-11-05. 파일별 치수·알파·해시는 `asset_files.csv`. 아래 ID는 묶음 ID이며 세부 파일명은 CSV에서 추적한다. 현재 미사용 보관 파일도 삭제하지 않는다.

실측 PNG 318장 = 원본37 + `art/original`281. `original`의 일부는 이전 변형/보관 파일이며 현재 활성 로더 수와 같지 않다. 외부 Space Rage 보관 팩은 이 목록 밖이며 `.gdignore`로 게임에서 제외되어 있다. alpha 열은 Godot Image.AlphaMode(0=없음, 1=이진, 2=반투명)다. 새 LG-01 원본2172×724, 런타임1152×208(주 실루엣2091×328 영역을 크롭해 비율 유지); 다른 파일의 정확한 치수는 CSV를 따른다.

| ID / 역할 | 실제 위치·소비 코드 | 상태·애니메이션 | 밀도·투명·피벗 / 판정 관계 | 제작 상태 |
|---|---|---|---|---|
| PL-01 B 기체 | original/player, sprites.gd·player.gd | idle/attack × 좌우 bank5 | 64px셀·RGBA·중앙. 표시80world, hitradius12 별도 | 기존 승인 연결 |
| PL-02 방어·과열 | 같은 폴더·Sprites outline 캐시 | 몸체 무적/균열/실드/잔탄 누적 | 기체 피벗 공유, 상태값은 실제 Player·main 기준 | 기존 승인 연결 |
| PL-03 추진·호위기 | 같은 폴더 | 추진3단계×4, 호위기4 | RGBA·기체 뒤/실제 궤도 | 연결 유지 |
| CB-01 탄환 | original/combat·combat_art.gd | 잔탄/주탄/둥근 유도탄 및 아군 변형 | 중심 피벗. 크기와 판정 분리, 실제 궤적 | 기존 승인 연결 |
| CB-02 빔·경고·손상 | 같은 폴더 | 기존 광선·빗금·보라 방향·균열 | 코드 경로·폭으로 변환, 연속 위험 판정 보존 | 연결 유지 |
| FX-01 결과 효과 | original/effects·effect_art.gd | hit/parry/intercept/deflect/charge/pickup/smoke 각4, fire/shock/sync/fire_cyan 각6 =52셀 | 64×64·RGBA·고정 중심, 기존 슬롯 수/수명 | v0.145 사용자 호평, 유지 |
| FX-02 이동·돌진·흡수 | fx.gd·player.gd | 고정 길이 실제 위치 이력·코드 메시 | 실제 이동 방향, 판정 없음 | 기존 승인 유지 |
| OB-01 관측자 외장 | original/observer·observer_art.gd | 머리/흉갑/망토/갑옷/손/관절 등 | 부품별CSV치수, used rect 맞춤. 손목 피벗 별도, 관절 뒤 | 기존 승인 연결 |
| OB-02 포대·파괴 부위 | 같은 폴더·colossi/observer.gd | 정상/손상/파괴/눈 추적 | 어깨 위 발사점과 실제 표적 좌표, 비파괴 견갑과 대비 | 기존 승인 연결 |
| OB-03 검·방패·코어·고리 | 같은 폴더 | 큰 방패/원격 검/하트12면/렌즈16 | 코드 모션, 심장 앞쪽 검끝 가림, 지면/용암 정합 | 기존 승인 연결 |
| EN-01 1스테이지 | original/observer_stage·observer_stage_art.gd | 배경/경계6장, 기존 패럴랙스 | 반복 영역·UV, 시차/용암/발판은 코드 소유 | 기존 승인 연결 |
| BS-02 탄막 요새 | source/fortress·original/fortress·fortress_art.gd | 본체/정상·손상·파괴/개방/장갑8장 | 35 PNG·고정 셀/기준 부품·회전 포구/장갑 다각형. FT-01~09는 FORTRESS_ART.md | v0.152 수평 유압/실제 조준 유지, v0.153 환경 연결 |
| BS-03 크라켄 | source/kraken·original/kraken·kraken_art.gd·colossi/kraken.gd | 촉수 각자 준비/예고/공격/요격 | 같은 촉수 판정·패턴 수 유지 | [v0.159 정상 외장 정돈](KRAKEN_v0159.md),20부품 연결 유지 |
| BS-04 결계 위성 | colossi/satellite.gd | 결계·균열·개방·코어 | 두 결계/움찔 예외 보존 | 후속 P2 |
| BS-05 모함 | colossi/carrier.gd | 편대 생존 상태·주포·전용 거대탄 | HP링 없음. 짧은 추진 미사일은 이 보스 전용 검토 | 후속 P2 |
| BS-06 반응로 | colossi/reactor.gd | 방열판 과열·방벽·대폭발 | HP링 없음, 실제 벽·기존 사이클/충전 횟수 유지 | 후속 P2 |
| EN-02 후속 환경 | original/fortress_stage·fortress_stage_art.gd·background/ground/press | 요새 산업/경계/발판/압착판8자산, 나머지는 코드 | 기존 시차·판정·경고 유지, 낮은 대비 | 요새 v0.153 연결·환경44/17렌더, 나머지 후속 P2 |
| EN-03 정비 갱도 | original/kraken_stage·kraken_stage_art.gd·background/ground | 먼 벽·교량·리브·경계 벽·천장 보·발판 6장 | 시차, 기존 경계·발판 좌표, 동적 용암 유지 | v0.175 3스테이지 연결 |
| LG-01 독립 로고 | source/ui→original/ui·title_menu.gd | 정적 워드마크, 정확히 PARRY PIERCE | v0.148 셀760×138 표시·RGBA·중앙, 판정 없음 | 연결·확대 |
| UI-01 메인·일시정지 | title_menu.gd·pause_menu.gd·ui_style.gd | normal/hover/pressed/focus/disabled | 실제 Button, 입력 영역44px 이상. 텍스트 좌표 고정 | 이번 재설계 |
| UI-02 설정 | audio_settings.gd | Master/Music/SFX, 실제 저장 | Label/Slider/수치 열. 그래픽을 굽지 않음 | 이번 분리 |
| UI-03 전투 HUD | hud.gd | 실제 셀/손실/과열·스테이지/시간 | 내용 기반 두 줄, 국소 윤곽. 판정/정보 보존 | 이번 재설계 |
| UI-04 적 진척 | boss_hp_bar.gd·hud.gd·각 보스 | 실제 피해 구간 분리/상승·잔량·코어 노출 | 하단 C안12px/노출22px, 기존 보스별 예외 유지 | v0.157 붉은 노출/이름 단독 유지 |
| UI-05 항로·장착 | world_map.gd·core_icon.gd | 선택/미해금/장착/설명 | 실제 노드/슬롯 클릭영역·프로필 | v0.148 역할별 재구성·검증, 사용자 평가 전 |
| UI-06 학습·결과·전환 | tutorial.gd·hud.gd·ftl.gd | 8학습 페이지·승리/패배·FTL | 실제 이벤트/예제/재시작 유지 | v0.149 역할별 구성·검증, 사용자 평가 전 |
| UI-07 터치·부가 | touch_controls.gd·title_menu.gd | 원형 입력/언어 국기/버전/출처 | 실제 터치영역 유지, footer 별도 | v0.150 실제 배율/입력/승리 탭 연결 검수 |

원본·정확한 프롬프트는 각 `art/source/<종류>/PROMPTS.md`, 오프라인 변환은 `tools/art/`, 기존 검증은 `docs/ART_*`, `docs/PROJECTILES_*`. LG-01은 이번 `source/ui/PROMPTS.md`와 exporter를 추가한다. 런타임 코드가 실제 제공하지 않는 레이어·회전 프레임을 생성만 하고 구현됐다고 기록하지 않는다.
