shader_type canvas_item;
render_mode unshaded;
// 결계 위성의 궤도 띠 셋: 단면이 있는 납작한 고리를 도트 칸마다 직교 투영으로 풀어, 마디 면마다 팔레트 한 색으로 찍는다 (docs/ART_PIXEL.md).
// 회전·기울기가 매 프레임 바뀌므로 그림판으로는 굽지 못한다. 마무리(1도트 외곽·이음선·밝은 모서리) 규칙은 tools/art/pixel/satellite_bands.js 의 done() 과 같다
const float UNIT = 1.0 / 0.27;
const float THICK = 5.0;            // 단면의 반지름 쪽 반두께
const vec3 LIT = vec3(-0.4833, -0.6960, 0.5317);   // 빛은 왼쪽 위 앞

uniform vec2 centre;                // 코어 가운데 (도트 칸)
uniform vec4 pose[3];               // 납작함 f, sqrt(1-f²), cos·sin(화면 회전)
uniform vec4 form[3];               // 반지름, 반폭, 마디 수, 돌아간 각
uniform vec4 iron[8];
uniform bool front;                 // 몸통 앞을 지나는 반쪽인가

varying vec2 at;

void vertex() {
	at = VERTEX;
}

// 이 칸에서 가장 앞에 있는 띠: x = 깊이, y = 띠 번호(-1 = 없음), z = 마디·면 번호, w = 밝기 단계
vec4 hit(vec2 p) {
	vec4 best = vec4(-1e9, -1.0, 0.0, 0.0);
	for (int k = 0; k < 3; k++) {
		float f = pose[k].x, s = pose[k].y, c = pose[k].z, n = pose[k].w;
		float x = c * p.x + n * p.y, y = c * p.y - n * p.x;
		float ro = form[k].x + THICK, ri = form[k].x - THICK, h = form[k].y;
		float z = -1e9, v = 0.0, face = -1.0;
		vec2 nr = vec2(1.0, 0.0);                     // 단면에서의 법선 (반지름 쪽, 축 쪽)
		if (abs(x) < ro) {                            // 바깥 면
			float vo = sqrt(ro * ro - x * x), zo = (vo - f * y) / s, w = f * zo - s * y;
			if (abs(w) <= h) {
				z = zo;
				v = vo;
				face = 0.0;
			}
		}
		if (abs(x) < ri) {                            // 안쪽 면
			float vi = -sqrt(ri * ri - x * x), zi = (vi - f * y) / s;
			if (abs(f * zi - s * y) <= h && zi > z) {
				z = zi;
				v = vi;
				face = 1.0;
				nr = vec2(-1.0, 0.0);
			}
		}
		float zs = (h + s * y) / f, vs = f * y + s * zs, d = x * x + vs * vs;      // 보이는 쪽 옆면
		if (d >= ri * ri && d <= ro * ro && zs > z) {
			z = zs;
			v = vs;
			face = 2.0;
			nr = vec2(0.0, 1.0);
		}
		if (face < 0.0 || z <= best.x) {
			continue;
		}
		float seg = floor(fract((atan(v, x) - form[k].w) / TAU) * form[k].z);
		float a = (seg + 0.5) / form[k].z * TAU + form[k].w;
		float nx = cos(a) * nr.x, ny = f * sin(a) * nr.x - s * nr.y, nz = s * sin(a) * nr.x + f * nr.y;
		float lit = dot(vec3(c * nx - n * ny, n * nx + c * ny, nz), LIT);
		float tone = clamp(floor(4.05 + 2.9 * lit - (z < -40.0 ? 1.1 : 0.0)), 1.0, 6.0);
		best = vec4(z, float(k), seg * 4.0 + face, tone);
	}
	return best;
}

void fragment() {
	vec2 p = floor(at / UNIT) - centre + 0.5;
	vec4 me = hit(p);
	vec4 side[4] = vec4[4](hit(p + vec2(1.0, 0.0)), hit(p + vec2(0.0, 1.0)), hit(p - vec2(1.0, 0.0)), hit(p - vec2(0.0, 1.0)));
	float depth = me.x;
	int tone = int(me.w);
	bool rim = false;
	for (int i = 0; i < 4; i++) {                     // 앞선 띠의 둘레: 가장 어두운 색 1도트
		if (side[i].y >= 0.0 && side[i].x > me.x && (side[i].y != me.y || side[i].x - me.x > 7.0)) {
			rim = true;
			depth = max(depth, side[i].x);
		}
	}
	if ((!rim && me.y < 0.0) || (depth >= 0.0) != front) {
		discard;
	}
	if (rim) {
		tone = 0;
	} else {
		bool seam = false;
		bool shine = false;
		for (int i = 0; i < 2; i++) {
			seam = seam || (side[i].y == me.y && side[i].z != me.z && abs(side[i].x - me.x) < 7.0);
			shine = shine || (side[i + 2].y != me.y && side[i + 2].x < me.x - 3.0);
		}
		if (seam) {
			tone = clamp(tone - 2, 0, 1);
		} else if (shine && tone >= 2) {
			tone = min(7, tone + 1);
		}
	}
	COLOR = vec4(iron[tone].rgb, 1.0) * COLOR;
}
