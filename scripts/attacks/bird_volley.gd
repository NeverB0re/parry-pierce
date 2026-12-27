extends "res://scripts/attacks/attack.gd"
const Projectiles := preload("res://scripts/projectiles.gd")
## 날개 포격 (강철 새 1페이즈의 여는 박): 두 날개의 포구가 바깥에서 안으로 차례로 불을 뿜어 부채를 만들고, 날개를 되치며 두 번 더 쏜다. 가운데 물결은 두 부채가 안쪽으로 엇갈린다.
## 잔탄이 부채를 이루고 금색 탄(패리)이 사이사이에 섞인다. 셀이 부서진 날개는 포구 절반이 꺼져 그쪽 부채가 성기다.
## boss 에 필요한 것: live_guns(side), cannon_origin(c), gun_toward(c, to, limit), pose_want, cool, set_glow, bolt_mult()

const WIND := 0.85
const STEP := 0.09
const WAVES := 3
const REST := 0.34                   # 두 물결 사이
const TURN := 0.55                   # 포신이 플레이어 쪽으로 도는 한계
const CROSS := 0.24                  # 가운데 물결이 안쪽으로 엇갈리는 각도
const SMALL_SPEED := [300.0, 390.0]
const GOLD_SPEED := 400.0
const LIFT := Vector2(-0.4, 0.34)    # 쏘는 동안 날개가 오가는 자세 (치켜듦, 내림)

var wave := 0
var shot := 0
var end_t := 0.0


func _init() -> void:
	kind = "bird_volley"
	phase = "wind"


func step(_dt: float, ppos: Vector2) -> void:
	match phase:
		"wind":
			boss.pose_want = [LIFT.x, LIFT.x]
			boss.fold_want = [0.0, 0.0]
			for s in 2:
				for c in boss.live_guns(s):
					boss.set_glow(c, clampf(t / WIND * 1.5 - (c % 7) * 0.07, 0.0, 1.0))
			if t >= WIND:
				set_phase("fire")
		"fire":
			var k := smoothstep(0.0, 1.0, minf(1.0, t / (7.0 * STEP)))
			var w := lerpf(LIFT.x, LIFT.y, k if wave % 2 == 0 else 1.0 - k)
			boss.pose_want = [w, w]
			while shot < 7 and t >= shot * STEP:
				_fire(shot if wave % 2 == 0 else 6 - shot, ppos)
				shot += 1
			if shot >= 7 and t >= 7 * STEP + REST:
				wave += 1
				shot = 0
				if wave >= WAVES:
					boss.release()
					boss.finish_attack()
					return
				for s in 2:
					for c in boss.live_guns(s):
						boss.set_glow(c, 1.0)
				t = 0.0


func _fire(g: int, ppos: Vector2) -> void:
	var m: float = boss.bolt_mult()
	for s in 2:
		var c := s * 7 + g
		if not c in boss.live_guns(s):
			continue
		var o: Vector2 = boss.cannon_origin(c)
		var a: float = boss.gun_toward(c, ppos, TURN)
		boss.set_glow(c, 0.0)
		boss.kick_back(s, 0.6)
		if g % 2 == 0 and g > 0:
			boss.shots.spawn(o, Vector2.from_angle(a) * GOLD_SPEED * m, 8.0)
			boss.emit(Ev.BOLT, o)
		var across := (CROSS if s == 1 else -CROSS) if wave == 1 else 0.0
		for v in SMALL_SPEED:
			for k in [-0.09, 0.09]:
				boss.shots.spawn(o, Vector2.from_angle(a + k + across) * v * m, 9.0, 0.0, 0.0, Projectiles.Kind.SMALL)
	if g % 2 == 1:                       # 어깨 포대: 날개 포구 사이의 박마다 번갈아 조준
		var c := 14 + (g / 2 + wave) % 2
		var o: Vector2 = boss.cannon_origin(c)
		boss.shots.spawn(o, (ppos - o).normalized() * GOLD_SPEED * m, 8.0)
		boss.emit(Ev.BOLT, o)


func draw() -> void:
	if phase != "wind":
		return
	for s in 2:
		for c in boss.live_guns(s):
			if (c % 7) % 2 == 0:
				CombatArt.muzzle_warn(boss.ink, boss.cannon_origin(c), boss.glow_of(c), t)
