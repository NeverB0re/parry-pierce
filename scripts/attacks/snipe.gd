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
const MUZZLE_FLASH := 0.12
const FLASH_RIM := Color(1.0, 0.70, 0.20)
const FLASH_CORE := Color(1.0, 0.98, 0.82)

var origin := Vector2.ZERO
var direction := Vector2.DOWN
var fired := false
var warned := false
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
	boss.set_glow(part, lerpf(0.1, 0.8, minf(t / WIND, 1.0)))
	if not warned and t >= WIND - FLASH:
		warned = true
		boss.emit(Ev.SNIPER_WARN, origin)
	if t >= WIND:
		var ahead := (ppos - origin).dot(direction)
		var speed := clampf((ahead - PARRY_MARGIN) / ARRIVAL, MIN_SPEED, MAX_SPEED)
		boss.shots.spawn(origin, direction * speed, 1.2, 0.0, 0.0,
			Projectiles.Kind.HOMING, Projectiles.SNIPE, 0.0, 0.0, TURN)
		boss.set_glow(part, 1.0)
		boss.emit(Ev.BOLT, origin, {"sniper": true})
		fired = true


func prefire_warning() -> bool:
	return not fired and t >= WIND - FLASH and t < WIND


## 한 번의 예고에 두 번만 번쩍인다. 펄스 사이에도 기준 조준선은 남는다.
static func warning_pulse(progress: float) -> float:
	var wave := sin(PI * fposmod(progress * 2.0, 1.0))
	return wave * wave


func draw() -> void:
	var canvas: CanvasItem = boss
	if not fired:
		var end := origin + direction * 3800.0
		var charge := clampf(t / (WIND - FLASH), 0.0, 1.0)
		var pulse := warning_pulse((t - WIND + FLASH) / FLASH) if prefire_warning() else 0.0
		var width := lerpf(2.5, 6.0, charge)
		canvas.draw_line(origin, end, Color(0.09, 0.07, 0.10, lerpf(0.32, 0.9, charge)), width + 4.0 + 9.0 * pulse)
		canvas.draw_line(origin, end, Color(Projectiles.C_BOLT, lerpf(0.22, 0.82, charge)), width)
		if pulse > 0.0:
			canvas.draw_line(origin, end, Color(FLASH_RIM, pulse), 12.0)
			canvas.draw_line(origin, end, Color(FLASH_CORE, pulse), 6.0)
			canvas.draw_circle(origin, 40.0, Color(FLASH_RIM, 0.62 * pulse))
			canvas.draw_circle(origin, 24.0, Color(FLASH_CORE, pulse))
	elif t < WIND + MUZZLE_FLASH:
		var k := (t - WIND) / MUZZLE_FLASH
		var fade := 1.0 - k
		canvas.draw_arc(origin, lerpf(26.0, 72.0, k), 0.0, TAU, 24, Color(FLASH_RIM, fade), 4.0)
		canvas.draw_line(origin, origin + direction * 96.0, Color(FLASH_RIM, fade), 17.0 * fade)
		canvas.draw_circle(origin, 23.0 * fade, Color(FLASH_CORE, fade))
