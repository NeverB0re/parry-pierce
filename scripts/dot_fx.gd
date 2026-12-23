extends RefCounted
## 기체·탄·효과 도트 찍기. 그림은 fx_dots.gd, 규격은 docs/ART_PIXEL.md
const Dots := preload("res://scripts/fx_dots.gd")
const P := preload("res://scripts/dot_palette.gd")
const DotLayer := preload("res://scripts/dot_layer.gd")
const U := 1.0 / 0.27                # 바탕 도트 한 칸의 유닛


## 각도 → 그림 번호. 기체·불꽃은 (바라보는 각 + PI/2), 유도탄은 날아가는 각을 넣는다
static func turn(a: float) -> int:
	return posmod(roundi(a / TAU * Dots.TURNS), Dots.TURNS)


## 그림 한 장을 가운데 칸이 at 에 오도록 찍는다. u = 도트 한 칸의 크기
static func put(ci: CanvasItem, f: Array, at := Vector2.ZERO, tint := Color.WHITE, u := U) -> void:
	at = on_grid(ci, at)
	ci.draw_texture_rect_region(Dots.SHEET, Rect2(at + (Vector2(f[4], f[5]) - Vector2(0.5, 0.5)) * u, Vector2(f[2], f[3]) * u), Rect2(f[0], f[1], f[2], f[3]), tint)


## 여러 장짜리 그림의 k(0..1) 번째 장
static func seq(name: String, k: float) -> Array:
	var frames: Array = Dots.SEQ[name]
	return frames[clampi(int(k * frames.size()), 0, frames.size() - 1)]


## 폭발. skin = fire·blue(부서짐)·slam·slam_mine(때림), size = 화면에 보이는 지름
static func boom(skin: String, size: float, k: float) -> Array:
	var best: int = Dots.BOOM[0]
	for r in Dots.BOOM:
		if absf(r - size * BOOM_K) < absf(best - size * BOOM_K): best = r
	return seq("%s_%d" % [skin, best], k)


const BOOM_K := 0.27 / 3.2


## 도트 판(dot_layer.gd) 격자에 맞춘 월드 위치. 고리·조준경처럼 대칭인 그림은 여기에 그려야 좌우가 똑같다
static func snap(at: Vector2) -> Vector2:
	return ((at / U).floor() + Vector2(0.5, 0.5)) * U


## ci 안의 위치를 그 도트 판의 가장 가까운 칸 가운데로 옮긴다. 도트 판 밖(튜토리얼 등)이면 그대로
static func on_grid(ci: CanvasItem, at: Vector2) -> Vector2:
	var layer := ci.get_parent()
	if not layer is DotLayer: return at
	var o: Vector2 = (ci as Node2D).position - layer.anchor()
	return ((at + o) / U).floor() * U + Vector2(0.5, 0.5) * U - o


## 도트 판을 거치지 않는 화면(HUD)에서 칸 경계가 화면 픽셀에 딱 떨어지게 옮긴 위치.
## 창을 키우면 경계가 반 픽셀에 걸려 어떤 줄은 2픽셀, 어떤 줄은 4픽셀이 된다
static func on_pixels(ci: CanvasItem, at: Vector2, u: float) -> Vector2:
	var s := ci.get_viewport().get_final_transform().get_scale().x
	var half := Vector2(0.5, 0.5) * u
	return ((at - half) * s).round() / s + half


## 가운데 칸 at 에서 x0..x1, y0..y1 번째 칸까지를 채운다. grow = 사방으로 더 칠할 칸 수 (테두리)
static func cells(ci: CanvasItem, at: Vector2, x0: float, y0: float, x1: float, y1: float, col: Color, grow := 0.0) -> void:
	var half := Vector2.ONE * (0.5 + grow)
	var lo := Vector2(minf(x0, x1), minf(y0, y1)) - half
	ci.draw_rect(Rect2(at + lo * U, (Vector2(maxf(x0, x1), maxf(y0, y1)) + half - lo) * U), col)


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


