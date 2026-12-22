extends "res://scripts/attacks/attack.gd"
## 유도탄: 사일로(또는 코어 페이즈의 배기구) 해치가 달아오른 뒤 크고 느린 유도탄을 하나씩 쏜다.
## 피하기 어렵게 쫓아오지만 크고 느려서 패리하기 좋다 (주탄 → 리버스 드라이브).
## boss 에 필요한 것: homing_origins() → [[번호, 위치], ...], set_glow(c, v)

const Projectiles := preload("res://scripts/projectiles.gd")
const WIND := 0.9
const SPEED := 270.0
const LIFE := 7.0
const AFTER := 0.6                   # 쏜 뒤 다음 공격까지

var origins: Array = []              # [[번호, 위치], ...] (쏘는 순간 다시 확인: 부서진 사일로는 빠진다)
var placement := false
var fired := false
var bursts := 1                     # 관측자만 같은 묶음을 짧은 간격으로 두 번 쏜다.
var burst_index := 0
const REPEAT_GAP := 0.35
var speed := SPEED
var steer := 0.0                     # >0: 플레이어 쪽으로 쏘고, 날아오는 동안 앞쪽 목표를 이 선회력으로 쫓는다 (관측자)


func _init() -> void:
	kind = "homing"


func step(_dt: float, ppos: Vector2) -> void:
	if not placement and boss.has_method("aim_homing"): boss.aim_homing(ppos,1.0-exp(-10.0*_dt))
	if origins.is_empty():
		origins = boss.homing_origins()
	if not fired:
		for o in origins:
			boss.set_glow(int(o[0]), t / WIND)
			if placement and int(o[0]) >= 0:
				aim_source(int(o[0]), _placement_direction(o[1]).angle(), o[1], 1.0 - exp(-10.0 * _dt))
			elif boss.has_method("aim_cannon") and int(o[0]) in [-5,-6]:
				var launch := Vector2(signf(o[1].x)*0.5,-1.0).angle()
				aim_source(int(o[0]),launch,o[1],1.0-exp(-10.0*_dt))
		if t < WIND:
			return
	if burst_index < bursts and t >= WIND+burst_index*REPEAT_GAP:
		fired = true
		if not placement and boss.has_method("aim_homing"): boss.aim_homing(ppos,1.0)
		for o in boss.homing_origins():
			var p: Vector2 = o[1]
			var side := signf(p.x) if absf(p.x) > 1.0 else 0.0
			var dir := (ppos - p).normalized() if steer > 0.0 else Vector2(side * 0.5, -1.0).normalized()
			if not placement and int(o[0])>=0 and boss.has_method("homing_launch_dir"): dir=boss.homing_launch_dir(int(o[0]))
			if int(o[0]) in [-5,-6]: p=aim_source(int(o[0]),dir.angle(),p)
			if placement:
				dir = _placement_direction(p)
				if int(o[0]) >= 0:
					p = aim_source(int(o[0]), dir.angle(), p)
				boss.shots.spawn(p, dir * speed, LIFE, 0.0, 0.0, Projectiles.Kind.HOMING, Projectiles.STRAY, 0.0, 0.0, steer)
			else:
				boss.shots.spawn(p, dir * speed, LIFE, 0.0, 0.0, Projectiles.Kind.HOMING, 0, 0.0, 0.0, steer)
			boss.set_glow(int(o[0]), 1.0)
		boss.emit(Ev.BOLT, boss.homing_origins()[0][1])
		burst_index += 1
		return
	if burst_index >= bursts and t >= WIND+(bursts-1)*REPEAT_GAP+AFTER:
		boss.finish_attack()


func _placement_direction(origin: Vector2) -> Vector2:
	return Vector2(-signf(origin.x) * 0.32, 1.0).normalized()


## 예고: 해치 위로 깜빡이는 고리
func draw() -> void:
	if fired:
		return
	var c: CanvasItem = boss.ink
	var k := clampf(t / WIND, 0.0, 1.0)
	var blink := 0.5 + 0.5 * sin(boss.t * 22.0)
	for o in boss.homing_origins():
		var p: Vector2 = o[1]
		CombatArt.charge(c, p, k, CombatArt.P.AMBER)
		CombatArt.DotFx.arc(c, p, 60.0 - 24.0 * k, CombatArt.DotFx.fade(Color(1.0, 0.95, 0.7), (0.3 + 0.6 * k) * blink), 1.0, 0.0, TAU, 0.0)
