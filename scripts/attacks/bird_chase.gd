extends "res://scripts/attacks/attack.gd"
const Projectiles := preload("res://scripts/projectiles.gd")
## 항적 추격 (강철 새의 마지막): 위로 달아나는 새의 뒤를 따라간다. 이 모듈 하나가 달아남부터 관통까지 맡는다.
## 새가 흘린 잔탄이 빽빽한 미로 벽이 되고, 새가 지나간 자리가 길이 된다. 넓은 방에서는 보라 광선이 가로지른다 (플립으로 뚫는다).
## 끝에 새가 추진을 끊고 거대 금탄을 쏜다: 패리 → 리버스 드라이브. 첫 드라이브는 등의 마지막 셀, 둘째는 코어.
## 금탄을 놓쳐도 벌은 없다: 다른 길로 같은 구간을 한 번 더 달린다.
## boss 에 필요한 것: at, bank, stall, chase_k, back_view, run, view_top(), chase_y()

const FLEE := 1.9
const TURN_AWAY := 0.6                  # 이만큼 버티다가 솟구친다
const ENTER := 1.3
const FLY_Y := 150.0                     # 달리는 새의 자리: 화면 위 끝에서 이만큼 (꼬리 쪽만 보인다)
const AIM_Y := 640.0                     # 금탄을 쏠 때: 등의 표적까지 화면에 들어온다
const SPAWN_Y := 130.0                   # 벽 탄이 나오는 자리 (몸 가운데보다 아래)
const FALL := 560.0
const DY := 46.0                         # 벽 줄 간격
const DX := 42.0
const COLS := 7                          # 빽빽한 벽의 두께 (한 번의 플립보다 두껍다)
const FAR := 126.0                       # 벽 바깥의 성긴 탄 간격
const HALF_GAP := [0.0, 185.0, 160.0]    # 길의 반폭 (구간 1, 2)
const SLOPE := [0.0, 210.0, 300.0]       # 길이 옆으로 흐르는 평균 빠르기
const LENGTH := [0.0, 11.0, 13.5]        # 미로 길이 (초)
const ROOMS := [0, 1, 2]                 # 광선 방의 수
const ROOM_HALF := 560.0
const ROOM_TIME := 2.7
const BEAM_WARN := 0.9
const BEAM_TIME := 1.6
const BEAM_HALF := 24.0
const GATHER := 1.5
const SHELL_SPEED := 620.0
const ESCORT := 20
const ESCORT_R := 120.0
const STAGGER := 2.3
const C_CORE := Color("dba9f6")

var exposed := false                     # 등의 표적을 칠 수 있는 동안
var knots: Array[Vector3] = []           # 길: (시작 시각, 길이, 도착 x)
var start_x := 0.0
var clock := 0.0                         # 이번 미로가 시작된 뒤의 시각
var length := 0.0
var next_row := 0.0
var fall := FALL
var rooms: Array[float] = []             # 방의 줄이 나오기 시작하는 시각
var beam_i := 0
var beam_t := -1.0                       # 음수 = 광선 없음
var beam_from := 0.0
var beam_to := 0.0
var beam_x := 0.0
var from := Vector2.ZERO
var gone_t := 0.0
var rail_top := 0.0                      # 벽 탄이 나오던 높이 (새가 자리를 옮긴 뒤에도 남은 벽을 읽는다)
var again := false
var group := -1


func _init() -> void:
	kind = "bird_chase"
	phase = "flee"


func fly_y() -> float:
	return boss.view_top() + FLY_Y


## 벽 탄이 새에게서 기체의 높이까지 내려오는 시간
func travel() -> float:
	return (boss.chase_y() - fly_y() - SPAWN_Y) / fall