## --- 고리 ---
## 고리는 칸을 하나하나 골라 찍는다: 매끈한 호를 칸으로 바꾸면 계단 폭이 들쭉날쭉하고 위·아래·좌·우 끝에 한 칸이 삐져나온다.
const TRUE := 0.55                   # 계단 폭을 고르느라 참 원에서 벗어나도 되는 도트 수 (더 크면 팔각형처럼 각진다)
const BIG := 256                     # 이보다 큰 반지름(도트)은 매끈한 호로 그린다 (화면에 일부만 보여 계단 모양이 눈에 띄지 않는다)
static var _curves := {}             # 반지름 → 1/8 원
static var _bands := {}              # 바깥 반지름·굵기 → 칸 묶음
static var _quads := PackedInt32Array()


## 반지름 r 도트인 원의 1/8: x = 0, 1, 2 … 칸에서 가장 바깥 칸의 y (x <= y 까지).
## 그냥 반올림하면 계단 폭이 3·2·3·1·2 처럼 오락가락해 울퉁불퉁하다: 좁은 폭이 넓은 폭보다 먼저 나오면 둘을 바꿔
## 대각선으로 갈수록 좁아지기만 하게 한다. 참 원에서 TRUE 도트 넘게 벗어나는 자리는 바꾸지 않는다
static func curve(r: int) -> PackedInt32Array:
	if _curves.has(r): return _curves[r]
	var ys := PackedInt32Array()
	var x := 0
	while true:
		var y := roundi(sqrt(maxf(r * r - x * x, 0.0)))
		if y < x: break
		ys.append(y)
		x += 1
	var steps := runs(ys)
	var moved := true
	while moved:
		moved = false
		var at := 0                                      # i 번째 계단의 첫 칸
		for i in steps.size() - 1:
			var a := steps[i]
			var b := steps[i + 1]
			if a < b and _true(r, r - i, at, at + b - 1) and _true(r, r - i - 1, at + b, at + a + b - 1):
				steps[i] = b
				steps[i + 1] = a
				moved = true
			at += steps[i]
	x = 0
	for i in steps.size():
		for k in steps[i]:
			ys[x] = r - i
			x += 1
	_curves[r] = ys
	return ys


## 높이 y 인 계단 a..b 칸이 반지름 r 원에서 TRUE 도트 안에 있나 (양 끝이 가장 멀다)
static func _true(r: int, y: int, a: int, b: int) -> bool:
	return absf(Vector2(a, y).length() - r) <= TRUE and absf(Vector2(b, y).length() - r) <= TRUE


