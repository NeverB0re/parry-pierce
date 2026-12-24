extends Control
## 메인 메뉴 배경 "거인의 무덤": 해를 등진 거인과 조그만 기체의 싸움을 멀리서 지켜본다. 둘 다 그림자다.
## 기체는 거인 둘레를 돌다가 가끔 심장을 꿰뚫고 지나간다.
## 그림은 ui_dots.gd (tools/art/pixel/title_scene.js), 좌표는 기준 화면 도트(640×360). 메뉴를 다시 만들어도 이어서 움직인다
const Ui := preload("res://scripts/pixel_ui.gd")
const DotFx := preload("res://scripts/dot_fx.gd")
const P := preload("res://scripts/dot_palette.gd")

const HEART := Vector2(320, 188)
const REACH := Vector2(110, 60)          # 도는 길의 반지름. 위쪽 절반은 거인 뒤로 지나간다
# 한 차례의 비행 [걸리는 시간, 무엇, 각도(도)]. 0 = 오른쪽, 90 = 앞(아래). 돌진은 심장을 지나 맞은편(+180)으로 나온다
enum { FLY, AIM, DASH }
const PLAN := [
	[4.6, FLY, 490], [0.42, AIM, 0], [0.24, DASH, 180],
	[4.6, FLY, 430], [0.42, AIM, 0], [0.24, DASH, 180],
	[4.2, FLY, 520],
]
const START := 200.0                     # 첫 각도. 한 차례를 다 돌면 제자리로 온다
const TAIL := 0.34                       # 날 때 꼬리가 남는 시간
const GLOW := 0.75                       # 돌진한 자리에 파란 잔광이 남는 시간
const BREATH := 4.0                      # 거인이 한 번 숨쉬는 시간
const RISE := 2.0                        # 숨쉴 때 오르내리는 폭 (도트)
const SHOVE := 7.0                       # 꿰뚫렸을 때 밀려나는 거리 (도트)
const SHOVE_T := 1.1                     # 밀려났다가 제자리로 돌아오는 시간
const HULL := [Vector2(0, -5.4), Vector2(1.6, -1.2), Vector2(4.6, 3.4), Vector2(1.5, 2.6), Vector2(0, 3.6), Vector2(-1.5, 2.6), Vector2(-4.6, 3.4), Vector2(-1.6, -1.2)]

var t := 1.8                             # 켜고 조금 뒤에 첫 돌진이 나온다
var lap := 0
var loop := 0.0                          # 한 차례의 길이
var hit_t := 9.0                         # 마지막으로 맞은 뒤 지난 시간
var hit_dir := Vector2.UP
var chunks: Array[Dictionary] = []
var _legs: Array[Dictionary] = []
var _hulls: Array[PackedVector2Array] = []
var _origin := Vector2.ZERO
var _k := 1.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var a := START
	for e in PLAN:
		_legs.append({"t0": loop, "dur": e[0], "kind": e[1], "a": a, "turn": float(e[2])})
		a += e[2]
		loop += e[0]
	for i in 16:
		var poly := PackedVector2Array()
		for q: Vector2 in HULL: poly.append(q.rotated(TAU * i / 16.0))
		var cells := PackedVector2Array()
		for y in range(-6, 7):
			for x in range(-6, 7):
				if Geometry2D.is_point_in_polygon(Vector2(x, y), poly): cells.append(Vector2(x, y))
		_hulls.append(cells)


func step(dt: float) -> void:
	var was := t
	t += dt
	hit_t += dt
	for leg in _legs:
		if leg["kind"] != DASH: continue
		var at: float = leg["t0"] + leg["dur"] * 0.5
		if was < at and t >= at: _hit(-_spot(leg["a"]).normalized())
	if t >= loop:
		t -= loop
		lap += 1
	for c in chunks:
		c["vel"] += Vector2(0, 130.0 * dt)
		c["pos"] += c["vel"] * dt
		c["left"] -= dt
	chunks = chunks.filter(func(c: Dictionary) -> bool: return c["left"] > 0.0)
	queue_redraw()


func _leg(at: float) -> Dictionary:
	at = fposmod(at, loop)
	for leg in _legs:
		if at < leg["t0"] + leg["dur"]: return leg
	return _legs[-1]


func _spot(deg: float) -> Vector2:
	return Vector2.from_angle(deg_to_rad(deg)) * REACH


## 그 시각에 기체가 있는 곳
func _at(at: float) -> Vector2:
	at = fposmod(at, loop)
	var leg := _leg(at)
	var k: float = clampf((at - leg["t0"]) / leg["dur"], 0.0, 1.0)
	match leg["kind"]:
		AIM: return HEART + _spot(leg["a"]) * (1.0 + 0.05 * k)                      # 살짝 뒤로 당긴다
		DASH: return HEART + _spot(leg["a"]).lerp(-_spot(leg["a"]), k) * (1.05 if k < 0.5 else 1.0)
	var sway := sin(k * PI) * sin(k * leg["dur"] * 3.1) if leg["dur"] > 1.0 else 0.0
	var ease_k: float = lerpf(k, 1.0 - (1.0 - k) * (1.0 - k), 0.45) + 0.018 * sin(k * PI) * sin(k * leg["dur"] * 4.3)
	return HEART + _spot(leg["a"] + leg["turn"] * ease_k) * (1.0 + 0.13 * sway)


## 거인 뒤를 지나는 중인가
func _behind(at: float) -> bool:
	return _leg(at)["kind"] == FLY and _at(at).y < HEART.y - 14.0


