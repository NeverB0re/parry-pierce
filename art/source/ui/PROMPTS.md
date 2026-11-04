# LG-01 — 독립 워드마크

2026-11-04. 내장 image_gen, 투명 배경. 기존 승인 방향 A(따뜻하고 선명한 도트 SF)의 메뉴용. 정확한 생성 프롬프트:

```text
Create ONE independent transparent-background pixel-art wordmark logo for the existing warm, charming but kinetic arcade space combat game Parry Pierce. Exact and only text: PARRY PIERCE, all uppercase, spelled perfectly, on ONE horizontal line. Wide landscape composition, comfortably fitted with clean transparent margins. Bold custom readable block lettering, crisp deliberate stepped pixel edges, not a low-resolution blurry font. Warm pale cream letter faces, restrained aged golden edge highlights, deep navy substantial outline, tiny muted teal offset shadow. A subtle diagonal piercing cut and a small golden parry spark integrated into the lettering can give speed and identity. Keep the interior surfaces simple with at most 3 flat shades, no noisy texture, no strong bevel, no glow cloud, no rectangular panel, no surrounding frame, no shield emblem, no extra icon floating above it, no spaceship, no scene, no subtitle, no UI buttons, no tiny text. The lettering should remain extremely legible when displayed about 540 pixels wide on a dark navy industrial-ruin game background. Balanced visual weight on both words. Genuine transparent alpha background.
```

원본: `logo-source.png`에 무손실 보관. 런타임: `art/original/ui/logo.png`. 변환은 원본 알파 보존·빈 여백 크롭·nearest 축소와 표시 여백만 적용한다. 생성 문자 정확도·알파·실제 크기 검수 후 연결한다.

생성 결과: `exec-166b89d8-d72e-4018-b622-98295719343b.png`, 2172×724 RGBA. 원본의 먼 곳에 거의 투명한 픽셀이 있어, alpha≥0.5의 주 실루엣에 4px 여유를 둔 (47,210,2091,328) 영역을 등록했다. 영역 내부 알파는 유지하며 1120px 폭 nearest로 축소, 투명1152×208 셀에 중앙 배치했다. 정확히 `PARRY PIERCE`로 읽히는지 기본/작은 창 실제 렌더에서 확인했다. 이 로고와 새 UI의 사용자 미감 승인은 별도다.