## 같은 높이가 이어지는 칸 수들
static func runs(ys: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in ys.size():
		if i > 0 and ys[i] == ys[i - 1]: out[-1] += 1
		else: out.append(1)
	return out


## 반지름 r 원에서 x 칸의 높이 (원 밖이면 -1)
static func _height(r: int, x: int) -> int:
	if r < 0: return -1
	var ys := curve(r)
	if x < ys.size(): return ys[x]
	for y in range(ys.size() - 1, -1, -1):
		if ys[y] >= x: return y
	return -1


## 바깥 반지름 outer, 굵기 w 도트인 고리의 칸 묶음(가로나 세로 한 줄씩)을 0도부터 도는 차례로.
## fill = 묶음마다 점 4개, up·down = 1/8 바퀴 안에서 묶음의 각도 (축 → 대각선, 대각선 → 다음 축), parts = 그 1/8 바퀴 두 벌
static func band(outer: int, w: int) -> Dictionary:
	var key := outer * 1000 + w
	if _bands.has(key): return _bands[key]
	if _bands.size() > 600: _bands.clear()
	var groups := []
	var ys := curve(outer)
	var x := 0
	while true:
		var hi := _height(outer, x)
		var lo := maxi(_height(outer - w, x) + 1, x)
		if w == 1:                                    # 한 칸 굵기: 모서리가 이중으로 꺾이지 않게 한 줄에 한 칸
			if x >= ys.size() or (x == hi and x > 0 and ys[x - 1] == hi): break
			lo = hi
		if lo > hi: break
		groups.append(Vector3i(x, lo, hi))
		x += 1
	var filled: bool = groups[0].y == 0                # 속이 찬 원: 가운데 칸이 네 번 겹치지 않게 따로 찍는다
	if filled: groups[0].y = 1
	var parts := [PackedVector2Array(), PackedVector2Array()]
	var turns := [PackedFloat32Array(), PackedFloat32Array()]
	for side in 2:                                    # 1 = 대각선에서 다음 축으로: 겹치는 축·대각선 칸은 뺀다
		for i in groups.size():
			var g: Vector3i = groups[i if side == 0 else groups.size() - 1 - i]
			if side == 1:
				if g.x == 0: continue
				if g.y == g.x: g.y += 1
				if g.y > g.z: continue
			_quad(parts[side], Vector2(g.x - 0.5, g.y - 0.5), Vector2(g.x + 0.5, g.z + 0.5))
			var turn := atan2(g.x, (g.y + g.z) * 0.5)
			turns[side].append(turn if side == 0 else PI * 0.25 - turn)
	var out := {"fill": _around(parts), "up": turns[0], "down": turns[1], "parts": parts}
	if filled: _quad(out["fill"], Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
	_bands[key] = out
	return out


## 고리를 한 칸 둘러싸는 테두리: 묶음마다 가로·세로로 한 칸씩 넓힌 네모 둘 (점 8개)
static func _edge(b: Dictionary) -> PackedVector2Array:
	if not b.has("edge"):
		var wide := [PackedVector2Array(), PackedVector2Array()]
		for side in 2:
			var part: PackedVector2Array = b["parts"][side]
			for i in range(0, part.size(), 4):
				_quad(wide[side], part[i] - Vector2(1, 0), part[i + 2] + Vector2(1, 0))
				_quad(wide[side], part[i] - Vector2(0, 1), part[i + 2] + Vector2(0, 1))
		b["edge"] = _around(wide)
	return b["edge"]


## 1/8 바퀴 두 벌을 0도(오른쪽)부터 한 바퀴 돌려 놓는다
static func _around(parts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 8:
		var q := Transform2D(int(k / 2) * PI * 0.5, Vector2.ZERO)
		out.append_array((q * Transform2D(Vector2(0, 1), Vector2(1, 0), Vector2.ZERO) if k % 2 == 0 else q) * parts[k % 2])
	return out


static func _quad(to: PackedVector2Array, a: Vector2, b: Vector2) -> void:
	to.append(a)
	to.append(Vector2(b.x, a.y))
	to.append(b)
	to.append(Vector2(a.x, b.y))


## 각도 a (0..TAU) 보다 앞에 있는 묶음 수
static func _before(b: Dictionary, a: float) -> int:
	var k := mini(int(a / (PI * 0.25)), 7)
	var up: PackedFloat32Array = b["up"]
	var down: PackedFloat32Array = b["down"]
	return int(k / 2) * (up.size() + down.size()) + (0 if k % 2 == 0 else up.size()) + (up if k % 2 == 0 else down).bsearch(a - k * PI * 0.25)


## 묶음마다: 세 칸 이상 이어지는 계단의 첫 칸이면 1, 끝 칸이면 2
static func _ends(b: Dictionary) -> PackedByteArray:
	if not b.has("ends"):
		var n: int = b["fill"].size() / 4
		var steps: Array[Vector3] = []                 # 묶음이 놓인 계단: 바깥 변의 쪽과 높이
		for i in n:
			var a: Vector2 = b["fill"][i * 4]
			var z: Vector2 = b["fill"][i * 4 + 2]
			var far := (a + z) * 0.5
			var flat := absf(far.x) < absf(far.y)
			var out := maxf(absf(a.y), absf(z.y)) if flat else maxf(absf(a.x), absf(z.x))
			steps.append(Vector3(signf(far.y) if flat else 0.0, 0.0 if flat else signf(far.x), roundf(out * 2.0)))
		var ends := PackedByteArray()
		for i in n:
			var same := func(k: int) -> bool: return steps[posmod(i + k, n)] == steps[i]
			ends.append((1 if not same.call(-1) and same.call(1) and same.call(2) else 0) + (2 if not same.call(1) and same.call(-1) and same.call(-2) else 0))
		b["ends"] = ends
	return b["ends"]


## 네모(점 4개씩) 묶음을 한 색으로 찍는다
static func _stamp(ci: CanvasItem, at: Vector2, u: float, points: PackedVector2Array, col: Color) -> void:
	var n := points.size() / 4
	if n == 0: return
	if _quads.size() < n * 6:
		for i in range(_quads.size() / 6, maxi(n, 512)):
			_quads.append_array(PackedInt32Array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3]))
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _quads.slice(0, n * 6), Transform2D(Vector2(u, 0), Vector2(0, u), at) * points, PackedColorArray([col]))


