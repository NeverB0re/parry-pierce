extends RefCounted
## 강철 새 추격전의 하늘: 위로 치닫는 속도감을 맡는다 (판정 없음).
## 뒤에서 앞으로: 어두운 하늘 → 먼 구름 → 지나치는 골조 → 속도선 → 새와 기체의 뒤로 길게 뻗는 빛줄기.
## 모두 탄보다 아래층에 그린다. 길(가운데)보다 양옆을 밝고 빠르게 해 탄이 잘 보이게 한다.

const D := preload("res://scripts/dot_art.gd").D
const SPEED := 3300.0                    # 하늘이 흘러내리는 빠르기 (초당)
const PAST := 40                         # 빛줄기가 기억하는 지난 자리 수
const STEP := 1.0 / 60.0
const LIGHT := Color("bfefff")
const EDGE := 1180.0                     # 싸우는 폭의 끝
# 새의 뒤로 뻗는 빛줄기: (몸 기준 x, y 도트, 굵기 도트, 진하기)
const JETS := [[0, 92, 15, 1.0], [-45, 82, 7, 0.8], [45, 82, 7, 0.8], [-240, 8, 3, 0.75], [240, 8, 3, 0.75], [-166, 26, 3, 0.45], [166, 26, 3, 0.45], [-90, 14, 3, 0.4], [90, 14, 3, 0.4]]

var scroll := 0.0
var surge := 0.0                         # 치고 나가는 순간 1 → 0
var bird_x: Array[float] = []
var ship_x: Array[float] = []
var acc := 0.0


func reset() -> void:
	scroll = 0.0
	surge = 0.0
	bird_x.clear()
	ship_x.clear()


func step(dt: float, k: float, bx: float, sx: float) -> void:
	scroll += dt * SPEED * k * (1.0 + 0.7 * surge)
	surge = maxf(0.0, surge - dt / 1.1)
	acc += dt
	while acc >= STEP:
		acc -= STEP
		_push(bird_x, bx)
		_push(ship_x, sx)


func _push(past: Array[float], x: float) -> void:
	past.push_front(x)
	if past.size() > PAST:
		past.pop_back()


static func _snap(v: float) -> float:
	return roundf(v / D) * D


static func _bar(c: CanvasItem, x: float, y: float, w: float, h: float, col: Color) -> void:
	c.draw_rect(Rect2(_snap(x - w * 0.5), _snap(y), maxf(D, _snap(w)), maxf(D, _snap(h))), col)


func draw(c: CanvasItem, k: float, top: float, h: float) -> void:
	c.draw_rect(Rect2(-2900, top, 5800, h), Color(0.035, 0.05, 0.085, k))
	_clouds(c, k, top, h)
	_frame(c, k, top, h)
	_lines(c, k, top, h)


func _clouds(c: CanvasItem, k: float, top: float, h: float) -> void:
	for i in 12:                             # 먼 구름: 빠르기에 끌려 세로로 늘어진다
		var span := h + 1300.0
		var y := top - 1000.0 + fposmod(i * 397.0 + scroll * (0.3 + 0.05 * (i % 3)), span)
		var x := sin(i * 12.9) * 1500.0
		var w := 420.0 + 320.0 * absf(sin(i * 4.1))
		for j in 5:
			var ww := w * (1.0 - absf(j - 2.0) * 0.2)
			_bar(c, x + (j - 2) * w * 0.17, y + absf(j - 2.0) * 90.0, ww * 0.34, 760.0 - absf(j - 2.0) * 170.0, Color(0.085, 0.12, 0.185, 0.6 * k))


## 양옆을 스쳐 지나는 거대한 골조와 가로 들보: 가까운 물체가 지나쳐야 빠르기가 읽힌다
func _frame(c: CanvasItem, k: float, top: float, h: float) -> void:
	for s in [-1.0, 1.0]:
		var x: float = s * 1560.0
		_bar(c, x, top, 150.0, h, Color(0.06, 0.08, 0.125, 0.9 * k))
		_bar(c, x - s * 78.0, top, D * 2.0, h, Color(0.2, 0.27, 0.36, 0.8 * k))
		for i in 7:                          # 골조의 마디와 등불: 등불은 빛 꼬리를 끈다
			var y := top - 500.0 + fposmod(i * 560.0 + scroll * 1.05, 3920.0)
			_bar(c, x, y, 150.0, D * 7.0, Color(0.13, 0.175, 0.25, 0.9 * k))
			_bar(c, x - s * 50.0, y - 330.0, D * 2.0, 330.0, Color(LIGHT, 0.16 * k))
			_bar(c, x - s * 50.0, y - 120.0, D * 3.0, 150.0, Color(LIGHT, 0.5 * k))
	var gy := top - 400.0 + fposmod(scroll * 0.8, 4600.0)       # 뒤편을 가로지르는 들보
	_bar(c, 0, gy, 3300.0, 110.0, Color(0.055, 0.075, 0.12, 0.85 * k))
	_bar(c, 0, gy + 110.0, 3300.0, D, Color(0.17, 0.23, 0.32, 0.7 * k))
	for i in 9:
		_bar(c, (i - 4) * 340.0, gy - 60.0, 46.0, 230.0, Color(0.055, 0.075, 0.12, 0.85 * k))


