extends "res://scripts/attacks/attack.gd"
const Projectiles := preload("res://scripts/projectiles.gd")
## 쌍둥이 나선 (강철 새 2페이즈의 여는 박): 두 날개 한가운데의 포구가 서로 반대로 도는 세 갈래 나선을 거울처럼 그린다.
## 도는 방향은 절반에서 한 번 뒤집혀 무늬가 되접힌다. 네 박마다 다른 포구 한 쌍이 플레이어를 겨눈 금색 탄(패리)을 쏜다.

const WIND := 0.65
const STEP := 0.055                  # 2배 촘촘한 박 + 단일 속도로 매끄러운 쌍둥이 리본 나선을 그린다
const STEPS := 80                    # 총 발사 시간 = 4.40초 (기존 40 * 0.11 과 동일)
const ARMS := 4                      # 4줄기 쌍둥이 리본으로 확장된 2900px 폭풍 하늘을 화려하게 수놓는다
const SPIN := 0.105                  # 한 박에 도는 각도 (초당 회전 속도 유지, 중간에 방향 반전)
const CENTER := 3                    # 나선의 한가운데가 되는 포구
const GOLD_EVERY := 20               # 1.10초마다 금탄 한 쌍 (기존 10 * 0.11 과 동일)
const GOLD_GUN := [6, 1, 5, 0]       # 금색 탄을 쏘는 포구 (두 날개가 함께)
const SMALL_SPEED := 315.0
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


func _is_ribbon_shot(k: int) -> bool:
	return (k % 12) < 11             # 11발 연속 리본 호 + 1박 짧은 숨표(끊김 없이 화려한 쌍둥이 나선)


func _next_center_shot(from: int) -> int:
	var k := from
	while k < STEPS:
		if _is_ribbon_shot(k) or (k % GOLD_EVERY == GOLD_EVERY / 2 - 1):
			return k
		k += 1
	return STEPS


func step(_dt: float, ppos: Vector2) -> void:
	boss.fold_want = [0.0, 0.0]
	var now := t if phase == "fire" else t - WIND      # 첫 발 기준 시각
	if phase == "wind":
		boss.pose_want = [-0.3, -0.3]
		if t >= WIND:
			set_phase("fire")
			now = 0.0
	else:
		boss.pose_want = [-0.16, -0.16]                # 발사 중 날개를 고정해 나선 궤적이 흐트러지지 않게 한다
	while shot < STEPS and now >= shot * STEP:
		_fire(ppos)
		shot += 1
	if shot < STEPS:
		var ck := _next_center_shot(shot)
		var gk := shot + (GOLD_EVERY - 1 - shot % GOLD_EVERY)    # 다음 금색 탄의 박
		for s in 2:
			if ck < STEPS:
				boss.arm(s * 7 + CENTER, ck * STEP - now)
			if gk < STEPS:
				boss.arm(s * 7 + _gold_gun(gk), gk * STEP - now)
	elif now >= STEPS * STEP + 0.12:
		boss.release()
		boss.finish_attack()


func _fire(ppos: Vector2) -> void:
	var m: float = boss.bolt_mult()
	turn_a += SPIN * way * (1.0 if shot < STEPS / 2 else -1.0)
	var ribbon := _is_ribbon_shot(shot)
	var purp := (shot % GOLD_EVERY == GOLD_EVERY / 2 - 1)
	var gold := (shot % GOLD_EVERY == GOLD_EVERY - 1)
	for s in 2:
		var flip := 1.0 if s == 1 else -1.0
		var o: Vector2 = boss.cannon_origin(s * 7 + CENTER)
		if ribbon:
			for i in ARMS:
				var a := turn_a + TAU * i / ARMS
				boss.shots.spawn(o, Vector2(cos(a) * flip, sin(a)) * SMALL_SPEED * m, 9.0, 0.0, 0.0, Projectiles.Kind.SMALL)
		if purp:
			boss.shots.spawn(o, (ppos - o).normalized() * 340.0 * m, 8.0, 0.0, 0.0, Projectiles.Kind.PURPLE)
		if ribbon or purp:
			boss.fired(s * 7 + CENTER, 0.3)
		if gold:
			var c := s * 7 + _gold_gun(shot)
			var g: Vector2 = boss.cannon_origin(c)
			boss.shots.spawn(g, (ppos - g).normalized() * GOLD_SPEED * m, 8.0)
			boss.emit(Ev.BOLT, g)
			boss.fired(c, 0.6)
