extends "res://scripts/attacks/attack.gd"
const Projectiles := preload("res://scripts/projectiles.gd")
## 항적 추격 (강철 새의 마지막): 위로 달아나는 새의 뒤를 따라간다. 이 모듈 하나가 달아남부터 관통까지 맡는다.
## 새가 흘린 불길이 길 바깥을 통째로 메우고(불타는 항적), 새가 지나간 자리만 길로 남는다. 넓은 방에서는 보라 광선이 가로지른다 (플립으로 뚫는다).
## 불길은 용암과 같은 지형이다: 패리·흡수·회피 보상이 없고, 닿으면 실드 하나를 잃고 길 안쪽으로 밀린다.
## 끝에 새가 추진을 끊고 거대 금탄 한 발을 쏜다: 패리 → 리버스 드라이브. 첫 드라이브는 등의 마지막 셀, 둘째는 코어.
## 금탄을 놓쳐도 벌은 없다: 다른 길로 같은 구간을 한 번 더 달린다.
## boss 에 필요한 것: at, bank, stall, chase_k, back_view, run, view_top(), chase_y()

const FLEE := 1.9
const TURN_AWAY := 0.6                  # 이만큼 버티다가 솟구친다
const ENTER := 1.3
const FLY_Y := 150.0                     # 달리는 새의 자리: 화면 위 끝에서 이만큼 (꼬리 쪽만 보인다)
const AIM_Y := 640.0                     # 금탄을 쏠 때: 등의 표적까지 화면에 들어온다
const SPAWN_Y := 40.0                    # 불길이 시작되는 자리 (몸 가운데보다 아래)
const FALL := 640.0
const HALF_GAP := [0.0, 205.0, 180.0]    # 길의 반폭 (구간 1, 2)
const FORGIVE := 10.0                    # 보이는 불길의 가장자리에서 이만큼은 봐준다
const SLOPE := [0.0, 230.0, 320.0]       # 길이 옆으로 흐르는 평균 빠르기
const LENGTH := [0.0, 11.0, 17.0]        # 미로 길이 (초)
const ROOMS := [0, 1, 2]                 # 광선 방의 수
const ROOM_HALF := 560.0
const ROOM_TIME := 4.0
const BEAM_WARN := [0.8, 0.5]            # 방마다 두 번 이어 쓴다: 가로지르고, 끝에서 잠깐 멈췄다가 더 빠르게 되돌아온다
const BEAM_TIME := [1.45, 1.15]
const BEAM_EDGE := 15.0                  # 방의 벽에서 이만큼 안쪽까지 쓴다 (벽에 붙어서는 피할 수 없다)
const BEAM_HALF := 24.0
const SNIPE_SHOTS := 2                   # 통로 구간 저격 보라 광선 연발 수 (제자리 플립으로 회피·흡수)
const SNIPE_TRACK := 0.34
const SNIPE_TRACK_NEXT := 0.24
const SNIPE_BEAT := 0.38
const SNIPE_FIRE_AT := 2.0 * SNIPE_BEAT
const SNIPE_GRACE := 0.10
const SNIPE_FIRE := 0.32
const SNIPE_HALF := 28.0
const SNIPE_SALVO_LEN := SNIPE_TRACK + SNIPE_FIRE_AT + SNIPE_FIRE + SNIPE_TRACK_NEXT + SNIPE_FIRE_AT + SNIPE_FIRE
const RING_FROM := 170.0
const RING_TO := 38.0
const LOCK_SPIN := PI * 1.5
const ARC_HALF := 0.54
const TICK_FLASH := 0.14
const FLASH := 0.16
const SHOULDER_GAP := [2.35, 1.55]       # 살아남은 어깨 포대 수(1, 2)별 추격 견제 간격
const GATHER := 1.5
const SHELL_SPEED := 720.0
const STAGGER := 2.3
const C_CORE := Color("dba9f6")
const FIRE_STEP := 4                     # 불길을 그리는 줄의 두께 (도트)
const FIRE_OUT := 1400.0                 # 불길의 바깥 끝 (그 너머로는 골조가 스쳐 지나간다)
# 불길 속을 쏟아지는 층: [개수, 굵기 도트, 길이, 빠르기, 가장자리에서 띄울 도트, 색]
const FLOW := [[34, 15.0, 760.0, 0.7, 30.0, Color("300706")], [44, 9.0, 620.0, 0.95, 26.0, Color("74160a")], [40, 4.0, 480.0, 1.15, 20.0, Color("b8300f")], [26, 2.0, 420.0, 1.4, 12.0, Color("ff8a2a")], [12, 2.0, 300.0, 1.7, 14.0, Color("ffd977")]]
# 길 쪽 가장자리부터 바깥으로: [두께 도트, 색]. 용암과 같은 색이라 '닿으면 다치는 지형'으로 읽힌다
const FIRE := [[2, Color("ffcc59")], [5, Color("ff6a1f")], [9, Color("d23c10")], [16, Color("8f1d0b")], [0, Color("4a0c08")]]

