extends "res://scripts/attacks/attack.gd"
## 저격: 같은 간격의 세 박자 "똑(예고) → 똑(번쩍) → 빵!(발사 = 패리)". 따라오는 조준 뒤 1박부터는 실제 월드 시간으로 잰다
## (보스가 사나워지거나 움찔해도 간격이 같다). 탄은 거리·이동과 상관없이 정해진 시각에 패리 범위에 닿는다. 피하려면 돌진 무적뿐.
## 연발(shots_total > 1): 패리해도 끊기지 않는다. 다음 발의 1박은 리버스 드라이브(조준·돌진)가 끝나고 VOLLEY_GAP 뒤에 시작한다.
const Projectiles := preload("res://scripts/projectiles.gd")
const DotFx := CombatArt.DotFx
const P := CombatArt.P
const TRACK := 0.86                  # 1박 전의 따라오는 조준 (보스 패턴 속도를 따른다)
const PRE_LOCK := 0.35               # 1박 이 시간 전부터 바깥 조준경이 기체 둘레에 미리 나타나 예고한다
const BEAT := 0.42                   # 박자 간격 (v0.255: 0.38 → 0.42, 초보 대응 여유). 3박 = 1박에서 2 × BEAT 뒤
const FLASH := 0.16                  # 2박의 번쩍임
const FIRE_AT := 2.0 * BEAT          # 발사 = 3박: 차지음이 끝나며 발사음("빵!")이 나는 순간이 곧 누를 순간이다 (소리만 듣고도 막게)
const FLIGHT := 0.04                 # 발사부터 패리 범위에 닿기까지. 그 뒤 Projectiles.SNIPE_SETTLE 동안 몸으로 파고들고,
                                     # 그 안에 누르면 모두 PERFECT 다: "빵!"과 그 살짝 뒤까지 받아 준다
const CONTACT_AT := FIRE_AT + FLIGHT # 1박부터 패리 범위에 닿기까지
const MIN_RANGE := 360.0
const AFTER := 0.1                   # 닿을 시각이 지난 뒤 다음 공격까지
const VOLLEY_GAP := 0.25             # 연발: 드라이브가 끝나고(놓친 발은 곧바로) 다음 1박까지
const RING_FROM := 170.0             # 기체를 향해 돌며 빨려들듯 조여 드는 락온 조준경: 3박에 패리 범위에서 맞물려 멈춘다
const RING_TO := 38.0
const LOCK_SPIN := PI * 1.5          # 조준경이 1박부터 3박까지 도는 각도 (점점 느려진다)
const ARC_HALF := 0.54                 # 원호 한 조각의 반각 (조각 사이 틈은 약 28도)
const TICK_FLASH := 0.14             # 1박의 점멸
const MUZZLE_FLASH := 0.12

var origin := Vector2.ZERO
var direction := Vector2.DOWN
var fired := false
var warned := false
var beat_t := -1.0                   # 1박부터 흐른 실제 월드 시간 (음수 = 아직 따라오는 조준)
var ship := Vector2.ZERO             # 링을 그릴 기체 위치
var shots_total := 1
var shot_i := 0                      # 지금 몇 번째 발인가 (0부터)
var waiting := false                 # 연발: 다음 1박을 기다리는 중
var wait_t := 0.0


func _init(cannon: int, count := 1) -> void:
	kind = "snipe"
	part = cannon
	shots_total = count
	outlives_part = count > 1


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
		if waiting:
			boss.set_glow(part, 0.5)
			wait_t = 0.0 if boss.player_driving else wait_t + boss.frame_dt
			if wait_t >= VOLLEY_GAP - 0.001:
				waiting = false
				_begin_beats()
			return
		boss.set_glow(part, lerpf(0.1, 0.5, minf(t / TRACK, 1.0)))
		if t >= TRACK:
			_begin_beats()
		return
	beat_t += boss.frame_dt
	if not fired:
		_track(ppos)
		boss.set_glow(part, lerpf(0.5, 0.8, minf(beat_t / FIRE_AT, 1.0)))
		if not warned and beat_t >= BEAT:
			warned = true
			boss.emit(Ev.SNIPER_WARN, origin, {"beat": 2})
		if beat_t >= FIRE_AT:
			var flight := CONTACT_AT - beat_t              # 남은 시간: 탄이 이 나이에 패리 범위에 닿는다
			var gap := maxf(0.0, origin.distance_to(ppos) - Projectiles.SNIPE_MARGIN)
			boss.shots.spawn(origin, direction * gap / flight, 1.2, 0.0, 0.0,
				Projectiles.Kind.HOMING, Projectiles.SNIPE, flight, 0.0, Projectiles.snipe_curve(gap, flight))
			boss.set_glow(part, 1.0)
			boss.emit(Ev.BOLT, origin, {"sniper": true})
			fired = true
	elif beat_t >= CONTACT_AT + AFTER or _shot_parried():
		if shot_i + 1 < shots_total:
			_next_shot()
		elif shots_total == 1 or not boss.player_driving:     # 연발의 마지막 발은 드라이브가 끝난 뒤에 자리를 비운다
			boss.finish_attack()


