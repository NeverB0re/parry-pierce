extends "res://scripts/attacks/attack.gd"
const Projectiles := preload("res://scripts/projectiles.gd")
## 교차 광선 (강철 새의 보라 시그니처, 패리 불가): 두 날개의 포신이 저마다 한 점에 모여 굵은 광선이 되고,
## 양쪽 바깥 아래에서 동시에 화면을 쓸어 올린다. 두 줄기는 언제나 새의 한가운데 선에서 만난다
## → 가운데에서 기다리면 겹치는 순간 돌진 한 번으로 둘을 지나고, 옆에 있으면 한 줄기씩 두 번 뚫어야 한다.
## 2페이즈는 쓸어 올린 뒤 그대로 되짚어 내려온다. 한 공격이 보라 두 줄기를 쓰는 예외는 docs/RULES.md 9장.

const MeleeWarn := preload("res://scripts/melee_warn.gd")
const WIND := 1.05
const SWEEP := 2.1
const BACK_WAIT := 0.35              # 되짚어 내려오기 전에 위에서 멈춘 시간 (템포 압축)
const FROM := PI * 0.5 + 0.9         # 왼쪽 줄기의 시작 (바깥 아래). 오른쪽은 거울상
const TO := -0.42                    # 끝 (안쪽, 수평보다 조금 위)
const HALF := 26.0
const NODE := Vector2(560, 330)      # 광선이 모이는 점 (몸 기준)
const TWIN := 90.0                   # 겹치는 자리: 이만큼 더 가까운 줄기까지 한 번의 회피로 지난다
const GOLD_AT := [0.85]              # 쓸기 마무리 시점 한 번만 금색 탄 (보라 회피에 집중)
const GOLD_SPEED := 400.0
const C_CORE := Color("dba9f6")      # 공용 팔레트 VIOLET[5]

var passes := 1
var pass_i := 0
var th := FROM                       # 왼쪽 줄기의 각도
var prev := FROM
var golds := 0
var gone: Array[int] = []            # 이번 쓸기에서 이미 지나친 줄기


func _init(count := 1) -> void:
	kind = "bird_cross"
	phase = "wind"
	passes = count


func strand_width() -> float:
	return HALF * 2.0


func node(s: int) -> Vector2:
	return boss.at + Vector2(NODE.x * (-1.0 if s == 0 else 1.0), NODE.y)


func ang(s: int, a: float) -> float:
	return a if s == 0 else PI - a


## 두 줄기가 만나는 점. 아래로 벌어져 아직 만나지 않으면 INF
func meet() -> Vector2:
	if cos(th) < 0.05:
		return Vector2.INF
	return Vector2(boss.at.x, node(0).y + tan(th) * NODE.x)


func step(_dt: float, ppos: Vector2) -> void:
	boss.settle()
	match phase:
		"wind":
			boss.pose_want = [0.34, 0.34]        # 두 날개를 내려 바깥 아래를 겨눈다
			boss.fold_want = [0.0, 0.0]
			for c in 14:
				boss.arm(c, WIND - t, WIND)
			if t >= WIND:
				for c in 14:
					boss.fired(c, 0.3)
				boss.emit(Ev.BEAM, node(0))
				boss.emit(Ev.BEAM, node(1))
				set_phase("sweep")
		"sweep":
			var k := minf(1.0, t / SWEEP)
			prev = th
			var a := FROM if pass_i % 2 == 0 else TO
			var b := TO if pass_i % 2 == 0 else FROM
			th = lerpf(a, b, spin_up(k, 0.45))
			var lift := lerpf(0.34, -0.42, k if pass_i % 2 == 0 else 1.0 - k)
			boss.pose_want = [lift, lift]        # 줄기를 따라 날개가 치켜 오른다
			_golds(k, ppos)
			if k >= 1.0:
				pass_i += 1
				if pass_i >= passes:
					boss.cool = [0.7, 0.7] as Array[float]
					boss.release()
					boss.finish_attack()
				else:
					set_phase("turn")
		"turn":                                  # 위에서 가늘게 숨을 고르고 되짚는다
			prev = th
			if t >= BACK_WAIT:
				gone.clear()
				dodged = false
				golds = 0
				boss.emit(Ev.BEAM, node(0))
				set_phase("sweep")