var exposed := false                     # 등의 표적을 칠 수 있는 동안
var knots: Array[Vector3] = []           # 길: (시작 시각, 길이, 도착 x)
var start_x := 0.0
var clock := 0.0                         # 이번 미로가 시작된 뒤의 시각
var length := 0.0
var fall := FALL
var rooms: Array[float] = []             # 방의 줄이 나오기 시작하는 시각
var snipes: Array[float] = []            # 통로 구간 2연발 저격 보라 광선 시작 시각 (clock 기준)
var snipe_i := 0
var snipe_shot := 0
var snipe_phase := ""                    # "" | "track" | "beats" | "fire"
var snipe_t := 0.0
var snipe_beat := -1.0
var snipe_warned := false
var snipe_locked := false
var snipe_dodged := false
var snipe_th := PI * 0.5
var snipe_ship := Vector2.ZERO
var beam_i := 0
var leg := 0                             # 이 방에서 몇 번째로 쓰는가 (0 = 가로지르기, 1 = 되돌아오기)
var beam_t := -1.0                       # 음수 = 광선 없음
var beam_from := 0.0
var beam_to := 0.0
var beam_x := 0.0
var shoulder_t := 0.0                    # 살아남은 어깨 포대의 추격 견제 타이머
var shoulder_i := 0
var from := Vector2.ZERO
var gone_t := 0.0
var rail_top := 0.0                      # 불길이 시작되는 높이 (새가 자리를 옮겨도 그대로)
var again := false
var group := -1


func _init() -> void:
	kind = "bird_chase"
	phase = "flee"


func fly_y() -> float:
	return boss.view_top() + FLY_Y


## 불길이 새에게서 기체의 높이까지 내려오는 시간
func travel() -> float:
	return (boss.chase_y() - rail_top) / fall


# ── 길 ─────────────────────────────────────────────────
func _lay_path() -> void:
	var run: int = boss.run
	knots.clear()
	rooms.clear()
	snipes.clear()
	snipe_i = 0
	snipe_shot = 0
	snipe_phase = ""
	snipe_t = 0.0
	snipe_beat = -1.0
	snipe_warned = false
	snipe_dodged = false
	clock = 0.0
	beam_i = 0
	leg = 0
	beam_t = -1.0
	shoulder_t = 1.2
	shoulder_i = 0
	dodged = false
	rail_top = fly_y() + SPAWN_Y
	fall = FALL * boss.bolt_mult()
	length = LENGTH[run] * (0.75 if again else 1.0)
	var n: int = 1 if again else ROOMS[run]
	if n == 2:
		rooms.append(4.0)
		rooms.append(11.6)
	else:
		for i in n:
			rooms.append(4.2 if not again else length * 0.42)
	# 통로 구간에 2연발 저격 보라 광선 배치 (세로 광선 방과 절대 겹치지 않게 travel 기준으로 계산)
	var tr := travel()
	var room_span: float = BEAM_WARN[0] + BEAM_TIME[0] + BEAM_WARN[1] + BEAM_TIME[1]
	var prev_end := 1.0
	for r in rooms:
		var r_start: float = r + tr - BEAM_WARN[0] * 0.6
		if r_start - 0.45 - prev_end >= SNIPE_SALVO_LEN:
			snipes.append(maxf(prev_end, r_start - 0.45 - SNIPE_SALVO_LEN))
		prev_end = r_start + room_span + 0.45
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
	var row := row_at(p.y)
	return gap_at(row).x if row <= length else p.x


