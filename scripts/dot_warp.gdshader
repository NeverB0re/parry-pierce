shader_type canvas_item;
render_mode unshaded;
// 투명한 왜곡 고리: 뒤에 그려진 그림을 고리 자리에서만 도트 한두 칸 밀어 찍는다 (docs/ART_PIXEL.md).
// 색을 새로 얹지 않는다. 바깥 테두리는 한 단계 밝게, 안쪽은 한 단계 어둡게 해 민무늬 판 위에서도 물결이 보인다.
// 도트 격자에 맞춰 읽는 방법은 dot_layer.gdshader 와 같다
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D palette : filter_nearest, repeat_disable;     // 64단계 색 → 가장 가까운 팔레트 색 (export_fx.js)
uniform vec4 rings[2];         // 고리마다: 가운데 x, y (칸), 반지름 (칸), 미는 칸 수 (0 = 없음)
const float UNIT = 1.0 / 0.27;
const float HALF = 2.5;        // 고리 두께의 절반 (칸)

varying flat vec2 origin;      // 월드 원점의 화면 위치 (0~1)
varying flat vec2 dot_size;    // 도트 한 칸의 화면 크기 (0~1)

void vertex() {
	mat4 to_clip = SCREEN_MATRIX * CANVAS_MATRIX;
	vec2 o = (to_clip * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	vec2 e = (to_clip * vec4(vec2(UNIT), 0.0, 1.0)).xy;
	origin = o * 0.5 + 0.5;
	dot_size = (e - o) * 0.5;
}

void fragment() {
	vec2 cell = floor((SCREEN_UV - origin) / dot_size);
	vec2 push = vec2(0.0);
	float shade = 1.0;
	for (int i = 0; i < 2; i++) {
		vec2 d = cell + 0.5 - rings[i].xy;
		float off = length(d) - rings[i].z;
		if (rings[i].w > 0.0 && abs(off) < HALF) {
			push -= round(normalize(d + 0.001) * rings[i].w * (1.0 - abs(off) / (HALF * 2.0)));
			shade = off > HALF - 1.2 ? 1.45 : (off < 1.2 - HALF ? 0.72 : shade);
		}
	}
	if (push == vec2(0.0) && shade == 1.0) discard;
	ivec2 at = ivec2((origin + (cell + push + 0.5) * dot_size) / SCREEN_PIXEL_SIZE + 0.25);
	ivec3 n = ivec3(round(clamp(texelFetch(screen_texture, at, 0).rgb * shade, 0.0, 1.0) * 63.0));
	COLOR = vec4(texelFetch(palette, ivec2(n.r + (n.b % 8) * 64, n.g + (n.b / 8) * 64), 0).rgb, 1.0);
}
