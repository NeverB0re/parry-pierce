extends "res://scripts/attacks/attack.gd"
## 어깨포 저격. 발사 직전까지 목표를 따라가고 섬광으로 발사 시점을 알린다.
const Projectiles := preload("res://scripts/projectiles.gd")
const WIND := 1.4
const FLASH := 0.16
const ARRIVAL := 0.22
const PARRY_MARGIN := 66.0           # 기본 패리 반경 42 + 유도탄 반경 24
const MIN_RANGE := 360.0
const MIN_SPEED := 1500.0
const MAX_SPEED := 7000.0
const TURN := 3.4
const LEAD_TIME := 0.29
const MAX_LEAD := 115.0
const AFTER := 0.25
const FLASH_RIM := Color(1.0, 0.70, 0.20)
const FLASH_CORE := Color(1.0, 0.98, 0.82)

var origin := Vector2.ZERO
var direction := Vector2.DOWN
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
	if dt > 0.0:
		var measured := ((ppos - previous_target) / dt).limit_length(MAX_LEAD / LEAD_TIME)
		target_velocity = target_velocity.lerp(measured, 1.0 - exp(-12.0 * dt))
	previous_target = ppos
	_track(ppos + target_velocity * LEAD_TIME)
	boss.set_glow(part, 1.0 if prefire_warning() else minf(0.8, t / WIND))
	if t >= WIND:
		var ahead := (ppos - origin).dot(direction)
		var speed := clampf((ahead - PARRY_MARGIN) / ARRIVAL, MIN_SPEED, MAX_SPEED)
		boss.shots.spawn(origin, direction * speed, 1.2, 0.0, 0.0,
			Projectiles.Kind.HOMING, Projectiles.SNIPE, 0.0, 0.0, TURN)
		boss.emit(Ev.BOLT, origin, {"sniper": true})
		fired = true


func prefire_warning() -> bool:
	return not fired and t >= WIND - FLASH and t < WIND


func draw() -> void:
	var canvas: CanvasItem = boss
	var flashing := prefire_warning()
	if not fired:
		var end := origin + direction * 3800.0
		canvas.draw_line(origin, end, Color(0.09, 0.07, 0.10, 0.9), 21.0 if flashing else 9.0)
		if flashing:
			canvas.draw_line(origin, end, FLASH_RIM, 14.0)
			canvas.draw_line(origin, end, FLASH_CORE, 7.0)
		else:
			canvas.draw_line(origin, end, Color(Projectiles.C_BOLT, lerpf(0.35, 0.65, t / WIND)), 4.0)
	if flashing or (fired and t < WIND + 0.07):
		canvas.draw_circle(origin, 48.0, Color(FLASH_RIM, 0.45))
		canvas.draw_circle(origin, 31.0, FLASH_RIM)
		canvas.draw_circle(origin, 20.0, FLASH_CORE)
