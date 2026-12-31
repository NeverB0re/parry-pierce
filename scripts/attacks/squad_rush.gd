extends "res://scripts/attacks/attack.gd"
## 돌격 편대 (모함, 진홍 = 근접): 몸통째 들이받는다. 일반 돌진으로는 못 피한다 — 멈춰 겨눈 순간(warn)이나 들이받는 중에 차지 강습으로 요격한다.
## 모드 — 1막은 두 가지 시그니처에 집중, lance 는 2막 결승(및 편대장 단독) 전용 (v0.246)
##   line  : 한 방향에서 셋이 나란히 일렬로 늘어서서 동시에 돌진. 굵은 한 줄 통합 예고 + 대장기 자동 요격 조준.
##           대장기를 요격하면 편대 전체가 함께 튕겨 나가며 편대원 2기에도 소량 충격 피해.
##   chain : 세 방향(120° 포위)으로 둘러싼 뒤 1 → 2 → 3 순차 돌진 (연속 요격).
##   lance : 편대장이 굵은 몸통으로 왕복 관통 돌격 (2막 결승·편대장 단독 전용).

const MeleeWarn := preload("res://scripts/melee_warn.gd")
const R := CombatArt.P.BLOOD
const AIM := 0.45                    # 겨누며 자리 잡기(준비 동작)는 빠르게, 경고 없음
const WARN := 1.15                   # 멈춘 뒤 경고 (+0.35초 연장: 대응 여유 확보)
const AIM_FIRST := 0.6               # 첫 돌진(과 일렬 돌진) 준비 동작
const WARN_FIRST := 1.35             # 첫 돌진 경고 (+0.35초 연장)
const STRIKE := 0.3
const RECOVER := 0.3
const STAND := 660.0                 # 겨누는 자리 = 플레이어에서 이만큼
const REACH := 1100.0                # 들이받는 거리
const LINE_GAP := 165.0              # 일렬 동시 돌격 시 기체 간격 (굵은 한 줄로 뭉쳐 보인다)
const HALF := 46.0                   # 몸통 판정 반폭
const LANCE_STAND := 820.0
const LANCE_REACH := 1500.0
const LANCE_HALF := 80.0             # 편대장 몸통 판정 (굵다)
const AIM_BACK := 0.25               # lance: 되돌아 꿰뚫기 전 겨누기와 멈춤
const WARN_BACK := 0.85              # lance 되돌아 꿰뚫기 경고 연장
const READY_WAIT := 1.05             # chain: 뒤 기체가 멈춰 서서(경고를 띄우고) 기다리는 시간
const SURROUND_STAND := 700.0        # chain: 3방향 포위 거리
const PAST := 580.0                  # 플레이어를 지나 이만큼 더 달린다
const PAST_PIERCE := 900.0
const LOCK := 0.35                   # 돌진 이만큼 전에 줄이 굳는다
const HIT_AT := 0.2                  # 돌진을 시작해 플레이어에 닿기까지
const LEAD_MAX := 420.0              # 앞질러 겨누는 거리의 상한
const LEAD_SPEED := 900.0            # 플레이어 속도를 이보다 빠르게 보지 않는다
const LEAD_Y := 0.6                  # 위아래는 덜 앞질러 본다
const TURN := 7.0                    # 겨눈 곳이 플레이어를 따라가는 빠르기
const SLIP := 0.18                   # 멈춰 서며 미끄러지는 시간
const KNOCK := 340.0
const KNOCK_TIME := 0.42
const SKIRMISH_SPEED := 245.0        # 돌격 준비(aim) 중 요격기가 쏘는 견제 잔탄 빠르기 (STRAY 로 판정돼 돌진 대기를 막지 않음)
const SKIRMISH_SPREAD := 0.24

var squad := 0
var mode := "chain"
var runs: Array = []                 # 돌진 하나 = {i, phase, t, half, stand, reach, from, to, prev, slot, at, slip, locked}
var _last := Vector2.INF
var _vel := Vector2.ZERO
var _surround_base := -PI * 0.5      # 3방향 포위 기준 각도


func _init(s: int, m := "chain") -> void:
	kind = "squad_rush"
	squad = s
	mode = m


