extends "res://scripts/attacks/attack.gd"
## 보조탄 줄 (마지막 보스): 네 묶음의 구멍이 번갈아 주황 잔탄을 줄지어 내린다. 겨누지 않는다 = 자리를 옮기며 틈으로 피한다
## 줄마다 방향이 조금씩 기울어 같은 자리에 서 있을 수 없다. 조준하는 공격(저격·부채)이 겹쳐 돌 수 있다
## boss 에 필요한 것: holes_pos(묶음, 구멍), light_holes(묶음), bolt_mult()

const Projectiles := preload("res://scripts/projectiles.gd")
const FIRST := 0.45                  # 구멍이 켜지고 첫 줄까지
const INTERVAL := 0.42
const SPEED := 290.0
const FAN := 0.03                    # 거의 평행한 정밀 격자 줄로 묶음 간 엉킴을 완전히 없앤다
const WEDGE := [0.92, 1.05, 1.05, 0.92]   # 4발 묶음마다 깔끔한 쐐기형 대형으로 하강

var waves := 7
var fired := 0


func _init(n := 7) -> void:
	kind = "rows"
	waves = n


func step(_dt: float, _ppos: Vector2) -> void:
	for g in 4:
		if g % 2 == fired % 2:
			boss.light_holes(g)
	if t < FIRST + fired * INTERVAL:
		return
	var tilt := 0.08 * sin(fired * PI * 0.5)
	for g in 4:
		if g % 2 != fired % 2:
			continue
		for k in 4:
			var a := PI * 0.5 - (k - 1.5) * FAN + tilt
			boss.shots.spawn(boss.holes_pos(g, k), Vector2.from_angle(a) * SPEED * WEDGE[k] * boss.bolt_mult(), 9.0, 0.0, 0.0, Projectiles.Kind.SMALL)
	boss.emit(Ev.BOLT, boss.holes_pos(1 + fired % 2, 1))
	fired += 1
	if fired >= waves:
		boss.finish_attack()