# ── 길 ─────────────────────────────────────────────────
func _lay_path() -> void:
	var run: int = boss.run
	knots.clear()
	rooms.clear()
	clock = 0.0
	next_row = 0.0
	beam_i = 0
	beam_t = -1.0
	dodged = false
	fall = FALL * boss.bolt_mult()
	length = LENGTH[run] * (0.75 if again else 1.0)
	var n: int = 1 if again else ROOMS[run]
	for i in n:
		rooms.append(length * (i + 1.0) / (n + 1.0) - ROOM_TIME * 0.5)
	start_x = clampf(boss.at.x, -300.0, 300.0)
	var at := 1.0
	var x := start_x
	var dir := 1.0 if randf() < 0.5 else -1.0
	while at < length + 1.0:
		var step_x := randf_range(330.0, 640.0) * dir
		if absf(x + step_x) > 640.0:
			step_x = clampf(x + step_x, -640.0, 640.0) - x
		dir = -dir if randf() < 0.75 else dir
		if absf(step_x) < 160.0:
			dir = -signf(x)
			continue
		var time: float = absf(step_x) / SLOPE[run]
		for r in rooms:                      # 방이 나오는 동안에는 가운데 가까이로 모인다
			if at < r + ROOM_TIME and at + time > r:
				step_x = clampf(x + step_x, -430.0, 430.0) - x
				time = maxf(0.6, absf(step_x) / SLOPE[run])
		x += step_x
		knots.append(Vector3(at, time, x))
		at += time + randf_range(0.15, 0.45)


func center_at(time: float) -> float:
	var x := start_x
	for k in knots:
		if time <= k.x:
			break
		x = lerpf(x, k.z, smoothstep(0.0, 1.0, minf(1.0, (time - k.x) / k.y)))
	return x


## 그 시각에 나온 줄의 (가운데, 반폭)
func gap_at(time: float) -> Vector2:
	var half: float = HALF_GAP[boss.run]
	var open := 0.0
	for r in rooms:
		open = maxf(open, smoothstep(r - 0.3, r, time) * (1.0 - smoothstep(r + ROOM_TIME, r + ROOM_TIME + 0.3, time)))
	open = maxf(open, 1.0 - smoothstep(0.0, 0.9, time))    # 들머리는 넓게 열려 있다
	var x := center_at(time)
	return Vector2(lerpf(x, clampf(x, -430.0, 430.0), open), lerpf(half, ROOM_HALF, open))


## p 의 높이에서 지금 길의 가운데 (맞았을 때 밀려날 쪽·연습용 조종)
func path_x(p: Vector2) -> float:
	if phase not in ["maze", "gather", "shell"]:
		return p.x
	var row := clock - travel() * (p.y - rail_top) / maxf(boss.chase_y() - rail_top, 1.0)
	return gap_at(row).x if row <= length else p.x


func _row(time: float) -> void:
	rail_top = fly_y() + SPAWN_Y
	var y := rail_top + (clock - time) * fall
	var g := gap_at(time)
	var life: float = (boss.view_h + 200.0) / fall
	var odd := (int(time * fall / DY) % 2) * DX * 0.5
	for s in [-1.0, 1.0]:
		for i in COLS:
			_drop(g.x + s * (g.y + odd + i * DX), y, life)
		var x: float = g.x + s * (g.y + odd + COLS * DX + FAR * 0.5)
		while absf(x) < 1180.0:
			_drop(x, y, life)
			x += s * FAR


func _drop(x: float, y: float, life: float) -> void:
	if absf(x) < 1180.0:
		boss.shots.spawn(Vector2(x, y), Vector2(0, fall), life, 0.0, 0.0, Projectiles.Kind.SMALL)


# ── 진행 ───────────────────────────────────────────────
func step(dt: float, ppos: Vector2) -> void:
	boss.steered = true
	var was: float = boss.at.x
	match phase:
		"flee": _step_flee()
		"enter": _step_enter()
		"maze": _step_maze(dt, ppos)
		"gather": _step_gather(dt)
		"shell": _step_shell(dt)
		"stagger": _step_stagger()
	if boss.back_view and dt > 0.0 and phase != "stagger":
		var want := clampf((boss.at.x - was) / dt / 420.0, -1.0, 1.0) * 0.14
		boss.bank = lerpf(boss.bank, want, 1.0 - exp(-8.0 * dt))


