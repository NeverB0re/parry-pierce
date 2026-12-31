extends "res://scripts/attacks/attack.gd"
const Projectiles := preload("res://scripts/projectiles.gd")
## 쌍둥이 나선 (강철 새 2페이즈의 여는 박): 두 날개 한가운데의 포구가 서로 반대로 도는 세 갈래 나선을 거울처럼 그린다.
## 도는 방향은 절반에서 한 번 뒤집혀 무늬가 되접힌다. 네 박마다 다른 포구 한 쌍이 플레이어를 겨눈 금색 탄(패리)을 쏜다.

const WIND := 0.8
const STEP := 0.11
const STEPS := 40
const ARMS := 3
const SPIN := 0.23                   # 한 박에 도는 각도
const CENTER := 3                    # 나선의 한가운데가 되는 포구
const GOLD_EVERY := 10
const GOLD_GUN := [6, 1, 5, 0]       # 금색 탄을 쏘는 포구 (두 날개가 함께)
const SMALL_SPEED := 310.0
const GOLD_SPEED := 410.0

var shot := 0
var turn_a := 0.0
var way := 1.0


func _init() -> void:
	kind = "bird_rotary"
	phase = "wind"
	way = 1.0 if randf() < 0.5 else -1.0
	turn_a = randf() * TAU


func _gold_gun(k: int) -> int:
	return GOLD_GUN[(k / GOLD_EVERY) % 4]


func step(_dt: float, ppos: Vector2) -> void:
	boss.fold_want = [0.0, 0.0]
	var now := t if phase == "fire" else t - WIND      # 첫 발 기준 시각
	if phase == "wind":
		boss.pose_want = [-0.3, -0.3]
		if t >= WIND:
			set_phase("fire")
			now = 0.0
	else:
		var beat := 0.2 * sin(t * 3.0)
		boss.pose_want = [beat, beat]
	while shot < STEPS and now >= shot * STEP:
		_fire(ppos)
		shot += 1
	if shot < STEPS:
		var k := shot + (GOLD_EVERY - 1 - shot % GOLD_EVERY)    # 다음 금색 탄의 박
		for s in 2:
			boss.arm(s * 7 + CENTER, shot * STEP - now)
			if k < STEPS:
				boss.arm(s * 7 + _gold_gun(k), k * STEP - now)
	elif now >= STEPS * STEP + 0.4:
		boss.release()
		boss.finish_attack()


func _fire(ppos: Vector2) -> void:
	var m: float = boss.bolt_mult()
	turn_a += SPIN * way * (1.0 if shot < STEPS / 2 else -1.0)
	for s in 2:
		var flip := 1.0 if s == 1 else -1.0
		var o: Vector2 = boss.cannon_origin(s * 7 + CENTER)
		for i in ARMS:
			var a := turn_a + TAU * i / ARMS
			for v in [1.0, 0.8]:
				boss.shots.spawn(o, Vector2(cos(a) * flip, sin(a)) * SMALL_SPEED * v * m, 9.0, 0.0, 0.0, Projectiles.Kind.SMALL)
		if shot % GOLD_EVERY == 4:
			boss.shots.spawn(o, (ppos - o).normalized() * 340.0 * m, 8.0, 0.0, 0.0, Projectiles.Kind.PURPLE)
		boss.fired(s * 7 + CENTER, 0.3)
		if shot % GOLD_EVERY == GOLD_EVERY - 1:
			var c := s * 7 + _gold_gun(shot)
			var g: Vector2 = boss.cannon_origin(c)
			boss.shots.spawn(g, (ppos - g).normalized() * GOLD_SPEED * m, 8.0)
			boss.emit(Ev.BOLT, g)
			boss.fired(c, 0.6)
