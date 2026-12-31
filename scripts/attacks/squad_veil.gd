extends "res://scripts/attacks/attack.gd"
## 결계 편대 (모함, 보라 = 패리 불가):
## 퍼펙트 회피로 뚫으면 그 줄기/탄을 빨아들여 완전 동조(광선·고리) 또는 일반 동조(보라탄)를 얻는다.
## 모드 — 편대 패턴 셋 + 편대장 패턴 하나 (v0.246)
##   net   : 삼각 그물 조이기
##   cross : 3박자 저격 보라 광선 (PurpleSnipe 동일 리듬: 기체들이 순차 1~3발, 3박 +0.10초 유예)
##   swarm : 보라 유도탄 포위 산개 (2파: 편대 기체들이 넓게 펼쳐 부채꼴로 보라 유도탄 사격)
##   pulse : 편대장 고리 파동 (1막 2회, 2막 결승·단독 시 3회 + 보라 유도탄 연동)

const PurpleSnipe := preload("res://scripts/attacks/purple_snipe.gd")
const FORM := 1.2                    # net: 그물을 엮는 시간 (예고)
const ACTIVE := 3.0                  # net: 조여 드는 시간 (판정)
const FADE := 0.3
const R0 := 860.0
const R1 := 60.0
const SPIN := 0.4
const FORM_FOLLOW := 3.0
const FOLLOW := 2.2
const SWEEP := 760.0
const LINE_HALF := 900.0
const HALF := 14.0                   # net 판정 반폭
const CROSS_STAND := 760.0
const CROSS_FAN := 36.0
const CROSS_HALF := 28.0             # 3박자 저격 광선 반폭 (흡수 가능)
const SWARM_STAND := 780.0           # 보라 유도탄 산개 거리
const SWARM_FAN := 52.0
const SWARM_WIND := 0.55             # 첫 파 준비
const SWARM_GAP := 0.95              # 2파 간격
const SWARM_WAVES := 2
const SWARM_SPEED := 355.0
const SWARM_STEER := 1.85
const SWARM_SPREAD := 0.44           # 기체당 좌우로 벌려 쏘는 각도 (초반에 넓게 퍼졌다 휘어든다)
const PULSE_STAND := 660.0
const PULSE_WIND := 0.8
const PULSE_GAP := 1.3
const PULSE_SPEED := 470.0
const PULSE_MAX := 1500.0
const V := CombatArt.P.VIOLET
const POP := 0.22

var squad := 0
var mode := "net"
var c := Vector2.ZERO
var a0 := 0.0
var spin := SPIN
var dodged_edges: Array[int] = []
var ring: Array = []
var lances: Array = []               # cross: {i, slot, phase, t, beat_t, warned, locked, th, from, dodged}
var lance_idx := 0
var ship := Vector2.ZERO
var swarm_wave := 0
var swarm_slots: Dictionary = {}
var swarm_done_t := -1.0
var pulses: Array = []
var pulse_n := 0
var pulse_at := Vector2.INF
var pulse_max := 2
var pulse_gap := PULSE_GAP


func _init(s: int, m := "net") -> void:
	kind = "squad_veil"
	phase = "form"
	squad = s
	mode = m
	spin = SPIN * (1.0 if randf() < 0.5 else -1.0)


func step(dt: float, ppos: Vector2) -> void:
	ship = ppos
	match mode:
		"net":
			_net(dt, ppos)
		"cross":
			_cross(dt, ppos)
		"swarm":
			_swarm(ppos)
		"pulse":
			_pulse(ppos)


# ── net ────────────────────────────────────────────────
func _k() -> float:
	if phase == "form":
		return 0.0
	if phase == "fire":
		var u := clampf(t / ACTIVE, 0.0, 1.0)
		return u * u * (3.0 - 2.0 * u)
	return 1.0


func _slot(n: int, k: int) -> Vector2:
	var f := _k()
	var rot := a0 + spin * (t if phase == "fire" else (ACTIVE if phase == "fade" else 0.0))
	if n >= 3:
		return c + Vector2.from_angle(rot + k * TAU / 3.0) * lerpf(R0, R1, f)
	var d := Vector2.from_angle(a0)
	var m := c + d * lerpf(SWEEP, -SWEEP, f)
	if n == 2:
		return m + d.orthogonal() * LINE_HALF * (0.75 if k == 0 else -0.75)
	return m


