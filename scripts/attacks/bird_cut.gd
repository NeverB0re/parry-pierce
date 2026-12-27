extends "res://scripts/attacks/attack.gd"
## 절단 광선 (강철 새, 패리 불가 = 보라): 한쪽 날개의 포신이 한 점에 모여 굵은 광선이 되고, 플레이어가 있던 자리를 비스듬히 베고 지나간다.
## 돌진으로 뚫는다. 끝나면 다른 날개가 곧바로 이어받는다 (두 줄기가 동시에 나오는 일은 없다).
## 베는 동안 쉬는 날개가 금색 탄을 두 발 겨눠 쏜다: 뚫을 때와 튕길 때를 함께 본다.

const MeleeWarn := preload("res://scripts/melee_warn.gd")
const WIND := 1.0
const WIND_NEXT := 0.8
const SWEEP := 1.2
const GOLD_AT := [0.25, 0.7]         # 베는 동안 쉬는 날개가 쏘는 때 (비율)
const GOLD_SPEED := 400.0
const ARC := 0.56                     # 플레이어 방향에서 양옆으로 이만큼 (라디안)
const HALF := 20.0
const NODE := Vector2(560, 330)      # 광선이 모이는 점 (몸 기준, 오른쪽 날개)
const C_CORE := Color("dba9f6")      # 공용 팔레트 VIOLET[5]

var side := 1
var left := 1
var wind := WIND                     # 이번 예고의 길이: 이어받는 줄기는 짧다
var golds := 0
var from := 0.0
var to := 0.0
var th := 0.0
var prev := 0.0


func _init(s: int, count := 1) -> void:
	kind = "bird_cut"
	phase = "aim"
	side = s
	left = count


func node() -> Vector2:
	return boss.at + Vector2(NODE.x * (-1.0 if side == 0 else 1.0), NODE.y)


func step(_dt: float, ppos: Vector2) -> void:
	match phase:
		"aim":                               # 베는 길은 예고를 시작할 때 정해지고 바뀌지 않는다
			var a := (ppos - node()).angle()
			var dir := 1.0 if side == 0 else -1.0    # 날개 바깥 아래에서 안쪽으로
			from = a + ARC * dir
			to = a - ARC * dir
			th = from
			prev = from
			dodged = false
			golds = 0
			boss.settle()
			set_phase("wind")
		"wind":
			boss.pose_want = [0.4, -0.35] if side == 0 else [-0.35, 0.4]
			for g in 7:
				boss.set_glow(side * 7 + g, minf(1.0, t / wind))
			if t >= wind:
				set_phase("sweep")
				boss.emit(Ev.BEAM, node())
				boss.kick_back(side, 2.0)
		"sweep":
			var k := minf(1.0, t / SWEEP)
			prev = th
			th = lerpf(from, to, spin_up(k, 0.4))
			if golds < GOLD_AT.size() and k >= GOLD_AT[golds]:
				var o: Vector2 = boss.cannon_origin((1 - side) * 7 + 5)
				boss.shots.spawn(o, (ppos - o).normalized() * GOLD_SPEED * boss.bolt_mult(), 8.0)
				boss.emit(Ev.BOLT, o)
				boss.kick_back(1 - side)
				golds += 1
			if k >= 1.0:
				for g in 7:
					boss.set_glow(side * 7 + g, 0.0)
				boss.cool[side] = 0.7
				left -= 1
				if left <= 0:
					boss.release()
					boss.finish_attack()
				else:
					side = 1 - side
					wind = WIND_NEXT
					set_phase("aim")


func unparry_point(_ppos: Vector2) -> Vector2:
	return node()


func end_at(a: float) -> Vector2:
	var o := node()
	var d := Vector2.from_angle(a)
	var k := 4000.0
	if absf(d.x) > 0.001:
		k = minf(k, ((1150.0 if d.x > 0.0 else -1150.0) - o.x) / d.x)
	if absf(d.y) > 0.001:
		k = minf(k, ((0.0 if d.y > 0.0 else -3080.0) - o.y) / d.y)
	return o + d * maxf(k, 0.0)


func beam_hit(p: Vector2, r: float) -> Vector2:
	if phase != "sweep" or dodged:
		return Vector2.ZERO
	var rel := p - node()
	var w := (HALF + r) / maxf(rel.length(), 1.0)
	var mid := (prev + th) * 0.5
	if absf(angle_difference(mid, rel.angle())) > absf(th - prev) * 0.5 + w:
		return Vector2.ZERO
	return Vector2.from_angle(th + signf(to - from) * PI * 0.5)


func draw() -> void:
	if dodged or phase == "aim":
		return
	var c: CanvasItem = boss.ink
	var n := node()
	var k := clampf(t / wind, 0.0, 1.0) if phase == "wind" else 1.0
	for g in 7:                              # 포신들에서 한 점으로 모이는 가는 빛
		var o: Vector2 = boss.cannon_origin(side * 7 + g)
		CombatArt.DotFx.line(c, o, o.lerp(n, k), Color(C_CORE, 0.25 + 0.4 * k), 1.0, 0.0)
	if phase == "wind":
		var blink := 0.65 + 0.35 * sin(boss.t * 24.0)
		CombatArt.DotFx.line(c, n, end_at(from), Color(C_CORE, 0.32 + 0.55 * k * blink), 1.0 + k, 0.0)
		MeleeWarn.arc_trace(c, n, 700.0, from, to, t / MeleeWarn.TRACE_TIME)
		CombatArt.node(c, n, HALF * (0.5 + k))
		return
	var e := end_at(th)
	CombatArt.beam(c, n, e, HALF * 2.0)
	CombatArt.node(c, n, HALF * 1.7)
	CombatArt.node(c, e, HALF * 2.2)
