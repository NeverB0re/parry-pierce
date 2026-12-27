extends "res://scripts/colossus_base.gd"
## 강철 새 (docs/DESIGN_steel_bird.md): 줄곧 떠서 싸우는 거대 비행체.
## 1페이즈 = 하단 동력셀 2개, 2페이즈 = 열린 가슴 코어(피해 누적), 추격 = 항적을 두 번 따라가 등의 셀 → 등의 코어.
## 몸의 자리는 at 하나로 정해지고 표적·포구·그림이 모두 따라간다. 급강하와 추격은 공격 모듈이 at 을 직접 옮긴다 (steered).

const ArmoredCore := preload("res://scripts/armored_core.gd")
const Dots := preload("res://scripts/bird_dots.gd")
const DotArt := preload("res://scripts/dot_art.gd")
const Snipe := preload("res://scripts/attacks/snipe.gd")
const Volley := preload("res://scripts/attacks/bird_volley.gd")
const Cut := preload("res://scripts/attacks/bird_cut.gd")
const Gust := preload("res://scripts/attacks/bird_gust.gd")
const Dive := preload("res://scripts/attacks/bird_dive.gd")
const Rotary := preload("res://scripts/attacks/bird_rotary.gd")
const Chase := preload("res://scripts/attacks/bird_chase.gd")
const D := DotArt.D

const HOME := Vector2(0, -1420)          # 떠 있는 자리 (몸 가운데)
const HOVER := Vector2(110, 34)          # 맴도는 폭
const CORE_R := 105.0
const CORE_AT := Vector2(0, -6) * D      # 가슴 코어
const BACK_CORE := Vector2(0, -80) * D   # 등의 셀·코어 (추격)
const CELL_AT := Vector2(61, 85) * D
const CELL_R := 122.0
const CELL_HP := 90
const ARMOR_HP := 100
const GUN_N := 7                         # 한 날개의 포구 수
const SHOULDER := Vector2(58, -96) * D   # 어깨 포대
const REST := 5                          # 쉬는 날개 자세
const LIGHT := Color("bfefff")           # 새의 빛 (공격 색과 겹치지 않는 청백)
const CHASE_ZOOM := 0.85
const RAIL_Y := -700.0                   # 추격 때 기체가 달리는 높이
const RAIL_VIEW := 0.24                  # 기체가 화면 가운데보다 이만큼(화면 높이 비율) 아래에 온다

var at := HOME
var steered := false                     # 공격 모듈이 몸을 옮기는 중
var pose := [0.0, 0.0]                   # 날개 자세 (0 왼쪽, 1 오른쪽). 음수 = 치켜듦
var pose_want := [INF, INF]              # INF = 스스로 날갯짓
var glow: Array[float] = []              # 포구 14 + 어깨 2 의 달아오름
var cool: Array[float] = [0.0, 0.0]      # 방금 쏜 날개의 식는 시간
var chest := 0.0                         # 가슴이 열린 정도
var chest_hurt := 0.0                    # 맞을 때마다 닫히려 든다
var wind := Vector2.ZERO                 # 기체를 미는 바람 (초당)
var beat := 0                            # 리듬에서 지금 몇째 박
var last_mid := ""
var seen_p := Vector2(0, -600)
var side_next := 0
# 추격
var run := 0                             # 0 = 아님, 1 = 등의 셀, 2 = 등의 코어
var chase_k := 0.0                       # 카메라·배경이 추격으로 넘어간 정도
var back_view := false
var bank := 0.0                          # 기울기 -0.14 ~ 0.14
var stall := 0.0                         # 추진이 꺼진 정도 (거대탄을 모을 때)
var scroll := 0.0                        # 위로 달려온 거리
var view_h := 1960.0


func _init() -> void:
	open_time = 2.0
	attack_gap = Vector2(0.3, 0.6)
	core_assist_r = 180.0
	bolt_speedup = 0.05
	bolt_speedup_core = 0.1
	flinch_on_hit = false


func _ready() -> void:
	var outline := PackedVector2Array()
	for i in 12:
		outline.append(Vector2.from_angle(TAU * i / 12.0) * CORE_R)
	core = ArmoredCore.new(self, core_at(), outline, ARMOR_HP, Rect2(), 0, 6)
	reset()


