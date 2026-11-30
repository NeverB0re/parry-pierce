extends "res://scripts/attacks/attack.gd"
## 저격: 같은 간격의 세 박자 "똑(예고) → 똑(번쩍) → 패리". 따라오는 조준 뒤 1박부터는 실제 월드 시간으로 잰다
## (보스가 사나워지거나 움찔해도 간격이 같다). 탄은 거리·이동과 상관없이 정해진 시각에 패리 범위에 닿는다. 피하려면 돌진 무적뿐.
const Projectiles := preload("res://scripts/projectiles.gd")
const TRACK := 0.86                  # 1박 전의 따라오는 조준 (보스 패턴 속도를 따른다)
const BEAT := 0.38                   # 박자 간격. 누를 박자(3박)는 1박에서 2 × BEAT 뒤
const LAG := 0.035                   # 3박보다 이만큼 늦게 닿는다: 박자에 맞춰 누르면 PERFECT 판정(0.07초) 한가운데
const FLASH := 0.16                  # 2박의 번쩍임. 끝나면 발사
const FIRE_AT := BEAT + FLASH        # 1박부터 발사까지
const CONTACT_AT := 2.0 * BEAT + LAG # 1박부터 패리 범위에 닿기까지
const MIN_RANGE := 360.0
const AFTER := 0.1                   # 닿을 시각이 지난 뒤 다음 공격까지
const RING_FROM := 130.0             # 기체를 향해 돌며 조여 드는 락온 조준경: 3박에 패리 범위에서 맞물려 멈춘다
const RING_TO := 38.0
const LOCK_COLOR := Color(1.0, 0.12, 0.08)  # 저격 락온 (색 규칙의 예외: 탄·조준선은 금색 그대로)
const LOCK_FLASH := Color(1.0, 0.55, 0.46)  # 박자마다 번쩍임
const LOCK_SPIN := PI * 1.5          # 조준경이 1박부터 3박까지 도는 각도 (점점 느려진다)
const TICK_FLASH := 0.14             # 1박의 점멸
const MUZZLE_FLASH := 0.12
const FLASH_RIM := Color(1.0, 0.70, 0.20)
const FLASH_CORE := Color(1.0, 0.98, 0.82)

var origin := Vector2.ZERO
var direction := Vector2.DOWN
var fired := false
var warned := false
var beat_t := -1.0                   # 1박부터 흐른 실제 월드 시간 (음수 = 아직 따라오는 조준)
var ship := Vector2.ZERO             # 링을 그릴 기체 위치


func _init(cannon: int) -> void:
	kind = "snipe"
	part = cannon


func start(target: Vector2) -> void:
	_track(target)


func _track(target: Vector2) -> void:
	ship = target
	if boss.has_method("sniper_muzzle"):                # 쏘기 전에 포구를 못 쓰게 되면 다른 발사점이 이어받는다
		part = boss.sniper_muzzle(part)
	origin = boss.cannon_origin(part)
	direction = origin.direction_to(target)
	if direction == Vector2.ZERO:
		direction = Vector2.DOWN


func step(_dt: float, ppos: Vector2) -> void:
	ship = ppos
	if beat_t < 0.0:
		_track(ppos)
		boss.set_glow(part, lerpf(0.1, 0.5, minf(t / TRACK, 1.0)))
		if t >= TRACK:
			beat_t = 0.0
			boss.emit(Ev.SNIPER_WARN, origin)
		return
	beat_t += boss.frame_dt
	if not fired:
		_track(ppos)
		boss.set_glow(part, lerpf(0.5, 0.8, minf(beat_t / FIRE_AT, 1.0)))
		if not warned and beat_t >= BEAT:
			warned = true
			boss.emit(Ev.SNIPER_WARN, origin)
		if beat_t >= FIRE_AT:
			var flight := CONTACT_AT - beat_t              # 남은 시간: 탄이 이 나이에 패리 범위에 닿는다
			var speed := maxf(0.0, origin.distance_to(ppos) - Projectiles.SNIPE_MARGIN) / flight
			boss.shots.spawn(origin, direction * speed, 1.2, 0.0, 0.0,
				Projectiles.Kind.HOMING, Projectiles.SNIPE, flight)
			boss.set_glow(part, 1.0)
			boss.emit(Ev.BOLT, origin, {"sniper": true})
			fired = true
	elif beat_t >= CONTACT_AT + AFTER:
		boss.finish_attack()


func prefire_warning() -> bool:
	return not fired and beat_t >= BEAT


## 1박부터 탄이 닿기까지
func in_beats() -> bool:
	return beat_t >= 0.0 and beat_t < CONTACT_AT


