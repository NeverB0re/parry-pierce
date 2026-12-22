extends RefCounted
## 보스 도트 그리기 도구 (docs/ART_PIXEL.md): 모든 그림을 기준 도트 격자에 맞춰 찍는다 (기체·탄과 같은 크기).
## 격자 = 보스 기준 좌표를 D 로 나눈 칸. 색은 dot_palette.gd 의 단색만 쓴다 (반투명·번짐 없음)

const D := 1.0 / 0.27                        # 도트 한 칸 (화면 640×360 의 1칸 = 720p 에서 2픽셀)


## 이 점이 든 칸 (공·렌즈·눈처럼 가운데 칸이 있는 그림)
static func cell(p: Vector2) -> Vector2:
	return (p / D).floor()


## 가장 가까운 칸 모서리 (팔·방패처럼 모서리를 축으로 그린 그림)
static func corner(p: Vector2) -> Vector2:
	return (p / D).round()


## 그림판의 한 조각을 기준 칸 o 에 찍는다. f = [그림판 x, y, 폭, 높이, 기준 칸에서의 왼쪽 위 x, y]
static func put(c: CanvasItem, sheet: Texture2D, f: Array, o := Vector2.ZERO, col := Color.WHITE) -> void:
	c.draw_texture_rect_region(sheet, Rect2((o.x + f[4]) * D, (o.y + f[5]) * D, f[2] * D, f[3] * D), Rect2(f[0], f[1], f[2], f[3]), col)


## 단계·각도별 그림에서 v 에 가장 가까운 한 장
static func frame(seq: Dictionary, v: float) -> Array:
	var f: Array = seq["f"]
	return f[clampi(roundi((v - seq["from"]) / seq["step"]), 0, f.size() - 1)]


## 아래 도형들은 칸 좌표를 받아 가로줄 토막(두 점씩)을 돌려준다 → paint 로 칠한다
static func paint(c: CanvasItem, runs: PackedVector2Array, col: Color) -> void:
	if not runs.is_empty():
		c.draw_multiline(runs, col, D)


## 볼록 다각형: 칸 가운데가 안에 든 칸
static func poly(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var y0 := INF
	var y1 := -INF
	for p in pts:
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
	for y in range(floori(y0), ceili(y1)):
		var yc := y + 0.5
		var a := INF
		var b := -INF
		for i in pts.size():
			var p := pts[i]
			var q := pts[(i + 1) % pts.size()]
			if (p.y <= yc) != (q.y <= yc):
				var x := p.x + (yc - p.y) * (q.x - p.x) / (q.y - p.y)
				a = minf(a, x)
				b = maxf(b, x)
		var x0 := ceilf(a - 0.5)
		var x1 := ceilf(b - 0.5)
		if x1 > x0:
			out.append(Vector2(x0, yc) * D)
			out.append(Vector2(x1, yc) * D)
	return out


## 굵기 w 칸 선
static func line(a: Vector2, b: Vector2, w := 1) -> PackedVector2Array:
	var out := PackedVector2Array()
	var flat := absf(b.x - a.x) >= absf(b.y - a.y)                    # 눕는 선은 아래로, 서는 선은 옆으로 굵어진다
	var n := maxi(1, ceili(maxf(absf(b.x - a.x), absf(b.y - a.y))))
	for i in n + 1:
		var q := a.lerp(b, float(i) / n).floor()
		for k in (w if flat else 1):
			out.append(Vector2(q.x, q.y + k + 0.5) * D)
			out.append(Vector2(q.x + (1 if flat else w), q.y + k + 0.5) * D)
	return out


## 채운 원 (가운데 칸 = 0,0)
static func disc(r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for y in range(-floori(r), floori(r) + 1):
		var x := floorf(sqrt(r * r - y * y))
		out.append(Vector2(-x, y + 0.5) * D)
		out.append(Vector2(x + 1.0, y + 0.5) * D)
	return out


## 굵기 w 칸 원 (가운데 칸 = 0,0)
static func ring(r: float, w := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var ro := r + w * 0.5
	var ri := r - w * 0.5
	for y in range(-floori(ro), floori(ro) + 1):
		var xo := floorf(sqrt(ro * ro - y * y))
		var xi := ceilf(sqrt(ri * ri - y * y)) if absf(y) < ri else 0.0
		if xi > xo:
			continue
		out.append(Vector2(-xo, y + 0.5) * D)
		out.append(Vector2(-xi + 1.0, y + 0.5) * D)
		out.append(Vector2(xi, y + 0.5) * D)
		out.append(Vector2(xo + 1.0, y + 0.5) * D)
	return out
