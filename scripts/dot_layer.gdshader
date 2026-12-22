shader_type canvas_item;
render_mode unshaded;
// 이 판에 그린 것을 전부 전투 도트 격자(1칸 = 1/0.27 유닛)와 공용 팔레트로 바꿔 찍는다 (docs/ART_PIXEL.md).
// 칸 가운데만 읽으므로 선은 1도트(3.7 유닛)보다 가늘면 끊긴다
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D palette : filter_nearest, repeat_disable;     // 64단계 색 → 가장 가까운 팔레트 색 (export_fx.js)
const float UNIT = 1.0 / 0.27;

varying flat vec2 origin;      // 월드 (0,0) 의 화면 위치 (0..1)
varying flat vec2 dot_uv;      // 도트 한 칸의 화면 크기 (0..1)

void vertex() {
	mat4 to_clip = SCREEN_MATRIX * CANVAS_MATRIX;
	vec2 o = (to_clip * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	vec2 e = (to_clip * vec4(UNIT, UNIT, 0.0, 1.0)).xy;
	origin = o * 0.5 + 0.5;
	dot_uv = (e - o) * 0.5;
}

void fragment() {
	vec2 cell = floor((SCREEN_UV - origin) / dot_uv);
	vec2 at = (origin + (cell + 0.5) * dot_uv) / SCREEN_PIXEL_SIZE + 0.25;     // 화소 단위. 한 칸이 짝수 화소면 칸 가운데가 화소 경계라 살짝 비켜 읽는다
	vec4 c = texelFetch(screen_texture, ivec2(at), 0);
	// 반투명 대신 세 단계: 비움 / 바둑판 / 꽉 참
	if (c.a < 0.1 || (c.a < 0.3 && mod(cell.x + cell.y, 2.0) > 0.5)) discard;
	// 옅은 색은 한두 단계 어두운 색으로
	vec3 rgb = c.rgb / c.a * mix(0.55, 1.0, smoothstep(0.1, 0.75, c.a));
	vec3 n = min(floor(rgb * 64.0), 63.0);
	COLOR = vec4(texelFetch(palette, ivec2(int(n.r) + int(mod(n.b, 8.0)) * 64, int(n.g) + int(n.b / 8.0) * 64), 0).rgb, 1.0);
}