## 높이 y 를 지금 지나는 불길이 새에게서 나온 시각
func row_at(y: float) -> float:
	return clock - (y - rail_top) / fall


## 그 줄의 길 (중심, 반폭). 불길의 머리와 꼬리에서는 길이 벌어져 뾰족한 혀로 시작하고 끝난다
func fire_gap(row: float) -> Vector2:
	var g := gap_at(row)
	var u := 1.0 - clampf(minf(row, length - row) / 0.45, 0.0, 1.0)
	return Vector2(g.x, g.y + 1300.0 * u * u)


func walls_on() -> bool:
	return phase in ["maze", "gather", "shell"]


## 불길 = 용암 같은 지형. 닿으면 길 안쪽으로 밀려난다 (보이는 가장자리보다 조금 안쪽부터 아프다)
func wall_hit(p: Vector2, r: float) -> Vector2:
	if not walls_on() or p.y < rail_top:
		return Vector2.ZERO
	var row := row_at(p.y)
	if row < 0.0 or row > length:
		return Vector2.ZERO
	var g := fire_gap(row)
	if absf(p.x - g.x) + r * 0.5 < g.y + FORGIVE:
		return Vector2.ZERO
	return Vector2(signf(g.x - p.x), 0.0)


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
		boss.pose_want = [-0.6, -0.6]
		boss.at = from + Vector2(sin(t * 46.0) * 10.0, 90.0 * sin(PI * 0.5 * t / TURN_AWAY))
		return
	boss.pose_want = [0.46, 0.46]            # 크게 내리치고 깃을 접으며 솟구친다
	boss.fold_want = [0.0, 0.0] if t < TURN_AWAY + 0.3 else [1.0, 1.0]
	var k := (t - TURN_AWAY) / (FLEE - TURN_AWAY)
	boss.chase_k = clampf(k, 0.0, 1.0)
	boss.at.y = lerpf(from.y + 90.0, -4600.0, minf(1.0, k * 1.35) * minf(1.0, k * 1.35))
	if k >= 1.0:
		boss.chase_k = 1.0
		boss.back_view = true
		boss.at = Vector2(0, fly_y() - 1100.0)
		boss.emit(Ev.WAKE, Vector2(0, boss.view_top()))
		boss.sky.surge = 1.0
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
	_step_beam(dt, ppos)
	_step_snipe(dt, ppos)
	_step_shoulder_chase(dt)
	var x := beam_x if beam_t >= 0.0 else gap_at(clock).x
	boss.at.x = lerpf(boss.at.x, x, 1.0 - exp(-(12.0 if sweeping() or leg > 0 else 5.0) * dt))
	boss.at.y = fly_y() + 14.0 * sin(t * 3.1) * (1.0 if boss.run == 1 else 2.0)
	if clock >= length + travel() * 0.55 and beam_t < 0.0 and snipe_phase == "":
		from = boss.at
		set_phase("gather")


