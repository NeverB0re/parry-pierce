extends "res://scripts/attacks/attack.gd"
## 부채 탄막: 조준선이 플레이어를 따라가다가, 넓은 부채꼴로 잔탄을 WAVES 번 쏜다. 각 부채의 한가운데 한 발은 주탄.
## hard(코어 페이즈): 부채 4번, 탄 17개, 간격 짧게.
## boss 에 필요한 것: set_glow(c, v), glow_of(c), bolt_mult()

const Projectiles := preload("res://scripts/projectiles.gd")
const WIND := 1.0
const WAVES := 3
const INTERVAL := 0.5
const COUNT := 13                    # 부채 하나의 탄 수 (가운데 = 주탄)
const SPREAD := 1.5                  # 부채 전체 각도 (라디안)
const SMALL_SPEED := 300.0
const MAIN_SPEED := 360.0

var cannon := -1
var origin := Vector2.ZERO
var aim := 0.0
var waves := 0
var wave_n := WAVES
var count := COUNT
var interval := INTERVAL
var wind := WIND                     # 예고(조준선) 시간
var spread := SPREAD
var pair: Array = []                 # 좌우 두 발사점 [[번호, 위치, 방향]] — 부채마다 번갈아 쏜다. 부서진 포탑 쪽은 멎는다 (비면 발사점 하나)
var fixed := false                   # 고정: 플레이어를 겨누지 않고 aim 방향으로, 부채마다 반 칸씩 어긋나게 (틈이 번갈아 생긴다)


func _init(c: int, o: Vector2, ppos: Vector2, hard := false) -> void:
	kind = "fan"
	cannon = c
	part = c
	origin = o
	aim = (ppos - o).angle()
	if hard:
		wave_n = 4
		count = 17
		interval = 0.4


func step(_dt: float, ppos: Vector2) -> void:
	if not pair.is_empty():
		_step_pair(1.0 - exp(-10.0 * _dt))
		return
	if t < wind:
		boss.set_glow(cannon, t / wind)
		if not fixed:
			aim = source_angle(cannon,ppos,origin)
		origin=aim_source(cannon,aim,origin,1.0-exp(-10.0*_dt))
		return
	if t >= wind + waves * interval:
		if not fixed:
			aim = source_angle(cannon,ppos,origin)
		var shift := (0.5 * spread / (count - 1)) if fixed and waves % 2 == 1 else 0.0
		origin=aim_source(cannon,aim+shift,origin)
		_volley(cannon, origin, aim + shift)
		waves += 1
		if waves >= wave_n:
			boss.finish_attack()
		return
	origin = aim_source(cannon, aim, origin, 1.0 - exp(-10.0 * _dt))


func _step_pair(weight: float) -> void:
	for e in pair:                                    # 양쪽 포신이 쏠 방향을 겨눈 채 따라 돈다
		if _live(e[0]):
			e[1] = aim_source(e[0], e[2], e[1], weight)
	if t < wind:
		for e in pair:
			if _live(e[0]):
				boss.set_glow(e[0], t / wind)
		return
	if t < wind + waves * interval:
		return
	var e: Array = pair[waves % pair.size()]
	if _live(e[0]):
		var shift := (0.5 * spread / (count - 1)) if (waves / pair.size()) % 2 == 1 else 0.0   # 같은 쪽의 다음 부채는 반 칸 어긋난다
		e[1] = aim_source(e[0], e[2] + shift, e[1])
		_volley(e[0], e[1], e[2] + shift)
	waves += 1
	if waves >= wave_n:
		boss.finish_attack()


## 부위 번호(0 이상)의 발사점은 그 부위가 살아 있어야 쏜다
func _live(c: int) -> bool:
	return c < 0 or boss.part_alive(c)


## 부채 하나: 한가운데 주탄(화살촉 끝), 나머지는 V자 대형으로 펼쳐지는 잔탄
func _volley(c: int, o: Vector2, mid: float) -> void:
	var m: float = boss.bolt_mult()
	var half := (count - 1) / 2
	var half_f := maxf(1.0, (count - 1) * 0.5)
	for k in count:
		var a := mid + (k - half) * spread / (count - 1)
		if k == half:
			boss.shots.spawn(o, Vector2.from_angle(a) * MAIN_SPEED * m, 9.0)
		else:
			var norm := absf(float(k) - (count - 1) * 0.5) / half_f
			var spd := SMALL_SPEED * lerpf(1.12, 0.84, norm)
			boss.shots.spawn(o, Vector2.from_angle(a) * spd * m, 9.0, 0.0, 0.0, Projectiles.Kind.SMALL)
	boss.emit(Ev.BOLT, o)
	boss.set_glow(c, 1.0)


## 예고: 발사구가 달아오른다 (포신은 쏠 쪽을 겨눈다). 궤도선은 긋지 않는다
func draw() -> void:
	if t >= wind + 0.3:
		return
	if pair.is_empty():
		CombatArt.muzzle_warn(boss.ink, origin, boss.glow_of(cannon), t)
		return
	for e in pair:
		if _live(e[0]):
			CombatArt.muzzle_warn(boss.ink, e[1], boss.glow_of(e[0]), t)