## 호: 단색 고리 + 한 칸 어두운 테두리(edge > 0). r·w 는 가장 가까운 도트 수로 맞춘다. u = 도트 한 칸의 크기
static func arc(ci: CanvasItem, at: Vector2, r: float, col: Color, w := 1.0, a0 := 0.0, a1 := TAU, edge := 1.0, u := U, rim := P.STEEL[0]) -> void:
	var width := maxi(roundi(w), 1)
	var outer := maxi(roundi(r / u), 1) + (width - 1) / 2
	at = on_grid(ci, at)
	if outer > BIG:
		r = (outer + 0.5 - width * 0.5) * u
		if edge > 0.0: ci.draw_arc(at, r, a0 - u / r, a1 + u / r, 128, rim, (width + 2) * u)
		ci.draw_arc(at, r, a0, a1, 128, col, width * u)
		return
	var b := band(outer, width)
	var spans := [Vector2i(0, b["fill"].size() / 4)]
	if a1 - a0 < TAU - 0.01:
		var from := fposmod(a0 - 0.0001, TAU)
		var to := from + a1 - a0 + 0.0002
		var n: int = b["fill"].size() / 4
		var s := _before(b, from)
		var e := _before(b, to) if to < TAU else n + _before(b, to - TAU)
		if e - s > 4:                                  # 끝에 한 칸만 걸친 계단은 뺀다 (삐져나온 도트로 보인다)
			var ends := _ends(b)
			if ends[s % n] & 2: s += 1
			if ends[(e - 1) % n] & 1: e -= 1
		spans = [Vector2i(s, mini(e, n))]
		if e > n: spans.append(Vector2i(0, e - n))
	if edge > 0.0:
		for s in spans: _stamp(ci, at, u, _edge(b).slice(s.x * 8, s.y * 8), rim)
	for s in spans: _stamp(ci, at, u, b["fill"].slice(s.x * 4, s.y * 4), col)


## 속이 찬 원. r = 가운데에서 끝 칸까지의 도트 수
static func disc(ci: CanvasItem, at: Vector2, r: int, col: Color, u := U) -> void:
	_stamp(ci, on_grid(ci, at), u, band(r, r + 1)["fill"], col)


## 끊긴 고리. fill = 한 토막이 차지하는 비율
static func dashes(ci: CanvasItem, at: Vector2, r: float, col: Color, count: int, fill: float, rot := 0.0, w := 1.0, edge := 1.0) -> void:
	for i in count:
		var mid := rot + i * TAU / count
		arc(ci, at, r, col, w, mid - PI / count * fill, mid + PI / count * fill, edge)


## 곧은 줄. a, b 칸을 잇는 계단을 칸으로 찍는다: 어느 기울기에서도 굵기가 고르고 모서리가 이중으로 꺾이지 않는다
static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w := 1.0, edge := 1.0, u := U, rim := P.STEEL[0], grow := 0.0) -> void:
	path(ci, PackedVector2Array([a, b]), col, w, edge, u, rim, grow)


