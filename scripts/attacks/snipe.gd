extends "res://scripts/attacks/attack.gd"
## 어깨포 저격. 고정된 선은 회피, 직전 섬광은 패리 타이밍을 알린다.
const Projectiles := preload("res://scripts/projectiles.gd")
const WIND := 0.9
const LOCK := 0.32
const FLASH := 0.085
const ARRIVAL := 0.10
const PARRY_MARGIN := 66.0           # 기본 패리 반경 42 + 유도탄 반경 24
const MIN_RANGE := 360.0
const MIN_SPEED := 2900.0
const MAX_SPEED := 16000.0
const TURN := 2.1
const LEAD_TIME := 0.22
const MAX_LEAD := 92.0
const AFTER := 0.25

var origin := Vector2.ZERO
var direction := Vector2.DOWN
var locked := false
var fired := false
var previous_target := Vector2.ZERO
var target_velocity := Vector2.ZERO


func _init(cannon: int) -> void:
	kind = "snipe"
	part = cannon


func start(target: Vector2) -> void:
	previous_target = target
	_track(target)


func _track(target: Vector2) -> void:
	var pivot: Vector2 = boss.cannon_pivot(part)
	direction = pivot.direction_to(target)
	if direction == Vector2.ZERO:
		direction = Vector2.DOWN
	origin = aim_source(part, direction.angle(), pivot)


func step(dt: float, ppos: Vector2) -> void:
	if fired:
		if t >= WIND + AFTER:
			boss.finish_attack()
		return
	if not locked:
		if dt > 0.0:
			var measured := ((ppos - previous_target) / dt).limit_length(MAX_LEAD / LEAD_TIME)
			target_velocity = target_velocity.lerp(measured, 1.0 - exp(-12.0 * dt))
		previous_target = ppos
		_track(ppos + target_velocity * LEAD_TIME)
		locked = t >= WIND - LOCK
	boss.set_glow(part, 1.0 if t >= WIND - FLASH else minf(0.8, t / WIND))
	if t >= WIND:
		var ahead := (ppos - origin).dot(direction)
		var speed := clampf((ahead - PARRY_MARGIN) / ARRIVAL, MIN_SPEED, MAX_SPEED)
		boss.shots.spawn(origin, direction * speed, 1.2, 0.0, 0.0,
			Projectiles.Kind.HOMING, Projectiles.SNIPE, 0.0, 0.0, TURN)
		boss.emit(Ev.BOLT, origin, {"sniper": true})
		fired = true


func draw() -> void:
	var canvas: CanvasItem = boss
	var flashing := t >= WIND - FLASH and not fired
	if not fired:
		var end := origin + direction * 3800.0
		var alpha := 0.88 if flashing else (0.65 if locked else 0.35)
		canvas.draw_line(origin, end, Color(0.09, 0.07, 0.10, 0.85), 16.0 if flashing else 9.0)
		canvas.draw_line(origin, end, Color(Projectiles.C_BOLT, alpha), 10.0 if flashing else 4.0)
		if flashing:
			canvas.draw_line(origin, end, Color(1.0, 0.98, 0.8), 3.0)
	if flashing or (fired and t < WIND + 0.07):
		canvas.draw_circle(origin, 36.0, Color(1.0, 0.79, 0.32, 0.85))
		canvas.draw_circle(origin, 16.0, Color(1.0, 0.99, 0.85))