func _setup(ppos: Vector2) -> void:
	if mode == "lance":
		var l: int = boss.leader_of(squad)
		if boss.part_alive(l):
			for k in 2:                                       # 2막 결승·편대장 단독: 깔끔한 2회 왕복 관통 (타 편대장 시그니처와 대칭)
				runs.append({"i": l, "phase": "wait", "t": 0.0, "half": LANCE_HALF, "stand": LANCE_STAND, "reach": LANCE_REACH, "pierce": not runs.is_empty()})
	elif mode == "line":
		var alive: Array = boss.squad_alive(squad).duplicate()
		var lead: int = boss.leader_of(squad)
		var wings: Array = alive.filter(func(i): return i != lead)
		# 편대장은 한가운데(slot=0), 편대원 둘은 양옆(slot=-1, +1)에 나란히 정렬
		if alive.has(lead):
			runs.append({"i": lead, "phase": "aim", "t": 0.0, "half": HALF + 6.0, "stand": STAND, "reach": REACH, "slot": 0.0})
		for idx in wings.size():
			var sl := -1.0 if idx == 0 else 1.0
			if not alive.has(lead) and wings.size() == 1:
				sl = 0.0
			elif not alive.has(lead):
				sl = -0.5 if idx == 0 else 0.5
			runs.append({"i": wings[idx], "phase": "aim", "t": 0.0, "half": HALF, "stand": STAND, "reach": REACH, "slot": sl})
	else:
		# 3방향(120°) 포위 순차 돌격: 편대원 1 → 편대원 2 → 편대장 순서
		var order: Array = boss.squad_alive(squad).duplicate()
		order.reverse()
		var base_dir: Vector2 = boss.squad_center(squad) - ppos
		_surround_base = base_dir.angle() if base_dir.length() > 10.0 else -PI * 0.5
		for idx in order.size():
			var ang := _surround_base + idx * TAU / maxf(1.0, float(order.size()))
			runs.append({"i": order[idx], "phase": "aim", "t": 0.0, "half": HALF, "stand": SURROUND_STAND, "reach": REACH, "slot": float(idx), "angle": ang})
	if mode == "lance" and not runs.is_empty():
		runs[0]["phase"] = "aim"


func step(dt: float, ppos: Vector2) -> void:
	if _last != Vector2.INF and dt > 0.0:
		_vel = _vel.lerp(((ppos - _last) / dt).limit_length(LEAD_SPEED), 1.0 - exp(-12.0 * dt))
	_last = ppos
	if runs.is_empty():
		_setup(ppos)
		if runs.is_empty():
			boss.finish_attack()
			return
	var live := 0
	for k in runs.size():
		var r: Dictionary = runs[k]
		if not boss.part_alive(int(r["i"])):
			r["phase"] = "done"
		if r["phase"] == "done":
			continue
		live += 1
		r["t"] = float(r["t"]) + dt
		_run(r, k, ppos, dt)
	if mode == "lance":
		for k in range(1, runs.size()):
			if runs[k]["phase"] == "wait" and runs[k - 1]["phase"] == "done":
				_go(runs[k], "aim")
	if live == 0:
		boss.finish_attack()


func _go(r: Dictionary, ph: String) -> void:
	r["phase"] = ph
	r["t"] = 0.0


func _run(r: Dictionary, k: int, ppos: Vector2, dt: float) -> void:
	var i: int = r["i"]
	var tt: float = r["t"]
	match r["phase"]:
		"wait":
			if mode == "lance":
				return
			var a: float = (boss.drone_pos(i) - ppos).angle()
			boss.want_drone(i, ppos + Vector2.from_angle(a) * 720.0)
			boss.aim_drone(i, a + PI)
		"aim":
			_place(r, ppos)
			boss.aim_drone(i, (ppos - boss.drone_pos(i)).angle())
			_try_skirmish(r, k, ppos)
			if tt >= _aim_time(k):
				r["slip"] = boss.drone_pos(i) - Vector2(r["from"])
				r["at"] = ppos + _lead(k, 0.0)
				_go(r, "warn")
				_turn(r, k)
				boss.hold_drone(i, boss.drone_pos(i))
		"warn":
			var s := clampf(1.0 - tt / SLIP, 0.0, 1.0)
			boss.hold_drone(i, Vector2(r["from"]) + Vector2(r["slip"]) * s * s)
			if not _locked(r, k):
				r["at"] = Vector2(r["at"]).lerp(ppos + _lead(k, tt), 1.0 - exp(-TURN * dt))
				_turn(r, k)
			else:
				r["locked"] = true
			boss.aim_drone(i, (Vector2(r["to"]) - Vector2(r["from"])).angle())
			var go: bool = _prev_done(k) if mode == "chain" and k > 0 else tt >= _warn_time(k)
			if go:
				r["prev"] = r["from"]
				dodged = false
				_go(r, "strike")
				boss.emit(Ev.SWING, r["from"])
		"strike":
			r["prev"] = boss.drone_pos(i)
			var u := minf(1.0, tt / STRIKE)
			boss.hold_drone(i, Vector2(r["from"]).move_toward(r["to"], float(r["full"]) * u * u))
			if u >= 1.0 or boss.drone_pos(i).distance_to(r["to"]) < 1.0:
				_go(r, "recover")
		"recover":
			boss.want_drone(i, r["to"])
			if tt >= RECOVER:
				_go(r, "done")
		"knocked":
			var u := minf(1.0, tt / KNOCK_TIME)
			boss.hold_drone(i, Vector2(r["knock_from"]) + Vector2(r["knock_dir"]) * KNOCK * (1.0 - (1.0 - u) * (1.0 - u)))
			if u >= 1.0:
				_go(r, "done")