## 꺾은 줄. grow = 양옆으로 더 칠할 도트 수 (겹쳐 그리는 띠끼리 가운데가 어긋나지 않게)
static func path(ci: CanvasItem, points: PackedVector2Array, col: Color, w := 1.0, edge := 1.0, u := U, rim := P.STEEL[0], grow := 0.0) -> void:
	var at := on_grid(ci, points[0])
	var body := PackedVector2Array()
	var around := PackedVector2Array()
	var from := Vector2.ZERO
	for i in range(1, points.size()):
		var to := ((on_grid(ci, points[i]) - at) / u).round()
		var d := to - from
		var flat := absf(d.x) >= absf(d.y)               # 누운 줄: 가로로 한 칸씩 가며 세로 wide 칸
		var long := absf(d.x if flat else d.y)
		var rise := absf(d.y if flat else d.x)
		var ahead := Vector2(signf(d.x), 0) if flat else Vector2(0, signf(d.y))
		var up := Vector2(0, signf(d.y)) if flat else Vector2(signf(d.x), 0)
		var slant := d.length() / maxf(long, 1.0)         # 기울어도 눈에 보이는 굵기가 줄지 않게
		var wide := maxf(roundf(w * slant), 1.0) + 2.0 * roundf(grow * slant)
		var side := (Vector2(0, 1) if flat else Vector2(1, 0)) * (wide - 1.0)
		var back := (Vector2(0, 1) if flat else Vector2(1, 0)) * floorf((wide - 1.0) * 0.5) + Vector2(0.5, 0.5)
		var seen := _seen(ci, at, u, from, ahead, up, long, rise) if long > 200.0 else Vector4(0, long, 0, rise)
		for k in range(int(seen.z), int(seen.w) + 1):    # 같은 높이로 이어지는 칸들
			var x0 := maxf(ceilf((k - 0.5) * long / rise) if rise > 0.0 else 0.0, seen.x)
			var x1 := minf(ceilf((k + 0.5) * long / rise) - 1.0 if rise > 0.0 else long, seen.y)
			if x0 > x1: continue
			var p := from + ahead * x0 + up * k
			var q := from + ahead * x1 + up * k
			var lo := p.min(q) - back
			var hi := lo + (p - q).abs() + Vector2.ONE + side
			_quad(body, lo, hi)
			if edge > 0.0:
				_quad(around, lo - Vector2(1, 0), hi + Vector2(1, 0))
				_quad(around, lo - Vector2(0, 1), hi + Vector2(0, 1))
		from = to
	_stamp(ci, at, u, around, rim)
	_stamp(ci, at, u, body, col)


## 화면을 가로지르는 긴 줄에서 보이는 칸만: (앞으로 간 칸 처음·끝, 옆으로 간 칸 처음·끝)
static func _seen(ci: CanvasItem, at: Vector2, u: float, from: Vector2, ahead: Vector2, up: Vector2, long: float, rise: float) -> Vector4:
	var view := ci.get_global_transform_with_canvas().affine_inverse() * ci.get_viewport_rect()
	var a := (view.position - at) / u - from - Vector2(40, 40)
	var b := (view.end - at) / u - from + Vector2(40, 40)
	var x := Vector2(a.dot(ahead), b.dot(ahead))
	var y := Vector2(a.dot(up), b.dot(up)) if rise > 0.0 else Vector2.ZERO
	return Vector4(maxf(roundf(minf(x.x, x.y)), 0.0), minf(roundf(maxf(x.x, x.y)), long), maxf(roundf(minf(y.x, y.y)), 0.0), minf(roundf(maxf(y.x, y.y)), rise))


## 굵은 줄기: 가운데가 같은 띠를 겹친다. widths = 띠마다 굵기(홀수 도트), 바깥 것부터. 양 끝은 줄기에 직각이다
static func beam(ci: CanvasItem, a: Vector2, b: Vector2, widths: Array, cols: Array) -> void:
	a = on_grid(ci, a)
	b = on_grid(ci, b)
	var d := (b - a).abs()
	if d == Vector2.ZERO: return
	var slant := d.length() / maxf(d.x, d.y)
	var core := roundf(widths[-1] * slant)
	if int(core) % 2 == 0:                               # 가운데 띠가 짝수 칸이면 칸 사이를 지나야 양옆이 고르다
		var half := (Vector2(0, 0.5) if d.x >= d.y else Vector2(0.5, 0)) * U
		a += half
		b += half
	for i in widths.size():
		ci.draw_line(a, b, cols[i], (core + 2.0 * roundf((widths[i] - widths[-1]) * slant * 0.5)) / slant * U)


