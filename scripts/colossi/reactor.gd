extends "res://scripts/colossus_base.gd"
## 콜로서스 ⑥ 용암 흡열 발전소 (마지막 보스). 기획: docs/DESIGN_final_boss.md
## 거대한 구조물의 하단부가 천장을 막고 내려온다. 가운데 드릴(흡열봉)을 용암에 꽂아 열을 빨아들이려는 것이다.
##   하강 — 몸이 부르르 떨고 한 단씩 덜컹 내려와 전장이 좁아진다. 바닥에 닿으면 드릴이 용암을 꿰뚫어 용암 방울이 솟고, 스스로 조금 물러난다
##   방열판(외부 시스템 4) — 때려도 하강은 멈추지 않는다. 하나를 부숴야 비상 배기로 몸이 크게 밀려 올라간다 (배기가 둘레의 탄을 걷는다)
##   막힌 몸 — 살아 있는 방열판 아래가 아니면 돌진이 팅 하고 튕겨 나온다 (hull_hit). 드릴도 마찬가지
##   드릴 — 늘 돌고, 닿으면 다친다 (패리 자세면 밀려나기만). 흡입 굴착을 요격하면 드릴과 하강이 잠시 멎는다
##   패턴 — 보조탄 줄 · 금빛 부채 · 저격 · 양분 광선(용암 유도탄이 함께 솟는다) · 흡입 굴착
##   드릴 껍질 — 방열판이 다 부서지면 몸은 더 내려오지 않고, 식히지 못한 드릴이 벌겋게 달아올라 멎는다 (닿아도 안전). 이제 드릴을 쳐서 껍질을 깬다
##   발악 — 그동안 쉬는 틈이 짧아지고 탄막이 두꺼워지며 용암 유도탄이 홀로도 솟는다. 양분 광선은 드릴 끝에서 나와 양옆에서 계속 드릴을 칠 수 있다
##   코어 — 드릴이 깨지면 중앙 탑이 열려 보라 노심이 드러난다. 한 방이면 끝난다
## 예외 (docs/RULES.md 9장): 움직이는 천장 / 드릴에 닿으면 피해 / 흡입 굴착의 강제 고정.
## 바닥 y=0 (용암), 위쪽이 음수. 몸의 기준 = body_y (포구 띠의 아랫면). 도트 칸 좌표는 그림(export_reactor.js)과 같다

const ArmoredCore := preload("res://scripts/armored_core.gd")
const Dots := preload("res://scripts/reactor_dots.gd")
const DotArt := preload("res://scripts/dot_art.gd")
const Pal := preload("res://scripts/dot_palette.gd")
const Fan := preload("res://scripts/attacks/fan.gd")
const Snipe := preload("res://scripts/attacks/snipe.gd")
const Rows := preload("res://scripts/attacks/reactor_rows.gd")
const Divide := preload("res://scripts/attacks/reactor_divide.gd")
const Bore := preload("res://scripts/attacks/reactor_bore.gd")
const Geyser := preload("res://scripts/attacks/reactor_geyser.gd")
const PurpleSnipe := preload("res://scripts/attacks/purple_snipe.gd")
const PurpleVolley := preload("res://scripts/attacks/purple_volley.gd")

# ── 구조 (칸 = 도트, 몸 기준) ────────────────────
const D := DotArt.D
const FLOOR_Y := 0.0
const HIGH := -1900.0                        # 가장 높이 올라간 자리
const LOW := -350.0                          # 드릴 끝이 용암에 박히는 자리
const RAD_X := [-204.0, 128.0, -128.0, 204.0]    # 방열판 가운데 (짝수 = 왼쪽)
const RAD_Y := -79.0
const RAD_HP := 95
const RAD_R := 142.0                         # 그림(반폭 133)보다 조금 너그럽게
const ARMOR_HP := 140                        # 멎은 드릴의 껍질 (v0.251: 90 → 140, 발악 페이즈 체감 확보). 다 깨지면 드러난 노심은 한 방
const CORE_R := 104.0                        # 노심 반지름 (그림 27칸)
const ORB := Vector2(0.0, 62.0)
const GUN := Vector2(166.0, -25.0)           # 주탄 포구의 축
const GUN_TIP := 17.0
const HOLE_X := [-214.0, -118.0, 118.0, 214.0]
const DRILL_TIP := 99.0
const PORT_L := -11                          # 발사점 번호 (음수 = 부서지지 않는 발사점)
const PORT_R := -12

