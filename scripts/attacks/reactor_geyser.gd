extends "res://scripts/attacks/attack.gd"
## 용암 유도탄 (마지막 보스의 양분 광선과 함께, 주탄): 광선에 자극된 용암이 같은 간격의 네 자리에서 끓어오른 뒤
## 유도탄이 하나씩, 네 발 한꺼번에 빠르게 솟구친다. 반쪽 전장마다 두 발. 살짝만 휘어 쫓으므로 옆으로 비키거나 받아친다.

const Projectiles := preload("res://scripts/projectiles.gd")
const DotFx := CombatArt.DotFx
const WARN := 1.0
const SPOTS := [-825.0, -275.0, 275.0, 825.0]
const FROM_Y := -16.0
const SPEED := 980.0
const TURN := 1.3
const LIFE := 3.2


func _init() -> void:
	kind = "geyser"


func step(_dt: float, _ppos: Vector2) -> void:
	if t < WARN:
		return
	for i in SPOTS.size():
		var p := Vector2(SPOTS[i], FROM_Y)
		boss.shots.spawn(p, Vector2.UP * SPEED, LIFE, 0.0, 0.0, Projectiles.Kind.HOMING, 0, 0.0, 0.0, TURN)
		boss.emit(Ev.STOMP, p, {"sound_db": -4.0 if i == 0 else -60.0})
	boss.emit(Ev.BOLT, Vector2(0.0, FROM_Y))
	boss.finish_attack()


## 예고: 용암이 부풀고 거품이 점점 세게 튀며, 솟을 길을 점선이 위로 그어 올라간다
func draw() -> void:
	var c: CanvasItem = boss.ink
	var k := clampf(t / WARN, 0.0, 1.0)
	for i in SPOTS.size():
		var x: float = SPOTS[i]
		for row in 4:                             # 부푼 용암 (아래가 넓다)
			var half := (4 - row) * (14.0 + 26.0 * k) * (0.9 + 0.1 * sin(boss.t * 30.0 + i + row))
			DotFx.line(c, Vector2(x - half, -4.0 - row * (3.0 + 9.0 * k)), Vector2(x + half, -4.0 - row * (3.0 + 9.0 * k)), CombatArt.P.AMBER[2 + row], 3.0, 0.0)
		for q in 9:
			var f := fposmod(t * (1.4 + 1.2 * k) + q * 0.618, 1.0)
			var side := sin(q * 12.99 + i * 4.1)
			var at := Vector2(x + side * (30.0 + 70.0 * f), -8.0 - (60.0 + 190.0 * k) * 4.0 * f * (1.0 - f) * (0.55 + 0.45 * cos(q * 7.7)))
			DotFx.pip(c, at, 1 if q % 3 else 2, DotFx.fade(CombatArt.P.AMBER[4 + q % 3], minf(1.0, k * 2.0)))
		var up := 1150.0 * k                      # 용암이 화면 밖이어도 줄기가 올라올 자리가 보인다
		var y := 60.0
		while y < up:
			DotFx.line(c, Vector2(x, -y), Vector2(x, -minf(y + 26.0, up)), DotFx.fade(CombatArt.P.AMBER[4], 0.8 - y / 1900.0), 1.0, 0.0)
			y += 60.0
		CombatArt.charge(c, Vector2(x, FROM_Y - 18.0 * k), k, CombatArt.P.AMBER)
