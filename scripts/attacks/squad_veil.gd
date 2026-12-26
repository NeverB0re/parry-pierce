extends "res://scripts/attacks/attack.gd"
## 결계 편대 (모함, 보라 = 패리 불가): 겉보기는 넓은 빛무리, 판정은 가는 심줄. 퍼펙트 회피로 뚫으면 그 줄기를 빨아들여 사라진다(완전 동조) → 동조 일격으로 드론을 친다.
## 모드 — 편대 패턴 둘 + 편대장 패턴 하나
##   net   : 플레이어 밖에서 셋이 삼각형 그물을 먼저 완성하고(엮이는 예고선, 무해) 그물째 플레이어를 따라가며 조여 든다 (빠져나가려면 선을 뚫어야 한다).
##           둘만 남으면 둘 사이 한 줄, 하나면 그 기체의 한 줄이 플레이어를 가로질러 쓸고 지나간다.
##   cross : 한 기씩 차례로 플레이어를 겨눠(따라오는 가는 예고선) 멈춘 뒤, 플레이어 자리를 꿰뚫는 보라 창을 쏜다. 다음 기체는 앞 기체가 멈출 때 겨누기 시작
##   pulse : 편대장이 한 자리에 다가서서 멈춘 채, 그 자리에서 보라 고리 파동을 두 번 터뜨린다 (여러 곳에서 몰려오지 않게, v0.108). 혼자 남으면 세 번, 조금 더 촘촘히
##   (그물은 두 기 이상일 때만 — 한 기로는 줄을 잇지 못한다. carrier.squad_modes)
## boss 에 필요한 것: squad_alive(s), squad_center(s), leader_of(s), want_drone, upper_dir, hold_drone, drone_pos, set_drone_glow, aim_drone, seg_closest, emit

const FORM := 1.2                    # net: 그물을 엮는 시간 (예고)
const ACTIVE := 3.0                  # net: 조여 드는 시간 (판정)
const FADE := 0.3
const R0 := 860.0
const R1 := 60.0
const SPIN := 0.4
const FORM_FOLLOW := 3.0             # net: 엮는 동안 가운데가 플레이어를 뒤따르는 빠르기
const FOLLOW := 2.2                  # net: 그물 가운데가 플레이어를 따라가는 빠르기
const SWEEP := 760.0
const LINE_HALF := 900.0
const HALF := 14.0                   # 판정 반폭
const CROSS_STAND := 760.0
const CROSS_FAN := 32.0              # 기체끼리 플레이어 둘레로 이만큼(도)씩 벌려 선다
const CROSS_AIM := 0.8
const CROSS_LOCK := 0.25
const CROSS_FIRE := 0.35
const CROSS_LEN := 1700.0
const PULSE_STAND := 660.0
const PULSE_WIND := 0.8
const PULSE_GAP := 1.3
const PULSE_SPEED := 470.0
const PULSE_MAX := 1500.0
const V := CombatArt.P.VIOLET
const POP := 0.22                    # 켜지는 순간 번쩍이는 시간

var squad := 0
var mode := "net"
var c := Vector2.ZERO
var a0 := 0.0
var spin := SPIN
var dodged_edges: Array[int] = []
var ring: Array = []                # net: 기체가 그물에 앉는 순서
var lances: Array = []               # cross: {i, phase, t, from, to, dodged}
var pulses: Array = []               # pulse: {o, t0, dodged}
var pulse_n := 0
var pulse_at := Vector2.INF          # pulse: 편대장이 멈춰 서서 고리를 터뜨리는 자리 (한 번 정하면 그대로)
var pulse_max := 2                   # pulse: 터뜨릴 횟수 (편대장 혼자면 3)
var pulse_gap := PULSE_GAP


func _init(s: int, m := "net") -> void:
	kind = "squad_veil"
	phase = "form"
	squad = s
	mode = m
	spin = SPIN * (1.0 if randf() < 0.5 else -1.0)


func step(dt: float, ppos: Vector2) -> void:
	match mode:
		"net":
			_net(dt, ppos)
		"cross":
			_cross(dt, ppos)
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


## 살아 있는 기체를 그물에 앉는 순서로 (자리 잡으며 서로 가로지르지 않게, 시작할 때 플레이어에서 본 방향 순서로 한 번 정한다)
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
	if phase == "form":                                   # 그물을 엮는 동안은 플레이어를 뒤따른다 (밖에서 에워싼다)
		c = c.lerp(ppos, 1.0 - exp(-FORM_FOLLOW * dt)) if t > 0.1 else ppos
	elif phase == "fire":                                 # 조여 드는 동안도 그물째 플레이어를 따라간다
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


