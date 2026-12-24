extends "res://scripts/attacks/attack.gd"
## 흡입 굴착 (마지막 보스의 근접): 드릴이 빨라지며 경기장의 공기와 탄을 통째로 빨아들이고, 플레이어를 드릴 바로 아래로 끌어다 붙잡는다.
## 붙잡힌 채로는 요격 돌진만 나간다 (차지는 끌려가는 동안 모아 둘 수 있다). 드릴이 움츠렸다가 아래로 확 찔러 내려온다.
## 예고(warn)부터 찌르는 동안 차지 강습으로 드릴을 요격하면 드릴과 하강이 멎고, 달아오른 방열판으로 충격이 튄다.
## 흐름: spin(회전이 빨라짐) → pull(강제 흡입, 탄이 사라짐) → warn(고정 + 진홍 경고) → stab(찌르기) → stuck → retract

const MeleeWarn := preload("res://scripts/melee_warn.gd")
const DotFx := CombatArt.DotFx
const SPIN := 0.5
const PULL := 1.35
const WARN := 1.2
const STAB := 0.09
const STUCK := 0.4
const RETRACT := 0.5
const HALF_W := 130.0                # 찌르는 기둥의 반폭
const REACH := 430.0                 # 찌를 때 뻗는 길이
const COCK := 64.0                   # 찌르기 전에 움츠리는 길이
const HOLD := 220.0                  # 붙잡는 자리: 쉬는 드릴 끝에서 아래로
const HOLD_SPEED := 2600.0
const TOP := 40.0
const SHOT_SPEED := Vector2(500.0, 2300.0)     # 탄이 빨려드는 빠르기 (처음 → 끝)
const SWALLOW := 110.0


func _init() -> void:
	kind = "bore"
	phase = "spin"


func step(dt: float, ppos: Vector2) -> void:
	match phase:
		"spin":
			boss.drill_spin = lerpf(1.0, 3.0, t / SPIN)
			if t >= SPIN:
				set_phase("pull")
				boss.emit(Ev.SUCTION, mouth())
		"pull":
			boss.drill_spin = 3.0 + t
			_swallow(dt, clampf(t / PULL, 0.0, 1.0))
			if t >= PULL:
				set_phase("warn")
		"warn":
			boss.drill_spin = 4.5
			_swallow(dt, 1.0)
			boss.drill_ext = -COCK * smoothstep(0.0, 1.0, minf(1.0, t / (WARN * 0.7)))
			if t >= WARN:
				set_phase("stab")
				boss.emit(Ev.SWING, Vector2(0.0, boss.drill_tip()))
		"stab":
			boss.drill_ext = lerpf(-COCK, REACH, clampf(t / STAB, 0.0, 1.0))
			if t >= STAB:
				set_phase("stuck")
				boss.emit(Ev.PRESS, Vector2(0.0, boss.drill_tip()))
		"stuck":
			if t >= STUCK:
				set_phase("retract")
		"retract":
			boss.drill_spin = lerpf(3.0, 1.0, t / RETRACT)
			boss.drill_ext = REACH * (1.0 - smoothstep(0.0, 1.0, clampf(t / RETRACT, 0.0, 1.0)))
			if t >= RETRACT:
				boss.finish_attack()


func _tip() -> float:                  # 쉬는 드릴의 끝
	return boss.drill_tip() - boss.drill_ext


## 탄이 삼켜지는 곳: 드릴 끝 바로 아래
func mouth() -> Vector2:
	return Vector2(0.0, _tip() + 50.0)


func hold_point() -> Vector2:
	return Vector2(0.0, _tip() + HOLD)


## 플레이어를 붙잡는 자리 (INF = 놓아줌)
func hold(_p: Vector2) -> Vector2:
	return hold_point() if phase in ["pull", "warn"] else Vector2.INF


## 어디에 있었든 흡입이 끝날 때 꼭 도착한다: 처음엔 버티듯 느리고 갈수록 빨라진다
func hold_speed(p: Vector2) -> float:
	if phase != "pull":
		return HOLD_SPEED
	return minf(HOLD_SPEED, p.distance_to(hold_point()) * 2.0 * t / maxf(PULL * PULL - t * t, 0.02) + 30.0)