# ── 진행 ──────────────────────────────────────
const JOLT_EVERY := 1.8                      # 덜컹 한 번의 간격
const JOLT_WARN := 0.35                      # 덜컹 직전에 몸이 떠는 시간
const JOLT_DROP := 0.13                      # 한 단이 떨어지는 시간
const JOLT_STEP := 135.0                     # 한 단의 거리 (방열판 하나의 체력을 깎는 동안 대략 전장의 절반)
const JOLT_MORE := 10.0                      # 방열판 하나 부술 때마다 한 단이 커진다
const PUSH_BREAK := 1000.0                   # 방열판 파괴: 때려서 몸을 올리는 길은 이것뿐이다
const REST := -1350.0                        # 마지막 방열판이 부서지면 적어도 여기까지 물러나 그대로 멈춘다
const REST_PUSH := 250.0                     # 이미 그보다 높아도 이만큼은 밀려난다
const PUSH_STAB := 450.0                     # 용암에 꽂은 뒤 스스로 물러나는 거리 (부수는 것보다 훨씬 적다)
const JAM_TIME := 4.0                        # 요격당한 드릴이 멎어 있는 시간 (하강도 멎는다)
const HEAT_UP := 1.6
const HEAT_HOLD := 10.0
const STAB_WIND := 0.8                       # 꽂고 나서 용암이 솟기까지
const STAB_TIME := 2.2
const DIVIDE_CD := Vector2(20.0, 11.0)       # 양분 사이 (외부 시스템 단계, 발악)
const GAP := Vector2(0.24, 0.50)             # 6스테이지 공격 사이의 틈 (후반 난이도 커브)
const FURY_GAP := Vector2(0.15, 0.45)        # 발악
const OPEN_CORE := 1.2                       # 드릴이 깨진 뒤 탑이 열려 노심이 드러나기까지
const DRILL_MID := 175.0                     # 드릴 가운데 (겨눌 자리)
const DRAG_TOP := 300.0                      # 방열판 앞에 떠 있으면 배기가 아래로 밀어낸다 (초당)
const HULL_PUSH := Vector2(160.0, 1300.0)    # 막힌 몸에 겹치면 아래로 밀려나는 빠르기 (얕게 ~ 깊게)
const TOWER := Vector2(95.0, 126.0)          # 열린 중앙 탑의 막힌 부분 (반폭, 아래로 뻗은 길이)
const VIEW_SHARE := 0.58                     # 남는 화면 가운데 몸통의 몫 (나머지는 용암)
const VIEW_LAVA := 90.0                      # 용암 표면 아래로 보통 보이는 깊이
const VIEW_FLOOR := 880                      # 천장이 낮을 때 내려다볼 수 있는 가장 깊은 곳 (용암 그림은 900까지)
const VIEW_LAG := 300.0
const VIEW_SHOW := 600.0                     # 몸 아랫면 위로 이만큼(방열판) 보이게
const VIEW_FOOT := 380.0                     # 그래도 발밑은 이만큼 남긴다
const HULL_X := 640.0
const VIEW_TOP := -3500.0

var body_y := HIGH
var view_b := HIGH                           # 카메라가 보는 천장 높이 (body_y 를 조금 늦게 따라간다)
var push_left := 0.0                         # 앞으로 밀려 올라갈 거리
var jolt_t := JOLT_EVERY                     # 다음 덜컹까지
var jolt_left := 0.0                         # 이번 덜컹에서 남은 거리
var jolt_v := 0.0
var heat: Array[float] = [0.0, 0.0, 0.0, 0.0]
var hot: Array[int] = [-1, -1]               # 좌우에서 지금 달아오른 방열판 (-1 = 없음)
var hot_t: Array[float] = [0.0, 0.0]
var jets: Array[float] = [0.0, 0.0, 0.0, 0.0]        # 방열판 아래 비상 배기 (남은 시간)
var jet_big: Array[bool] = [false, false, false, false]
var open := 0.0                              # 중앙 탑이 열린 정도 0~1
var drill_a := 0.0
var drill_spin := 1.0                        # 도는 빠르기 배수 (흡입 굴착이 올린다)
var drill_ext := 0.0                         # 드릴이 뻗어 나온 길이
var jam_t := 0.0
var stab_t := -1.0                           # 용암에 꽂힌 뒤 흐른 시간 (-1 = 아님)
var stab_n := 0
var gear_a := 0.0
var glow: Array[float] = [0.0, 0.0]          # 주탄 포구의 빛
var port_use: Array[float] = [0.0, 0.0]      # 셔터를 열어 둘 남은 시간
var port_open: Array[float] = [0.0, 0.0]
var aim: Array[float] = [PI * 0.5, PI * 0.5]
var hole_t: Array[float] = [0.0, 0.0, 0.0, 0.0]
var divide_cd := 0.0
var bore_cd := 0.0
var eruption_cd := 0.0                       # 1P 후반 보라 분출 쿨다운
var fury_debut := false                      # 발악(3P) 진입 첫 공격: 2연발 3박자 저격 보라 광선 확정
var fury_purple_bag: Array[String] = []      # 발악 보라 셔플 백 (저격 보라 광선 · 강화 보라 분출 · 양분 광선)
var last_was_purple := false                 # 보라 패턴 2연속 방지
var last_was_snipe := false                  # 저격 계열(금탄 저격·보라 저격·양분 꼬리 snipe2) 2연속 방지
var script_i := 0                            # 소개 순서
var last_pick := ""


func _init() -> void:
	open_time = 2.2
	attack_gap = GAP
	core_assist_r = 170.0
	bolt_speedup = 0.05
	bolt_speedup_core = 0.1
	flinch_on_hit = false


## 지핵 굴착기는 양옆 레일이 달린 수직 굴착 샤프트이므로 기존 1150 반폭을 유지한다
func arena_half() -> float:
	return 1150.0


func _ready() -> void:
	var outline: Array = []
	for i in 12:
		outline.append(Vector2.from_angle(TAU * i / 12.0) * CORE_R)
	core = ArmoredCore.new(self, core_at(), outline, ARMOR_HP, Rect2(), 0, 6)
	reset()


func reset() -> void:
	super()
	attack_gap = GAP
	body_y = HIGH
	view_b = HIGH
	push_left = 0.0
	jolt_t = JOLT_EVERY
	jolt_left = 0.0
	hot = [-1, -1]
	hot_t = [3.0, 6.0]
	open = 0.0
	drill_spin = 1.0
	drill_ext = 0.0
	jam_t = 0.0
	stab_t = -1.0
	divide_cd = 0.0
	bore_cd = 0.0
	eruption_cd = 0.0
	fury_debut = false
	fury_purple_bag.clear()
	last_was_purple = false
	last_was_snipe = false
	script_i = 0
	last_pick = ""
	port_use = [0.0, 0.0]
	port_open = [0.0, 0.0]
	glow = [0.0, 0.0]
	for i in 4:
		heat[i] = 0.0
		jets[i] = 0.0
		jet_big[i] = false
		hole_t[i] = 0.0
	_place_core()


# ── 자리 ──────────────────────────────────────
## 코어로 치는 자리: 껍질이 남아 있으면 멎은 드릴, 깨진 뒤에는 탑 속의 노심
func core_at() -> Vector2:
	return Vector2(0.0, body_y + DRILL_MID) if core == null or not core.broken else ORB * D + Vector2(0.0, body_y)