func _hit(dir: Vector2) -> void:
	hit_t = 0.0
	hit_dir = dir
	for i in 14:
		var v := (-dir).rotated(randf_range(-0.9, 0.9)) * randf_range(25.0, 95.0) + Vector2(0, -28)
		chunks.append({"pos": HEART + v * 0.05, "vel": v, "left": randf_range(0.5, 1.2), "n": 2 if i % 3 == 0 else 1})


# ═══ 그리기 ═════════════════════════════════════════
func _draw() -> void:
	var vp := size
	_k = minf(1.0, minf(vp.x / Ui.VIEW.x, vp.y / Ui.VIEW.y))
	_origin = ((vp - Ui.VIEW * _k) * 0.5 / Ui.U).round() * Ui.U
	draw_rect(Rect2(Vector2.ZERO, vp), P.STEEL[0])
	draw_set_transform(_origin, 0.0, Vector2.ONE * _k)
	Ui.put(self, "sky")
	_stars()
	_fighter(true)
	_giant()
	_fighter(false)
	if hit_t < 0.26: _fx(DotFx.seq("hit_mine", hit_t / 0.26), HEART + sway())
	for c in chunks: Ui.box(self, roundf(c["pos"].x), roundf(c["pos"].y), c["n"], c["n"], P.EMBER[7] if c["left"] > 0.7 else P.EMBER[5])
	Ui.put(self, "front")                              # 잔해가 싸움보다 앞에 있다
	_ground()


## 기준 화면보다 큰 창: 배경 그림 바깥쪽 땅을 이어 붙인다
func _ground() -> void:
	var low := (size.y - _origin.y) / _k / Ui.U
	if low > 450.0: Ui.box(self, -_origin.x / _k / Ui.U, 450, size.x / _k / Ui.U, low - 450.0, P.STEEL[1])


func _stars() -> void:
	for i in Ui.Dots.STARS.size():
		var ph := fposmod(t * 0.4 + lap * loop * 0.4 + i * 0.618, 3.4)
		if ph > 0.5: continue
		var q: Vector2 = Ui.Dots.STARS[i]
		var arm := 1 if ph < 0.12 or ph > 0.38 else 2
		Ui.box(self, q.x - arm, q.y, arm * 2 + 1, 1, P.STEEL[6])
		Ui.box(self, q.x, q.y - arm, 1, arm * 2 + 1, P.STEEL[6])
		Ui.box(self, q.x, q.y, 1, 1, P.BONE[5])


## 거인이 제자리에서 벗어난 만큼: 느린 숨쉬기 + 맞은 쪽으로 왈칵 밀렸다가 천천히 돌아오기
func sway() -> Vector2:
	var off := Vector2(0, RISE * sin((t + lap * loop) * TAU / BREATH))
	if hit_t < SHOVE_T:
		var u := hit_t / SHOVE_T
		off += hit_dir * SHOVE * (ease(u / 0.08, 0.4) if u < 0.08 else 1.0 - smoothstep(0.08, 1.0, u))
		if hit_t < 0.2: off += hit_dir.orthogonal() * 1.5 * cos(hit_t * 60.0)
	return off.round()


func _giant() -> void:
	var push := sway()
	Ui.put(self, "giant", push.x, push.y)
	if hit_t < 0.12: Ui.put(self, "giant_edge", push.x, push.y)
	# 심장: 두근… 두근. 맞으면 불이 꺼졌다가 깜빡이며 돌아온다
	var beat := fposmod(t + lap * loop, 1.5)
	if hit_t < 0.12 or (hit_t > 1.5 and (beat < 0.12 or (beat > 0.26 and beat < 0.38))): Ui.put(self, "giant_lit", push.x, push.y)
	elif hit_t < 1.5:
		if hit_t < 0.9 or int(hit_t * 14.0) % 2: Ui.put(self, "giant_dim", push.x, push.y)
	elif beat > 0.8: Ui.put(self, "giant_dim", push.x, push.y)


func _fx(f: Array, at: Vector2) -> void:
	DotFx.put(self, f, (at.round() + Vector2(0.5, 0.5)) * Ui.U, Color.WHITE, Ui.U)


## 기체 그림자와 분사 꼬리. back = 거인 뒤를 지나는 부분만
func _fighter(back: bool) -> void:
	const STEP := 0.008
	for i in range(int(GLOW / STEP), 0, -1):
		var when := t - i * STEP
		if _behind(when) != back: continue
		var fast: bool = _leg(when)["kind"] == DASH
		var age := i * STEP / (GLOW if fast else TAIL)
		if not fast and age > 0.62: continue
		var a := _at(when)
		var b := _at(when + STEP)
		var w := 1 if not fast or age > 0.75 else (2 if age > 0.56 else 3 if age > 0.38 else 4 if age > 0.2 else 5)
		var col: Color = P.CYAN[(5 if age < 0.08 else 4 if age < 0.35 else 3 if age < 0.7 else 2) if fast else (4 if age < 0.2 else 3 if age < 0.4 else 2)]
		var n := maxi(1, int(ceilf(maxf(absf(a.x - b.x), absf(a.y - b.y)))))
		for j in n:
			var q := a.lerp(b, float(j) / n).round()
			Ui.box(self, q.x - w / 2, q.y - w / 2, w, w, col)
	if _behind(t) != back: return
	var at := _at(t).round()
	var leg := _leg(t)
	var dir := HEART - at if leg["kind"] == AIM else _at(t + 0.02) - _at(t - 0.02)
	if leg["kind"] == DASH: dir = -_spot(leg["a"])
	var turn := posmod(int(roundf((dir.angle() + PI * 0.5) / TAU * 16.0)), 16)
	for q in _hulls[turn]: Ui.box(self, at.x + q.x, at.y + q.y, 1, 1, P.IRON[0])
