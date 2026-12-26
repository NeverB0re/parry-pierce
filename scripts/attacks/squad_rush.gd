extends "res://scripts/attacks/attack.gd"
## 돌격 편대 (모함, 진홍 = 근접): 몸통째 들이받는다. 일반 돌진으로는 못 피한다 — 멈춰 겨눈 순간(warn)이나 들이받는 중에 차지 강습으로 요격하면
## 그 드론에 피해 + 튕겨 나간다 (나머지는 계속).
## 모드 — 편대 패턴 둘 + 편대장 패턴 하나
##   line  : 셋이 나란히 한 줄로 늘어서서 플레이어를 겨누고, 다 함께 돌진한다 (줄 끝 밖으로 빠지거나 하나를 요격해 틈을 연다)
##   chain : 셋이 차례로 연달아 돌진한다 (앞 기체가 들이받기 시작하면 다음 기체가 겨눈다. 예고는 겨누는 기체만, 기다리는 기체는 순번만)
##   lance : 편대장이 굵은 몸통으로 관통 돌격 — 플레이어를 꿰뚫고 반대편 끝까지 달려간 뒤, 곧바로 그 자리에서 몸을 돌려 되돌아 꿰뚫는다 (첫 돌격을 쳐내면 두 번째는 끊긴다)
## 자리를 잡는 동안(aim, 빠른 준비 동작)은 플레이어를 따라가고, 경고 대신 기체로 진홍 불티가 모이며 엔진이 달아오른다 (곧 돌진한다는 신호. 요격은 아직 안 된다).
## 멈춘 뒤(warn) 경고가 뜨고, 그때부터 들이받는 동안까지 요격된다 (v0.124 근접 규칙). 기체는 제자리에 선 채 기수만 플레이어가 갈 곳으로 돌리다가,
## 돌진 LOCK 초 전에 줄이 굳는다 (빗금이 점멸하기 시작한다). 그 뒤에는 플레이어가 움직여도 줄이 바뀌지 않는다 (v0.230: 날아가기만 해도 빗나가던 것을 고쳤다)
## boss 에 필요한 것: squad_alive(s), squad_center(s), leader_of(s), want_drone, hold_drone, drone_pos, aim_drone, drone_face, seg_closest, emit, upper_dir(v), fan_slots, fan_dir, in_arena(p)

const MeleeWarn := preload("res://scripts/melee_warn.gd")
const R := CombatArt.P.BLOOD
const AIM := 0.45                    # 겨누며 자리 잡기(준비 동작)는 빠르게, 경고 없음 (v0.124)
const WARN := 0.8                    # 멈춘 뒤 경고를 충분히 (요격 대비)
const AIM_FIRST := 0.6               # 첫 돌진(과 나란히 돌진)도 준비 동작은 빠르게
const WARN_FIRST := 1.0              # 첫 돌진은 멈춘 뒤 경고를 더 길게: 보고 준비할 시간
const STRIKE := 0.3
const RECOVER := 0.3
const STAND := 660.0                 # 겨누는 자리 = 플레이어에서 이만큼
const REACH := 1100.0                # 들이받는 거리 (플레이어를 지나 반대쪽까지)
const LINE_GAP := 190.0              # 나란히 설 때 간격
const HALF := 46.0                   # 몸통 판정 반폭
const LANCE_STAND := 820.0
const LANCE_REACH := 1500.0
const LANCE_HALF := 80.0             # 편대장 몸통 판정 (굵다)
const AIM_BACK := 0.25               # lance: 되돌아 꿰뚫기 전 겨누기와 멈춤
const WARN_BACK := 0.6
const READY_WAIT := 0.8              # chain: 뒤 기체가 멈춰 서서(경고를 띄우고) 기다리는 시간
const FAN := 34.0                    # chain: 기체끼리 플레이어 둘레로 이만큼(도) 벌려 선다
const PAST := 580.0                  # 플레이어를 지나 이만큼 더 달린다
const PAST_PIERCE := 900.0
const LOCK := 0.35                   # 돌진 이만큼 전에 줄이 굳는다 (chain 의 뒤 기체는 앞 기체가 달려드는 순간)
const HIT_AT := 0.2                  # 돌진을 시작해 플레이어에 닿기까지
const LEAD_MAX := 420.0              # 앞질러 겨누는 거리의 상한
const LEAD_SPEED := 900.0            # 플레이어 속도를 이보다 빠르게 보지 않는다 (돌진 한 번에 줄이 튀지 않게)
const LEAD_Y := 0.6                  # 위아래는 덜 앞질러 본다 (분사로 튀어 올랐다 떨어지는 움직임에 속지 않게)
const TURN := 7.0                    # 겨눈 곳이 플레이어를 따라가는 빠르기
const SLIP := 0.18                   # 멈춰 서며 미끄러지는 시간
const KNOCK := 320.0
const KNOCK_TIME := 0.4

