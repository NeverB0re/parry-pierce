# 요새 환경·압착판 원본

2026-11-05. 내장 image_gen, `transparent_background=true`. 스타일 참조는 당시 실제 게임 캡처 `docs/art/fortress-v0151-closed.png`이며, UI/보스를 복제하지 않고 환경 부품만 생성했다.

- 원본: `environment-source.png`
- 생성 결과: `exec-43759118-326a-430f-8f5d-90262beab4d6`
- 정확한 생성 프롬프트: `PROMPT.txt`
- 8개 부품은2열×4행이지만 실제 행 간격이 균등하지 않아 exporter의 정규화 경계 `[0,.28,.57,.735,1]`로 분리한다. 원본 알파를 검사한 뒤 역할별 저대비 팔레트·최근접 배율·이진 알파·고립 색점 정리를 적용한다.

내보내기 `tools/art/export_fortress_stage.gd`, 런타임 `art/original/fortress_stage/`, 연결 `scripts/fortress_stage_art.gd`. 판정/경고/발판 규칙은 원래 코드가 소유한다. 상세 결과는 `design/FORTRESS_v0153.md`.