## 통로 구간 2연발 저격 보라 광선: bird_cut 과 같은 3박자 리듬으로 추적, 3박에 제자리 플립으로 통과·흡수한다
func _step_snipe(dt: float, ppos: Vector2) -> void:
	snipe_ship = ppos
	if snipe_phase == "":
		if snipe_i < snipes.size() and clock >= snipes[snipe_i] and beam_t < 0.0:
			snipe_shot = 0
			snipe_phase = "track"
			snipe_t = 0.0
			snipe_beat = -1.0
			snipe_warned = false
			snipe_dodged = false
			snipe_th = (ppos - _muzzle()).angle()
		return
	match snipe_phase:
		"track":
			snipe_t += dt
			snipe_th = (ppos - _muzzle()).angle()
			var need := SNIPE_TRACK if snipe_shot == 0 else SNIPE_TRACK_NEXT
			if snipe_t >= need:
				snipe_phase = "beats"
				snipe_t = 0.0
				snipe_beat = 0.0
				snipe_warned = false
				boss.emit(Ev.SNIPER_WARN, _muzzle(), {"purple": true})
		"beats":
			snipe_beat += boss.frame_dt
			snipe_th = (ppos - _muzzle()).angle()
			if not snipe_warned and snipe_beat >= SNIPE_BEAT:
				snipe_warned = true
				boss.emit(Ev.SNIPER_WARN, _muzzle(), {"beat": 2, "purple": true})
			if snipe_beat >= SNIPE_FIRE_AT:
				snipe_dodged = false
				snipe_locked = false
				snipe_phase = "fire"
				snipe_t = 0.0
		"fire":
			snipe_t += dt
			if not snipe_locked and not snipe_dodged:
				snipe_th = (ppos - _muzzle()).angle()
				if snipe_t >= SNIPE_GRACE:
					snipe_locked = true
					boss.emit(Ev.BEAM, _muzzle())
			if snipe_t >= SNIPE_FIRE:
				snipe_shot += 1
				if snipe_shot < SNIPE_SHOTS:
					snipe_phase = "track"
					snipe_t = 0.0
					snipe_beat = -1.0
					snipe_warned = false
					snipe_dodged = false
				else:
					snipe_phase = ""
					snipe_i += 1


## 1·2페이즈에서 부수지 않은 어깨 포대가 추격 통로 위로 잔탄을 떨어뜨린다 (부수고 오면 깔끔해진다)
func _step_shoulder_chase(dt: float) -> void:
	var guns: Array[int] = boss.live_shoulders()
	if guns.is_empty() or beam_t >= 0.0 or snipe_phase != "" or clock < 0.9 or clock > length - 0.6:
		return
	for r in rooms:
		if clock >= r - 0.35 and clock <= r + ROOM_TIME + 0.35:
			return
	shoulder_t -= dt
	if shoulder_t > 0.0:
		return
	shoulder_t = SHOULDER_GAP[mini(guns.size(), 2) - 1]
	var c: int = guns[shoulder_i % guns.size()]
	shoulder_i += 1
	var side := -1.0 if c % 2 == 0 else 1.0
	var g := gap_at(clock)
	var o := Vector2(g.x + side * minf(110.0, g.y * 0.5), boss.at.y + 150.0)
	var spd := fall * 1.15
	for a in [-0.22, 0.0, 0.22]:
		boss.shots.spawn(o, Vector2(sin(a), cos(a)) * spd, 5.5, 0.0, 0.0, Projectiles.Kind.SMALL)
	boss.emit(Ev.BOLT, o)


func warning() -> bool:
	return beam_t >= 0.0 and beam_t < BEAM_WARN[leg]


func sweeping() -> bool:
	return beam_t >= BEAM_WARN[leg]


## 방이 기체 높이에 닿을 즈음 예고가 시작되고, 광선이 기체가 있는 쪽으로 방을 가로지른 뒤 곧바로 되돌아온다
func _step_beam(dt: float, ppos: Vector2) -> void:
	if beam_t < 0.0:
		if beam_i >= rooms.size() or clock < rooms[beam_i] + travel() - BEAM_WARN[0] * 0.6:
			return
		var g := gap_at(rooms[beam_i] + ROOM_TIME * 0.5)
		var s := -1.0 if ppos.x > g.x else 1.0       # 기체의 반대쪽 끝에서 시작
		beam_from = g.x + s * (ROOM_HALF - BEAM_EDGE)
		beam_to = g.x - s * (ROOM_HALF - BEAM_EDGE)
		beam_x = beam_from
		beam_t = 0.0
		dodged = false
		return
	var waiting := warning()
	beam_t += dt
	if waiting and sweeping():
		boss.emit(Ev.BEAM, _beam_top())
	beam_x = lerpf(beam_from, beam_to, spin_up(clampf((beam_t - BEAM_WARN[leg]) / BEAM_TIME[leg], 0.0, 1.0), 0.5))
	if beam_t < BEAM_WARN[leg] + BEAM_TIME[leg]:
		return
	if leg == 0:                                 # 끝에 닿았다: 방향을 뒤집어 한 번 더
		leg = 1
		beam_t = 0.0
		beam_to = beam_from
		beam_from = beam_x
		dodged = false
		return
	leg = 0
	beam_t = -1.0
	beam_i += 1