func reset() -> void:
	super()
	at = HOME
	steered = false
	pose = [0.0, 0.0]
	pose_want = [INF, INF]
	glow.resize(GUN_N * 2 + 2)
	glow.fill(0.0)
	cool = [0.0, 0.0]
	chest = 0.0
	chest_hurt = 0.0
	wind = Vector2.ZERO
	beat = 0
	last_mid = ""
	side_next = randi() % 2
	run = 0
	chase_k = 0.0
	back_view = false
	bank = 0.0
	stall = 0.0
	scroll = 0.0
	core_assist_r = 180.0
	next_t = 1.6
	_place_core()


func core_at() -> Vector2:
	return at + (BACK_CORE if back_view else CORE_AT)


func _place_core() -> void:
	var to := core_at()
	for j in core.shell_poly.size():
		core.shell_poly[j] += to - core.center
	core.center = to


# ── 표적 ───────────────────────────────────────────────
func part_count() -> int:
	return 2


func part_max_hp(_i: int) -> int:
	return CELL_HP


func part_pos(i: int) -> Vector2:
	return at + Vector2(CELL_AT.x * (-1.0 if i == 0 else 1.0), CELL_AT.y)


func part_radius(_i: int) -> float:
	return CELL_R


func _rim_part(_i: int) -> bool:
	return true


func _part_highlight(_i: int) -> bool:
	return false


func _draw_part_damage(_i: int, _p: Vector2, _r: float, _pulse: float) -> void:
	pass


func cell_dead(i: int) -> bool:
	return part_hp.size() > i and part_hp[i] <= 0


func _on_part_broken(i: int) -> void:
	shots.clear_near(part_pos(i), 750.0)
	for k in 5:
		_spawn_shard(part_pos(i) + Vector2(randf_range(-70, 70), randf_range(-60, 60)), randf_range(18, 34), Vector2(randf_range(-420, 420), randf_range(-520, 60)))
	if atk != null:
		_drop_attack()


## 하던 공격을 거두고 몸을 되찾는다
func _drop_attack() -> void:
	release()
	finish_attack()
	lingering.clear()
	next_t = 1.4


## 공격 모듈이 쥐고 있던 것(몸·날개·바람·포구 불빛)을 모두 놓는다
func release() -> void:
	steered = false
	pose_want = [INF, INF]
	wind = Vector2.ZERO
	glow.fill(0.0)


func core_sealed() -> bool:
	if run > 0:
		return not (atk is Chase and atk.exposed)
	return super()


func damage_core(dmg: int) -> bool:
	if phase == 1 or core_sealed():
		return false
	if run == 1:                             # 등의 마지막 셀: 드라이브 한 번에 부서지고 코어가 드러난다
		core.armor_hp = 1
		core.damage(maxi(1, dmg))
		atk.struck()
		return false
	if run == 2:                             # 드러난 코어: 다음 드라이브가 꿰뚫는다
		core.broken = true
		return true
	chest_hurt = 0.32
	core.damage(dmg)
	if core.broken:
		_flee()
	return false


## 급강하를 요격: 1페이즈는 셀(part)로, 2페이즈는 여기로 온다
func intercept_core(_i: int, dmg: int) -> bool:
	return damage_core(dmg)


## 가슴 코어가 더 버티지 못한다: 가슴을 닫고 위로 달아난다. 여기서부터 끝까지 추격 모듈 하나가 맡는다
func _flee() -> void:
	release()
	shots.clear()
	lingering.clear()
	atk = null
	phase = 3
	run = 1
	core.reset()
	core_assist_r = 420.0
	start_attack(Chase.new())


func gauge_values() -> Vector3:
	if run > 0:
		return Vector3(ARMOR_HP * (1.0 if run == 1 else 0.5), ARMOR_HP, ARMOR_HP)
	return super()


func strike_hit(p: Vector2, r: float) -> Dictionary:
	if run == 0:
		for i in 2:
			if part_hp[i] > 0:
				var d := p - part_pos(i)
				if d.length() <= CELL_R + r:
					return {"kind": "part", "idx": i, "n": _down(d)}
	if phase == 1 or core_sealed():             # 셀이 남은 동안 가슴은 닫혀 있다
		return {}
	var c: Vector2 = p - core.center
	if c.length() > CORE_R + (50.0 if run > 0 else 0.0) + r:
		return {}
	return {"kind": "core", "idx": 0, "n": _down(c)}