func _aim_time(k: int) -> float:
	if mode == "lance" and k > 0:
		return AIM_BACK
	if mode == "chain" and k > 0:
		return AIM_FIRST + WARN_FIRST + k * STRIKE - READY_WAIT
	return AIM_FIRST if k == 0 or mode == "line" else AIM


func _warn_time(k: int) -> float:
	if mode == "lance" and k > 0:
		return WARN_BACK
	return WARN_FIRST if k == 0 or mode == "line" else WARN


func _prev_done(k: int) -> bool:
	var pr: Dictionary = runs[k - 1]
	var ph: String = pr["phase"]
	return ph == "recover" or ph == "done" or (ph == "knocked" and float(pr["t"]) >= 0.3)


## 돌격 전 자리 잡는(aim) 동안 요격기가 멍하니 떠 있지 않고 가벼운 견제 잔탄을 쏜다 (warn 진입 전에 끊어 요격 공정성 유지)
func _try_skirmish(r: Dictionary, k: int, ppos: Vector2) -> void:
	if r.get("skirmished", false):
		return
	var i: int = r["i"]
	var aim_len := _aim_time(k)
	var tt: float = r["t"]
	if mode == "line":
		if boss.is_leader(i) or tt < 0.22:
			return
	elif mode == "chain":
		if k == 0 or aim_len < 0.9 or tt < 0.45 or aim_len - tt < 0.55:
			return
	else:
		return
	r["skirmished"] = true
	var o: Vector2 = boss.drone_pos(i)
	var base_a := (ppos - o).angle()
	var spd: float = SKIRMISH_SPEED * boss.bolt_mult()
	for s: float in [-1.0, 1.0]:
		boss.shots.spawn(o, Vector2.from_angle(base_a + s * SKIRMISH_SPREAD) * spd, 3.2, 0.0, 0.0, boss.shots.Kind.SMALL, boss.shots.STRAY)
	boss.emit(Ev.BOLT, o)


func _place(r: Dictionary, ppos: Vector2) -> void:
	var i: int = r["i"]
	if r.get("pierce", false):
		r["from"] = boss.drone_pos(i)
	elif mode == "chain":
		# 3방향 포위: 120° 간격으로 플레이어를 둘러싸되, 하단 체력바·용암 바로 위까지만 내려오게 보정
		var d := Vector2.from_angle(float(r.get("angle", -PI * 0.5)))
		if d.y > 0.52:
			d = Vector2(d.x, 0.52).normalized()
		var goal: Vector2 = boss.in_arena(ppos + d * float(r["stand"]), 80.0)
		r["from"] = boss.stand_drone(i, goal, ppos, float(r["stand"]))
	elif not r.has("from"):
		var stand: float = r["stand"]
		if mode == "line":
			var side: Vector2 = boss.fan_dir(squad, 0.0, 0.0, ppos)
			r["from"] = boss.in_arena(ppos + side * stand, LINE_GAP) - side.orthogonal() * float(r["slot"]) * LINE_GAP
		else:
			r["from"] = boss.in_arena(ppos + boss.upper_dir(boss.drone_pos(i) - ppos) * stand)
	boss.want_drone(i, r["from"])


func _lead(k: int, tt: float) -> Vector2:
	var left := LOCK if mode == "chain" and k > 0 else maxf(LOCK, _warn_time(k) - tt)
	return (_vel * Vector2(1.0, LEAD_Y) * (minf(left, LOCK + 0.1) + HIT_AT + 1.0 / TURN)).limit_length(LEAD_MAX)


func _locked(r: Dictionary, k: int) -> bool:
	if mode == "chain" and k > 0:
		var ph: String = runs[k - 1]["phase"]
		return ph != "aim" and ph != "warn"
	return float(r["t"]) >= _warn_time(k) - LOCK