func _beam_top() -> Vector2:
	return Vector2(beam_x, boss.at.y + 190.0)


func _step_gather(dt: float) -> void:
	if t <= dt:
		boss.shots.clear_small_near(Vector2(0, boss.chase_y()), 3000.0)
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
	boss.shots.spawn(m, v, 8.0, Projectiles.WARMUP, 0.0, Projectiles.Kind.SHELL, group, 0.0, 0.0, Projectiles.GIANT)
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
	boss.sky.surge = 1.0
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


func _snipe_end(a: float) -> Vector2:
	return _muzzle() + Vector2.from_angle(a) * 2600.0


func beam_hit(p: Vector2, r: float) -> Vector2:
	if not dodged and sweeping() and absf(p.x - beam_x) <= BEAM_HALF + r and p.y >= _beam_top().y:
		return Vector2(signf(p.x - beam_x) if p.x != beam_x else 1.0, 0.0)
	if snipe_phase == "fire" and snipe_t >= SNIPE_GRACE and not snipe_dodged:
		var dir := Vector2.from_angle(snipe_th)
		var rel := p - _muzzle()
		if rel.dot(dir) >= -SNIPE_HALF and absf(rel.cross(dir)) <= SNIPE_HALF + r:
			return dir.orthogonal() * (1.0 if dir.orthogonal().dot(rel) >= 0.0 else -1.0)
	return Vector2.ZERO


func mark_dodged(p: Vector2, r: float) -> void:
	if not dodged and sweeping() and absf(p.x - beam_x) <= BEAM_HALF + r and p.y >= _beam_top().y:
		dodged = true
	if snipe_phase == "fire" and snipe_t >= SNIPE_GRACE and not snipe_dodged:
		var dir := Vector2.from_angle(snipe_th)
		var rel := p - _muzzle()
		if rel.dot(dir) >= -SNIPE_HALF and absf(rel.cross(dir)) <= SNIPE_HALF + r:
			snipe_dodged = true


func unparry_point(_ppos: Vector2) -> Vector2:
	if beam_t >= 0.0:
		return _beam_top()
	if snipe_phase != "" and not snipe_dodged:
		return _muzzle()
	return Vector2.INF


## 불타는 항적: 길 바깥을 메운 불길. 가장자리의 혀는 벽과 함께 흐르고, 속의 불줄기는 훨씬 빠르게 쏟아져 내린다.
## 새의 몸보다 아래층이라 boss 가 하늘 다음에 부른다
func draw_fire(c: CanvasItem) -> void:
	if not walls_on():
		return
	var d: float = boss.D
	var h := FIRE_STEP * d
	var bottom: float = boss.chase_cam_y() + boss.view_h * 0.62
	var q := ceili(maxf(0.0, row_at(bottom)) * fall / h)
	var head := minf(clock * 2.0, row_at(boss.view_top() - 60.0))    # 새의 뒤까지 이어져, 윗선이 보이지 않는다
	var last := floori(minf(head, length) * fall / h)
	var first := q
	var gaps := PackedVector2Array()
	var flick := int(boss.t * 14.0)
	while q <= last:
		var row := q * h / fall
		var y: float = rail_top + (clock - row) * fall
		var g := fire_gap(row)
		gaps.append(g)
		for s in [-1.0, 1.0]:
			var tongue := roundf(3.0 * sin(q * 0.55 + s) + 2.0 * sin(q * 1.7 + s * 2.0) + sin(q * 2.9 + flick * 1.3))
			var x: float = roundf((g.x + s * g.y) / d) + s * tongue
			var out: float = s * roundf(FIRE_OUT / d + 9.0 * sin(q * 0.17 + s) + 7.0 * sin(q * 0.43 + s * 3.0) + 4.0 * sin(q * 1.9 + flick * 0.9))
			for i in FIRE.size():
				var wide: int = FIRE[i][0]
				var to: float = out if wide == 0 else x + s * (wide + roundf(wide * 0.35 * sin(q * (0.31 + i * 0.13) + boss.t * 9.0 + i * 2.0)))
				if (out - x) * s <= 0.0:
					break
				if (to - out) * s > 0.0:
					to = out
				c.draw_rect(Rect2(minf(x, to) * d, y, absf(to - x) * d, h + 0.5), FIRE[i][1])
				x = to
		q += 1
	for f in FLOW:
		_flow(c, d, f, gaps, first, bottom)


