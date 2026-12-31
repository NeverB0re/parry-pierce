extends "res://scripts/attacks/attack.gd"
const Projectiles := preload("res://scripts/projectiles.gd")
## 보라 깃털 산개 (강철 새, 패리 불가 탄 위주 패턴): 두 날개를 치켜들어 마름모 보라 탄을 깃털처럼 사방으로 흩뿌린다.
## 바깥으로 퍼지며 잠깐 머문 깃털들은 일정한 유도력으로 플레이어를 향해 한꺼번에 몰려든다 — 패리 불가이므로 돌진 회피(퍼펙트 회피 시 일반 동조 + 흡수)로 뚫는다.
## boss 에 필요한 것: live_guns(side), cannon_origin(c), arm(c, left, span), fired(c, power), pose_want, fold_want, bolt_mult(), release(), finish_attack()

const WIND := 0.72                   # 첫 물결 예고 (날개 펼침 + 포구 달아오름)
const WIND_NEXT := 0.62              # 이어지는 물결 예고
const REST := 0.42                   # 물결 사이 숨 돌리기
const AFTER := 0.45                  # 마지막 물결 뒤 마무리
const FAN_SPEED := 420.0             # 바깥으로 깃털처럼 퍼지는 초기 속도
const HOLD := 0.30                   # 짧게 산개한 뒤 물방울 유도탄처럼 부드럽게 꺾어 들어온다
const RUSH_SPEED := 520.0            # 유도 돌진 속도
const STEER := 1.90                  # 물방울 유도탄(2.0)에 가까운 일정 선회력 (지나치면 직진)
const LIFE := 4.8
const LIFT := Vector2(-0.48, 0.34)   # 치켜듦 → 내리침

var waves := 2
var wave := 0
var wind := WIND


func _init(count := 2) -> void:
	kind = "bird_feathers"
	phase = "wind"
	waves = count


func _wave_guns(s: int) -> Array[int]:
	var live: Array[int] = boss.live_guns(s)
	var pick := [0, 2, 4, 6] if wave % 2 == 0 else [0, 2, 5, 6]
	var out: Array[int] = []
	for g in pick:
		if s * 7 + g in live:
			out.append(s * 7 + g)
	if out.is_empty() and not live.is_empty():
		out.append(live[0])
	return out


func step(_dt: float, _ppos: Vector2) -> void:
	boss.fold_want = [0.0, 0.0]
	match phase:
		"wind":
			boss.pose_want = [LIFT.x, LIFT.x]
			var left := maxf(0.0, wind - t)
			for s in 2:
				for c in _wave_guns(s):
					boss.arm(c, left, wind)
			if t >= wind:
				_fire()
				wave += 1
				if wave < waves:
					set_phase("rest")
				else:
					set_phase("after")
		"rest":
			boss.pose_want = [LIFT.y, LIFT.y]
			if t >= REST:
				wind = WIND_NEXT
				set_phase("wind")
		"after":
			boss.pose_want = [LIFT.y, LIFT.y]
			if t >= AFTER:
				boss.release()
				boss.finish_attack()


func _fire() -> void:
	var m: float = boss.bolt_mult()
	var rush := RUSH_SPEED * m
	for s in 2:
		var flip := 1.0 if s == 1 else -1.0
		var guns := _wave_guns(s)
		var n := guns.size()
		for k in n:
			var c: int = guns[k]
			var o: Vector2 = boss.cannon_origin(c)
			var frac := 0.5 if n <= 1 else float(k) / float(n - 1)
			var a := lerpf(-0.35, 0.75, frac)
			var dir := Vector2(cos(a) * flip, sin(a))
			boss.shots.spawn(o, dir * FAN_SPEED, LIFE, 0.0, 0.0, Projectiles.Kind.PURPLE, 0, HOLD, rush, STEER)
			boss.fired(c, 0.7)
		if n > 0:
			boss.emit(Ev.BOLT, boss.cannon_origin(guns[n / 2]))