func _ring() -> Array:
	return ring.filter(func(i): return boss.part_alive(i))


func _net(dt: float, ppos: Vector2) -> void:
	if ring.is_empty():
		var now: Array = boss.squad_alive(squad)
		if not now.is_empty():
			var fan: Dictionary = boss.fan_slots(now, ppos)
			ring = now.duplicate()
			ring.sort_custom(func(x, y): return fan[x] < fan[y])
			a0 = (boss.drone_pos(ring[0]) - ppos).angle() if now.size() >= 3 else (boss.squad_center(squad) - ppos).angle()
	var ids := _ring()
	if ids.is_empty():
		boss.finish_attack()
		return
	if phase == "form":
		c = c.lerp(ppos, 1.0 - exp(-FORM_FOLLOW * dt)) if t > 0.1 else ppos
	elif phase == "fire":
		c = c.lerp(ppos, 1.0 - exp(-FOLLOW * dt))
	for k in ids.size():
		var p := _slot(ids.size(), k)
		if phase == "form":
			boss.want_drone(ids[k], p)
			boss.set_drone_glow(ids[k], minf(1.0, t / FORM))
		else:
			boss.hold_drone(ids[k], p)
		boss.aim_drone(ids[k], (c - boss.drone_pos(ids[k])).angle())
	match phase:
		"form":
			if t >= FORM:
				set_phase("fire")
				boss.emit(Ev.BEAM, c)
		"fire":
			if t >= ACTIVE:
				set_phase("fade")
		"fade":
			if t >= FADE:
				boss.finish_attack()


func _edges() -> Array:
	var ids := _ring()
	var out := []
	if ids.size() >= 3:
		for k in 3:
			out.append([boss.drone_pos(ids[k]), boss.drone_pos(ids[(k + 1) % 3])])
	elif ids.size() == 2:
		var a: Vector2 = boss.drone_pos(ids[0])
		var b: Vector2 = boss.drone_pos(ids[1])
		var d := (b - a).normalized()
		out.append([a - d * 400.0, b + d * 400.0])
	elif ids.size() == 1:
		var p: Vector2 = boss.drone_pos(ids[0])
		var d := Vector2.from_angle(a0).orthogonal()
		out.append([p - d * LINE_HALF, p + d * LINE_HALF])
	return out


