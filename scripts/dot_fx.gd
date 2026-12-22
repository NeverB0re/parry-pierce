extends RefCounted
## 기체·탄·효과 도트 찍기. 그림은 fx_dots.gd, 규격은 docs/ART_PIXEL.md
const Dots := preload("res://scripts/fx_dots.gd")
const P := preload("res://scripts/dot_palette.gd")
const U := 1.0 / 0.27                # 바탕 도트 한 칸의 유닛


## 각도 → 그림 번호. 기체·불꽃은 (바라보는 각 + PI/2), 유도탄은 날아가는 각을 넣는다
static func turn(a: float) -> int:
	return posmod(roundi(a / TAU * Dots.TURNS), Dots.TURNS)


## 그림 한 장을 가운데 칸이 at 에 오도록 찍는다. u = 도트 한 칸의 크기
static func put(ci: CanvasItem, f: Array, at := Vector2.ZERO, tint := Color.WHITE, u := U) -> void:
	ci.draw_texture_rect_region(Dots.SHEET, Rect2(at + (Vector2(f[4], f[5]) - Vector2(0.5, 0.5)) * u, Vector2(f[2], f[3]) * u), Rect2(f[0], f[1], f[2], f[3]), tint)


## 여러 장짜리 그림의 k(0..1) 번째 장
static func seq(name: String, k: float) -> Array:
	var frames: Array = Dots.SEQ[name]
	return frames[clampi(int(k * frames.size()), 0, frames.size() - 1)]


## 폭발. size = 화면에 보이는 지름
static func boom(cool: bool, size: float, k: float) -> Array:
	var best: int = Dots.BOOM[0]
	for r in Dots.BOOM:
		if absf(r - size * BOOM_K) < absf(best - size * BOOM_K): best = r
	return seq("%s_%d" % ["blue" if cool else "fire", best], k)


const BOOM_K := 0.27 / 3.2


## 도트 판(dot_layer.gd) 격자에 맞춘 월드 위치. 고리·조준경처럼 대칭인 그림은 여기에 그려야 좌우가 똑같다
static func snap(at: Vector2) -> Vector2:
	return ((at / U).floor() + Vector2(0.5, 0.5)) * U


## 모서리를 깎은 네모 점. 지름 2r+1 칸, at 은 snap 한 위치 (draw_circle 은 작은 크기에서 좌우가 어긋난다)
static func pip(ci: CanvasItem, at: Vector2, r: int, col: Color) -> void:
	var long := (r * 2 + 1) * U
	var short := (r * 2 - 1) * U
	ci.draw_rect(Rect2(at - Vector2(long, short) * 0.5, Vector2(long, short)), col)
	ci.draw_rect(Rect2(at - Vector2(short, long) * 0.5, Vector2(short, long)), col)


## 도트 판을 거치지 않는 화면(HUD)에서 다각형을 u 크기 칸으로 채운다
static func fill(ci: CanvasItem, poly: PackedVector2Array, col: Color, u: float) -> void:
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	for y in range(floori(box.position.y / u), ceili(box.end.y / u)):
		for x in range(floori(box.position.x / u), ceili(box.end.x / u)):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5) * u, poly):
				ci.draw_rect(Rect2(x * u, y * u, u, u), col)


## 호: 어두운 테두리 + 단색. w·edge = 도트 수
static func arc(ci: CanvasItem, at: Vector2, r: float, col: Color, w := 1.0, a0 := 0.0, a1 := TAU, edge := 1.0) -> void:
	r = maxf(roundf(r / U), 1.0) * U
	var n := clampi(int((a1 - a0) * r / (2.5 * U)), 6, 96)
	if edge > 0.0:
		var cap := edge * U / r if a1 - a0 < TAU - 0.01 else 0.0
		ci.draw_arc(at, r, a0 - cap, a1 + cap, n, P.STEEL[0], (w + edge * 2.0) * U)
	ci.draw_arc(at, r, a0, a1, n, col, w * U)


## 끊긴 고리. fill = 한 토막이 차지하는 비율
static func dashes(ci: CanvasItem, at: Vector2, r: float, col: Color, count: int, fill: float, rot := 0.0, w := 1.0, edge := 1.0) -> void:
	for i in count:
		var mid := rot + i * TAU / count
		arc(ci, at, r, col, w, mid - PI / count * fill, mid + PI / count * fill, edge)


static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w := 1.0, edge := 1.0) -> void:
	if edge > 0.0:
		var cap := (b - a).normalized() * edge * U
		ci.draw_line(a - cap, b + cap, P.STEEL[0], (w + edge * 2.0) * U)
	ci.draw_line(a, b, col, w * U)


## 불티: 작은 마름모. s = 가운데에서 끝까지의 도트 수
static func spark(ci: CanvasItem, at: Vector2, s: float, col: Color) -> void:
	s *= U
	if s > 0.5: ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -s), at + Vector2(s, 0), at + Vector2(0, s), at + Vector2(-s, 0)]), col)


## 끝으로 갈수록 가늘어지는 띠 (a 굵기 wa → b 굵기 wb)
static func taper(ci: CanvasItem, a: Vector2, b: Vector2, wa: float, wb: float, col: Color) -> void:
	var d := b - a
	if d.length_squared() < 0.01: return
	var n := d.orthogonal().normalized() * 0.5
	if wb <= 0.01:
		ci.draw_colored_polygon(PackedVector2Array([a + n * wa, b, a - n * wa]), col)
	else:
		ci.draw_colored_polygon(PackedVector2Array([a + n * wa, b + n * wb, b - n * wb, a - n * wa]), col)


## 기체 뒤로 남는 꼬리: 어두운 테두리 안에 납작한 색 세 단. 안쪽 단일수록 짧다
static func ribbon(ci: CanvasItem, path: PackedVector2Array, width: float, ramp: Array) -> void:
	if path.size() < 2: return
	var length := PackedFloat32Array([0.0])
	for i in range(1, path.size()): length.append(length[-1] + path[i - 1].distance_to(path[i]))
	if length[-1] < 0.1: return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for layer in 4:
		var cut: float = [0.0, 0.0, 0.25, 0.5][layer]
		var half: float = width * [0.5, 0.5, 0.34, 0.17][layer]
		var tint: Color = ramp[[0, 2, 3, ramp.size() - 1][layer]]
		var base := points.size()
		for i in path.size():
			var normal := (path[maxi(0, i - 1)] - path[mini(path.size() - 1, i + 1)]).normalized().orthogonal()
			var left := maxf(0.0, 1.0 - length[i] / length[-1] / (1.0 - cut))
			var w := half * left + (U * minf(1.0, left * 4.0) if layer == 0 else 0.0)
			points.append(path[i] + normal * w)
			points.append(path[i] - normal * w)
			colors.append(tint)
			colors.append(tint)
			if i > 0:
				var k := base + i * 2
				indices.append_array(PackedInt32Array([k - 2, k - 1, k, k - 1, k + 1, k]))
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), indices, points, colors)


## 사라지는 가는 것(고리·불티·빛줄기): 흩어지는 도트 없이 어두워지기만 하다가 없어진다. k = 남은 비율 1 → 0
static func fade(c: Color, k: float) -> Color:
	return Color(c, lerpf(0.32, 1.0, clampf(k * c.a, 0.0, 1.0)))