# ── cross ──────────────────────────────────────────────
func _cross(dt: float, ppos: Vector2) -> void:
	if lances.is_empty():
		var order: Array = boss.squad_alive(squad).duplicate()
		var slots: Dictionary = boss.fan_slots(order, ppos)
		order.reverse()
		for i in order:
			lances.append({"i": i, "slot": slots[i], "phase": "wait", "t": 0.0, "dodged": false})
		if lances.is_empty():
			boss.finish_attack()
			return
		lances[0]["phase"] = "aim"
	var live := 0
	for k in lances.size():
		var l: Dictionary = lances[k]
		var i: int = l["i"]
		if l["phase"] == "done":
			continue
		if not boss.part_alive(i) and l["phase"] != "fire":
			l["phase"] = "done"
			continue
		live += 1
		l["t"] = float(l["t"]) + dt
		var tt: float = l["t"]
		match l["phase"]:
			"aim":                                            # 플레이어 둘레 자리에서 플레이어를 겨눈다 (따라온다)
				var d: Vector2 = boss.fan_dir(squad, l["slot"], CROSS_FAN, ppos)
				boss.stand_drone(i, ppos + d * CROSS_STAND, ppos, CROSS_STAND)
				l["from"] = boss.drone_pos(i)
				l["to"] = Vector2(l["from"]) + (ppos - Vector2(l["from"])).normalized() * CROSS_LEN
				boss.aim_drone(i, (ppos - boss.drone_pos(i)).angle())
				boss.set_drone_glow(i, minf(1.0, tt / CROSS_AIM))
				if tt >= CROSS_AIM:
					l["phase"] = "lock"
					l["t"] = 0.0
			"lock":
				boss.hold_drone(i, l["from"])
				if tt >= CROSS_LOCK:
					l["phase"] = "fire"
					l["t"] = 0.0
					boss.emit(Ev.BEAM, l["from"])
			"fire":
				if boss.part_alive(i):
					boss.hold_drone(i, l["from"])
				if tt >= CROSS_FIRE:
					l["phase"] = "done"
		if k + 1 < lances.size() and lances[k + 1]["phase"] == "wait" and (l["phase"] == "lock" or l["phase"] == "fire" or l["phase"] == "done"):
			lances[k + 1]["phase"] = "aim"
			lances[k + 1]["t"] = 0.0
	if live == 0:
		boss.finish_attack()


# ── pulse ──────────────────────────────────────────────
func _pulse(ppos: Vector2) -> void:
	var l: int = boss.leader_of(squad)
	if pulse_at == Vector2.INF and boss.squad_solo(squad):
		pulse_max = 3
		pulse_gap = PULSE_GAP * 0.8
	if boss.part_alive(l):
		if pulse_n < pulse_max:                                  # 고리를 다 낼 때까지 잡은 자리에 멈춰 있다가 대형으로 돌아간다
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
## 지금 살아 있는 보라 줄기들: [{"a", "b"} 선분] 또는 [{"o", "r"} 고리] 와 식별 번호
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
			for k in lances.size():
				var l: Dictionary = lances[k]
				if l["phase"] != "fire" or l["dodged"]:
					continue
				var q: Vector2 = boss.seg_closest(p, l["from"], l["to"])
				if q.distance_to(p) < HALF + 4.0 + r:
					var n: Vector2 = (Vector2(l["to"]) - Vector2(l["from"])).normalized().orthogonal()
					return {"k": k, "push": n if n.dot(p - q) >= 0.0 else -n}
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
			for l in lances:
				if l["phase"] == "aim" or l["phase"] == "lock" or l["phase"] == "fire":
					return l["from"]
		"pulse":
			var l: int = boss.leader_of(squad)
			return boss.drone_pos(l) if boss.part_alive(l) else Vector2.INF
	return Vector2.INF


# ── 그리기 ─────────────────────────────────────────────
## 예고와 발사는 굵기와 밝기가 겹치지 않는다: 예고 = 1도트 어두운 보라 실선, 발사 = 하얀 심의 굵은 줄기 + 양끝 불빛

## 예고선. hot = 곧 쏜다 (빠르게 깜빡인다)
func _thin(cv: CanvasItem, a: Vector2, b: Vector2, hot: bool) -> void:
	CombatArt.DotFx.line(cv, a, b, V[4 if hot and sin(boss.t * 50.0) > 0.0 else 3], 1.0, 0.0)


## 켜진 광선. age = 켜진 지 몇 초, k = 1 → 0 으로 사그라든다. 켜지는 순간 크게 번쩍인다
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
			if phase == "form":                                 # 그물을 엮는다: 기체에서 다음 기체 쪽으로 가는 선이 자란다 (무해)
				var kk := clampf(t / FORM, 0.0, 1.0)
				for e in es: _thin(cv, e[0], Vector2(e[0]).lerp(e[1], kk), t > FORM - 0.3)
				return
			var a := 1.0 if phase == "fire" else 1.0 - clampf(t / FADE, 0.0, 1.0)
			for k in es.size():
				if not dodged_edges.has(k):
					_line(cv, es[k][0], es[k][1], t if phase == "fire" else POP, a)
		"cross":
			for l in lances:
				if not l.has("from") or l["dodged"]:
					continue
				match l["phase"]:
					"aim", "lock":                                # 겨누는 가는 선 (따라온다), 멈추면 빠르게 깜빡인다
						_thin(cv, l["from"], l["to"], l["phase"] == "lock")
					"fire":
						_line(cv, l["from"], l["to"], l["t"], 1.0)
		"pulse":
			var l: int = boss.leader_of(squad)
			if boss.part_alive(l) and pulse_n < 2:              # 모으는 고리
				var next_at := PULSE_WIND + pulse_n * PULSE_GAP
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
