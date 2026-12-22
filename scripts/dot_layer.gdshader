shader_type canvas_item;
render_mode unshaded;
// 이 판에 그린 것을 전부 전투 도트 격자(1칸 = 1/0.27 유닛)와 공용 팔레트로 바꿔 찍는다 (docs/ART_PIXEL.md).
// 칸 가운데만 읽으므로 선은 1도트(3.7 유닛)보다 가늘면 끊긴다
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D palette : filter_nearest, repeat_disable;     // 64단계 색 → 가장 가까운 팔레트 색 (export_fx.js)
uniform vec2 anchor;           // 격자의 기준 월드 위치 (dot_layer.gd)
const float UNIT = 1.0 / 0.27;

varying flat vec2 origin;      // 기준 위치의 화면 위치 (0~1)
varying flat vec2 dot_size;    // 도트 한 칸의 화면 크기 (0~1)

void vertex() {
	mat4 to_clip = SCREEN_MATRIX * CANVAS_MATRIX;
	vec2 o = (to_clip * vec4(anchor, 0.0, 1.0)).xy;
	vec2 e = (to_clip * vec4(anchor + UNIT, 0.0, 1.0)).xy;
	origin = o * 0.5 + 0.5;
	dot_size = (e - o) * 0.5;
}

// c 가 a 와 b 를 섞은 색인가
bool mixed(vec4 a, vec4 b, vec4 c) {
	vec4 d = b - a;
	float t = dot(c - a, d) / max(dot(d, d), 0.0001);
	return t > 0.05 && t < 0.95 && distance(c, a + d * t) < 0.04;
}

// 칸 하나의 색. 비었으면 알파 0
vec4 dot_at(vec2 cell, vec2 px, sampler2D screen, sampler2D colors) {
	ivec2 at = ivec2((origin + (cell + 0.5) * dot_size) / px + 0.25);     // 한 칸이 짝수 화소면 칸 가운데가 화소 경계라 살짝 비켜 읽는다
	vec4 c = texelFetch(screen, at, 0);
	if (c.a < 0.01) return vec4(0.0);
	// 도형의 가장자리가 칸 가운데를 지나면 계단 완화(MSAA)로 두 색이 섞여 있다: 옆 화소 가운데 가장 가까운 깨끗한 색을 고른다
	// (양옆이나 위아래의 중간색일 때만. 한 칸짜리 그림은 옆 화소가 전부 섞인 색이라 그냥 고르면 도트가 삐져나온다)
	vec4 side[4];
	vec4 best = c;
	float gap = 9.0;
	for (int i = 0; i < 4; i++) {
		side[i] = texelFetch(screen, at + ivec2((i - 1) % 2, (i - 2) % 2), 0);
		vec4 d = abs(side[i] - c);
		float g = max(max(d.r, d.g), max(d.b, d.a));
		if (g < gap) { gap = g; best = side[i]; }
	}
	if (gap > 0.02 && (mixed(side[0], side[2], c) || mixed(side[1], side[3], c))) c = best;
	// 반투명 대신 세 단계: 비움 / 바둑판 / 꽉 참
	if (c.a < 0.1 || (c.a < 0.3 && mod(cell.x + cell.y, 2.0) > 0.5)) return vec4(0.0);
	// 옅은 색은 한두 단계 어두운 색으로
	vec3 rgb = c.rgb / c.a * mix(0.55, 1.0, smoothstep(0.1, 0.75, c.a));
	vec3 n = min(floor(rgb * 64.0), 63.0);
	return vec4(texelFetch(colors, ivec2(int(n.r) + int(mod(n.b, 8.0)) * 64, int(n.g) + int(n.b / 8.0) * 64), 0).rgb, 1.0);
}

void fragment() {
	COLOR = dot_at(floor((SCREEN_UV - origin) / dot_size), SCREEN_PIXEL_SIZE, screen_texture, palette);
	if (COLOR.a < 0.5) discard;
}
