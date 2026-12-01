extends "res://scripts/attacks/attack.gd"
## 연발 저격에 곁들이는 옅은 탄막 (탄막 요새): 저격하지 않는 발사점에서 느린 주황 잔탄 부채를 드문드문 뿌린다.
## 주탄(금색)은 섞지 않는다: 패리할 것은 저격 한 발뿐이다. 연발이 끝나면 함께 빠진다.
## boss 에 필요한 것: drizzle_origin(avoid, ppos) -> [번호, 위치], set_glow(c, v), bolt_mult()

const Projectiles := preload("res://scripts/projectiles.gd")
const FIRST := 0.35
const EVERY := 0.7
const COUNT := 5
const SPREAD := 1.2
const SPEED := 210.0

var volley                           # 따라가는 연발 저격
var next_at := FIRST


func _init(v) -> void:
	kind = "drizzle"
	volley = v


func step(_dt: float, ppos: Vector2) -> void:
	if boss.atk != volley:
		boss.finish_attack()
		return
	if t < next_at:
		return
	next_at += EVERY
	var em: Array = boss.drizzle_origin(volley.part, ppos)
	var origin: Vector2 = em[1]
	var aim := (ppos - origin).angle()
	var m: float = boss.bolt_mult()
	for k in COUNT:
		var a := aim + (k - (COUNT - 1) * 0.5) * SPREAD / (COUNT - 1)
		boss.shots.spawn(origin, Vector2.from_angle(a) * SPEED * m, 9.0, 0.0, 0.0, Projectiles.Kind.SMALL)
	boss.set_glow(em[0], 0.8)
	boss.emit(Ev.BOLT, origin)