## 가장 가까운 홀수 도트 (띠를 겹쳐도 가운데가 같다)
static func odd(dots: float) -> int:
	return maxi(roundi((dots - 1.0) * 0.5), 0) * 2 + 1


## 불티: 작은 마름모. s = 가운데에서 꼭짓점까지의 도트 수
static func spark(ci: CanvasItem, at: Vector2, s: float, col: Color) -> void:
	at = on_grid(ci, at)
	var n := ceili(s) - 1
	for y in range(-n, n + 1): cells(ci, at, absi(y) - n, y, n - absi(y), y, col)


## 끝으로 갈수록 가늘어지는 띠 (a 굵기 wa → b 굵기 wb). 굵기는 홀수 칸으로만 줄어 양옆이 고르고, 가장 가는 곳도 한 칸이라 끝이 점점이 끊기지 않는다
static func taper(ci: CanvasItem, a: Vector2, b: Vector2, wa: float, wb: float, col: Color) -> void:
	var at := on_grid(ci, a)
	var d := ((on_grid(ci, b) - at) / U).round()
	var flat := absf(d.x) >= absf(d.y)
	var long := maxf(absf(d.x), absf(d.y))
	if long < 1.0: return
	var across := Vector2(0, 1) if flat else Vector2(1, 0)
	var points := PackedVector2Array()
	for i in int(long) + 1:
		var wide := float(odd(lerpf(wa, wb, i / long) / U * d.length() / long))
		var lo := d * i / long
		lo = (Vector2(lo.x, floorf(lo.y + 0.5)) if flat else Vector2(floorf(lo.x + 0.5), lo.y)) - Vector2(0.5, 0.5) - across * (wide - 1.0) * 0.5
		_quad(points, lo, lo + Vector2.ONE + across * (wide - 1.0))
	_stamp(ci, at, U, points, col)


## 가로·세로로 놓인 세모 촉. tip = 꼭짓점, dir = 가리키는 쪽(축 방향), long = 길이, half = 밑변의 절반 (도트 수)
static func head(ci: CanvasItem, tip: Vector2, dir: Vector2, long: int, half: float, col: Color) -> void:
	tip = on_grid(ci, tip)
	var side := dir.orthogonal()
	for i in long:
		var a := side * roundf(half * i / (long - 1)) - dir * i
		var b := -side * roundf(half * i / (long - 1)) - dir * i
		cells(ci, tip, a.x, a.y, b.x, b.y, col)


## 도는 화살촉: 밑변 가운데가 at 이고 angle 쪽을 가리킨다. 여덟 방향으로만 돌려 어느 쪽이든 고른 세모가 되게 한다. size = 길이(칸, 짝수)
static func tip(ci: CanvasItem, at: Vector2, angle: float, col: Color, size := 4) -> void:
	at = on_grid(ci, at)
	var k := roundi(angle / (PI * 0.25))
	var d := Vector2.from_angle(k * PI * 0.25).round()
	if k % 2 == 0: return head(ci, at + d * (size - 1) * U, d, size, size - 1.0, col)
	for i in size + 1: cells(ci, at + d * (size / 2) * U, minf(0.0, -d.x * (size - i)), -d.y * i, maxf(0.0, -d.x * (size - i)), -d.y * i, col)


## 날아가는 불티 하나: 가운데가 at 이고 along 만큼 늘어난 w 칸 굵기의 토막 (수백 개를 그리므로 line 보다 가볍게)
static func dash(ci: CanvasItem, at: Vector2, along: Vector2, w: int, col: Color) -> void:
	at = on_grid(ci, at)
	var d := (along / U * 0.5).round()                 # 가운데에서 한쪽 끝까지
	var n := int(maxf(absf(d.x), absf(d.y)))
	var half := Vector2(w, w) * 0.5 * U
	if n == 0 or d.x == 0.0 or d.y == 0.0:
		ci.draw_rect(Rect2(at - d.abs() * U - half, (d.abs() * U + half) * 2.0), col)
		return
	for i in range(-n, n + 1): ci.draw_rect(Rect2(at + (d * i / n).round() * U - half, half * 2.0), col)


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