## 방열판을 다 잃어 드릴이 멎었다
func seized() -> bool:
	return parts_left() == 0


## 때려서 껍질을 깨는 중인 드릴인가 (노심은 아직 속에 있다)
func drill_open() -> bool:
	return seized() and not core.broken


func _place_core() -> void:
	if core == null:
		return
	var to := core_at()
	for j in core.shell_poly.size():
		core.shell_poly[j] += to - core.center
	core.center = to


func mouth_y() -> float:                     # 광선이 나오는 입. 멎은 드릴에서는 그 끝에서 나온다
	return drill_tip() if drill_open() else body_y + 34.0 * D


## 광선 그림이 시작하는 높이: 입술 아랫단, 또는 드릴 끝을 감싼 자리
func beam_top() -> float:
	return drill_tip() - 5.0 * D if drill_open() else mouth_y() + 13.0 * D


## 입보다 위에서 빛기둥이 차지하는 반폭 (0 이하 = 기본). 드릴 속의 빛은 가늘어 옆에서 드릴을 칠 수 있다
func beam_column() -> float:
	return 14.0 if drill_open() else 0.0


func drill_tip() -> float:
	return body_y + DRILL_TIP * D + drill_ext


func holes_pos(g: int, k: int) -> Vector2:
	return Vector2((HOLE_X[g] + (k - 1.5) * 11.0) * D, body_y - 14.0 * D)


func light_holes(g: int) -> void:
	hole_t[g] = 0.25


func _port(c: int) -> int:
	return 0 if c == PORT_L else 1


func near_port(p: Vector2) -> int:
	return PORT_L if p.x < 0.0 else PORT_R


func cannon_pivot(c: int) -> Vector2:
	return Vector2(GUN.x * (-1.0 if c == PORT_L else 1.0) * D, body_y + GUN.y * D)


func cannon_origin(c: int) -> Vector2:
	return cannon_pivot(c) + Vector2.from_angle(aim[_port(c)]) * GUN_TIP * D


func aim_cannon(c: int, angle: float, weight := 1.0) -> Vector2:
	var i := _port(c)
	port_use[i] = 0.5
	var to := clampf(angle_difference(PI * 0.5, angle), -1.33, 1.33) + PI * 0.5    # 위로는 못 돌린다
	aim[i] = to if port_open[i] < 0.05 else lerp_angle(aim[i], to, weight)
	return cannon_origin(c)


func set_glow(c: int, v: float) -> void:
	if c == PORT_L or c == PORT_R:
		glow[_port(c)] = v
		port_use[_port(c)] = maxf(port_use[_port(c)], 0.5)


func glow_of(c: int) -> float:
	return glow[_port(c)]


## 저격은 늘 플레이어가 있는 쪽 포구가 쏜다 (양분 중에도 광선에 가리지 않는다)
func sniper_muzzle(c: int) -> int:
	var p := near_port(seen_p)
	aim_cannon(p, (seen_p - cannon_pivot(p)).angle(), 0.35)
	return p


func sniper_next(_c: int) -> int:
	return near_port(seen_p)


# ── 외부 시스템 = 방열판 ───────────────────────
func part_count() -> int:
	return 4


func part_max_hp(_i: int) -> int:
	return RAD_HP


func part_pos(i: int) -> Vector2:
	return Vector2(RAD_X[i] * D, body_y + RAD_Y * D)


func part_radius(_i: int) -> float:
	return RAD_R


func _rim_part(_i: int) -> bool:
	return true


func _part_highlight(_i: int) -> bool:
	return false


func _draw_part_damage(_i: int, _p: Vector2, _r: float, _pulse: float) -> void:
	pass


func is_hot(i: int) -> bool:
	return heat[i] >= 0.6 and part_alive(i)


## 달아오른 방열판 중 플레이어 쪽 것 (-1 = 없음)
func hot_part(p: Vector2) -> int:
	var best := -1
	for i in 4:
		if is_hot(i) and (best < 0 or part_pos(i).distance_to(p) < part_pos(best).distance_to(p)):
			best = i
	return best


## 겨눌 표적: 달아오른 방열판이 먼저 (HUD 화살표·반사탄)
func target_pos(from: Vector2) -> Vector2:
	if phase == 1:
		var i := hot_part(from)
		if i >= 0:
			return part_pos(i)
	return super(from)


func damage_part(i: int, dmg: int) -> bool:
	var was_hot := is_hot(i)
	var broke: bool = super(i, dmg)
	if was_hot and not broke:                    # 비상 배기 (연출만: 부수기 전에는 몸이 올라가지 않는다)
		jets[i] = maxf(jets[i], 0.55)
	return broke


func _on_part_broken(i: int) -> void:
	push_up(PUSH_BREAK if parts_left() > 0 else maxf(REST_PUSH, body_y - REST))
	jets[i] = 1.6
	jet_big[i] = true
	shots.clear_near(part_pos(i) + Vector2(0.0, 500.0), 750.0)
	for h in 2:
		if hot[h] == i:
			hot[h] = -1
			hot_t[h] = 1.2
	_break_off()


## 드릴이 깨진 뒤 탑이 다 열릴 때까지도 노심은 막혀 있다
func core_sealed() -> bool:
	return phase == 2 or (core.broken and open < 1.0)


func damage_core(dmg: int) -> bool:
	if core_sealed():
		return false
	var done: bool = super(dmg)
	if core.broken and open <= 0.0:
		_shatter_drill()
	return done


