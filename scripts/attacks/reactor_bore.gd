extends "res://scripts/attacks/attack.gd"
## 흡입 굴착 (마지막 보스의 근접 패턴): 드릴이 빠르게 돌며 둘레의 모든 것을 빨아들인 뒤, 끌려온 자리를 갈아 버린다.
## 단계: spin(시동, 끌지 않음) → pull(끌어들이기. 준비할 시간: 경고도 요격도 아직 없다) → warn(빗금 경고 = 이제 요격된다, 계속 끈다)
##       → grind(드릴이 내려와 구역을 간다) → retract. 요격하면 드릴이 멎고(boss.jam_drill) 본체가 조금 밀려 올라간다
## 끌림은 이동 추력과 돌진 한 번이면 벗어난다. 드릴에 닿을 곳까지는 끌지 않는다 (SAFE_R)
## boss 에 필요한 것: body_y, drill_ext, drill_spin, drill_tip(), jam_drill()

const MeleeWarn := preload("res://scripts/melee_warn.gd")
const DotFx := CombatArt.DotFx
const SPIN := 0.4
const PULL := 1.4
const WARN := 1.2
const GRIND := 0.45
const RETRACT := 0.5
const HALF_W := 430.0                # 갈아 버리는 구역 반폭
const REACH := 430.0                 # 드릴이 내려오는 길이 = 구역이 드릴 끝 아래로 뻗는 길이
const TOP := 40.0                    # 구역 윗변 (몸 아랫면에서)
const PULL_R := 1500.0               # 끌림이 닿는 거리
const SAFE_R := 250.0                # 드릴 축에서 이만큼 안으로는 끌지 않는다
const FORCE := Vector2(130.0, 400.0) # 끄는 빠르기 (처음 → 끝, 초당)


func _init() -> void:
	kind = "bore"
	phase = "spin"


func step(dt: float, _ppos: Vector2) -> void:
	match phase:
		"spin":
			boss.drill_spin = lerpf(1.0, 3.0, t / SPIN)
			if t >= SPIN:
				set_phase("pull")
				boss.emit(Ev.SUCTION, center())
		"pull":
			boss.drill_spin = 3.0
			if t >= PULL:
				set_phase("warn")
		"warn":
			boss.drill_spin = 3.5
			if t >= WARN:
				set_phase("grind")
				boss.emit(Ev.SWING, center())
				boss.emit(Ev.PRESS, Vector2(0.0, zone_rect().end.y))
		"grind":
			boss.drill_ext = move_toward(boss.drill_ext, REACH, REACH * dt / 0.16)
			if t >= GRIND:
				set_phase("retract")
		"retract":
			boss.drill_spin = lerpf(3.0, 1.0, t / RETRACT)
			boss.drill_ext = REACH * (1.0 - clampf(t / RETRACT, 0.0, 1.0))
			if t >= RETRACT:
				boss.finish_attack()


## 빨려 들어가는 곳: 드릴 몸통 한가운데
func center() -> Vector2:
	return Vector2(0.0, boss.body_y + 200.0)


## 플레이어를 끄는 속도 (boss.player_drag 가 부른다)
func drag(p: Vector2) -> Vector2:
	if phase != "pull" and phase != "warn":
		return Vector2.ZERO
	var to := center() - p
	var d := to.length()
	if d >= PULL_R or absf(p.x) < SAFE_R:
		return Vector2.ZERO
	var k := clampf(t / PULL, 0.0, 1.0) if phase == "pull" else 1.0
	return to / d * lerpf(FORCE.x, FORCE.y, k) * clampf((PULL_R - d) / 500.0, 0.0, 1.0) * clampf((absf(p.x) - SAFE_R) / 120.0, 0.0, 1.0)


func zone_rect() -> Rect2:
	var top: float = boss.body_y + TOP
	return Rect2(-HALF_W, top, HALF_W * 2.0, minf(boss.drill_tip() - boss.drill_ext + REACH, 0.0) - top)


func hitboxes(ppos: Vector2, out: Array[Dictionary]) -> void:
	if phase == "grind":
		out.append({"id": "bore", "rect": zone_rect(), "pos": Vector2(0.0, clampf(ppos.y, boss.body_y + TOP, boss.drill_tip())),
			"push": Vector2(1.0 if ppos.x >= 0.0 else -1.0, 0.3).normalized(), "melee": true, "speed": 1200.0, "harmless": false, "src": self})