## 한 번의 예고에 한 번 번쩍인다. 펄스 사이에도 기준 조준선은 남는다.
static func warning_pulse(progress: float) -> float:
	var wave := sin(PI * clampf(progress, 0.0, 1.0))
	return wave * wave


func draw() -> void:
	var canvas: CanvasItem = boss
	if not fired:
		var end := origin + direction * 3800.0
		var charge := clampf(t / TRACK, 0.0, 1.0)
		var tick := warning_pulse(beat_t / TICK_FLASH) if beat_t >= 0.0 else 0.0
		var pulse := warning_pulse((beat_t - BEAT) / FLASH) if prefire_warning() else 0.0
		var width := lerpf(2.5, 6.0, charge)
		canvas.draw_line(origin, end, Color(0.09, 0.07, 0.10, lerpf(0.32, 0.9, charge)), width + 4.0 + 9.0 * pulse)
		canvas.draw_line(origin, end, Color(Projectiles.C_BOLT, lerpf(0.22, 0.82, charge)), width + 4.0 * tick)
		if tick > 0.0:
			canvas.draw_circle(origin, 30.0, Color(FLASH_RIM, 0.55 * tick))
		if pulse > 0.0:
			canvas.draw_line(origin, end, Color(FLASH_RIM, pulse), 12.0)
			canvas.draw_line(origin, end, Color(FLASH_CORE, pulse), 6.0)
			canvas.draw_circle(origin, 40.0, Color(FLASH_RIM, 0.62 * pulse))
			canvas.draw_circle(origin, 24.0, Color(FLASH_CORE, pulse))
	elif beat_t < FIRE_AT + MUZZLE_FLASH:
		var k := clampf((beat_t - FIRE_AT) / MUZZLE_FLASH, 0.0, 1.0)
		var fade := 1.0 - k
		canvas.draw_arc(origin, lerpf(26.0, 72.0, k), 0.0, TAU, 24, Color(FLASH_RIM, fade), 4.0)
		canvas.draw_line(origin, origin + direction * 96.0, Color(FLASH_RIM, fade), 17.0 * fade)
		canvas.draw_circle(origin, 23.0 * fade, Color(FLASH_CORE, fade))
	_draw_ring(canvas)


## 락온 조준경: 1박에 나타나 돌며 조여 들고, 3박에 패리 범위에서 바로 선 모양으로 맞물린다
func _draw_ring(canvas: CanvasItem) -> void:
	if beat_t < 0.0 or beat_t > CONTACT_AT:
		return
	var k := clampf(beat_t / (2.0 * BEAT), 0.0, 1.0)
	var at: Vector2 = ship - boss.position                  # 몸 떨림(boss.position)을 상쇄해 기체에 맞춘다
	var lit := maxf(warning_pulse(beat_t / TICK_FLASH), warning_pulse((beat_t - BEAT) / FLASH))
	if k >= 1.0:
		lit = 1.0                                           # 맞물린 순간
	draw_lock(canvas, at, k, RING_FROM, RING_TO, Color(LOCK_COLOR.lerp(LOCK_FLASH, lit), 0.75 + 0.25 * k), 3.8 + 2.2 * lit)


## 조준경 그림 (튜토리얼도 쓴다). k: 0 = 1박, 1 = 누를 박자. 직각 꺾쇠 네 개 + 안쪽을 가리키는 눈금 네 개
static func draw_lock(canvas: CanvasItem, at: Vector2, k: float, from: float, to: float, color: Color, width: float) -> void:
	var r := lerpf(from, to, k)
	var scale := to / RING_TO
	var spin := LOCK_SPIN * pow(1.0 - k, 2.0)               # 3박에 0: 점점 느려지다 멈춘다
	var shade := Color(0.09, 0.07, 0.10, 0.75 * color.a)
	canvas.draw_arc(at, to, 0.0, TAU, 32, Color(color, 0.18 + 0.22 * k), 1.5)    # 맞물릴 자리 (패리 범위)
	var half := r * 0.9                                     # 꺾쇠가 이루는 네모의 반폭
	var leg := half * 0.46
	for i in 4:
		var turn := spin + i * PI * 0.5
		var corner := at + Vector2(half, half).rotated(turn)
		var bracket := PackedVector2Array([corner + Vector2(-leg, 0).rotated(turn), corner, corner + Vector2(0, -leg).rotated(turn)])
		canvas.draw_polyline(bracket, shade, width + 4.0)
		canvas.draw_polyline(bracket, color, width)
		var dir := Vector2.from_angle(turn)
		var outer := at + dir * (half + 10.0 * scale)
		var inner := at + dir * (half - 7.0 * scale)
		canvas.draw_line(outer, inner, shade, width + 3.0)
		canvas.draw_line(outer, inner, color, width * 0.8)