## 껍질이 다 깨졌다: 드릴이 조각나 떨어지고, 쏘던 것이 끊긴 채 탑이 열린다
func _shatter_drill() -> void:
	shots.clear_near(core.center, 750.0)
	for k in 18:
		var s := -1.0 if k % 2 == 0 else 1.0
		var f := k / 18.0
		_spawn_shard(Vector2(s * 60.0 * (1.0 - f), body_y + 50.0 + 330.0 * f), randf_range(16.0, 40.0) * (1.2 - f * 0.6), Vector2(s * randf_range(120.0, 620.0), randf_range(-420.0, 60.0)))
	_break_off()
	_place_core()


## 크게 밀려 올라가는 동안 셔터가 닫히고 쏘던 것이 끊긴다
func _break_off() -> void:
	for a in active_attacks():
		if a.kind == "divide":
			a.cut()
		elif a == atk:
			finish_attack()
			next_t = 1.6
		else:
			lingering.erase(a)
	drill_ext = 0.0
	drill_spin = 1.0 if jam_t <= 0.0 else 0.0
	stab_t = -1.0
	port_use = [0.0, 0.0]
	glow = [0.0, 0.0]


func push_up(d: float) -> void:
	push_left = minf(push_left + d, maxf(PUSH_BREAK, d))
	jolt_left = 0.0
	jolt_t = JOLT_EVERY


## 흡입 굴착을 요격당함: 드릴이 멎고 (닿아도 안전) 하강도 그동안 멎는다
func jam_drill() -> void:
	jam_t = JAM_TIME
	drill_spin = 0.0


# ── 진행 ──────────────────────────────────────
var seen_p := Vector2(0, -600)               # 플레이어의 지금 자리


func step(dt: float, ppos: Vector2) -> void:
	seen_p = ppos
	super(dt, ppos)


func _step_effects(dt: float) -> void:
	gear_a += dt * (0.5 if push_left <= 1.0 else -5.0)
	jam_t = maxf(0.0, jam_t - dt)
	if seized():
		drill_spin = move_toward(drill_spin, 0.0, dt * 0.8)
	elif jam_t <= 0.0 and drill_spin == 0.0:
		drill_spin = 1.0
	drill_a += dt * 9.0 * drill_spin
	for i in 4:
		jets[i] = maxf(0.0, jets[i] - dt)
		if jets[i] <= 0.0:
			jet_big[i] = false
		hole_t[i] = maxf(0.0, hole_t[i] - dt)
	for i in 2:
		port_use[i] = maxf(0.0, port_use[i] - dt)
		port_open[i] = move_toward(port_open[i], 1.0 if port_use[i] > 0.0 else 0.0, dt * 5.0)
		glow[i] = maxf(0.0, glow[i] - dt * 0.8)
	if dead:                                     # 심장을 잃고 용암으로 내려앉는다
		body_y += minf(60.0 + death_t * 420.0, 900.0) * dt
		_place_core()
		return
	_step_view(dt)
	divide_cd = maxf(0.0, divide_cd - dt)
	bore_cd = maxf(0.0, bore_cd - dt)
	eruption_cd = maxf(0.0, eruption_cd - dt)
	var want_open: bool = core.broken or (phase == 1 and atk != null and atk.kind == "divide" and atk.phase != "fade")
	var was := open
	open = move_toward(open, 1.0 if want_open else 0.0, dt / (OPEN_CORE if core.broken else 1.0))
	if core.broken and was < 1.0 and open >= 1.0:
		emit(Ev.CORE_READY, core.center)
	_step_heat(dt)
	_step_body(dt)
	_place_core()


## 좌우 한 장씩 차례로 달아오른다: 식은 것 → 아래부터 차오름 → HEAT_HOLD 뒤 식고 다음 것
func _step_heat(dt: float) -> void:
	for h in 2:
		if hold_attacks or phase != 1:
			hot[h] = -1
			continue
		hot_t[h] -= dt
		if hot_t[h] > 0.0:
			continue
		if hot[h] >= 0 and not (atk != null and atk.kind == "divide"):    # 갈라진 동안에는 식지 않는다 (반쪽마다 칠 곳이 있게)
			hot_t[h] = 1.4
			last_hot[h] = hot[h]
			hot[h] = -1
			continue
		if hot[h] < 0:
			for i in [h, h + 2]:
				if part_alive(i) and (hot[h] < 0 or i != last_hot[h]):
					hot[h] = i
			hot_t[h] = HEAT_HOLD if hot[h] >= 0 else 1.0
	for i in 4:
		heat[i] = move_toward(heat[i], 1.0 if hot.has(i) and part_alive(i) else 0.0, dt / HEAT_UP)
var last_hot: Array[int] = [-1, -1]


func _step_body(dt: float) -> void:
	if push_left > 0.0:                          # 밀려 올라감: 처음에 확, 끝에 느리게
		var d := minf(push_left, maxf(260.0, push_left * 4.5) * dt)
		push_left -= d
		body_y = maxf(HIGH, body_y - d)
		if body_y <= HIGH:
			push_left = 0.0
		return
	if stab_t >= 0.0:
		_step_stab(dt)
		return
	if jolt_left > 0.0:                          # 덜컹: 한 단을 단숨에 떨어진다
		var d := minf(jolt_left, jolt_v * dt)
		jolt_left -= d
		body_y = minf(LOW, body_y + d)
		if jolt_left <= 0.0 or body_y >= LOW:
			jolt_left = 0.0
			emit(Ev.JOLT, Vector2(0.0, body_y))
	elif not descending():
		jolt_t = maxf(jolt_t, JOLT_WARN)         # 멈춰 있던 뒤에도 떨림이 먼저 보인다
		return
	else:
		jolt_t -= dt
		if jolt_t <= 0.0:
			jolt_t = JOLT_EVERY
			jolt_left = JOLT_STEP + JOLT_MORE * (4 - parts_left())
			jolt_v = jolt_left / JOLT_DROP
	if body_y >= LOW:
		stab_t = 0.0
		stab_n = 0
		drill_spin = 2.5
		emit(Ev.STOMP, Vector2(0.0, FLOOR_Y))