## 불길 속을 세로로 쏟아지는 줄기 한 층: 넓고 어두운 물결부터 가늘고 밝은 불줄기까지. 길 안에는 그리지 않는다
func _flow(c: CanvasItem, d: float, f: Array, gaps: PackedVector2Array, first: int, bottom: float) -> void:
	var top: float = boss.view_top() - 60.0
	var h := FIRE_STEP * d
	var span: float = bottom - top + f[2] * 1.5
	for i in int(f[0]):
		var w: float = d * roundf(f[1] * (0.6 + 0.8 * absf(sin(i * 3.7))))
		var x := roundf((fposmod(i * 421.0 + f[1] * 97.0, FIRE_OUT * 2.0 - 200.0) - FIRE_OUT + 100.0) / d) * d
		var len: float = f[2] * (0.5 + absf(sin(i * 5.1)))
		var y: float = top - f[2] * 1.5 + fposmod(i * 307.0 + boss.sky.scroll * f[3] * (0.8 + 0.4 * absf(sin(i * 2.3))), span)
		for j in 6:                              # 토막마다 길에 걸리는지 본다. 앞(아래)쪽이 굵다
			var a := y + len * j / 6.0
			var n := int(row_at(a) * fall / h) - first
			if n < 0 or n >= gaps.size() or a < top:
				continue
			if absf(x - gaps[n].x) < gaps[n].y + w * 0.5 + f[4] * d:
				continue
			var ww := maxf(d, roundf(w / d * (0.4 + 0.12 * j)) * d)
			c.draw_rect(Rect2(x - roundf(ww / d * 0.5) * d, a, ww, len / 6.0 + d), f[5])