func _lines(c: CanvasItem, k: float, top: float, h: float) -> void:
	var boost := 1.0 + 0.8 * surge
	for i in 120:
		var fast := 0.9 + 0.9 * absf(sin(i * 7.7))
		var x := fposmod(i * 733.0, 4200.0) - 2100.0
		var side := smoothstep(350.0, 1300.0, absf(x))           # 가운데는 옅고 짧게
		var len := (260.0 + 520.0 * absf(sin(i * 3.3))) * (0.6 + 0.7 * side) * boost
		var y := top - 1100.0 + fposmod(i * 211.0 + scroll * fast, h + 1200.0)
		var a := (0.17 + 0.28 * side) * (0.6 + 0.4 * fast) * k
		_bar(c, x, y, D, len, Color(0.55, 0.74, 0.92, a))
		if i % 6 == 0:
			_bar(c, x, y + len * 0.55, D * 2.0, len * 0.45, Color(LIGHT, a * 1.1))


## 지난 자리를 따라 아래로 휘는 빛줄기. 멀어질수록 가늘고 옅어진다
func _ribbon(c: CanvasItem, past: Array[float], dx: float, y0: float, w: float, reach: float, col: Color, seed_i: int) -> void:
	if past.size() < 2 or col.a < 0.01:
		return
	var seg := reach / float(PAST - 1)
	for i in past.size() - 1:
		var f := 1.0 - i / float(PAST - 1)
		var flick := 0.8 + 0.2 * sin(scroll * 0.021 + i * 1.7 + seed_i * 2.3)
		var a := past[i] + dx
		var b := past[i + 1] + dx
		var cut := clampi(int(ceilf(absf(b - a) / (D * 3.0))), 1, 6)
		for j in cut:
			_bar(c, lerpf(a, b, (j + 0.5) / cut), y0 + (i + float(j) / cut) * seg, w * (0.25 + 0.75 * f), seg / cut + 1.0, Color(col, col.a * f * flick))


func draw_bird_trail(c: CanvasItem, y: float, k: float) -> void:
	for i in JETS.size():
		var j: Array = JETS[i]
		var w: float = j[2] * D
		var a: float = j[3] * k
		var reach: float = (2100.0 if j[2] > 5 else 1500.0) * (1.0 + 0.3 * surge)
		_ribbon(c, bird_x, j[0] * D, y + j[1] * D, w * 2.2, reach * 0.8, Color(0.2, 0.62, 0.78, 0.17 * a), i)
		_ribbon(c, bird_x, j[0] * D, y + j[1] * D, w, reach, Color(0.36, 0.82, 0.94, 0.34 * a), i)
		_ribbon(c, bird_x, j[0] * D, y + j[1] * D, w * 0.34, reach * 0.7, Color(0.9, 1.0, 1.0, 0.68 * a), i)


## 기체: 분사구에서 화면 아래까지 뻗는 불줄기, 양옆에 가는 꼬리, 머리 앞에서 갈라지는 바람
func draw_ship_trail(c: CanvasItem, p: Vector2, k: float) -> void:
	for d in [[0.0, 30.0, 46.0, 0.16, Color(1.0, 0.5, 0.16)], [0.0, 26.0, 22.0, 0.4, Color(1.0, 0.72, 0.3)], [0.0, 24.0, 8.0, 0.85, Color(1.0, 0.96, 0.8)], [-34.0, 14.0, 4.0, 0.5, LIGHT], [34.0, 14.0, 4.0, 0.5, LIGHT]]:
		_ribbon(c, ship_x, d[0], p.y + d[1], d[2], 1050.0 * (1.0 + 0.4 * surge), Color(d[4], d[3] * k), int(d[0]))
	for n in 2:                              # 바람막: 기체 앞을 감싸고 뒤로 흐른다
		var f := fposmod(scroll / 900.0 + n * 0.5, 1.0)
		var r := 62.0 + 46.0 * f
		for i in range(-7, 8):
			var u := i / 7.0
			_bar(c, p.x + u * r, p.y - 86.0 + 40.0 * f + u * u * (95.0 + 70.0 * f), D, 12.0 + 34.0 * absf(u), Color(LIGHT, 0.42 * (1.0 - f) * k))
