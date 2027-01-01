extends "res://scripts/attacks/attack.gd"
## 반응로 폭주 (코어 페이즈 전용, 고난도 탄막): 반응로가 달아오르며 맥동한 뒤 잔탄 고리를 RINGS 번 뿜는다.
## 고리마다 조금씩 돌려 쏘아 겹친 고리가 소용돌이 격자를 이루고, 그 틈으로 빠져나가야 한다.
## 두 고리마다 주탄 네 발이 십자로 나간다 (겨누지 않는다. 패리 → 리버스 드라이브로 반응로에 꽂을 기회).
## boss 에 필요한 것: bolt_mult()

const Projectiles := preload("res://scripts/projectiles.gd")
const WIND := 1.0
const RINGS := 8
const INTERVAL := 0.44
const COUNT := 20                    # 4엽 성화 바람개비 (꽃잎당 5발 밀집 화살촉 + 꽃잎 사이 넓은 통로)
const TWIST := 0.28                  # 고리마다 도는 라디안 (4줄기 선명한 회전 꽃잎 궤적)
const PETALS := 4
const PETAL_ARC := 0.46              # 꽃잎 하나의 각도 폭 (라디안, ~26도 → 사이 통로 ~64도)
const PETAL_SPD := [0.84, 1.02, 1.18, 1.02, 0.84]
const START_R := 150.0               # 반응로 장갑 바깥에서 나온다
const SMALL_SPEED := 215.0
const MAIN_SPEED := 300.0
const AFTER := 0.4
const C_WARN := Color(1.0, 0.3, 0.25)
const C_HOT := Color(1.0, 0.72, 0.3)

var origin := Vector2.ZERO
var rings := 0
var rings_n := RINGS
var base_ang := 0.0
var turn := 1.0


func _init(o: Vector2) -> void:
	kind = "overload"
	origin = o
	base_ang = randf() * TAU
	turn = 1.0 if randf() < 0.5 else -1.0


func step(_dt: float, _ppos: Vector2) -> void:
	if t < WIND:
		return
	var ft := t - WIND
	var m: float = boss.bolt_mult()
	while rings < rings_n and rings * INTERVAL <= ft:
		var off := base_ang + turn * rings * TWIST
		var per_petal := COUNT / PETALS
		for p in PETALS:
			var center_a := off + p * TAU / float(PETALS)
			for k in per_petal:
				var u := (float(k) / maxf(1.0, float(per_petal - 1))) - 0.5
				var a := center_a + u * PETAL_ARC
				var spd: float = SMALL_SPEED * float(PETAL_SPD[k % PETAL_SPD.size()])
				var d := Vector2.from_angle(a)
				boss.shots.spawn(origin + d * START_R, d * spd * m, 9.0, 0.0, 0.0, Projectiles.Kind.SMALL)
		if rings % 2 == 1:
			for q in 4:
				var md := Vector2.from_angle(off + q * PI * 0.5 + PI * 0.25)
				boss.shots.spawn(origin + md * START_R, md * MAIN_SPEED * m, 9.0)
		elif rings > 0:
			for q in 2:                                      # 짝수 고리마다 대칭 보라 유도탄 2발 혼합 (2P 보라 압박)
				var pd := Vector2.from_angle(off + q * PI)
				boss.shots.spawn(origin + pd * START_R, pd * (MAIN_SPEED * 1.05) * m, 5.2, 0.0, 0.0, Projectiles.Kind.PURPLE)
		boss.emit(Ev.BOLT, origin)
		rings += 1
	if rings >= rings_n and ft >= (rings_n - 1) * INTERVAL + AFTER:
		boss.finish_attack()


## 예고: 반응로 둘레로 붉은 고리가 조여 들고, 쏘는 동안엔 반응로 둘레가 달아오른다
func draw() -> void:
	var c: CanvasItem = boss.ink
	var bt: float = boss.t
	if t < WIND:
		var k := t / WIND
		var blink := 0.6 + 0.4 * sin(bt * 24.0)
		CombatArt.DotFx.arc(c, origin, START_R + 220.0 * (1.0 - k), CombatArt.DotFx.fade(C_WARN, (0.25 + 0.55 * k) * blink), 1.0, 0.0, TAU, 0.0)
		CombatArt.DotFx.disc(c, origin, roundi(START_R / CombatArt.U), Color(C_HOT, 0.12 * k))
		for j in 8:
			var a := base_ang + j * TAU / 8.0 + bt * turn
			CombatArt.DotFx.line(c, origin + Vector2.from_angle(a) * START_R, origin + Vector2.from_angle(a) * (START_R + 60.0 * k), CombatArt.DotFx.fade(C_HOT, 0.6 * k), 1.0, 0.0)
		return
	if rings < rings_n:
		CombatArt.DotFx.arc(c, origin, START_R, CombatArt.DotFx.fade(C_HOT, 0.5 + 0.3 * sin(bt * 30.0)), 2.0, 0.0, TAU, 0.0)
