extends "res://scripts/attacks/attack.gd"
const Projectiles := preload("res://scripts/projectiles.gd")
## 다연장 미사일 (강철 새의 어깨 포대): 두 어깨의 발사통 여섯 개가 차례로 달아오르고, 위·바깥으로 활짝 쏟아낸 뒤 휘어 들어온다.
## 한 차례 = 어깨마다 금색 유도탄 2발(패리) + 거울처럼 벌어지는 잔탄 부채. 부서진 어깨에서는 나오지 않는다.
## boss 에 필요한 것: live_shoulders(), cannon_origin(c), turn(v), arm(c, left, span), fired(c), pose_want, settle(), bolt_mult()

const WIND := 0.8
const GAP := 0.62                    # 차례 사이
const PAIR := 0.13                   # 한 어깨의 유도탄 두 발 사이
const LIFE := 7.0
const HOMING_SPEED := 340.0
const HOMING_AT := [-0.62, -1.12]    # 유도탄이 튀어 나가는 방향 (오른쪽 어깨 기준, 수평에서 위로)
const FAN := 6
const FAN_FROM := 0.2                # 잔탄 부채 (오른쪽 어깨 기준: 바깥 수평 아래 → 안쪽 아래)
const FAN_TO := 2.1
const FAN_SPEED := 310.0
const TUBE := [Vector2(-5.5, -10), Vector2(5, -10), Vector2(-5, 0), Vector2(6, 0), Vector2(-4, 10), Vector2(7, 10)]  # 발사통 (포대 가운데 기준 도트)

var salvos := 3
var shot := 0                        # 유도탄 순번 (차례 × 2 + 몇째)


func _init(count := 3) -> void:
	kind = "bird_missile"
	phase = "wind"
	salvos = count


func _at(k: int) -> float:
	return WIND + (k / 2) * GAP + (k % 2) * PAIR


func step(_dt: float, _ppos: Vector2) -> void:
	var guns: Array[int] = boss.live_shoulders()
	boss.settle()
	var w := -0.24 + 0.1 * sin(boss.t * 9.0)
	boss.pose_want = [w, w]
	boss.fold_want = [0.0, 0.0]
	while shot < salvos * 2 and t >= _at(shot):
		if phase == "wind":
			phase = "fire"               # t 는 이어서 센다
		for c in guns:
			_fire(c, shot)
		shot += 1
	if shot < salvos * 2:
		for c in guns:
			boss.arm(c, _at(shot) - t, 0.6)
	elif t >= _at(shot - 1) + 0.6:
		boss.release()
		boss.finish_attack()


func _fire(c: int, k: int) -> void:
	var m: float = boss.bolt_mult()
	var flip := 1.0 if c % 2 == 1 else -1.0
	var tube: Vector2 = TUBE[k % 6]
	var o: Vector2 = boss.cannon_origin(c) + boss.turn(Vector2(tube.x * flip, tube.y) * CombatArt.U)
	var a: float = HOMING_AT[k % 2]
	boss.shots.spawn(o, Vector2(cos(a) * flip, sin(a)) * HOMING_SPEED * m, LIFE, 0.0, 0.0, Projectiles.Kind.HOMING)
	boss.emit(Ev.BOLT, o)
	boss.fired(c)
	if k % 2 == 1:
		return
	for i in FAN:
		var b := lerpf(FAN_FROM, FAN_TO, (i + (0.5 if k % 4 == 2 else 0.0)) / FAN)
		var v := FAN_SPEED * (1.0 + 0.16 * (i % 2))
		boss.shots.spawn(o, Vector2(cos(b) * flip, sin(b)) * v * m, 9.0, 0.0, 0.0, Projectiles.Kind.SMALL)