# ── cross (3박자 저격 보라 광선) ──────────────────────────
func _cross(dt: float, ppos: Vector2) -> void:
	if lances.is_empty():
		var order: Array = boss.squad_alive(squad).duplicate()
		var slots: Dictionary = boss.fan_slots(order, ppos)
		order.reverse()                                       # 편대원 → 편대장 순서, 최대 2발로 타 편대 시그니처와 균형
		if order.size() > 2:
			order = [order[0], order[-1]]
		for i in order:
			lances.append({"i": i, "slot": slots[i], "phase": "wait", "t": 0.0, "beat_t": -1.0, "warned": false, "locked": false, "th": 0.0, "dodged": false})
		if lances.is_empty():
			boss.finish_attack()
			return
		lance_idx = 0
		lances[0]["phase"] = "track"
	# 대기 중인 기체들은 포위 위치에서 플레이어를 노려본다
	for k in range(lance_idx + 1, lances.size()):
		var wl: Dictionary = lances[k]
		var wi: int = wl["i"]
		if not boss.part_alive(wi):
			continue
		var wd: Vector2 = boss.fan_dir(squad, wl["slot"], CROSS_FAN, ppos)
		boss.stand_drone(wi, ppos + wd * CROSS_STAND, ppos, CROSS_STAND)
		boss.aim_drone(wi, (ppos - boss.drone_pos(wi)).angle())
	while lance_idx < lances.size():
		var l: Dictionary = lances[lance_idx]
		var i: int = l["i"]
		if not boss.part_alive(i) and l["phase"] != "fire":
			l["phase"] = "done"
			lance_idx += 1
			if lance_idx < lances.size():
				lances[lance_idx]["phase"] = "track"
				lances[lance_idx]["t"] = 0.0
			continue
		break
	if lance_idx >= lances.size():
		boss.finish_attack()
		return
	var cur: Dictionary = lances[lance_idx]
	var ci: int = cur["i"]
	cur["t"] = float(cur["t"]) + dt
	var tt: float = cur["t"]
	var track_len := PurpleSnipe.TRACK if lance_idx == 0 else PurpleSnipe.TRACK_NEXT
	if boss.part_alive(ci):
		var d: Vector2 = boss.fan_dir(squad, cur["slot"], CROSS_FAN, ppos)
		if cur["phase"] == "track":
			boss.stand_drone(ci, ppos + d * CROSS_STAND, ppos, CROSS_STAND)
			cur["from"] = boss.drone_pos(ci)
		else:
			if not cur.has("from"):
				cur["from"] = boss.drone_pos(ci)
			boss.hold_drone(ci, cur["from"])
	var from: Vector2 = cur.get("from", boss.drone_pos(ci))
	match cur["phase"]:
		"track":
			cur["th"] = (ppos - from).angle()
			if boss.part_alive(ci):
				boss.aim_drone(ci, cur["th"])
				boss.set_drone_glow(ci, clampf(tt / (track_len + PurpleSnipe.FIRE_AT), 0.0, 0.9))
			if tt >= track_len:
				cur["phase"] = "beats"
				cur["t"] = 0.0
				cur["beat_t"] = 0.0
				cur["warned"] = false
				boss.emit(Ev.SNIPER_WARN, from, {"purple": true})
		"beats":
			cur["beat_t"] = float(cur["beat_t"]) + boss.frame_dt
			var bt: float = cur["beat_t"]
			cur["th"] = (ppos - from).angle()
			if boss.part_alive(ci):
				boss.aim_drone(ci, cur["th"])
				boss.set_drone_glow(ci, clampf((track_len + bt) / (track_len + PurpleSnipe.FIRE_AT), 0.0, 1.0))
			if not cur["warned"] and bt >= PurpleSnipe.BEAT:
				cur["warned"] = true
				boss.emit(Ev.SNIPER_WARN, from, {"beat": 2, "purple": true})
			if bt >= PurpleSnipe.FIRE_AT:
				cur["phase"] = "fire"
				cur["t"] = 0.0
				cur["dodged"] = false
				cur["locked"] = false
		"fire":
			if not cur["locked"] and not cur["dodged"]:
				cur["th"] = (ppos - from).angle()
				if boss.part_alive(ci):
					boss.aim_drone(ci, cur["th"])
				if tt >= PurpleSnipe.GRACE:
					cur["locked"] = true
					boss.emit(Ev.BEAM, from)
					if boss.part_alive(ci):
						boss.set_drone_glow(ci, 0.0)
			if tt >= PurpleSnipe.FIRE:
				cur["phase"] = "done"
				lance_idx += 1
				if lance_idx >= lances.size():
					boss.finish_attack()
				else:
					lances[lance_idx]["phase"] = "track"
					lances[lance_idx]["t"] = 0.0


# ── swarm (보라 유도탄 포위 산개 2파) ─────────────────────
func _swarm(ppos: Vector2) -> void:
	var alive: Array = boss.squad_alive(squad)
	if alive.is_empty():
		boss.finish_attack()
		return
	if swarm_slots.is_empty():
		swarm_slots = boss.fan_slots(alive, ppos)
	var next_at := SWARM_WIND + swarm_wave * SWARM_GAP
	for i in alive:
		var sl: float = float(swarm_slots.get(i, 0.0))
		var d: Vector2 = boss.fan_dir(squad, sl, SWARM_FAN, ppos)
		boss.stand_drone(i, ppos + d * SWARM_STAND, ppos, SWARM_STAND)
		boss.aim_drone(i, (ppos - boss.drone_pos(i)).angle())
		if swarm_wave < SWARM_WAVES:
			boss.set_drone_glow(i, clampf(1.0 - (next_at - t) / SWARM_WIND, 0.0, 1.0))
	if swarm_wave < SWARM_WAVES and t >= next_at:
		var spd: float = SWARM_SPEED * boss.bolt_mult()
		for i in alive:
			var o: Vector2 = boss.drone_pos(i)
			var base_a := (ppos - o).angle()
			# 기체당 좌우 대칭 2발씩 넓게 펴서 쏜 뒤 플레이어로 휘어들게 한다 (편대장은 중앙 쪽 각도 보강)
			for s: float in [-1.0, 1.0]:
				var ang: float = base_a + s * (SWARM_SPREAD + (0.14 if swarm_wave % 2 == 1 else 0.0))
				boss.shots.spawn(o, Vector2.from_angle(ang) * spd, 4.4, 0.0, 0.0, boss.shots.Kind.PURPLE, 0, 0.0, 0.0, SWARM_STEER)
			boss.set_drone_glow(i, 0.0)
			boss.emit(Ev.BOLT, o)
		swarm_wave += 1
		if swarm_wave >= SWARM_WAVES:
			swarm_done_t = t + 0.55
	if swarm_done_t > 0.0 and t >= swarm_done_t:
		boss.finish_attack()


