extends "res://scripts/attacks/attack.gd"
## 조준 광선 (강철 새, 패리 불가 = 보라): 한쪽 날개의 포신이 한 점에 모이고, 조준선이 플레이어를 따라오다가
## 멈춰 깜박인 뒤 그 방향으로 굵은 광선을 곧게 쏜다. 멈춘 줄을 벗어나거나 돌진으로 뚫는다.
## 두 날개가 번갈아 잇는다 (동시에 나오는 일은 없다). 쏘는 순간 쉬던 날개가 금색 탄을 겨눠, 피한 자리를 다시 묻는다.

const TRACK := 0.62
const TRACK_NEXT := 0.4              # 이어받는 줄기의 조준
const LOCK := 0.42
const LOCK_NEXT := 0.36
const FIRE := 0.42
const GOLD_SPEED := 420.0
const HALF := 32.0
const NODE := Vector2(560, 330)      # 광선이 모이는 점 (몸 기준, 오른쪽 날개)
const C_CORE := Color("dba9f6")      # 공용 팔레트 VIOLET[5]

var side := 1
var left := 1
var track := TRACK
var lock := LOCK
var th := 0.0


func _init(s: int, count := 1) -> void:
	kind = "bird_cut"
	phase = "track"
	side = s
	left = count


func strand_width() -> float:
	return HALF * 2.0


func node() -> Vector2:
	return boss.at + Vector2(NODE.x * (-1.0 if side == 0 else 1.0), NODE.y)


func step(_dt: float, ppos: Vector2) -> void:
	var charge := track + lock
	var rest_gun := (1 - side) * 7 + 5       # 쉬는 날개에서 금색 탄을 쏠 포구
	match phase:
		"track":
			boss.settle()
			th = (ppos - node()).angle()
			_charge(charge - t, charge)
			if t >= track:
				set_phase("lock")
		"lock":                              # 여기서부터 방향은 바뀌지 않는다
			_charge(lock - t, charge)
			boss.arm(rest_gun, lock - t, 0.35)
			if t >= lock:
				dodged = false
				for g in 7:
					boss.fired(side * 7 + g, 0.3)
				boss.emit(Ev.BEAM, node())
				var o: Vector2 = boss.cannon_origin(rest_gun)
				boss.shots.spawn(o, (ppos - o).normalized() * GOLD_SPEED * boss.bolt_mult(), 8.0)
				boss.emit(Ev.BOLT, o)
				boss.fired(rest_gun)
				set_phase("fire")
		"fire":
			if t >= FIRE:
				boss.cool[side] = 0.7
				left -= 1
				if left <= 0:
					boss.release()
					boss.finish_attack()
				else:
					side = 1 - side
					track = TRACK_NEXT
					lock = LOCK_NEXT
					dodged = false
					set_phase("track")


func _charge(until: float, span: float) -> void:
	boss.pose_want = [0.4, -0.35] if side == 0 else [-0.35, 0.4]
	for g in 7:
		boss.arm(side * 7 + g, until, span)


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
	if phase != "fire" or dodged:
		return Vector2.ZERO
	var dir := Vector2.from_angle(th)
	var rel := p - node()
	if rel.dot(dir) < -HALF or absf(rel.cross(dir)) > HALF + r:
		return Vector2.ZERO
	return dir.orthogonal() * (1.0 if dir.orthogonal().dot(rel) >= 0.0 else -1.0)


func draw() -> void:
	if dodged:
		return
	var c: CanvasItem = boss.ink
	var n := node()
	var k := 1.0
	if phase == "track":
		k = clampf(t / track, 0.0, 1.0)
	for g in 7:                              # 포신들에서 한 점으로 모이는 가는 빛
		var o: Vector2 = boss.cannon_origin(side * 7 + g)
		CombatArt.DotFx.line(c, o, o.lerp(n, k), Color(C_CORE, 0.25 + 0.4 * k), 1.0, 0.0)
	var e := end_at(th)
	match phase:
		"track":
			CombatArt.DotFx.line(c, n, e, Color(C_CORE, 0.3 + 0.3 * k), 1.0, 0.0)
			CombatArt.node(c, n, HALF * (0.4 + 0.6 * k))
		"lock":                              # 멈췄다: 실제 폭의 두 가장자리가 가운데로 모이며 깜박인다
			var q := clampf(t / lock, 0.0, 1.0)
			var on := 0.95 if fmod(t, 0.12) < 0.07 else 0.45
			var w := Vector2.from_angle(th).orthogonal() * HALF * (1.0 - 0.8 * q)
			CombatArt.DotFx.line(c, n + w, e + w, Color(C_CORE, on), 1.0, 0.0)
			CombatArt.DotFx.line(c, n - w, e - w, Color(C_CORE, on), 1.0, 0.0)
			CombatArt.node(c, n, HALF * (1.0 + 0.7 * q))
		"fire":
			var fade := 1.0 - smoothstep(0.7, 1.0, t / FIRE)
			CombatArt.beam(c, n, e, HALF * 2.0 * maxf(fade, 0.25))
			CombatArt.node(c, n, HALF * 1.8 * maxf(fade, 0.4))
			CombatArt.node(c, e, HALF * 2.4 * maxf(fade, 0.4))
