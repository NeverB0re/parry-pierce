extends "res://scripts/attacks/tentacle.gd"
## 휩쓸기 (근접, 회피 불가): 촉수를 곧게 뻗어 뿌리를 축으로 넓은 부채꼴을 쓸어 간다 (관측자 팔 휘두르기의 촉수판).
## 바깥쪽에서 안쪽으로 쓴다. 부채꼴 밖(뻗은 길이 너머·뿌리 위)으로 피하거나, 위치를 잡고 멈춘 동안(set·warn)·쓰는 중에 차지 강습으로 요격한다.
## 단계: prep(뒤로 젖힘, 앞부분만 조준) → set → warn → swing(판정) → hold → 끝

const PREP := 0.45                   # 준비 동작은 빠르게 (경고 없음, v0.124)
const PREP_TRACK := 0.6
const SET := 0.3
const WARN := 0.8                    # 멈춘 뒤 경고를 충분히 (요격 대비)
const TIME := 0.7
const HOLD := 0.25
const SPAN := 1.9                    # 휩쓰는 각도 (라디안, 약 110도)
const REACH := 1650.0                # 뿌리 ~ 촉수 끝
const ANG_MIN := -0.3                # 몸 위쪽(배경)을 지나지 않게 각도를 묶는다 (y 아래 = +)
const ANG_MAX := PI + 0.3

var th0 := 0.0
var th1 := 0.0
var th := 0.0
const COIL := 100.0                   # 들고 있는 동안 가운데가 휘두를 쪽으로 불룩한 거리
const LATE := 0.3                     # 휘두르는 동안 끝이 뒤처지는 각도
var arrow_r := REACH * 0.5            # 방향 화살표 반지름 = 겨눌 때 플레이어까지 거리 (화살표가 플레이어 곁을 지난다)
var _from := PackedVector2Array()
var _area := PackedVector2Array()


var fixed := false                     # 고정 휩쓸기: 플레이어를 겨누지 않고 바깥 수평 → 바로 아래(가운데)까지 하단을 쓴다


func _init(tent: int, fixed_ := false) -> void:
	fixed = fixed_
	kind = "sweep"
	_grab([tent], "prep")
	hit_from = 3


## 플레이어 방향을 가운데 두고, 바깥쪽(촉수가 달린 쪽)에서 안쪽으로 SPAN 만큼
func aim_at(ppos: Vector2) -> void:
	var root: Vector2 = boss.ROOTS[tents[0]]
	if fixed:
		th0 = PI + 0.25 if root.x < 0.0 else -0.25
		th1 = PI * 0.5 - 0.12 if root.x < 0.0 else PI * 0.5 + 0.12
		th = th0
		arrow_r = REACH * 0.55
		return
	var phi := (ppos - root).angle()
	arrow_r = clampf(root.distance_to(ppos), REACH * 0.3, REACH * 0.85)
	if phi < -PI * 0.5:                    # 왼쪽 위는 π 쪽으로 이어 붙인다
		phi += TAU
	phi = clampf(phi, ANG_MIN + SPAN * 0.5, ANG_MAX - SPAN * 0.5)
	if root.x < 0.0:                       # 왼쪽 촉수: 왼쪽(큰 각) → 오른쪽(작은 각)
		th0 = phi + SPAN * 0.5
		th1 = phi - SPAN * 0.5
	else:
		th0 = phi - SPAN * 0.5
		th1 = phi + SPAN * 0.5
	th = th0


## 뿌리에서 a 방향으로 뻗은 촉수. lead_k = 가운데가 휘두를 쪽으로 불룩한 정도, late = 끝이 뒤처진 각도 (둘 다 쓸고 갈 범위 안쪽으로만 휜다)
func _line(a: float, reach := REACH, lead_k := 0.0, late := 0.0) -> PackedVector2Array:
	var root: Vector2 = boss.ROOTS[tents[0]]
	var sp := PackedVector2Array()
	var n: int = boss.N
	var d := Vector2.from_angle(a)
	var side := d.orthogonal()
	var turn := signf(th1 - th0)
	for q in n:
		var f := float(q) / (n - 1)
		sp.append(root + d.rotated(-turn * late * pow(f, 1.4)) * reach * f + side * sin(f * PI) * (30.0 * sin(boss.t * 3.0 + tents[0]) + turn * COIL * lead_k))
	return sp