## 몸에 박힌 표적이라 늘 아래쪽으로 튕겨 나온다
func _down(d: Vector2) -> Vector2:
	var n := d.normalized()
	return Vector2(n.x, maxf(n.y, 0.7)).normalized()


func drive_clears_terrain() -> bool:
	return true


# ── 포구 ───────────────────────────────────────────────
## 포구 번호: 0~6 왼쪽 날개(위→아래), 7~13 오른쪽 날개, 14·15 어깨 포대
func cannon_origin(c: int) -> Vector2:
	if c >= GUN_N * 2:
		return at + Vector2(SHOULDER.x * (-1.0 if c == GUN_N * 2 else 1.0), SHOULDER.y)
	var g: Array = Dots.GUNS[pose_frame(c / GUN_N)][c % GUN_N]
	return at + Vector2(g[0] * (-1.0 if c < GUN_N else 1.0), g[1]) * D


func gun_angle(c: int) -> float:
	if c >= GUN_N * 2:
		return PI * 0.5
	var a: float = Dots.GUNS[pose_frame(c / GUN_N)][c % GUN_N][2]
	return a if c >= GUN_N else PI - a


## 포신이 돌 수 있는 만큼만(limit) to 쪽으로 돌린 각도
func gun_toward(c: int, to: Vector2, limit: float) -> float:
	var a := gun_angle(c)
	return a + clampf(angle_difference(a, (to - cannon_origin(c)).angle()), -limit, limit)


## 이 날개에서 살아 있는 포구 (바깥 → 안). 셀이 부서진 쪽은 절반이 꺼지고, 2페이즈에는 과부하로 모두 켜진다
func live_guns(side: int) -> Array[int]:
	var out: Array[int] = []
	for g in GUN_N:
		if phase == 1 and cell_dead(side) and g % 2 == 1:
			continue
		out.append(side * GUN_N + g)
	return out


func aim_cannon(c: int, _angle: float, _weight := 1.0) -> Vector2:
	return cannon_origin(c)


func set_glow(c: int, v: float) -> void:
	glow[c] = v


func glow_of(c: int) -> float:
	return glow[c]


## 저격은 기체가 있는 쪽 날개의 아래쪽 포구가 맡는다
func sniper_port(side: int) -> int:
	return side * GUN_N + 4


func sniper_muzzle(c: int) -> int:
	return c


func sniper_next(c: int) -> int:
	return sniper_port(1 - c / GUN_N)


func pose_frame(side: int) -> int:
	var best := 0
	for i in Dots.POSE.size():
		if absf(Dots.POSE[i] - pose[side]) < absf(Dots.POSE[best] - pose[side]):
			best = i
	return best


# ── 진행 ───────────────────────────────────────────────
func step(dt: float, ppos: Vector2) -> void:
	seen_p = ppos
	if not dead:
		_fly(dt)
	super(dt, ppos)


func _fly(dt: float) -> void:
	if not steered:
		var to := HOME + Vector2(sin(t * 0.55) * HOVER.x, sin(t * 1.15) * HOVER.y)
		if phase == 2:                       # 셀을 모두 잃은 순간: 추력이 꺼져 내려앉았다가 되살아난다
			to.y += 90.0 * sin(PI * clampf(open_t / open_time, 0.0, 1.0))
		at = at.lerp(to, 1.0 - exp(-3.2 * dt))
	for s in 2:
		var w: float = pose_want[s]
		if w == INF:
			w = 0.05 * sin(t * 1.5) - 0.01
		pose[s] = lerpf(pose[s], w, 1.0 - exp(-7.0 * dt))
		cool[s] = maxf(0.0, cool[s] - dt)
	_place_core()


func _step_effects(dt: float) -> void:
	var open := 0.0
	if run == 0 and (phase == 3 or (phase == 2 and open_t > 0.5)):
		open = 1.0
	chest_hurt = maxf(0.0, chest_hurt - dt)
	if chest_hurt > 0.0:
		open = minf(open, 0.45)
	chest = move_toward(chest, open, dt * (5.0 if chest_hurt > 0.0 else 1.6))
	scroll += dt * 1500.0 * chase_k
	if dead and back_view:                   # 꿰뚫린 뒤: 기울며 떨어진다
		at += Vector2(120.0, 160.0 + death_t * 700.0) * dt
		bank = move_toward(bank, 0.14, dt * 0.2)
		stall = 1.0