func _turn(r: Dictionary, _k: int) -> void:
	var from: Vector2 = r["from"]
	var o := from
	if mode == "line":
		o = Vector2.ZERO
		var n := 0
		for q in runs:
			if q["phase"] == "warn" or q["phase"] == "aim":
				o += Vector2(q["from"])
				n += 1
		o = o / n if n > 0 else from
	var v := Vector2(r["at"]) - o
	var d := v.normalized() if v.length() > 1.0 else Vector2.DOWN
	r["full"] = maxf(float(r["reach"]), v.length() + (PAST_PIERCE if r.get("pierce", false) else PAST))
	r["to"] = from + d * minf(float(r["full"]), boss.arena_ray(from, d))


func _wind(r: Dictionary, k: int) -> float:
	return clampf(float(r["t"]) / maxf(0.1, _aim_time(k)), 0.0, 1.0)


func _box(r: Dictionary, ppos: Vector2) -> Dictionary:
	var i: int = r["i"]
	var p: Vector2 = boss.drone_pos(i)
	var a: Vector2 = r["prev"] if r["phase"] == "strike" and r.has("prev") else p
	var q: Vector2 = boss.seg_closest(ppos, a, p)
	return {"id": "rush", "segs": [[a, p, float(r["half"])]], "pos": q, "src": self, "drone": i, "run": r}


func hitboxes(ppos: Vector2, out: Array[Dictionary]) -> void:
	for r in runs:
		if r["phase"] != "strike":
			continue
		var hb := _box(r, ppos)
		var nrm := (Vector2(r["to"]) - Vector2(r["from"])).normalized().orthogonal()
		hb["push"] = nrm if nrm.dot(ppos - Vector2(r["from"])) >= 0.0 else -nrm
		hb["melee"] = true
		out.append(hb)


func _line_leader_run() -> Dictionary:
	var lead: int = boss.leader_of(squad)
	for r in runs:
		if int(r["i"]) == lead and _can_clash(r):
			return r
	return {}


## 요격: 일렬 동시 돌격(line) 중 대장기가 살아 있으면 어떤 기체에 닿아도 대장기로 자동 집중 + 편대원 충격파 동반
func clash_box(ppos: Vector2) -> Dictionary:
	if mode == "line":
		var lr := _line_leader_run()
		if not lr.is_empty():
			var segs: Array = []
			var splash: Array[int] = []
			var best_q: Vector2 = boss.drone_pos(int(lr["i"]))
			var best_d := best_q.distance_to(ppos)
			for r in runs:
				if not _can_clash(r):
					continue
				var b := _box(r, ppos)
				segs.append_array(b["segs"])
				var d: float = Vector2(b["pos"]).distance_to(ppos)
				if d < best_d:
					best_d = d
					best_q = b["pos"]
				if int(r["i"]) != int(lr["i"]):
					splash.append(int(r["i"]))
			var hb := {"id": "rush", "segs": segs, "pos": best_q, "src": self, "drone": int(lr["i"]), "run": lr, "part": int(lr["i"])}
			if not splash.is_empty():
				hb["splash_parts"] = splash
			return hb
	var best := {}
	var bd := INF
	for r in runs:
		if not _can_clash(r):
			continue
		var hb := _box(r, ppos)
		var d: float = Vector2(hb["pos"]).distance_to(ppos)
		if d < bd:
			bd = d
			best = hb
	if not best.is_empty():
		best["part"] = best["drone"]
	return best


func _can_clash(r: Dictionary) -> bool:
	return r["phase"] == "warn" or r["phase"] == "strike"


## 일렬 동시 돌격(line)에서는 대장기 한 곳만 요격 자동 조준으로 내어 주어 혼란을 없앤다
func assist_targets(_from: Vector2, out: Array[Dictionary]) -> void:
	if mode == "line":
		var lr := _line_leader_run()
		if not lr.is_empty():
			out.append({"pos": boss.drone_pos(int(lr["i"])), "r": 76.0, "intercept": true})
			return
	for r in runs:
		if _can_clash(r):
			out.append({"pos": boss.drone_pos(int(r["i"])), "r": 58.0, "intercept": true})