func _golds(k: float, ppos: Vector2) -> void:
	if golds >= GOLD_AT.size():
		return
	var guns: Array[int] = boss.live_shoulders()
	if guns.is_empty():
		guns = [0, 7]
	var left: float = GOLD_AT[golds] * SWEEP - t
	for c in guns:
		boss.arm(c, left, 0.4)
	if k < GOLD_AT[golds]:
		return
	golds += 1
	for c in guns:
		var o: Vector2 = boss.cannon_origin(c)
		boss.shots.spawn(o, (ppos - o).normalized() * GOLD_SPEED * boss.bolt_mult(), 8.0)
		boss.emit(Ev.BOLT, o)
		boss.fired(c, 0.6)


func unparry_point(ppos: Vector2) -> Vector2:
	return node(0 if ppos.x < boss.at.x else 1)


func end_at(o: Vector2, a: float) -> Vector2:
	var w: float = boss.arena_half() if boss != null else 1450.0
	var d := Vector2.from_angle(a)
	var k := 4000.0
	if absf(d.x) > 0.001:
		k = minf(k, ((w if d.x > 0.0 else -w) - o.x) / d.x)
	if absf(d.y) > 0.001:
		k = minf(k, ((0.0 if d.y > 0.0 else -3080.0) - o.y) / d.y)
	return o + d * maxf(k, 0.0)


func strand_hit(s: int, p: Vector2, r: float) -> bool:
	if phase != "sweep" or gone.has(s):
		return false
	var rel := p - node(s)
	var w := asin(clampf((HALF + r) / maxf(rel.length(), 1.0), 0.0, 1.0))
	return absf(angle_difference(ang(s, (prev + th) * 0.5), rel.angle())) <= absf(th - prev) * 0.5 + w


func beam_hit(p: Vector2, r: float) -> Vector2:
	var out := Vector2.ZERO
	for s in 2:
		if strand_hit(s, p, r):
			var turning := signf(ang(s, th) - ang(s, prev))
			out += Vector2.from_angle(ang(s, th) + (turning if turning != 0.0 else 1.0) * PI * 0.5)
	if out != Vector2.ZERO:
		return out.normalized()
	return Vector2.UP if strand_hit(0, p, r) or strand_hit(1, p, r) else Vector2.ZERO


## 겹치는 자리에서 회피했으면 두 줄기를 함께 지난 것이다
func mark_dodged(p: Vector2, r: float) -> void:
	var hit: Array[int] = []
	for s in 2:
		if strand_hit(s, p, r + TWIN):
			hit.append(s)
	gone.append_array(hit)
	dodged = gone.size() >= 2


func draw() -> void:
	var c: CanvasItem = boss.ink
	var k := clampf(t / WIND, 0.0, 1.0) if phase == "wind" else 1.0
	for s in 2:
		if gone.has(s):
			continue
		var n := node(s)
		for g in 7:                              # 포신들에서 한 점으로 모이는 가는 빛
			var o: Vector2 = boss.cannon_origin(s * 7 + g)
			CombatArt.DotFx.line(c, o, o.lerp(n, k), Color(C_CORE, 0.25 + 0.4 * k), 1.0, 0.0)
		var a := ang(s, th)
		if phase == "wind":
			var blink := 0.65 + 0.35 * sin(boss.t * 24.0)
			CombatArt.DotFx.line(c, n, end_at(n, a), Color(C_CORE, 0.32 + 0.55 * k * blink), 1.0 + k, 0.0)
			MeleeWarn.arc_trace(c, n, 760.0, ang(s, FROM), ang(s, TO), t / MeleeWarn.TRACE_TIME)
			CombatArt.node(c, n, HALF * (0.5 + k))
		elif phase == "turn":
			var blink := 0.55 + 0.45 * sin(boss.t * 30.0)
			CombatArt.DotFx.line(c, n, end_at(n, a), Color(C_CORE, 0.5 + 0.4 * blink), 2.0, 0.0)
			CombatArt.node(c, n, HALF * 1.2)
		else:
			var e := end_at(n, a)
			CombatArt.beam(c, n, e, HALF * 2.0)
			CombatArt.node(c, n, HALF * 1.6)
			CombatArt.node(c, e, HALF * 1.8)
	if phase == "sweep" and gone.is_empty():     # 겹치는 자리 = 한 번에 지날 자리
		var x := meet()
		if x != Vector2.INF and x.y < 0.0 and x.y > -3080.0:
			CombatArt.node(c, x, HALF * (2.3 + 0.25 * sin(boss.t * 26.0)))