## 리듬은 정해져 있고 가운데 박의 내용만 뽑는다.
## 1페이즈: 날개 포격 → (저격·절단 광선·급강하) → 돌풍 / 2페이즈: 회전 포격 → (저격·절단 광선) → 연속 급강하
func _choose(ppos: Vector2) -> void:
	if phase == 2 or run > 0:
		next_t = 0.2
		return
	var hot := phase == 3
	match beat % 3:
		0:
			start_attack(Rotary.new() if hot else Volley.new())
		1:
			var pool: Array[String] = ["snipe", "cut"]
			if not hot:
				pool.append("dive")
			pool.erase(last_mid)
			last_mid = pool.pick_random()
			_start_mid(last_mid, ppos, hot)
		2:
			start_attack(Dive.new(randi_range(2, 3)) if hot else Gust.new())
	beat += 1


func _start_mid(k: String, ppos: Vector2, hot: bool) -> void:
	match k:
		"snipe":
			var s = Snipe.new(sniper_port(0 if ppos.x < at.x else 1), 2)
			start_attack(s)
			s.start(ppos)
		"cut":
			side_next = 1 - side_next
			start_attack(Cut.new(side_next, 2 if hot else 1))
		"dive":
			start_attack(Dive.new(1))


## 검사·연습용: 이름으로 공격 하나를 바로 시작한다
func force_attack(k: String, ppos: Vector2) -> void:
	release()
	match k:
		"volley": start_attack(Volley.new())
		"gust": start_attack(Gust.new())
		"rotary": start_attack(Rotary.new())
		"dives": start_attack(Dive.new(3))
		"chase": _flee()
		_: _start_mid(k, ppos, phase == 3)


func player_drag(_p: Vector2) -> Vector2:
	return wind


# ── 추격 (조작·카메라) ─────────────────────────────────
func chase_on() -> bool:
	return run > 0


## 조작 안내를 띄울 때: 첫 구간에 들어서서 미로가 내려올 때까지
func chase_hint() -> bool:
	return run == 1 and not dead and atk is Chase and not atk.again and (atk.phase == "enter" or (atk.phase == "maze" and atk.clock < 2.6))


func chase_y() -> float:
	return RAIL_Y


## 맞았을 때 밀려날 쪽: 길의 가운데
func chase_x(p: Vector2) -> float:
	return atk.path_x(p) if atk is Chase else p.x


func soft_hit(hb: Dictionary) -> bool:
	return run > 0 and str(hb.get("id", "")) == "bolt" and not hb.get("small", false)


func view_zoom() -> float:
	return lerpf(1.0, CHASE_ZOOM, smoothstep(0.0, 1.0, chase_k))


func view_y(y: float, p: Vector2, vh: float) -> float:
	view_h = vh
	var normal := super(y, p, vh)
	return lerpf(normal, chase_cam_y(), smoothstep(0.0, 1.0, chase_k))


func chase_cam_y() -> float:
	return RAIL_Y - view_h * RAIL_VIEW


func view_top() -> float:
	return chase_cam_y() - view_h * 0.5


func wall_y_min() -> float:
	return view_top() + 60.0 if run > 0 else super()


# ── 그림 ───────────────────────────────────────────────
func _put(n: String, i: int, o: Vector2, col := Color.WHITE) -> void:
	var seq: Array = Dots.SEQ[n]
	DotArt.put(self, Dots.SHEET, seq[clampi(i, 0, seq.size() - 1)], o, col)


func _one(n: String, o: Vector2, col := Color.WHITE) -> void:
	DotArt.put(self, Dots.SHEET, Dots.ONE[n], o, col)


func _draw() -> void:
	if chase_k > 0.01:
		_draw_sky()
	draw_set_transform((at / D).round() * D)
	if back_view:
		_draw_back()
	else:
		_draw_front()
	draw_set_transform(Vector2.ZERO)
	if not back_view and run == 0:
		_draw_part_marks()
	_draw_shards()
	if ink == self:
		draw_front(self)