## 날아다니던 적 탄: 힘을 잃고(맞지 않는다) 드릴 끝으로 빨려들어 사라진다
func _swallow(dt: float, k: float) -> void:
	var to := mouth()
	var speed := lerpf(SHOT_SPEED.x, SHOT_SPEED.y, k * k)
	for i in range(boss.shots.size() - 1, -1, -1):
		if boss.shots.mine[i] == 1:
			continue
		var p: Vector2 = boss.shots.pos[i]
		if p.distance_to(to) < SWALLOW + speed * dt or k >= 1.0:
			boss.shots.remove(i)
			continue
		boss.shots.dodged[i] = 1
		boss.shots.life[i] = maxf(boss.shots.life[i], 1.0)
		boss.shots.vel[i] = (to - p).normalized() * speed


## 진홍 경고 = 드릴이 지나갈 기둥
func zone_rect() -> Rect2:
	var top: float = boss.body_y + TOP
	return Rect2(-HALF_W, top, HALF_W * 2.0, minf(_tip() + REACH, 0.0) - top)


func hitboxes(ppos: Vector2, out: Array[Dictionary]) -> void:
	if phase == "stab" or phase == "stuck":
		var z := zone_rect()
		z.size.y = minf(boss.drill_tip(), 0.0) - z.position.y
		out.append({"id": "bore", "rect": z, "pos": Vector2(0.0, clampf(ppos.y, z.position.y, z.end.y)),
			"push": Vector2(1.0 if ppos.x >= 0.0 else -1.0, 0.3).normalized(), "melee": true, "speed": 1200.0, "harmless": false, "src": self})


func _open() -> bool:                  # 경고가 보이면 요격된다
	return phase == "warn" or phase == "stab"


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
	if phase in ["pull", "warn"]:
		_draw_suction(c)
	if phase in ["warn", "stab"]:
		var z := zone_rect()
		var level := 1 if phase == "warn" and t < WARN * 0.5 else 2
		MeleeWarn.zone(c, PackedVector2Array([z.position, Vector2(z.end.x, z.position.y), z.end, Vector2(z.position.x, z.end.y)]), level, bt)
		if phase == "warn":
			for x in [-HALF_W - 70.0, HALF_W + 70.0]:
				MeleeWarn.tag(c, Vector2(x, hold_point().y), level, bt)
	if phase in ["stab", "stuck"]:           # 찌른 자국: 드릴 양옆으로 내리꽂힌 칼바람
		var a := 1.0 if phase == "stab" else 1.0 - t / STUCK
		var tip: float = boss.drill_tip()
		for q in 6:
			var x := (q - 2.5) * 44.0
			DotFx.taper(c, Vector2(x, tip - absf(x) * 1.4), Vector2(x * 1.25, tip - 520.0 - 60.0 * (q % 2)), 16.0 * a, 0.0, MeleeWarn.C.lerp(Color.WHITE, 0.45 if q % 2 else 0.0))


## 온 전장에서 드릴 아래로 빨려드는 불티: 점점 많고 빠르고 길다. 붙잡는 자리에는 고리가 오그라들고, 기체는 바람 줄기에 묶인다
func _draw_suction(c: CanvasItem) -> void:
	var k := clampf(t / PULL, 0.0, 1.0) if phase == "pull" else 1.0
	var mid := hold_point()
	var run := t * (0.55 + 0.375 * k) if phase == "pull" else PULL * 0.925 + t * 1.3      # 흐른 거리: 빨라져도 자리가 튀지 않게 속도를 적분
	var calm := 1.0 if phase == "pull" else 0.45                # 붙잡은 뒤에는 진홍 경고가 주인공이다
	for q in int(34.0 + 46.0 * k):
		var f := fposmod(run + fposmod(sin(q * 12.9898) * 43758.5, 1.0), 1.0)
		var r := lerpf(1500.0, 70.0, f * f)
		var a := q * 2.399 + f * 1.3
		var p := mid + Vector2(cos(a), sin(a) * 0.8) * r
		if p.y > 0.0 or p.y < boss.body_y or absf(p.x) > 1130.0:
			continue
		var into := (mid - p).normalized().rotated(0.25)
		var long := (40.0 + 150.0 * f) * (0.5 + 0.5 * k)
		DotFx.line(c, p, p + into * long, DotFx.fade(CombatArt.P.AMBER[4 if q % 3 else 6], minf(1.0, f * 4.0) * (0.45 + 0.5 * k) * calm), 2.0 if q % 4 == 0 else 1.0, 0.0)
	for q in 3:
		var f := fposmod(run * 1.3 + q / 3.0, 1.0)
		DotFx.arc(c, mid, lerpf(420.0, 40.0, f), DotFx.fade(CombatArt.P.AMBER[5], f * (0.3 + 0.6 * k) * calm), 1.0, 0.0, TAU, 0.0)
