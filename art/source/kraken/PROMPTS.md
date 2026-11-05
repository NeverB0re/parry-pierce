# 크라켄 아트 시안 원본

현재 검토안은 `concept-v2.png`. v1 오른쪽 설명도의 뿌리7개를 실제6개로 보정했다. 전체 보스 실루엣은 전투 촉수6+사냥 촉수2를 유지한다. 아직 디자인 승인/런타임 부품 등록 단계는 아니다.

2026-11-05. 내장 image_gen으로 최초 디자인 시안을 생성했다. 게임 적용용 부품이 아니며 기존 구현/판정은 v0.157을 유지한다. 사용자 승인된 Observer 스타일, 현재 Kraken 구조를 참조한다. 투명 배경은 요청하지 않았다.

## concept-v2.png — 설명도 뿌리 수 보정

내장 image_gen 편집, 입력은 concept-v1.png. 정확한 프롬프트:

```text
Edit target: the attached Kraken concept sheet. Make ONE precise structural correction ONLY in the rightmost column of three eye/shield detail diagrams. Each diagram currently has SEVEN round tentacle-root sockets underneath the eye. Replace that row in EACH of the three diagrams with EXACTLY SIX round sockets, evenly arranged as three left and three right, connected to six short cut-off tentacle stems. There must be no seventh central socket or extra stem. Match the six foreground root sockets of the existing large boss on the left. For top detail keep exactly SIX shield plates and six subtly visible root-to-plate cables. Middle detail keep FIVE plates (one lower-right plate missing), and show the corresponding cable cut rather than still attached. Bottom detail has ZERO shield plates, six sockets with short dead cable stubs. Preserve the eye at identical scale in all three details. Preserve the entire main boss on the left, its correct eight total limbs (six clamp arms + two background hunting arms), silhouette, colors, background, composition, outlines, dimensions and all other content. No added text, no added limbs, no added lights or weapons. This is a concept sheet, not a finished runtime asset. Keep the same muted warm teal-and-aged-cream material and dark navy outlines.
```

## concept-v1.png

입력1: docs/art/kraken-study-wide.png — 기존 전체 구조. 입력2: docs/art/kraken-study-close.png — 외눈·방어막 관계. 입력3: docs/art/observer-audit-155-awake.png — 승인된 재질/윤곽 스타일.

정확한 프롬프트:

```text
Use case: stylized-concept.
Asset type: first production concept sheet for Parry Pierce's third boss KRAKEN, NOT a runtime sprite atlas and NOT a screenshot.
Input image 1 (kraken-study-wide): authoritative existing boss silhouette/layout and limb count, not its near-black rendering quality.
Input image 2 (kraken-study-close): authoritative single round optical core, six shield plates and cable routing idea, not its primitive rendering.
Input image 3 (observer-audit-155-awake): authoritative warm crisp pixel-art material/style reference from the same game.
Primary request: redraw the existing mechanical squid in this game's approved warm low-detail pixel style, with substantially clearer large material planes. It floats upright above a narrow lava edge in a dark industrial ruin, slightly leaning mantle, long pointed torpedo-shaped mantle, TWO broad small fins near its top. ONE large perfectly round optical eye low on the mantle just above a fixed collar. Eye has brick-red/orange iris and a small warm ivory pupil. The long mantle remains much taller than the eye. Do not invent a humanoid head, face, shoulders, knight anatomy or equipment.
Composition: a clean widescreen art direction sheet. Left 72% shows ONE complete entire boss in its relaxed front-facing slightly tilted pose, fully visible with margin. Right 28% shows THREE enlarged isolated eye-and-shield details stacked vertically: intact six-plate shield; one shield plate removed with ONE cable severed; all six shield plates gone exposing the same intact round eye. No text, labels, UI, bars, logos or arrows. Dark navy sheet background, only a very subdued distant industrial ruin and thin lava strip behind the main subject.
Strict structure: EXACTLY SIX articulated mechanical combat tentacles with small two-prong clamp tips in front of the body, in three left/right pairs. Roots under the collar, arms sag down and curl outward/up like the current prototype. Each consists of repeated broad dark teal tapered armor segments over matte dark joints, a restrained piston line, no suckers. EXACTLY TWO additional longer thin darker hunting tentacles BEHIND them, hanging lower then rising at the outer left and right, each ending in a narrow elongated flattened spear/club. EIGHT total limbs, six foreground clamps plus two background clubs, no extra tiny limbs, no organic octopus texture. Main silhouette should be readable despite overlapping limbs; stagger the six tips.
Six shield plates form a segmented mechanical guard around the single eye, each with a visible understated thin power cable from its corresponding foreground tentacle root. Empty gap after shield loss stays a gap, not a new weapon. Clamps are interceptable while attacking, NOT brightly painted permanent red shootable weakspots. No extra glowing eyes or muzzle-looking joints.
Style and palette: chunky crisp pixel clusters with consistent deep navy outlines, broad 3-5 tone metal planes, muted teal body #385965/#63858a, dark #172b3a joints, sparse aged cream #c4b99f edge caps. Use the Observer reference's warmth, outline clarity and restrained detail. Body must be visible against a darker navy background, not a black silhouette. Fine dark seams, sparse worn chips only; no grain, dithering, tiny rivet noise, blur, vector-smooth edges, painted gradients or photorealism. Tiny warm amber vents only sparingly. Neutral grey-teal shield plates with slightly clearer cream rims; power cables subtle desaturated teal, never a giant friendly cyan force bubble. Warm eye is the focal point. No continuous neon cyan outlines. No attack beams, bullets or red attack telegraphs on this resting concept. This sheet only establishes art direction; keep a modular plausible mechanical design that can later follow the existing twelve-point tentacle spines.
```