func _step_flee() -> void:
	if from == Vector2.ZERO:
		from = boss.at
	if t < TURN_AWAY:
		boss.pose_want = [0.15, 0.15]
		boss.at = from + Vector2(sin(t * 46.0) * 10.0, 90.0 * sin(PI * 0.5 * t / TURN_AWAY))
		return
	boss.pose_want = [-0.2, -0.2]
	var k := (t - TURN_AWAY) / (FLEE - TURN_AWAY)
	boss.chase_k = clampf(k, 0.0, 1.0)
	boss.at.y = lerpf(from.y + 90.0, -4600.0, minf(1.0, k * 1.35) * minf(1.0, k * 1.35))
	if k >= 1.0:
		boss.chase_k = 1.0
		boss.back_view = true
		boss.at = Vector2(0, fly_y() - 1100.0)
		boss.emit(Ev.WAKE, Vector2(0, boss.view_top()))
		from = boss.at
		set_phase("enter")


func _step_enter() -> void:
	var k := minf(1.0, t / ENTER)
	boss.stall = 0.0
	boss.at = from.lerp(Vector2(0, fly_y()), smoothstep(0.0, 1.0, k))
	if k >= 1.0:
		_lay_path()
		set_phase("maze")


func _step_maze(dt: float, ppos: Vector2) -> void:
	clock += dt
	while next_row <= minf(clock, length):
		_row(next_row)
		next_row += DY / fall
	_step_beam(dt, ppos)
	var x := beam_x if beam_t >= 0.0 else gap_at(clock).x
	boss.at.x = lerpf(boss.at.x, x, 1.0 - exp(-(12.0 if beam_t >= BEAM_WARN else 5.0) * dt))
	boss.at.y = fly_y() + 14.0 * sin(t * 3.1) * (1.0 if boss.run == 1 else 2.0)
	if clock >= length + travel() * 0.55 and beam_t < 0.0:
		from = boss.at
		set_phase("gather")


## 방이 기체 높이에 닿을 즈음 예고가 시작되고, 광선이 기체가 있는 쪽으로 방을 가로지른다
func _step_beam(dt: float, ppos: Vector2) -> void:
	if beam_t < 0.0:
		if beam_i >= rooms.size() or clock < rooms[beam_i] + travel() - BEAM_WARN * 0.6:
			return
		var g := gap_at(rooms[beam_i] + ROOM_TIME * 0.5)
		var s := -1.0 if ppos.x > g.x else 1.0       # 기체의 반대쪽 끝에서 시작
		beam_from = g.x + s * (ROOM_HALF - 60.0)
		beam_to = g.x - s * (ROOM_HALF - 60.0)
		beam_x = beam_from
		beam_t = 0.0
		dodged = false
		return
	var was := beam_t
	beam_t += dt
	if was < BEAM_WARN and beam_t >= BEAM_WARN:
		boss.emit(Ev.BEAM, _beam_top())
	beam_x = lerpf(beam_from, beam_to, spin_up(clampf((beam_t - BEAM_WARN) / BEAM_TIME, 0.0, 1.0), 0.5))
	if beam_t >= BEAM_WARN + BEAM_TIME:
		beam_t = -1.0
		beam_i += 1


func _beam_top() -> Vector2:
	return Vector2(beam_x, boss.at.y + 190.0)


func _step_gather(dt: float) -> void:
	clock += dt
	boss.stall = 1.0
	var k := smoothstep(0.0, 1.0, minf(1.0, t / (GATHER * 0.7)))
	boss.at = from.lerp(Vector2(0, boss.view_top() + AIM_Y), k)
	if t >= GATHER:
		_fire()
		set_phase("shell")


func _muzzle() -> Vector2:
	return boss.at + Vector2(0, 230.0)


func _fire() -> void:
	var m := _muzzle()
	var v := Vector2(0, SHELL_SPEED)
	group = Projectiles.new_group()
	boss.shots.spawn(m, v, 8.0, Projectiles.WARMUP, 0.0, Projectiles.Kind.SHELL, group)
	for k in ESCORT:
		var a := k * TAU / ESCORT
		boss.shots.spawn(m + Vector2.from_angle(a) * ESCORT_R, v, 8.0, Projectiles.WARMUP, 0.0, Projectiles.Kind.SMALL, group, a, ESCORT_R)
	boss.emit(Ev.GUN_KICK, m, {"dir": Vector2.DOWN})
	boss.emit(Ev.BOLT, m, {"sound": "cannon_fire"})
	exposed = true
	gone_t = 0.0