func _begin_beats() -> void:
	beat_t = 0.0
	boss.emit(Ev.SNIPER_WARN, origin)


func _next_shot() -> void:
	shot_i += 1
	fired = false
	warned = false
	beat_t = -1.0
	waiting = true
	wait_t = 0.0
	if boss.has_method("sniper_next"):                    # 발마다 다른 포구
		part = boss.sniper_next(part)


## 연발: 쏜 탄을 패리해 드라이브 중이면 다음 포구가 곧바로 겨눈다 (박자는 드라이브가 끝나야 시작한다).
## 조준하는 동안 다음에 쏠 포구가 보여야 그 포구를 때려 끊을 수 있다
func _shot_parried() -> bool:
	return shot_i + 1 < shots_total and boss.player_driving and not boss.shots.grp.has(Projectiles.SNIPE)


## 아직 쏘지 않은 동안(겨누는 중 ~ 발사 직전) 이 일격이 쏘는 시스템에 맞았는가
func jammed_by(hit: Dictionary) -> bool:
	return not fired and boss.hits_sniper(hit, part)


func prefire_warning() -> bool:
	return not fired and beat_t >= BEAT


## 1박부터 탄이 몸에 박히기까지
func in_beats() -> bool:
	return beat_t >= 0.0 and beat_t < CONTACT_AT + Projectiles.SNIPE_SETTLE


## 한 번의 예고에 한 번 번쩍인다. 펄스 사이에도 기준 조준선은 남는다.
static func warning_pulse(progress: float) -> float:
	var wave := sin(PI * clampf(progress, 0.0, 1.0))
	return wave * wave


func draw() -> void:
	var canvas: CanvasItem = boss.ink
	var at := DotFx.snap(ship - boss.position)
	if not fired:
		var charge := clampf(t / TRACK, 0.0, 1.0)
		var tick := warning_pulse(beat_t / TICK_FLASH) if beat_t >= 0.0 else 0.0
		var pulse := warning_pulse((beat_t - BEAT) / FLASH) if prefire_warning() else 0.0
		draw_aim(canvas, origin, at, charge, maxf(tick * 0.6, pulse))
		var hot := maxf(tick * 0.7, pulse)
		if hot > 0.05:
			CombatArt.glow(canvas, origin, 11.0 * hot, P.AMBER)
	elif beat_t < FIRE_AT + MUZZLE_FLASH:
		var k := clampf((beat_t - FIRE_AT) / MUZZLE_FLASH, 0.0, 1.0)
		DotFx.arc(canvas, DotFx.snap(origin), lerpf(26.0, 72.0, k), P.AMBER[5 - int(k * 3.0)], 1.0)
		DotFx.taper(canvas, origin, origin + direction * 110.0, 6.0 * (1.0 - k) * DotFx.U, 0.0, P.AMBER[5])
		if k < 0.8:
			CombatArt.glow(canvas, origin, 7.0 * (1.0 - k), P.AMBER)
	_draw_ring(canvas)


## 조준선: 공격 레이저로 오해하지 않도록 외곽선 없는 가늘고 반투명한 점선(레이저 사이트)으로 포구 → 기체까지만 잇는다
static func draw_aim(canvas: CanvasItem, from: Vector2, to: Vector2, charge: float, hot: float, u := DotFx.U) -> void:
	var d := to - from
	var dist := d.length()
	if dist < u * 2.0:
		return
	var dir := d / dist
	var col_base: Color = P.AMBER[4 if hot > 0.2 else (3 if charge > 0.55 else 2)]
	var col := Color(col_base.r, col_base.g, col_base.b, clampf(0.35 + 0.35 * charge + 0.25 * hot, 0.35, 0.88))
	var dash := 5.0 * u
	var step_len := 10.0 * u
	var x := 0.0
	while x < dist:
		var a := from + dir * x
		var b := from + dir * minf(x + dash, dist)
		DotFx.line(canvas, a, b, col, 1.0, 0.0, u)
		x += step_len