func draw() -> void:
	var c: CanvasItem = boss.ink
	if beam_t >= 0.0 and not dodged:
		var a := _beam_top()
		var b := Vector2(beam_x, boss.chase_y() + 700.0)
		if warning():
			var k: float = beam_t / BEAM_WARN[leg]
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
	if snipe_phase != "" and not snipe_dodged:
		var m := _muzzle()
		var e := _snipe_end(snipe_th)
		var P := CombatArt.P
		match snipe_phase:
			"track":
				var need := SNIPE_TRACK if snipe_shot == 0 else SNIPE_TRACK_NEXT
				var k := clampf(snipe_t / need, 0.0, 1.0)
				CombatArt.DotFx.line(c, m, e, Color(C_CORE, 0.35 + 0.35 * k), 1.0, 0.0)
				CombatArt.node(c, m, SNIPE_HALF * (0.4 + 0.6 * k))
			"beats":
				var w1 := sin(PI * clampf(snipe_beat / TICK_FLASH, 0.0, 1.0))
				var w2 := sin(PI * clampf((snipe_beat - SNIPE_BEAT) / FLASH, 0.0, 1.0)) if snipe_beat >= SNIPE_BEAT else 0.0
				var hot := maxf(w1 * w1 * 0.7, w2 * w2)
				var thick := roundf(2.0 * hot)
				CombatArt.DotFx.line(c, m, e, P.VIOLET[5 if hot > 0.2 else 4], 1.0, 1.0, CombatArt.DotFx.U, P.VIOLET[0], thick)
				if thick > 0.0:
					CombatArt.DotFx.line(c, m, e, P.VIOLET[6], 1.0, 0.0, CombatArt.DotFx.U, P.VIOLET[0], thick - 1.0)
				CombatArt.node(c, m, SNIPE_HALF * (1.0 + 0.6 * clampf(snipe_beat / SNIPE_FIRE_AT, 0.0, 1.0) + 0.4 * hot))
				_draw_snipe_lock(c, clampf(snipe_beat / SNIPE_FIRE_AT, 0.0, 1.0), hot > 0.35)
			"fire":
				if snipe_t < SNIPE_GRACE:
					var q := clampf(snipe_t / SNIPE_GRACE, 0.0, 1.0)
					CombatArt.DotFx.line(c, m, e, P.VIOLET[6], 1.0, 1.0, CombatArt.DotFx.U, P.VIOLET[0], 2.0)
					CombatArt.node(c, m, SNIPE_HALF * lerpf(1.3, 1.8, q))
					_draw_snipe_lock(c, 1.0, true)
				else:
					var fade := 1.0 - smoothstep(0.68, 1.0, (snipe_t - SNIPE_GRACE) / (SNIPE_FIRE - SNIPE_GRACE))
					CombatArt.beam(c, m, e, SNIPE_HALF * 2.0 * maxf(fade, 0.25))
					CombatArt.node(c, m, SNIPE_HALF * 1.6 * maxf(fade, 0.4))
	if phase == "gather":
		var k := clampf(t / GATHER, 0.0, 1.0)
		for i in 10:                             # 빛이 모여들며 대형탄 크기까지 부푼다
			var u := fposmod(t * 1.6 + i * 0.37, 1.0)
			var dir := Vector2.from_angle(i * TAU / 10.0 + t * 1.3)
			var from := _muzzle() + dir * (330.0 * (1.0 - u) + 60.0)
			CombatArt.DotFx.line(c, from, from + dir * 70.0 * (1.0 - u), Color(CombatArt.P.AMBER[4], u), 2.0, 0.0)
		var size := roundi(26.0 * k * k)
		for i in 3:
			var rr := roundi(size * (1.0 - i * 0.27)) + int(boss.t * 20.0) % 2
			CombatArt.DotFx.disc(c, _muzzle(), maxi(rr, 1), CombatArt.P.AMBER[2 + i * 2])
		CombatArt.muzzle_warn(c, _muzzle(), k, t)


func _draw_snipe_lock(canvas: CanvasItem, k: float, lit: bool) -> void:
	var u := CombatArt.DotFx.U
	var P := CombatArt.P
	var at := CombatArt.DotFx.snap(snipe_ship - boss.position)
	var r := roundf(lerpf(RING_FROM, RING_TO, k) / u) * u
	var spin := LOCK_SPIN * pow(1.0 - k, 2.0)
	var tick := maxf(3.0, roundf(RING_TO / u * 0.2)) * u
	CombatArt.DotFx.arc(canvas, at, RING_TO, P.VIOLET[2], 1.0, 0.0, TAU, 0.0, u)
	var press := k >= 1.0
	var ring: Color = P.CYAN[4] if press else P.VIOLET[5 if lit else 4]
	var notch: Color = P.CYAN[5] if press else P.VIOLET[6 if lit else 5]
	for i in 4:
		var turn := spin + i * PI * 0.5
		var mid := turn + PI * 0.25
		CombatArt.DotFx.arc(canvas, at, r, ring, 3.0 if lit or press else 2.0, mid - ARC_HALF, mid + ARC_HALF, 1.0, u, P.VIOLET[0])
		var dir := Vector2.from_angle(roundf(turn / (PI * 0.25)) * PI * 0.25).round()
		var mark := at + (Vector2.from_angle(turn) * r / u).round() * u
		var long := roundf(tick / dir.length() / u) * u
		CombatArt.DotFx.line(canvas, mark + dir * long, mark - dir * roundf(long / u * 0.7) * u, notch, 1.0, 1.0, u, P.VIOLET[0])
