extends "res://scripts/attacks/attack.gd"
## 저격: 같은 간격의 세 박자 "똑(예고) → 똑(번쩍) → 패리". 따라오는 조준 뒤 1박부터는 실제 월드 시간으로 잰다
## (보스가 사나워지거나 움찔해도 간격이 같다). 탄은 거리·이동과 상관없이 정해진 시각에 패리 범위에 닿는다. 피하려면 돌진 무적뿐.
## 연발(shots_total > 1): 패리해도 끊기지 않는다. 다음 발의 1박은 리버스 드라이브(조준·돌진)가 끝나고 VOLLEY_GAP 뒤에 시작한다.
const Projectiles := preload("res://scripts/projectiles.gd")
const DotFx := CombatArt.DotFx
const P := CombatArt.P
const TRACK := 0.86                  # 1박 전의 따라오는 조준 (보스 패턴 속도를 따른다)
const BEAT := 0.38                   # 박자 간격. 누를 박자(3박)는 1박에서 2 × BEAT 뒤
const LAG := 0.01                    # 3박보다 이만큼 늦게 패리 범위에 닿는다. 그 뒤 Projectiles.SNIPE_SETTLE 동안 몸으로 파고들고,
                                     # 그 안에 누르면 모두 PERFECT 다: 조준경이 맞물리는 순간의 앞뒤(약 -0.03 ~ +0.09초)를 받아 준다
const FLASH := 0.16                  # 2박의 번쩍임. 끝나면 발사
const FIRE_AT := BEAT + FLASH        # 1박부터 발사까지
const CONTACT_AT := 2.0 * BEAT + LAG # 1박부터 패리 범위에 닿기까지
const MIN_RANGE := 360.0
const AFTER := 0.1                   # 닿을 시각이 지난 뒤 다음 공격까지
const VOLLEY_GAP := 0.25             # 연발: 드라이브가 끝나고(놓친 발은 곧바로) 다음 1박까지
const RING_FROM := 170.0             # 기체를 향해 조여 드는 락온 조준경: 박자마다 한 단계씩, 3박에 패리 범위에서 맞물린다
const RING_TO := 38.0
const CLICK := 0.09                  # 찰칵: 박자 직전 이만큼 동안 90도 꺾이며 한 단계 작아져 박자에 딱 멈춘다. 그 사이에는 가만히 있다
const CLICK_LIT := 0.1               # 찰칵 멈춘 순간의 번쩍임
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
	if not fired:
		var charge := clampf(t / TRACK, 0.0, 1.0)
		var tick := warning_pulse(beat_t / TICK_FLASH) if beat_t >= 0.0 else 0.0
		var pulse := warning_pulse((beat_t - BEAT) / FLASH) if prefire_warning() else 0.0
		draw_aim(canvas, origin, origin + direction * 3800.0, charge, maxf(tick * 0.6, pulse))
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


## 조준선: 어두운 테두리 안에 금색 한 줄. 차지할수록 밝아지고, 박자(hot)마다 굵고 하얗게 번쩍인다
static func draw_aim(canvas: CanvasItem, from: Vector2, to: Vector2, charge: float, hot: float, u := DotFx.U) -> void:
	var thick := roundf(2.0 * hot)                         # 양옆으로 굵어지는 도트 수
	DotFx.line(canvas, from, to, P.AMBER[2 if charge < 0.35 else (3 if charge < 0.7 else 4)], 1.0, 1.0, u, P.AMBER[0], thick)
	if thick > 0.0:
		DotFx.line(canvas, from, to, P.AMBER[6], 1.0, 0.0, u, P.AMBER[0], thick - 1.0)


## 락온 조준경: 1박에 나타나 멈춰 있다가 2박·3박에 찰칵 꺾이며 작아진다. 마지막 찰칵이 누를 박자다
func _draw_ring(canvas: CanvasItem) -> void:
	if beat_t < 0.0 or beat_t > CONTACT_AT + Projectiles.SNIPE_SETTLE:
		return
	var k := clampf(beat_t / (2.0 * BEAT), 0.0, 1.0)
	var at := DotFx.snap(ship - boss.position)              # 몸 떨림(boss.position)을 상쇄해 기체에 맞춘다
	draw_lock(canvas, at, k, RING_FROM, RING_TO, k >= 1.0 or fmod(beat_t, BEAT) < CLICK_LIT)


## 조준경의 단계: 0(1박) → 1(2박) → 2(누를 박자). 박자 직전에만 움직이고, 점점 빨라져 박자에 딱 멈춘다
static func lock_stage(k: float) -> float:
	var beats := clampf(k, 0.0, 1.0) * 2.0
	var into := (beats - floorf(beats) - 1.0) * BEAT / CLICK + 1.0
	return floorf(beats) + pow(maxf(into, 0.0), 2.0)


## 조준경 그림 (튜토리얼도 쓴다). k: 0 = 1박, 1 = 누를 박자. 원호 네 조각 + 안쪽을 가리키는 눈금 네 개.
## 색은 진홍이고 누를 박자에만 금색 (색 규칙의 예외: 탄·조준선은 늘 금색). 적의 조준경은 둥글고, 네모는 내 조준경(player.gd _reticle)이다. u = 도트 한 칸의 크기
static func draw_lock(canvas: CanvasItem, at: Vector2, k: float, from: float, to: float, lit: bool, u := DotFx.U) -> void:
	var stage := lock_stage(k)
	var r := roundf(lerpf(from, to, stage * 0.5) / u) * u
	var spin := stage * PI * 0.5                            # 박자마다 90도: 멈춰 있을 때는 늘 바로 선 모양
	var tick := maxf(3.0, roundf(to / u * 0.2)) * u
	DotFx.arc(canvas, at, to, P.BLOOD[2], 1.0, 0.0, TAU, 0.0, u)          # 맞물릴 자리 (패리 범위)
	# 색: 멈춰 있으면 진홍, 1박·2박에는 밝고 굵은 선홍으로 번쩍, 누를 3박에만 패리의 금색 (금색 조준경 = 지금 누른다)
	var press := stage >= 2.0
	var ring: Color = P.AMBER[4] if press else P.BLOOD[4 if lit else 3]
	var notch: Color = P.AMBER[5] if press else P.BLOOD[5 if lit else 4]
	for i in 4:
		var turn := spin + i * PI * 0.5
		var mid := turn + PI * 0.25                          # 눈금 사이에 원호, 눈금 자리는 비운다
		DotFx.arc(canvas, at, r, ring, 3.0 if lit else 2.0, mid - ARC_HALF, mid + ARC_HALF, 1.0, u, P.BLOOD[0])
		var dir := Vector2.from_angle(roundf(turn / (PI * 0.25)) * PI * 0.25).round()      # 눈금은 가로·세로·대각선으로만 (비스듬하면 삐뚤어 보인다)
		var mark := at + (Vector2.from_angle(turn) * r / u).round() * u
		var long := roundf(tick / dir.length() / u) * u
		DotFx.line(canvas, mark + dir * long, mark - dir * roundf(long / u * 0.7) * u, notch, 1.0, 1.0, u, P.BLOOD[0])