## 락온 조준경: 1박 PRE_LOCK 전부터 바깥 크기로 미리 나타나고, 1박~3박 동안 안쪽 금색 기준 원에 맞물리도록 조여 든다
func _draw_ring(canvas: CanvasItem) -> void:
	var at := DotFx.snap(ship - boss.position)              # 몸 떨림(boss.position)을 상쇄해 기체에 맞춘다
	if beat_t < 0.0:
		if not waiting and t >= TRACK - PRE_LOCK:
			draw_lock(canvas, at, 0.0, RING_FROM, RING_TO, false, DotFx.U, true)
			draw_beats(canvas, at + Vector2(0.0, -(RING_FROM + 26.0)), 0, DotFx.U)
		return
	if beat_t > CONTACT_AT + Projectiles.SNIPE_SETTLE:
		return
	var k := clampf(beat_t / FIRE_AT, 0.0, 1.0)
	var lit := maxf(warning_pulse(beat_t / TICK_FLASH), warning_pulse((beat_t - BEAT) / FLASH))
	var beats_on := 3 if k >= 1.0 else (2 if beat_t >= BEAT else 1)
	draw_lock(canvas, at, k, RING_FROM, RING_TO, k >= 1.0 or lit > 0.4)
	draw_beats(canvas, at + Vector2(0.0, -(RING_FROM + 26.0)), beats_on, DotFx.U)


## 조준경 그림 (튜토리얼도 쓴다). 안쪽 금색 기준 원 + 수축하는 바깥 원호 넷 + 눈금 넷.
## 줄어드는 바깥 링이 안쪽 금색 원과 딱 겹치는 순간(k = 1.0)이 패리 타이밍이다.
static func draw_lock(canvas: CanvasItem, at: Vector2, k: float, from: float, to: float, lit: bool, u := DotFx.U, pre := false) -> void:
	var r := roundf(lerpf(from, to, k) / u) * u
	var spin := LOCK_SPIN * pow(1.0 - k, 2.0)               # 3박에 0: 점점 느려지다 멈춘다
	var tick := maxf(3.0, roundf(to / u * 0.2)) * u
	var press := k >= 1.0
	var inner_col: Color = P.AMBER[6] if press else (P.AMBER[4] if lit else Color(P.AMBER[3], 0.55 if pre else 0.9))
	DotFx.arc(canvas, at, to, inner_col, 2.0 if press else 1.0, 0.0, TAU, 1.0 if press else 0.0, u, P.AMBER[0])
	var ring: Color = P.AMBER[5] if press else (Color(P.BLOOD[4], 0.55) if pre else P.BLOOD[5 if lit else 4])
	var notch: Color = P.AMBER[6] if press else (Color(P.BLOOD[5], 0.55) if pre else (P.AMBER[4] if lit else P.BLOOD[5]))
	var out_col: Color = P.AMBER[0] if press else P.BLOOD[0]
	for i in 4:
		var turn := spin + i * PI * 0.5
		var mid := turn + PI * 0.25                          # 눈금 사이에 원호, 눈금 자리는 비운다
		DotFx.arc(canvas, at, r, ring, 3.0 if (lit or press) else (1.0 if pre else 2.0), mid - ARC_HALF, mid + ARC_HALF, 0.0 if pre else 1.0, u, out_col)
		var dir := Vector2.from_angle(roundf(turn / (PI * 0.25)) * PI * 0.25).round()
		var mark := at + (Vector2.from_angle(turn) * r / u).round() * u
		var long := roundf(tick / dir.length() / u) * u
		DotFx.line(canvas, mark + dir * long, mark - dir * roundf(long / u * 0.7) * u, notch, 1.0, 0.0 if pre else 1.0, u, out_col)


## 조준경 위 3박자 점 (■ ■ ◆): 1박·2박 빨강 → 3박 금색 마름모
static func draw_beats(canvas: CanvasItem, at: Vector2, beats_on: int, u := DotFx.U) -> void:
	var c := (at / u).round() * u
	for i in 3:
		var bx := c.x + (i - 1) * 11.0 * u
		var by := c.y
		var on := i < beats_on
		if i == 2:
			var col: Color = P.AMBER[5] if on else P.AMBER[1]
			for dy in range(-3, 4):
				var hw := (3 - absi(dy)) * u
				canvas.draw_rect(Rect2(bx - hw - u, by + dy * u, hw * 2.0 + 3.0 * u, u), P.IRON[0])
			for dy in range(-2, 3):
				var hw := (2 - absi(dy)) * u
				canvas.draw_rect(Rect2(bx - hw, by + dy * u, hw * 2.0 + u, u), col)
			if on:
				canvas.draw_rect(Rect2(bx, by, u, u), P.AMBER[6])
		else:
			var col: Color = P.BLOOD[5] if on else P.BLOOD[1]
			canvas.draw_rect(Rect2(bx - 3.0 * u, by - 3.0 * u, 7.0 * u, 7.0 * u), P.IRON[0])
			canvas.draw_rect(Rect2(bx - 2.0 * u, by - 2.0 * u, 5.0 * u, 5.0 * u), col)