func _draw_front() -> void:
	var both := cell_dead(0) and cell_dead(1)
	var tick := int(t * 12.0)
	if both:
		_one("gone_b", Vector2.ZERO)
		_put("jet_low", tick % 3, Vector2.ZERO)
	else:
		_put("ring_b", int(t * 8.0) % 4, Vector2.ZERO)
		_put("jet", tick % 3, Vector2.ZERO)
	_put("wing_l", pose_frame(0), Vector2.ZERO)
	_put("wing_r", pose_frame(1), Vector2.ZERO)
	_draw_guns()
	_one("body", Vector2.ZERO)
	if chest > 0.05:
		_one("lit", Vector2.ZERO, Color(1, 1, 1, chest))
		_put("core", int(ceil(chest * 5.0)) - 1, Vector2.ZERO)
		if core.flash > 0.0:
			_put("core", int(ceil(chest * 5.0)) - 1, Vector2.ZERO, Color(2.0, 2.0, 2.0, core.flash * 0.7))
	for i in 2:
		_one(("dead%d" if cell_dead(i) else "cell%d") % i, Vector2.ZERO)
		if not cell_dead(i) and part_flash[i] > 0.0:
			_one("cell%d" % i, Vector2.ZERO, Color(2.2, 2.2, 2.2, part_flash[i] * 0.7))
	if both:
		_one("gone_f", Vector2.ZERO)
	else:
		_put("ring_f", int(t * 8.0) % 4, Vector2.ZERO)


## 달아오르는 포신: 띠를 따라 빛이 차오른다 (식는 중에는 붉게 남는다)
func _draw_guns() -> void:
	for s in 2:
		var row: Array = Dots.GUNS[pose_frame(s)]
		var sx := -1.0 if s == 0 else 1.0
		for g in GUN_N:
			var v: float = glow[s * GUN_N + g]
			var a := Vector2(row[g][3] * sx, row[g][4]) * D
			var b := Vector2(row[g][5] * sx, row[g][6]) * D
			if v > 0.02:
				draw_line(a, a.lerp(b, minf(1.0, v)), Color(1.0, 0.83, 0.42, minf(1.0, v + 0.3)), D * 2.0)
			elif cool[s] > 0.0:
				draw_line(a, b, Color(0.85, 0.36, 0.2, minf(0.7, cool[s])), D * 2.0)


func _draw_back() -> void:
	var b := clampi(int(round((bank + 0.14) / 0.07)), 0, 4)
	var name := "back1" if run == 2 or core.broken else "back0"
	if stall < 0.5:
		var fb := clampi(int(round((bank + 0.14) / 0.14)), 0, 2)
		_put("burn1" if name == "back1" else "burn0", fb * 2 + int(t * 14.0) % 2, Vector2.ZERO)
	_put(name, b, Vector2.ZERO)
	if core.flash > 0.0:
		_put(name, b, Vector2.ZERO, Color(2.0, 2.0, 2.0, core.flash * 0.5))


## 추격의 하늘: 용암 지대를 벗어나 위로 솟는다. 구름 띠와 속도선이 아래로 흘러 달리는 느낌을 준다
func _draw_sky() -> void:
	var k := smoothstep(0.0, 1.0, chase_k)
	var top := chase_cam_y() - view_h * 0.75
	var h := view_h * 1.6
	draw_rect(Rect2(-2600, top, 5200, h), Color(0.035, 0.05, 0.085, k))
	for i in 9:                                  # 먼 구름 띠 (느리게)
		var span := h + 500.0
		var y := top - 250.0 + fposmod(i * 397.0 + scroll * 0.35, span)
		var x := sin(i * 12.9) * 900.0
		var w := 700.0 + 380.0 * absf(sin(i * 4.1))
		for j in 3:
			var ww := w * (1.0 - j * 0.26)
			draw_rect(Rect2(DotArt.D * roundf((x - ww * 0.5) / D), DotArt.D * roundf((y + j * 26.0) / D), DotArt.D * roundf(ww / D), D * 7.0), Color(0.09, 0.125, 0.19, 0.75 * k))
	for i in 46:                                 # 속도선 (빠르게)
		var fast := 0.8 + 0.6 * absf(sin(i * 7.7))
		var len := 90.0 + 150.0 * absf(sin(i * 3.3))
		var y := top - 300.0 + fposmod(i * 211.0 + scroll * fast, h + 600.0)
		var x := roundf(fposmod(i * 733.0, 4400.0) / D) * D - 2200.0
		draw_rect(Rect2(x, roundf(y / D) * D, D, len), Color(0.5, 0.68, 0.86, 0.16 * k * fast))