## 요격당함:
## - line: 대장기 요격 시 편대 전체가 함께 튕겨 나가며 돌격이 중단된다 (편대원은 양옆 대각선으로 분산)
## - lance: 첫 돌격을 쳐내면 다음 왕복 돌격은 끊긴다
## - chain: 요격된 기체만 튕겨 나가고 다음 순번 기체는 이어서 돌진
func on_parried(hb: Dictionary) -> void:
	var r: Dictionary = hb.get("run", {})
	if r.is_empty() or not _can_clash(r):
		return
	var d: Vector2 = hb.get("dir", Vector2.UP)
	d = d.normalized() if d.length() > 0.1 else Vector2.UP
	if mode == "line":
		for o in runs:
			if not _can_clash(o):
				continue
			o["knock_from"] = boss.drone_pos(int(o["i"]))
			var sl := float(o.get("slot", 0.0))
			o["knock_dir"] = d.rotated(sl * 0.55)
			_go(o, "knocked")
		return
	if mode == "lance":
		for o in runs:
			if not is_same(o, r) and (o["phase"] == "wait" or o["phase"] == "aim" or o["phase"] == "warn"):
				o["phase"] = "done"
	r["knock_from"] = boss.drone_pos(int(r["i"]))
	r["knock_dir"] = d
	_go(r, "knocked")


func melee_warning() -> bool:
	for r in runs:
		if r["phase"] == "warn":
			return true
	return false


## 예고:
## - line: 3줄 개별 예고 대신 편대 전체 폭을 감싸는 '굵은 한 줄 통합 예고 구역' + 대장기 머리 위 단일 표지
## - chain: 3방향 포위 순차 돌격, 각 기체 위에 1/2/3 순번 표지
func draw() -> void:
	var c: CanvasItem = boss.ink
	if mode == "line":
		var warned: Array = []
		var locked_any := false
		for k in runs.size():
			var r: Dictionary = runs[k]
			if r["phase"] == "aim":
				_draw_wind(c, r, _wind(r, k))
			elif r["phase"] == "warn" and r.has("to"):
				warned.append(r)
				locked_any = locked_any or bool(r.get("locked", false))
				_draw_wind(c, r, 1.0)
		if not warned.is_empty():
			var c_from := Vector2.ZERO
			var c_to := Vector2.ZERO
			for r in warned:
				c_from += Vector2(r["from"])
				c_to += Vector2(r["to"])
			c_from /= warned.size()
			c_to /= warned.size()
			var dir := (c_to - c_from).normalized()
			if dir.length() < 0.1:
				dir = Vector2.DOWN
			var side := dir.orthogonal()
			var lo := -HALF
			var hi := HALF
			for r in warned:
				var off := (Vector2(r["from"]) - c_from).dot(side)
				var hw := float(r["half"])
				lo = minf(lo, off - hw)
				hi = maxf(hi, off + hw)
			MeleeWarn.zone(c, PackedVector2Array([c_from + side * hi, c_to + side * hi, c_to + side * lo, c_from + side * lo]), 2 if locked_any else 1, boss.t)
			var lr := _line_leader_run()
			var tag_i: int = int(lr["i"]) if not lr.is_empty() else int(warned[0]["i"])
			MeleeWarn.tag(c, boss.drone_pos(tag_i) + Vector2(0, -100), 2, boss.t, -1)
		return
	for k in runs.size():
		var r: Dictionary = runs[k]
		if r["phase"] == "aim":
			_draw_wind(c, r, _wind(r, k))
			continue
		if r["phase"] != "warn" or not r.has("to"):
			continue
		var from: Vector2 = r["from"]
		var to: Vector2 = r["to"]
		var n := (to - from).normalized().orthogonal() * float(r["half"])
		MeleeWarn.zone(c, PackedVector2Array([from + n, to + n, to - n, from - n]), 2 if r.get("locked", false) else 1, boss.t)
		_draw_wind(c, r, 1.0)
		MeleeWarn.tag(c, boss.drone_pos(int(r["i"])) + Vector2(0, -90), 2, boss.t, k if mode == "chain" else -1)


func _draw_wind(c: CanvasItem, r: Dictionary, w: float) -> void:
	var i: int = r["i"]
	var big := 1.5 if boss.is_leader(i) else 1.0
	var u: float = CombatArt.U
	var f: Vector2 = boss.drone_face(i)
	var e: Vector2 = boss.drone_pos(i) - f * 56.0 * big
	for j in 7:
		var q := fmod(boss.t * 2.2 + j * 0.37, 1.0)
		var d := (-f).rotated((j - 3) * 0.42)
		var far := lerpf(34.0, 10.0, q) * u * big
		CombatArt.DotFx.line(c, e + d * far, e + d * (far + (3.0 + 5.0 * w) * u), R[4 if q < 0.5 else 5], 1.0 if w < 0.5 else 2.0, 0.0)
	var n := (6.0 + 24.0 * w + 3.0 * sin(boss.t * 53.0)) * u * big
	for k in 3:
		CombatArt.DotFx.taper(c, e, e - f * n * [1.0, 0.72, 0.42][k], (3.0 + 6.0 * w) * [1.0, 0.68, 0.36][k] * u * big, u, R[[3, 5, 7][k]])