func _act(_dt: float, ppos: Vector2) -> void:
	var tm: float = _tempo()
	if _from.is_empty():
		_from = boss.spines[tents[0]].duplicate()
		aim_at(ppos)
	match phase:
		"prep":
			var k := minf(1.0, t / (PREP * tm))
			if k < PREP_TRACK:
				aim_at(ppos)
			var back := (th0 - th1) * 0.18 * sin(k * PI)       # 반대쪽으로 살짝 젖혔다가
			boss.spines[tents[0]] = blend_wave(_from, _line(th0 + back, REACH * lerpf(0.8, 1.0, k), k), k)
			if k >= 1.0:
				_area = _sector()
				set_phase("set")
		"set":
			boss.spines[tents[0]] = _line(th0, REACH, 1.0)
			if t >= SET * tm:
				set_phase("warn")
		"warn":
			boss.spines[tents[0]] = _line(th0, REACH, 1.0)
			if t >= WARN * tm:
				set_phase("swing")
				boss.emit(Ev.SWING, boss.spines[tents[0]][boss.N - 1])
		"swing":
			var k := minf(1.0, t / TIME)
			th = lerpf(th0, th1, k * k * (3.0 - 2.0 * k) * 0.35 + k * 0.65)
			boss.spines[tents[0]] = _line(th, REACH, 1.0 - smoothstep(0.0, 0.8, k), LATE * whip(k))
			if k >= 1.0:
				set_phase("hold")
		"hold":
			if t >= HOLD:
				boss.finish_attack()


## 쓸고 지나갈 범위 (판정 마디 ~ 끝, 굵기 포함). 위치가 고정되면 한 번만 계산한다
func _sector() -> PackedVector2Array:
	var root: Vector2 = boss.ROOTS[tents[0]]
	var n: int = boss.N
	var r0 := REACH * float(hit_from) / (n - 1)
	var r1: float = REACH + boss.width_at(n - 1) * 0.5 + 10.0
	var pts := PackedVector2Array()
	for q in 21:
		pts.append(root + Vector2.from_angle(lerpf(th0, th1, q / 20.0)) * r1)
	for q in 21:
		pts.append(root + Vector2.from_angle(lerpf(th1, th0, q / 20.0)) * r0)
	return pts


func _track(ppos: Vector2) -> void:
	aim_at(ppos)
	_area = _sector()


func _harmful() -> bool:
	return phase == "swing"


func _clashable() -> bool:
	return phase == "set" or phase == "warn" or phase == "swing"


## 쓸고 가는 방향으로 밀려난다 (살짝 위로)
func _push(_i: int, _ppos: Vector2) -> Vector2:
	var tangent := Vector2(-sin(th), cos(th)) * signf(th1 - th0)
	return (tangent + Vector2(0, -0.5)).normalized()


func melee_warning() -> bool:
	return phase == "set" or phase == "warn"


func draw() -> void:
	if queued() or not (phase == "set" or phase == "warn"):   # 연타 대기 중인 타는 예고를 그리지 않는다 (다음 타만). 준비 동작(prep) 중엔 경고 없음
		return
	var c: CanvasItem = boss.ink
	var level := _warn_level(1 if phase == "set" else 2)
	var area := _area if not _area.is_empty() else _sector()
	MeleeWarn.zone(c, area, level, boss.t)
	var root: Vector2 = boss.ROOTS[tents[0]]
	MeleeWarn.limb(c, boss.arm_path(tents[0]), level, boss.t)
	MeleeWarn.arc_trace(c, root, arrow_r, th0, th1, trace_t / MeleeWarn.TRACE_TIME)
	MeleeWarn.tag(c, root + Vector2.from_angle((th0 + th1) * 0.5) * REACH * 0.6, level, boss.t, order)
