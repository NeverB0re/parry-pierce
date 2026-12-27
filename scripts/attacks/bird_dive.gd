extends "res://scripts/attacks/attack.gd"
## 급강하 (강철 새, 근접 = 회피 불가): 화면 위로 사라졌다가 진홍 기둥이 표시한 자리로 내리꽂힌다. 기둥 밖으로 비키면 산다.
## 차지 강습·리버스 드라이브로 요격하면 살아 있는 동력셀(2페이즈는 가슴 코어)이 맞고 비틀거리며 멈춘다. 비켜 내면 바닥 가까이 멈춘 몸을 칠 수 있다.
## 거듭할수록 숨 돌릴 틈이 짧아진다 (예고는 1초를 지킨다).
## 단계: up → warn(기둥이 따라오다 멈춘다) → swoop → hold → rise. 요격 → jam

const MeleeWarn := preload("res://scripts/melee_warn.gd")
const UP := 0.7
const WARN := 1.1
const AGAIN := 0.7                   # 두 번째부터 솟구치는 시간과 머무는 시간의 비율
const WARN_AGAIN := 1.0
const LOCK := 0.55                   # 덮치기 이만큼 전에 기둥이 멈춘다
const SWOOP := 0.62
const HOLD := 0.75
const RISE := 0.8
const JAM := 1.6
const HALF_W := 370.0                # 몸통 폭 (날개는 뒤로 젖혀져 닿지 않는다)
const HIGH := -4150.0
const LOW := -660.0
const BOTTOM := 510.0                # 몸 가운데에서 꼬리 끝까지
const X_MAX := 720.0

var left := 1
var x := 0.0
var from := Vector2.ZERO
var speed := 0.0
var nth := 0


func _init(count := 1) -> void:
	kind = "bird_dive"
	phase = "up"
	left = count


func step(dt: float, ppos: Vector2) -> void:
	var was: float = boss.at.y
	boss.steered = true
	match phase:
		"up":
			if t <= dt:
				from = boss.at
				boss.emit(Ev.WAKE, boss.at)
			boss.pose_want = [0.46, 0.46] if t < 0.25 else [-0.2, -0.2]
			boss.fold_want = [0.0, 0.0] if t < 0.25 else [1.0, 1.0]
			var k := minf(1.0, t / (UP * (AGAIN if nth > 0 else 1.0)))
			boss.at = Vector2(from.x, lerpf(from.y, HIGH, k * k))
			if k >= 1.0:
				x = clampf(ppos.x, -X_MAX, X_MAX)
				set_phase("warn")
		"warn":
			boss.pose_want = [-0.5, -0.5]
			boss.fold_want = [1.0, 1.0]          # 깃을 접고 내리꽂힌다
			if t < warn() - LOCK:
				x = lerpf(x, clampf(ppos.x, -X_MAX, X_MAX), 1.0 - exp(-7.0 * dt))
			boss.at = Vector2(x, HIGH)
			if t >= warn():
				set_phase("swoop")
		"swoop":
			var k := minf(1.0, t / SWOOP)
			boss.at = Vector2(x, lerpf(HIGH, LOW, k * k))
			if k >= 1.0:
				set_phase("hold")
				boss.emit(Ev.PRESS, Vector2(x, LOW + BOTTOM))
		"hold":
			boss.pose_want = [-0.3, -0.3]        # 활짝 펴 멈춘다
			boss.fold_want = [0.0, 0.0]
			if t >= HOLD * (AGAIN if left > 1 else 1.0):
				_leave()
		"jam":
			boss.pose_want = [0.46, -0.15]
			boss.fold_want = [0.5, 0.0]
			boss.at = from + Vector2(sin(t * 40.0) * 14.0 * maxf(0.0, 1.0 - t), 40.0 * sin(PI * minf(1.0, t / JAM)))
			if t >= JAM:
				_leave()
		"rise":
			boss.pose_want = [INF, INF]
			boss.fold_want = [INF, INF]
			var k := minf(1.0, t / RISE)
			boss.at = from.lerp(boss.HOME, smoothstep(0.0, 1.0, k))
			if k >= 1.0:
				boss.release()
				boss.finish_attack()
	speed = (boss.at.y - was) / dt if dt > 0.0 else 0.0


func warn() -> float:
	return WARN_AGAIN if nth > 0 else WARN


func _leave() -> void:
	from = boss.at
	left -= 1
	nth += 1
	set_phase("up" if left > 0 else "rise")


func _rect() -> Rect2:
	return Rect2(boss.at.x - HALF_W, boss.at.y - 480.0, HALF_W * 2.0, 480.0 + BOTTOM)


func hitboxes(ppos: Vector2, out: Array[Dictionary]) -> void:
	if phase != "swoop":
		return
	var away := signf(ppos.x - boss.at.x)
	out.append({"id": "dive", "rect": _rect(), "pos": Vector2(ppos.x, minf(ppos.y, boss.at.y + BOTTOM)), "push": Vector2(away if away != 0.0 else 1.0, 0.0),
		"melee": true, "parry_push": true, "speed": maxf(speed, 0.0), "src": self})


## 요격이 때리는 것: 가까운 살아 있는 셀. 셀이 없으면 가슴 코어
func _target(p: Vector2) -> int:
	var best := -1
	for i in 2:
		if not boss.cell_dead(i) and (best < 0 or p.distance_to(boss.part_pos(i)) < p.distance_to(boss.part_pos(best))):
			best = i
	return best


func clash_box(ppos: Vector2) -> Dictionary:
	if phase != "swoop" and phase != "hold":
		return {}
	var hb := {"id": "dive", "rect": _rect(), "src": self}
	var i := _target(ppos)
	if i >= 0:
		hb["part"] = i
		hb["pos"] = boss.part_pos(i)
	else:
		hb["core"] = true
		hb["tent"] = 0
		hb["pos"] = boss.core.center
	return hb


func assist_targets(from_p: Vector2, out: Array[Dictionary]) -> void:
	if phase == "swoop" or phase == "hold":
		var i := _target(from_p)
		out.append({"pos": boss.part_pos(i) if i >= 0 else boss.core.center, "r": 150.0, "intercept": true})


func melee_warning() -> bool:
	return phase == "warn" or phase == "swoop"


func on_parried(hb: Dictionary) -> void:
	if hb.get("parry_push", false):          # 그냥 패리: 튕겨나기만 하고 새는 멈추지 않는다
		return
	if phase == "swoop" or phase == "hold":
		from = boss.at
		left = mini(left, 1)                 # 요격하면 남은 급강하도 끊긴다
		set_phase("jam")


func draw() -> void:
	if phase != "warn" and phase != "swoop":
		return
	var c: CanvasItem = boss.ink
	var top := maxf(-3250.0, boss.at.y + BOTTOM)
	var level := 1 if phase == "warn" and t < warn() - LOCK else 2
	if top < -30.0:
		MeleeWarn.zone(c, PackedVector2Array([Vector2(x - HALF_W, top), Vector2(x + HALF_W, top), Vector2(x + HALF_W, 0), Vector2(x - HALF_W, 0)]), level, boss.t)
		MeleeWarn.tag(c, Vector2(x, maxf(top + 200.0, -900.0)), level, boss.t)
	for s in [-1.0, 1.0]:                    # 비킬 쪽
		var blink := 0.5 + 0.5 * sin(boss.t * 20.0)
		MeleeWarn.DotFx.head(c, Vector2(x + s * (HALF_W + 50.0 + 16.0 * blink), -620.0), Vector2(s, 0), 9, 8.0, Color(MeleeWarn.C, 0.35 + 0.25 * blink))