# ── pulse ──────────────────────────────────────────────
func _pulse(ppos: Vector2) -> void:
	var l: int = boss.leader_of(squad)
	var solo: bool = boss.squad_solo(squad)
	if pulse_at == Vector2.INF and solo:
		pulse_max = 2                                         # 2막 결승도 깔끔한 2링으로 통일 (혼자 과도하게 길어지지 않게)
		pulse_gap = PULSE_GAP * 0.9
	if boss.part_alive(l):
		if pulse_n < pulse_max:
			if pulse_at == Vector2.INF:
				var d: Vector2 = boss.upper_dir(boss.drone_pos(l) - ppos)
				pulse_at = boss.stand_drone(l, ppos + d * PULSE_STAND, ppos, PULSE_STAND)
			boss.want_drone(l, pulse_at)
		boss.aim_drone(l, (ppos - boss.drone_pos(l)).angle())
		var next_at := PULSE_WIND + pulse_n * pulse_gap
		if pulse_n < pulse_max:
			boss.set_drone_glow(l, clampf(1.0 - (next_at - t) / PULSE_WIND, 0.0, 1.0))
			if t >= next_at:
				pulses.append({"o": pulse_at, "t0": t, "dodged": false})
				pulse_n += 1
				boss.emit(Ev.RING, pulse_at)
				# 2막 결승·편대장 단독: 첫 링에만 양옆 보라 유도탄 2발 연동 (과밀 방지)
				if solo and pulse_n == 1:
					var base_a := (ppos - pulse_at).angle()
					var spd: float = SWARM_SPEED * boss.bolt_mult()
					for s: float in [-1.0, 1.0]:
						boss.shots.spawn(pulse_at, Vector2.from_angle(base_a + s * 0.62) * spd, 4.2, 0.0, 0.0, boss.shots.Kind.PURPLE, 0, 0.0, 0.0, SWARM_STEER)
	elif pulses.is_empty():
		boss.finish_attack()
		return
	if pulses.size() >= pulse_max or not boss.part_alive(l):
		var done := true
		for p in pulses:
			done = done and (t - float(p["t0"])) * PULSE_SPEED > PULSE_MAX
		if done:
			boss.finish_attack()


# ── 판정 ───────────────────────────────────────────────
func _hit_at(p: Vector2, r: float) -> Dictionary:
	match mode:
		"net":
			if phase != "fire":
				return {}
			var es := _edges()
			for k in es.size():
				if dodged_edges.has(k):
					continue
				var q: Vector2 = boss.seg_closest(p, es[k][0], es[k][1])
				if q.distance_to(p) < HALF + r:
					var n: Vector2 = (es[k][1] - es[k][0]).normalized().orthogonal()
					return {"k": k, "push": n if n.dot(p - c) >= 0.0 else -n}
		"cross":
			if lance_idx < lances.size():
				var l: Dictionary = lances[lance_idx]
				if l["phase"] == "fire" and float(l["t"]) >= PurpleSnipe.GRACE and not l["dodged"]:
					var o: Vector2 = l.get("from", Vector2.ZERO)
					var dir := Vector2.from_angle(float(l["th"]))
					var rel := p - o
					if rel.dot(dir) >= -CROSS_HALF and absf(rel.cross(dir)) <= CROSS_HALF + r:
						return {"k": lance_idx, "push": dir.orthogonal() * (1.0 if dir.orthogonal().dot(rel) >= 0.0 else -1.0)}
		"pulse":
			for k in pulses.size():
				var pl: Dictionary = pulses[k]
				if pl["dodged"]:
					continue
				var rr := (t - float(pl["t0"])) * PULSE_SPEED
				var rel: Vector2 = p - Vector2(pl["o"])
				if rr <= PULSE_MAX and absf(rel.length() - rr) < HALF + 6.0 + r:
					return {"k": k, "push": rel.normalized() if rel.length() > 1.0 else Vector2.UP}
	return {}


func beam_hit(p: Vector2, r: float) -> Vector2:
	var h := _hit_at(p, r)
	return Vector2.ZERO if h.is_empty() else h["push"]