func _open() -> bool:                  # 경고가 보이면 요격된다
	return phase == "warn" or phase == "grind"


## 요격 자리 = 드릴 몸통 (드릴에 부딪혀야 멎는다)
func clash_box(ppos: Vector2) -> Dictionary:
	if not _open():
		return {}
	var top: float = boss.body_y + 30.0
	var hb := {"id": "bore", "rect": Rect2(-120.0, top, 240.0, boss.drill_tip() - top), "pos": Vector2(0.0, clampf(ppos.y, top, boss.drill_tip())), "src": self}
	var i: int = boss.hot_part(ppos)
	if i >= 0:                             # 멎은 드릴의 충격이 달아오른 방열판으로 튄다
		hb["part"] = i
	return hb


func assist_targets(from: Vector2, out: Array[Dictionary]) -> void:
	if _open():
		out.append({"pos": Vector2(0.0, clampf(from.y, boss.body_y + 90.0, boss.drill_tip() - 60.0)), "r": 110.0, "intercept": true})


func melee_warning() -> bool:
	return _open()


func answer_times(_ppos: Vector2) -> Array[float]:
	return [WARN - t] if phase == "warn" else []


func on_parried(_hb: Dictionary) -> void:
	if _open():
		boss.jam_drill()
		boss.finish_attack()


func draw() -> void:
	var c: CanvasItem = boss.ink
	var bt: float = boss.t
	if phase in ["pull", "warn"]:           # 빨려 드는 불티와 용암 방울: 점점 많고 빠르고 길다
		var k := clampf(t / PULL, 0.0, 1.0) if phase == "pull" else 1.0
		var mid := center()
		var run := t * (0.55 + 0.375 * k) if phase == "pull" else PULL * 0.925 + t * 1.3      # 흐른 거리: 빨라져도 자리가 튀지 않게 속도를 쌓는다
		for q in int(22.0 + 34.0 * k):
			var seed_a := q * 2.399
			var f := fposmod(run + fposmod(sin(q * 12.9898) * 43758.5, 1.0), 1.0)      # 출발 때를 흩어 사방에서 고르게 든다
			var r := lerpf(1250.0, 90.0, f * f)
			var a := seed_a + f * 1.1
			var p := mid + Vector2(cos(a), sin(a) * 0.8) * r
			if p.y > 0.0 or p.y < boss.body_y or absf(p.x) > 1130.0:
				continue
			var into := (mid - p).normalized()
			var long := (30.0 + 110.0 * f) * (0.5 + 0.5 * k)
			DotFx.line(c, p, p + into * long, DotFx.fade(CombatArt.P.AMBER[4 if q % 3 else 6], minf(1.0, f * 4.0) * (0.35 + 0.5 * k)), 1.0, 0.0)
	if _open():
		var z := zone_rect()
		var level := 1 if phase == "warn" and t < WARN * 0.5 else 2
		MeleeWarn.zone(c, PackedVector2Array([z.position, Vector2(z.end.x, z.position.y), z.end, Vector2(z.position.x, z.end.y)]), level, bt)
		if phase == "warn":
			for x in [-290.0, 290.0]:
				MeleeWarn.tag(c, Vector2(x, z.position.y + z.size.y * 0.5), level, bt)
	if phase == "grind":                     # 구역을 도는 칼바람: 납작한 원호가 드릴을 감아 돈다
		var z := zone_rect()
		for q in 7:
			var y := z.position.y + z.size.y * (q + 0.5) / 7.0
			var w := HALF_W * (0.65 + 0.35 * sin(bt * 31.0 + q * 1.9))
			var x := w * sin(bt * 40.0 + q * 2.3)
			var tail := clampf(x - signf(cos(bt * 40.0 + q * 2.3)) * 330.0, -HALF_W, HALF_W)      # 칼바람은 위험구간 밖으로 나가지 않는다
			DotFx.taper(c, Vector2(x, y), Vector2(tail, y + 26.0), 16.0, 0.0, MeleeWarn.C.lerp(Color.WHITE, 0.45 if q % 2 else 0.0))