func descending() -> bool:
	return not hold_attacks and phase == 1 and jam_t <= 0.0 and push_left <= 0.0 and stab_t < 0.0 and not (atk != null and atk.kind in ["divide", "bore"])


## 덜컹 직전의 떨림 (그리기: 한 칸씩 좌우로)
func shudder() -> float:
	return D * (1.0 if int(t * 34.0) % 2 == 0 else -1.0) if descending() and jolt_left <= 0.0 and jolt_t < JOLT_WARN else 0.0


## 드릴이 용암에 꽂혔다: 잠깐 끓다가 양옆으로 용암 방울이 세 번 솟고, 스스로 물러난다 (아프지만 끝은 아니다)
func _step_stab(dt: float) -> void:
	stab_t += dt
	while stab_n < 3 and stab_t >= STAB_WIND + stab_n * 0.45:
		for k in 12:
			var s := -1.0 if k % 2 == 0 else 1.0
			var x := s * (150.0 + (k / 2) * 165.0 + stab_n * 55.0)
			shots.spawn(Vector2(x, -10.0), Vector2(s * 25.0, -(760.0 + 60.0 * ((k / 2 + stab_n) % 3))), 4.0, 0.0, 900.0, Projectiles.Kind.SMALL)
		emit(Ev.ERUPT, Vector2(0.0, FLOOR_Y))
		stab_n += 1
	if stab_t >= STAB_TIME:
		stab_t = -1.0
		drill_spin = 1.0
		push_up(PUSH_STAB)


## 막힌 몸에 겹치면 아래로 밀려난다 (내려온 천장이 민다). 방열판 앞에 떠 있으면 배기가 천천히 밀어낸다
func player_drag(p: Vector2) -> Vector2:
	if dead:
		return Vector2.ZERO
	var deep := hull_y(p.x) + 12.0 - p.y
	if deep > 0.0:
		return Vector2(0.0, clampf(deep * 12.0, HULL_PUSH.x, HULL_PUSH.y))
	return Vector2(0.0, DRAG_TOP * clampf((body_y - 60.0 - p.y) / 200.0, 0.0, 1.0))


## 흡입 굴착이 플레이어를 붙잡아 두는 자리 (INF = 붙잡지 않음)
func player_hold(p: Vector2) -> Vector2:
	return atk.hold(p) if atk != null and atk.kind == "bore" else Vector2.INF


func player_hold_speed(p: Vector2) -> float:
	return atk.hold_speed(p) if atk != null and atk.kind == "bore" else 0.0


## 움직이는 천장: 아무리 높아도 방열판 가운데까지
func wall_y_min() -> float:
	return -INF if dead else body_y + RAD_Y * D


## 막힌 아랫면의 높이: 살아 있는 방열판 자리만 위로 뚫려 있다
func hull_y(x: float) -> float:
	if phase == 1:
		for i in 4:
			if part_alive(i) and absf(x - RAD_X[i] * D) < RAD_R:
				return body_y + RAD_Y * D
	return body_y


## 막힌 몸에 부딪혔으면 바깥 방향 (ZERO = 아님). 때릴 수 있는 방열판 쪽으로 가는 길은 막지 않는다
func hull_hit(p: Vector2, r: float, v: Vector2) -> Vector2:
	if dead:
		return Vector2.ZERO
	var side := 1.0 if p.x >= 0.0 else -1.0
	if phase == 1 and open < 0.05:
		for s in _drill_segs() if not (atk != null and atk.melee_warning()) else []:      # 요격할 수 있는 동안은 요격이 먼저
			var off := p - Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
			if off.length() < s[2] + r + 10.0 and v.dot(off) < 0.0:      # 피해 판정보다 바깥에서 튕긴다
				return Vector2(off.x if absf(off.x) > 1.0 else side, maxf(off.y, absf(off.x) * 0.25)).normalized()
	elif open >= 0.05 and absf(p.x) < TOWER.x + r and p.y < body_y + TOWER.y + r and v.x * side < 0.0:
		return Vector2(side, 0.25).normalized()
	if v.y >= 0.0 or p.y >= hull_y(p.x) + r:
		return Vector2.ZERO
	if phase == 1:
		var d := v.normalized()
		for i in 4:
			var to := part_pos(i) - p
			if part_alive(i) and to.dot(d) > 0.0 and absf(to.cross(d)) < RAD_R + r:
				return Vector2.ZERO
	return Vector2.DOWN


## 플레이어를 따라가되 천장(방열판까지)도 함께 담는다. 천장이 내려와 전장이 화면보다 짧아지면
## 전장 전체를 담고, 남는 화면을 몸통으로만 채우지 않고 위쪽 몸통과 아래쪽 용암에 나눈다
func view_y(y: float, p: Vector2, view_h: float) -> float:
	var half := view_h * 0.5
	y -= 80.0
	if dead:
		return minf(y, VIEW_LAVA - half)
	var spare := view_h + view_b                 # 용암과 천장 사이를 다 담고 남는 화면
	var hull := maxf(VIEW_SHOW, spare * VIEW_SHARE)
	if spare - hull >= VIEW_LAVA:
		return view_b - hull + half
	var up := maxf(view_b - VIEW_SHOW + half, p.y - half + VIEW_FOOT)
	return clampf(minf(y, up), view_b - VIEW_SHOW + half, VIEW_LAVA - half)


func view_floor() -> int:
	return VIEW_FLOOR


## 덜컹 떨어지거나 솟구치는 것이 화면에서도 보이게, 카메라는 천장을 조금 늦게 따라간다
func _step_view(dt: float) -> void:
	view_b = lerpf(view_b, body_y, 1.0 - exp(-3.0 * dt))
	view_b = clampf(view_b, body_y - VIEW_LAG, body_y + VIEW_LAG)


func sway() -> Vector2:
	return Vector2(0.0, 5.0 * sin(t * 0.8))