var squad := 0
var mode := "chain"
var runs: Array = []                 # 돌진 하나 = {i, phase, t, half, stand, reach, from, to, prev, slot, at(겨눈 곳), slip, locked}
var _last := Vector2.INF             # 지난 프레임 플레이어 자리
var _vel := Vector2.ZERO             # 플레이어 속도 (고르게 편 값)


func _init(s: int, m := "chain") -> void:
	kind = "squad_rush"
	squad = s
	mode = m


func _setup(ppos: Vector2) -> void:
	if mode == "lance":
		var l: int = boss.leader_of(squad)
		if boss.part_alive(l):
			for k in (3 if boss.squad_solo(squad) else 2):          # 혼자 남으면 한 번 더 되돌아 꿰뚫는다
				runs.append({"i": l, "phase": "wait", "t": 0.0, "half": LANCE_HALF, "stand": LANCE_STAND, "reach": LANCE_REACH, "pierce": not runs.is_empty()})
	else:
		var order: Array = boss.squad_alive(squad).duplicate()
		var slots: Dictionary = boss.fan_slots(order, ppos)
		order.reverse()                                   # 편대원 먼저, 편대장 마지막
		for i in order:
			runs.append({"i": i, "phase": "wait", "t": 0.0, "half": HALF, "stand": STAND, "reach": REACH, "slot": slots[i]})
	if mode == "line" or mode == "chain":              # 셋이 한꺼번에 겨누기 시작한다 (chain 은 뒤 기체가 먼저 겨누기를 마치고 멈춰 차례를 기다린다)
		for r in runs:
			r["phase"] = "aim"
	elif not runs.is_empty():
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
	if mode == "lance":                                  # 같은 기체라 앞 돌격이 끝난 뒤 다시 겨눈다
		for k in range(1, runs.size()):
			if runs[k]["phase"] == "wait" and runs[k - 1]["phase"] == "done":
				_go(runs[k], "aim")
	if live == 0:
		boss.finish_attack()


func _go(r: Dictionary, ph: String) -> void:
	r["phase"] = ph
	r["t"] = 0.0


## 돌진 하나 진행
func _run(r: Dictionary, k: int, ppos: Vector2, dt: float) -> void:
	var i: int = r["i"]
	var tt: float = r["t"]
	match r["phase"]:
		"wait":                                          # 차례를 기다리며 플레이어 둘레에서 노려본다 (lance 의 두 번째는 같은 기체라 그대로 둔다)
			if mode == "lance":
				return
			var a: float = (boss.drone_pos(i) - ppos).angle()
			boss.want_drone(i, ppos + Vector2.from_angle(a) * 720.0)
			boss.aim_drone(i, a + PI)
		"aim":
			_place(r, ppos)
			boss.aim_drone(i, (ppos - boss.drone_pos(i)).angle())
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
			var go: bool = _prev_done(k) if mode == "chain" and k > 0 else tt >= _warn_time(k)   # chain 뒤 기체: 멈춰 겨눈 채로 앞 기체의 돌진이 끝나길 기다린다
			if go:
				r["prev"] = r["from"]
				dodged = false                             # 기체마다 새 공격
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
	if mode == "lance" and k > 0:                        # 되돌아 꿰뚫기: 짧게 겨눈다
		return AIM_BACK
	if mode == "chain" and k > 0:                        # 앞 기체가 들이받기를 마칠 때(첫 돌진 시작 + k×STRIKE)보다 READY_WAIT 앞서 겨누기를 마치고 멈춰 기다린다 (첫 기체만 예고가 길다)
		return AIM_FIRST + WARN_FIRST + k * STRIKE - READY_WAIT
	return AIM_FIRST if k == 0 or mode == "line" else AIM


## 멈춤(warn) 길이 (chain 의 뒤 기체는 시간 대신 앞 기체를 기다린다: _prev_done)
func _warn_time(k: int) -> float:
	if mode == "lance" and k > 0:
		return WARN_BACK
	return WARN_FIRST if k == 0 or mode == "line" else WARN


## chain: 앞 기체의 돌진이 끝났는가 (요격으로 튕겨 나갔다면 잠깐 뒤)
func _prev_done(k: int) -> bool:
	var pr: Dictionary = runs[k - 1]
	var ph: String = pr["phase"]
	return ph == "recover" or ph == "done" or (ph == "knocked" and float(pr["t"]) >= 0.3)


