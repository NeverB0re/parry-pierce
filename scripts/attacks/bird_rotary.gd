extends "res://scripts/attacks/attack.gd"
const Projectiles := preload("res://scripts/projectiles.gd")
## 회전 포격 (강철 새 2페이즈의 여는 박): 과부하로 다시 켜진 모든 포구가 시계 방향으로 차례차례 이어 쏜다 → 새 둘레를 도는 나선.
## 네 발에 한 발은 플레이어를 겨눈 금색 탄.

const WIND := 0.8
const STEP := 0.085
const TURNS := 3
const TURN := 0.4
const SMALL_SPEED := 320.0
const GOLD_SPEED := 370.0

var shot := 0
var way := 1


func _init() -> void:
	kind = "bird_rotary"
	phase = "wind"
	way = 1 if randf() < 0.5 else -1


## k 번째 차례의 포구: 오른쪽 위→아래, 왼쪽 아래→위
func _gun(k: int) -> int:
	var i := posmod(k * way, 14)
	return 7 + i if i < 7 else 13 - i


func step(_dt: float, ppos: Vector2) -> void:
	if phase == "wind":
		boss.pose_want = [-0.03, -0.03]
		for i in 14:
			boss.set_glow(_gun(i), clampf(t / WIND * 2.0 - i / 14.0, 0.0, 1.0))
		if t >= WIND:
			set_phase("fire")
		return
	while shot < TURNS * 14 and t >= shot * STEP:
		var c := _gun(shot)
		var o: Vector2 = boss.cannon_origin(c)
		var m: float = boss.bolt_mult()
		var sway := sin(shot * 0.45) * 0.3
		boss.set_glow(c, 0.0)
		boss.cool[c / 7] = 0.5
		if shot % 4 == 3:
			boss.shots.spawn(o, (ppos - o).normalized() * GOLD_SPEED * m, 8.0)
			boss.emit(Ev.BOLT, o)
		else:
			for k in 3:
				boss.shots.spawn(o, Vector2.from_angle(boss.gun_toward(c, ppos, TURN) + sway + (k - 1) * 0.22) * SMALL_SPEED * m, 9.0, 0.0, 0.0, Projectiles.Kind.SMALL)
		boss.set_glow(_gun(shot + 7), 1.0)
		shot += 1
	if shot >= TURNS * 14 and t >= shot * STEP + 0.4:
		boss.release()
		boss.finish_attack()


func draw() -> void:
	if phase == "wind":
		for i in range(3, 14, 4):
			CombatArt.muzzle_warn(boss.ink, boss.cannon_origin(_gun(i)), boss.glow_of(_gun(i)), t)