# ── 드릴에 닿으면 다친다 ───────────────────────
func drill_harmful() -> bool:
	return not dead and jam_t <= 0.0 and open < 0.05 and phase == 1 and not (atk != null and atk.kind == "bore")     # 흡입 굴착은 제 판정이 따로 있다


## 드릴의 몸통 세 토막 [위, 아래, 반지름]
func _drill_segs() -> Array:
	var y := body_y + drill_ext
	return [[Vector2(0, y + 40.0), Vector2(0, y + 150.0), 82.0], [Vector2(0, y + 150.0), Vector2(0, y + 250.0), 52.0], [Vector2(0, y + 250.0), Vector2(0, y + 350.0), 18.0]]


func hitboxes(ppos: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = super(ppos)
	if drill_harmful():
		out.append({"id": "drill", "segs": _drill_segs(), "pos": Vector2(0, ppos.y),
			"push": Vector2(1.0 if ppos.x >= 0.0 else -1.0, 0.25).normalized(), "parry_push": true, "speed": 0.0, "src": self})
	return out
var dodged := false                          # 판정의 src 로 쓰인다: 드릴은 회피해도 계속 위험하다


func on_parried(hb: Dictionary) -> void:
	if hb.get("id", "") != "drill":
		super(hb)


# ── 플레이어 공격 판정 ─────────────────────────
func strike_hit(p: Vector2, r: float) -> Dictionary:
	if phase == 1:
		var hit: Dictionary = super(p, r)
		if not hit.is_empty():                   # 방열판은 몸 속에 박혀 있다: 늘 아래로 튕겨 나온다
			hit["n"] = Vector2(hit["n"].x, maxf(hit["n"].y, 0.7)).normalized()
		return hit
	if drill_open() and not dead:                # 멎은 드릴: 몸통 어디를 쳐도 된다
		for s in _drill_segs():
			var off: Vector2 = p - Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
			if off.length() <= s[2] + r:
				return {"kind": "core", "n": Vector2(off.x if absf(off.x) > 1.0 else 1.0, maxf(off.y, absf(off.x) * 0.25)).normalized()}
		return {}
	var d: Vector2 = p - core.center
	if dead or d.length() > CORE_R + r:
		return {}
	return {"kind": "core", "n": d.normalized() if d.length() > 0.1 else Vector2.DOWN}


# ── 패턴 고르기 ────────────────────────────────
const BORE_LOW := LOW - 600.0                 # 이보다 내려오면 드릴 아래에 자리가 없다
const INTRO := ["rows", "fan", "snipe", "bore", "rows", "fan", "divide"]     # 소개: 한 가지씩 보여준다


func _choose(ppos: Vector2) -> void:
	if push_left > 120.0 or stab_t >= 0.0 or core_sealed():               # 밀려 올라가는 중·꽂힌 중·탑이 열리는 중에는 새 공격이 없다
		next_t = 0.2
		return
	var fury := phase == 3
	attack_gap = FURY_GAP if fury else GAP
	var k := ""
	if fury and not fury_debut and not core.broken:      # 발악 진입 첫 패턴: 드릴 끝 2연발 3박자 저격 보라 광선 확정
		if is_lingering("snipe"):                        # 앞선 금탄 저격과 보라 저격 동시 겹침 방지
			next_t = 0.2
			return
		fury_debut = true
		fury_purple_bag = ["divide", "purple_eruption"]
		fury_purple_bag.shuffle()
		k = "purple_snipe"
	elif phase == 1 and script_i < INTRO.size():
		k = INTRO[script_i]
		if k == "bore" and body_y >= BORE_LOW:   # 이미 너무 내려왔다: 기다리지 않고 다음 소개로
			script_i += 1
			next_t = 0.05
			return
		if not _can(k, ppos):
			next_t = 0.15
			return
		script_i += 1
	else:
		var hurt: Dictionary = {"hurt": 0.6}
		var moves := {
			"rows": {"ok": _can("rows", ppos), "w": 3.0, "zone": {"corner": 0.7}, "sit": {"crowd": 0.5, "hurt": 1.2, "camp": 1.5}},
			"fan": {"ok": _can("fan", ppos), "w": 3.0, "zone": {"far": 1.2}, "sit": {"crowd": 0.6, "sync": 1.4, "dry": 1.6}},
			"snipe": {"ok": _can("snipe", ppos), "w": 2.4, "sit": {"dry": 1.6, "camp": 1.4, "hurt": 0.6}},
			"bore": {"ok": _can("bore", ppos), "w": 5.0, "zone": {"near": 1.2, "corner": 0.8}, "sit": hurt},
			"lava": {"ok": _can("lava", ppos), "w": 3.0, "zone": {"corner": 0.7}, "sit": {"crowd": 0.5, "camp": 1.5}},
		}
		if fury:
			moves["fury_purple"] = {"ok": _can("fury_purple", ppos), "w": 4.4, "sit": hurt}
		else:
			moves["divide"] = {"ok": _can("divide", ppos), "w": 5.0, "sit": hurt}
			moves["purple_eruption"] = {"ok": _can("purple_eruption", ppos), "w": 2.8, "sit": hurt}
		k = pick_move(moves, ppos, last_pick)
		if k == "":
			next_t = 0.2
			return
		if k == "fury_purple":
			k = _draw_fury_purple(ppos)
	last_pick = k
	last_was_purple = k == "divide" or k == "purple_snipe" or k == "purple_eruption"
	last_was_snipe = k == "snipe" or k == "purple_snipe" or k == "divide"
	match k:
		"rows":                                      # 보조탄은 자리를 내준 채 돌고, 그 사이 조준하는 공격이 겹친다
			start_side(Rows.new(10 if fury else 7))
			next_t = 0.9 if fury else 1.1
		"lava":                                      # 발악: 용암 유도탄이 홀로도 솟는다
			start_side(Geyser.new())
			next_t = 1.3
		"fan":
			var c := near_port(ppos)
			start_attack(Fan.new(c, cannon_origin(c), ppos, parts_left() <= 1))
			atk.count = 15 if fury else 11
			atk.spread = 1.25
		"snipe":
			var c := near_port(ppos)
			var s = Snipe.new(c, 1 if parts_left() == 4 else (2 if parts_left() > 0 else 3))
			start_attack(s)
			s.start(ppos)
		"bore":
			lingering.clear()
			start_attack(Bore.new())
			bore_cd = 13.0
		"divide":
			start_attack(Divide.new())
			divide_cd = DIVIDE_CD.x if phase == 1 else DIVIDE_CD.y
		"purple_snipe":                              # 발악 시그니처: 드릴 끝 2연발 3박자 저격 보라 광선
			start_attack(PurpleSnipe.new(_snipe_origin, 2, _snipe_glow))
		"purple_eruption":                           # 1P 후반·발악: 천장 포구 + 용암 교차 보라 유도탄 산개 (2파)
			var spd := 365.0 if fury else 335.0
			start_attack(PurpleVolley.new(_eruption_origins.bind(fury), 2, spd, 1, 0.45, false, _eruption_glow))
			eruption_cd = 7.0 if fury else 10.0


func _draw_fury_purple(ppos: Vector2) -> String:
	if fury_purple_bag.is_empty():
		fury_purple_bag = ["purple_snipe", "purple_eruption", "divide"]
		fury_purple_bag.shuffle()
	for i in range(fury_purple_bag.size() - 1, -1, -1):
		var cand: String = fury_purple_bag[i]
		if cand == "divide" and not _can("divide", ppos):
			continue
		if cand == "purple_snipe" and last_was_snipe:
			continue
		fury_purple_bag.remove_at(i)
		return cand
	return "purple_eruption" if last_was_snipe else "purple_snipe"


func _snipe_origin(_idx: int) -> Vector2:
	return Vector2(0.0, drill_tip()) if not core.broken else core_at()


func _snipe_glow(_idx: int, v: float) -> void:
	set_glow(PORT_L, v * 0.65)
	set_glow(PORT_R, v * 0.65)


func _eruption_origins(w: int, _ppos: Vector2, fury: bool) -> Array[Vector2]:
	var out: Array[Vector2] = [cannon_origin(PORT_L), cannon_origin(PORT_R)]
	if fury:
		var sx := 560.0 if w % 2 == 0 else 280.0
		out.append(Vector2(-sx, -24.0))
		out.append(Vector2(sx, -24.0))
	else:
		var sx := -420.0 if w % 2 == 0 else 420.0
		out.append(Vector2(sx, -24.0))
	return out


func _eruption_glow(v: float) -> void:
	set_glow(PORT_L, v)
	set_glow(PORT_R, v)


func _can(k: String, ppos: Vector2) -> bool:
	match k:
		"rows":
			return not is_lingering("rows") and (phase == 1 or lingering.is_empty())      # 발악에서도 곁들이는 공격은 하나까지
		"lava":
			return phase == 3 and lingering.is_empty()
		"fan":
			return answer_clear(1.2, ppos)
		"snipe":
			return not is_lingering("snipe") and not last_was_snipe and answer_clear(1.6, ppos)
		"bore":                                      # 드릴 아래에 붙잡아 둘 자리가 있을 때만 (날아다니는 탄은 빨아들여 없앤다)
			return phase == 1 and bore_cd <= 0.0 and jam_t <= 0.0 and body_y < BORE_LOW
		"divide":
			return not last_was_purple and divide_cd <= 0.0 and lingering.is_empty() and (jam_t <= 0.0 or phase == 3) and not core.broken and absf(ppos.x) > 260.0
		"purple_eruption":
			return not last_was_purple and phase == 1 and parts_left() <= 2 and eruption_cd <= 0.0 and not core.broken
		"fury_purple":
			return not last_was_purple and not is_lingering("snipe") and phase == 3 and not core.broken and lingering.is_empty()
	return true


## 양분 광선이 켜진 동안의 차례 (Divide.PLAN)
func divide_cue(what: String, ppos: Vector2) -> void:
	if push_left > 120.0:
		return
	if what == "rows":
		start_side(Rows.new(4))
		return
	if what == "lava":
		start_side(Geyser.new())
		return
	var s = Snipe.new(near_port(ppos), 2 if what == "snipe2" else 1)
	start_side(s)
	s.start(ppos)


# ── 그리기 ────────────────────────────────────
var o_body := Vector2.ZERO                   # 몸 기준 칸


func _draw() -> void:
	draw_set_transform(Vector2(shudder(), body_y))
	_draw_hull()
	_draw_radiators()
	_draw_band()
	_draw_tower()
	_draw_jets()
	draw_set_transform(Vector2.ZERO)
	_draw_walls()
	_draw_part_marks()
	_draw_shards()
	if ink == self:
		draw_front(self)


func _one(n: String, o := Vector2.ZERO, col := Color.WHITE) -> void:
	DotArt.put(self, Dots.SHEET, Dots.ONE[n], o, col)


func _seq(n: String, v: float, o := Vector2.ZERO, col := Color.WHITE) -> void:
	DotArt.put(self, Dots.SHEET, DotArt.frame(Dots.SEQ[n], v), o, col)


func _loop(n: String, v: float, o := Vector2.ZERO, col := Color.WHITE) -> void:
	_seq(n, posmod(int(floor(v)), Dots.SEQ[n]["f"].size()), o, col)


func _box(x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
	draw_rect(Rect2(x0 * D, y0 * D, (x1 - x0) * D, (y1 - y0) * D), col)


## 위로 끝없이 이어지는 어두운 몸통
func _draw_hull() -> void:
	var top := (VIEW_TOP - body_y) / D
	_box(-HULL_X, top, HULL_X, -176.0, Pal.IRON[1])
	var y := -202.0
	while y > top:
		_box(-HULL_X, y, HULL_X, y + 12.0, Pal.IRON[2])
		_box(-HULL_X, y + 12.0, HULL_X, y + 13.0, Pal.IRON[0])
		y -= 44.0
	_one("plates", Vector2.ZERO, BODY_TINT)


func _draw_radiators() -> void:
	for i in 4:
		var o := Vector2(RAD_X[i], 0.0)
		if not part_alive(i):
			_seq("rad_dead", i, o, BODY_TINT)
			continue
		_one("rad_cool", o)
		if heat[i] > 0.0:                            # 아래부터 차오른다
			var f: Array = Dots.ONE["rad_hot"]
			var h := roundf(f[3] * heat[i])
			DotArt.put(self, Dots.SHEET, [f[0], f[1] + f[3] - h, f[2], h, f[4], f[5] + f[3] - h], o)
		if part_stage[i] >= 1:
			_seq("rad_hurt", 1.0 if part_stage[i] < 3 else 2.0, o)
		var rc := rim_color(i)
		if rc.a > 0.0:
			_one("rad_rim", o, rc)


func _draw_band() -> void:
	_one("bands", Vector2.ZERO, BODY_TINT)
	for g in 4:
		if hole_t[g] > 0.0:
			_one("holes_on", Vector2(HOLE_X[g], 0.0))
	for i in 2:
		var o := Vector2(GUN.x * (-1.0 if i == 0 else 1.0), 0.0)
		if port_open[i] > 0.6:
			_seq("port", rad_to_deg(PI * 0.5 - aim[i]), o, BODY_TINT)
		elif port_open[i] > 0.15:
			_one("port_half", o, BODY_TINT)
	for s in [-1.0, 1.0]:
		_loop("gear_big", gear_a * 12.0 * s, Vector2(271.0 * s, -58.0), BODY_TINT)
		_loop("gear_small", -gear_a * 16.0 * s, Vector2(275.0 * s, -126.0), BODY_TINT)


func _draw_tower() -> void:
	var shake := Vector2(roundf(sin(t * 60.0)), 0.0) if jam_t > JAM_TIME - 0.5 else Vector2.ZERO
	var up := clampf(open / 0.35, 0.0, 1.0)            # 드릴이 탑 속으로 들어간다
	var g := clampf((open - 0.35) / 0.65, 0.0, 1.0)    # 탑이 늘어나 입이 벌어진다
	if core.flash > 0.4 and drill_open():
		shake = Vector2(roundf(sin(t * 70.0) * 1.5), 0.0)
	if up < 1.0 and not core.broken:
		var lift := Vector2(0.0, -roundf(108.0 * up)) + shake
		var ext := drill_ext / D
		var y := 8.0
		while y < 8.0 + ext:
			var f: Array = Dots.ONE["shaft"]
			var h := minf(f[3], 8.0 + ext - y)
			DotArt.put(self, Dots.SHEET, [f[0], f[1], f[2], h, f[4], 0], lift + Vector2(0.0, y))
			y += f[3]
		var hot_drill := (drill_spin > 1.6 or stab_t >= 0.0 or seized())
		var drill_col := Color.WHITE if (phase >= 2 or hot_drill) else BODY_TINT
		_loop("drill_hot" if hot_drill else "drill", drill_a * 15.0 / TAU * 2.0, lift + Vector2(0.0, ext), drill_col)
		if core.stage >= 1:
			_seq("drill_crack", core.stage, lift)
		if phase >= 2 and maxf(core.flash, focus_glow if phase == 3 else 0.0) > 0.0:
			_one("drill_rim", lift, Color(C_TARGET.lerp(Color.WHITE, core.flash), maxf(core.flash, focus_glow)))
		_one("collar", lift, BODY_TINT)
		_one("claws", lift, BODY_TINT)
	if open > 0.35:
		_one("column", Vector2(0.0, roundf(-60.0 * (1.0 - g))), BODY_TINT)
		for i in 4:
			_one("link_%d" % i, Vector2(0.0, roundf(-i * 15.0 * (1.0 - g))), BODY_TINT)
	for i in range(0, 5):
		var o := Vector2(0.0, roundf(i * 15.0 * g))
		_one("tier_%d" % i, o, BODY_TINT)
		if g > 0.5 and (i == 1 or i == 3):
			_one("tier_lit_%d" % i, o)
	if open > 0.35:
		var down := Vector2(0.0, roundf(-70.0 * (1.0 - g)))
		_one("mouth", down, BODY_TINT)
		if core.broken and not dead:
			_draw_core(down)
		_one("petals", down, BODY_TINT)


func _draw_core(down: Vector2) -> void:
	var o := ORB + down
	_loop("orb", t * 16.0, o)
	var fl: float = core.flash
	if fl > 0.0 or (focus_glow > 0.0 and phase == 3):
		_one("orb_rim", o, Color(C_TARGET.lerp(Color.WHITE, fl), maxf(fl, focus_glow)))
	if int(t * 14.0) % 2 == 0:
		_one("orb_rim", o, Color.WHITE)


func _draw_jets() -> void:
	for i in 4:
		if jets[i] <= 0.0:
			continue
		var full := jet_big[i]
		var age := (1.6 if full else 0.55) - jets[i]
		var v := 0.0 if age < 0.06 or jets[i] < 0.08 else (1.0 if age < 0.12 or jets[i] < 0.16 or not full else 2.0 + posmod(int(t * 14.0), 4))
		_seq("jet", v, Vector2(RAD_X[i], -2.0))


## 양옆 벽의 레일 (본체가 타고 오르내린다)
func _draw_walls() -> void:
	var y := -900.0
	while y < 20.0:
		_one("rail_l", Vector2(0.0, y), BODY_TINT)
		_one("rail_r", Vector2(0.0, y), BODY_TINT)
		y += 28.0