## 겨누는 동안 설 곳: 처음에 한 번 잡고 그 자리를 지킨다 (chain 은 플레이어가 크게 벗어나면 다시 잡는다). line 은 셋이 같은 쪽에서 나란히, chain 은 플레이어 둘레로 벌려 선다
func _place(r: Dictionary, ppos: Vector2) -> void:
	var i: int = r["i"]
	if r.get("pierce", false):                           # 되돌아 꿰뚫기: 선 자리에서 그대로 몸을 돌린다
		r["from"] = boss.drone_pos(i)
	elif mode == "chain":
		r["from"] = boss.stand_drone(i, ppos + boss.fan_dir(squad, r["slot"], FAN, ppos) * float(r["stand"]), ppos, r["stand"])
	elif not r.has("from"):
		var stand: float = r["stand"]
		if mode == "line":
			var side: Vector2 = boss.fan_dir(squad, 0.0, 0.0, ppos)
			r["from"] = boss.in_arena(ppos + side * stand, LINE_GAP) - side.orthogonal() * float(r["slot"]) * LINE_GAP   # 대형째 경기장 안으로 (끝에서 뭉개지지 않게)
		else:
			r["from"] = boss.in_arena(ppos + boss.upper_dir(boss.drone_pos(i) - ppos) * stand)
	boss.want_drone(i, r["from"])


## 닿을 때 플레이어가 있을 곳까지 앞질러 겨누는 만큼 (tt = 멈춘 지 얼마나)
func _lead(k: int, tt: float) -> Vector2:
	var left := LOCK if mode == "chain" and k > 0 else maxf(LOCK, _warn_time(k) - tt)
	return (_vel * Vector2(1.0, LEAD_Y) * (minf(left, LOCK + 0.1) + HIT_AT + 1.0 / TURN)).limit_length(LEAD_MAX)


## 줄이 굳었는가
func _locked(r: Dictionary, k: int) -> bool:
	if mode == "chain" and k > 0:
		var ph: String = runs[k - 1]["phase"]
		return ph != "aim" and ph != "warn"
	return float(r["t"]) >= _warn_time(k) - LOCK


## 선 자리에서 겨눈 곳(at)을 지나는 돌진 줄. line 은 가운데 줄이 플레이어를 지나고 나머지는 나란하다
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
	r["to"] = from + d * minf(float(r["full"]), boss.arena_ray(from, d))      # 벽에 닿으면 거기서 멈춘다


## 자리 잡는 동안 엔진이 달아오른 정도 (0~1)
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
		hb["push"] = nrm if nrm.dot(ppos - Vector2(r["from"])) >= 0.0 else -nrm   # 줄 바깥으로 밀려난다
		hb["melee"] = true
		out.append(hb)


## 요격: 겨누고 멈춘(warn)·들이받는 기체 중 플레이어에 가장 가까운 것
func clash_box(ppos: Vector2) -> Dictionary:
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
		best["part"] = best["drone"]                     # 요격 = 그 드론에 피해 (main._clash 가 damage_part)
	return best


## 요격: 경고가 뜬 뒤(멈춤 warn)부터 들이받는 동안(strike)까지 그 기체를 쳐낼 수 있다 — 모든 근접공격 공통 규칙 (docs/RULES.md 3.3)
func _can_clash(r: Dictionary) -> bool:
	return r["phase"] == "warn" or r["phase"] == "strike"


func assist_targets(_from: Vector2, out: Array[Dictionary]) -> void:
	for r in runs:
		if _can_clash(r):
			out.append({"pos": boss.drone_pos(int(r["i"])), "r": 56.0, "intercept": true})


## 요격당함: 그 기체만 부딪힌 방향으로 튕겨 나간다 (나머지는 계속)
func on_parried(hb: Dictionary) -> void:
	var r: Dictionary = hb.get("run", {})
	if r.is_empty() or not _can_clash(r):
		return
	if mode == "lance":                                  # 편대장 한 기체의 두 번 돌격: 첫 돌격을 쳐내면 다음 돌격은 끊긴다
		for o in runs:
			if not is_same(o, r) and (o["phase"] == "wait" or o["phase"] == "aim" or o["phase"] == "warn"):
				o["phase"] = "done"
	r["knock_from"] = boss.drone_pos(int(r["i"]))
	var d: Vector2 = hb.get("dir", Vector2.UP)
	r["knock_dir"] = d.normalized() if d.length() > 0.1 else Vector2.UP
	_go(r, "knocked")


func melee_warning() -> bool:
	for r in runs:
		if r["phase"] == "warn":
			return true
	return false


## 예고: 자리 잡는 기체(aim)는 진홍 불티가 모이며 엔진이 달아오르고, 멈춘(warn) 기체는 돌진 줄(빗금)이 뜬다. 줄이 굳으면 점멸한다. chain 은 순번 표지
func draw() -> void:
	var c: CanvasItem = boss.ink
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


## 돌진 준비: 불티가 기체 둘레에서 엔진으로 빨려들고, 뒤로 뿜는 불꽃이 점점 길고 굵어진다 (둥근 빛은 탄으로 보이므로 쓰지 않는다)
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