func in_beats() -> bool:
	return mode == "cross" and lance_idx < lances.size() and lances[lance_idx]["phase"] == "beats"


func mark_dodged(p: Vector2, r: float) -> void:
	var h := _hit_at(p, r)
	if h.is_empty():
		return
	var k: int = h["k"]
	match mode:
		"net":
			dodged_edges.append(k)
		"cross":
			lances[k]["dodged"] = true
		"pulse":
			pulses[k]["dodged"] = true


func unparry_point(ppos: Vector2) -> Vector2:
	match mode:
		"net":
			var best := Vector2.INF
			for e in _edges():
				var q: Vector2 = boss.seg_closest(ppos, e[0], e[1])
				if best == Vector2.INF or q.distance_to(ppos) < best.distance_to(ppos):
					best = q
			return best
		"cross":
			if lance_idx < lances.size():
				var l: Dictionary = lances[lance_idx]
				if l["phase"] in ["track", "beats", "fire"] and not l["dodged"]:
					return l.get("from", boss.drone_pos(int(l["i"])))
		"pulse":
			var l: int = boss.leader_of(squad)
			return boss.drone_pos(l) if boss.part_alive(l) else Vector2.INF
	return Vector2.INF


# ── 그리기 ─────────────────────────────────────────────
func _thin(cv: CanvasItem, a: Vector2, b: Vector2, hot: bool) -> void:
	CombatArt.DotFx.line(cv, a, b, V[4 if hot and sin(boss.t * 50.0) > 0.0 else 3], 1.0, 0.0)


func _line(cv: CanvasItem, a: Vector2, b: Vector2, age: float, k: float) -> void:
	var pop := maxf(0.0, 1.0 - age / POP)
	CombatArt.beam(cv, a, b, 28.0 + 26.0 * pop, k)
	CombatArt.node(cv, a, (24.0 + 26.0 * pop) * k)
	CombatArt.node(cv, b, (18.0 + 12.0 * pop) * k)


func draw() -> void:
	var cv: CanvasItem = boss.ink
	match mode:
		"net":
			var es := _edges()
			if phase == "form":
				var kk := clampf(t / FORM, 0.0, 1.0)
				for e in es: _thin(cv, e[0], Vector2(e[0]).lerp(e[1], kk), t > FORM - 0.3)
				return
			var a := 1.0 if phase == "fire" else 1.0 - clampf(t / FADE, 0.0, 1.0)
			for k in es.size():
				if not dodged_edges.has(k):
					_line(cv, es[k][0], es[k][1], t if phase == "fire" else POP, a)
		"cross":
			if lance_idx < lances.size():
				var l: Dictionary = lances[lance_idx]
				if l.has("from") and not l["dodged"]:
					var o: Vector2 = l["from"]
					var e := PurpleSnipe.arena_end(o, float(l["th"]))
					var tr := PurpleSnipe.TRACK if lance_idx == 0 else PurpleSnipe.TRACK_NEXT
					PurpleSnipe.draw_beam_phase(cv, o, e, l["phase"], float(l["t"]), tr, float(l["beat_t"]), ship - boss.position, CROSS_HALF)
		"pulse":
			var l: int = boss.leader_of(squad)
			if boss.part_alive(l) and pulse_n < pulse_max:
				var next_at := PULSE_WIND + pulse_n * pulse_gap
				var kk := clampf(1.0 - (next_at - t) / PULSE_WIND, 0.0, 1.0)
				CombatArt.DotFx.arc(cv, boss.drone_pos(l), 240.0 * (1.0 - kk) + 60.0, V[4 if next_at - t < 0.3 and sin(boss.t * 50.0) > 0.0 else 3], 1.0, 0.0, TAU, 0.0)
			for p in pulses:
				if p["dodged"]:
					continue
				var rr := (t - float(p["t0"])) * PULSE_SPEED
				if rr > PULSE_MAX:
					continue
				var fade := 1.0 - maxf(0.0, rr - PULSE_MAX * 0.8) / (PULSE_MAX * 0.2)
				var pop := maxf(0.0, 1.0 - (t - float(p["t0"])) / POP)
				if pop > 0.0: CombatArt.node(cv, p["o"], 90.0 * pop)
				CombatArt.arc(cv, p["o"], rr, 0.0, TAU, 96, 38.0 + 22.0 * pop, fade)