func _shell() -> int:
	var shots: Projectiles = boss.shots
	for i in shots.size():
		if shots.kind[i] == Projectiles.Kind.SHELL and shots.mine[i] == 0:
			return i
	return -1


func _step_shell(dt: float) -> void:
	clock += dt
	boss.at.y = boss.view_top() + AIM_Y + 10.0 * sin(t * 4.0)
	var i := _shell()
	if i >= 0:
		if boss.shots.pos[i].y < boss.chase_y() + 230.0:
			return
		boss.shots.remove_group(group)           # 지나쳤다
	if boss.player_driving:                      # 패리에 성공해 조준·드라이브 중: 결과를 기다린다
		gone_t = 0.0
		return
	gone_t += dt
	if gone_t > 0.35:                            # 놓쳤다: 벌 없이 다른 길로 한 번 더
		_rerun(true)


func _rerun(missed: bool) -> void:
	exposed = false
	again = missed
	from = boss.at
	set_phase("enter")
	boss.emit(Ev.WAKE, boss.at)


## 드라이브가 등에 꽂혔다 (첫 번째): 셀이 부서지고 크게 흔들린다
func struck() -> void:
	exposed = false
	boss.shots.clear()
	for k in 6:
		boss._spawn_shard(boss.core.center + Vector2(randf_range(-90, 90), randf_range(-60, 60)), randf_range(18, 36), Vector2(randf_range(-460, 460), randf_range(-420, 200)))
	from = boss.at
	set_phase("stagger")


func _step_stagger() -> void:
	var fade := 1.0 - minf(1.0, t / STAGGER)
	boss.stall = 1.0
	boss.bank = 0.14 * sin(t * 7.0) * fade
	boss.at = from + Vector2(sin(t * 5.0) * 90.0 * fade, -60.0 * t)
	if t >= 0.35 and boss.run == 1:              # 껍데기가 날아가고 코어가 보인다
		boss.run = 2
	if t >= STAGGER:
		_rerun(false)


# ── 판정·그림 ──────────────────────────────────────────
func assist_targets(_from_p: Vector2, _out: Array[Dictionary]) -> void:
	pass


func beam_hit(p: Vector2, r: float) -> Vector2:
	if dodged or beam_t < BEAM_WARN or absf(p.x - beam_x) > BEAM_HALF + r or p.y < _beam_top().y:
		return Vector2.ZERO
	return Vector2(signf(p.x - beam_x) if p.x != beam_x else 1.0, 0.0)


func unparry_point(_ppos: Vector2) -> Vector2:
	return _beam_top() if beam_t >= 0.0 else Vector2.INF


func draw() -> void:
	var c: CanvasItem = boss.ink
	if beam_t >= 0.0 and not dodged:
		var a := _beam_top()
		var b := Vector2(beam_x, boss.chase_y() + 700.0)
		if beam_t < BEAM_WARN:
			var k := beam_t / BEAM_WARN
			var blink := 0.65 + 0.35 * sin(boss.t * 24.0)
			CombatArt.DotFx.line(c, a, b, Color(C_CORE, 0.35 + 0.55 * k * blink), 1.0 + k, 0.0)
			var y: float = boss.chase_y() - 150.0       # 쓸고 갈 쪽
			var s := signf(beam_to - beam_from)
			CombatArt.DotFx.line(c, Vector2(beam_from, y), Vector2(lerpf(beam_from, beam_to, minf(1.0, k * 1.6)), y), Color(C_CORE, 0.35), 1.0, 0.0)
			CombatArt.DotFx.head(c, Vector2(lerpf(beam_from, beam_to, minf(1.0, k * 1.6)), y), Vector2(s, 0), 8, 7.0, Color(C_CORE, 0.6))
			CombatArt.node(c, a, BEAM_HALF * (0.6 + k))
		else:
			CombatArt.beam(c, a, b, BEAM_HALF * 2.0)
			CombatArt.node(c, a, BEAM_HALF * 1.8)
	if phase == "gather":
		var k := clampf(t / GATHER, 0.0, 1.0)
		CombatArt.charge(c, _muzzle(), k, CombatArt.P.AMBER)
		CombatArt.muzzle_warn(c, _muzzle(), k, t)
