extends "res://scripts/attacks/attack.gd"
## 공용 보라 유도탄 산개 패턴 (2·3·4·6스테이지 후반 페이즈 전용):
## 여러 발사점(origins_fn)에서 넓은 각도로 보라 유도탄(Kind.PURPLE)을 펼쳐 쏜 뒤 플레이어 쪽으로 휘어들게 한다.
## 패리·반사 불가, 돌진 퍼펙트 회피 시 일반 동조(2배) + 탄 흡수.

const Projectiles := preload("res://scripts/projectiles.gd")
const V := CombatArt.P.VIOLET

var origins_fn: Callable             # (wave: int, ppos: Vector2) -> Array[Vector2]
var glow_fn: Callable                # (v: float) -> void (선택)
var wave_n := 2
var wind := 0.55                     # 첫 파 예고 시간
var gap := 0.95                      # 파 사이 간격
var per_origin := 2                  # 발사점당 탄 수 (1이면 바깥 부채, 2+이면 대칭 부채)
var spread := 0.55                   # 발사점당 부채 폭(rad)
var speed := 345.0
var steer := 1.85
var life := 4.4
var radial := false                  # true = 위성 원형 산개 (발사점 바깥 방향으로 뿜은 뒤 유도)
var fired := 0
var done_at := -1.0
var last_origins: Array[Vector2] = []


func _init(orig_cb: Callable, waves := 2, spd := 345.0, per := 2, spr := 0.55, is_radial := false, g_cb := Callable()) -> void:
	kind = "purple_volley"
	origins_fn = orig_cb
	wave_n = maxi(1, waves)
	speed = spd
	per_origin = maxi(1, per)
	spread = spr
	radial = is_radial
	glow_fn = g_cb


func step(_dt: float, ppos: Vector2) -> void:
	var next_at := wind + fired * gap
	if fired < wave_n:
		var k := clampf(1.0 - (next_at - t) / wind, 0.0, 1.0)
		if glow_fn.is_valid():
			glow_fn.call(k)
		if origins_fn.is_valid():
			last_origins = origins_fn.call(fired, ppos)
		if t >= next_at:
			_fire_wave(ppos)
			fired += 1
			if glow_fn.is_valid():
				glow_fn.call(0.0)
			if fired >= wave_n:
				done_at = t + 0.55
	if done_at > 0.0 and t >= done_at:
		boss.finish_attack()


func _fire_wave(ppos: Vector2) -> void:
	var pts: Array[Vector2] = origins_fn.call(fired, ppos) if origins_fn.is_valid() else []
	if pts.is_empty():
		return
	var spd: float = speed * boss.bolt_mult()
	var center := Vector2.ZERO
	for o in pts:
		center += o
	center /= pts.size()
	for idx in pts.size():
		var o := pts[idx]
		var base_a := (o - center).angle() if (radial and o.distance_to(center) > 10.0) else (ppos - o).angle()
		if per_origin == 1:
			var ang := base_a + (0.28 if fired % 2 == 1 else -0.28) * (1.0 if idx % 2 == 0 else -1.0)
			boss.shots.spawn(o, Vector2.from_angle(ang) * spd, life, 0.0, 0.0, Projectiles.Kind.PURPLE, 0, 0.0, 0.0, steer)
		else:
			for k in per_origin:
				var f := (float(k) / float(per_origin - 1) - 0.5) * 2.0
				var shift := 0.14 if fired % 2 == 1 else 0.0
				var ang := base_a + f * spread + signf(f if f != 0.0 else 1.0) * shift
				boss.shots.spawn(o, Vector2.from_angle(ang) * spd, life, 0.0, 0.0, Projectiles.Kind.PURPLE, 0, 0.0, 0.0, steer)
		boss.emit(Ev.BOLT, o)


func draw() -> void:
	if fired >= wave_n or last_origins.is_empty():
		return
	var next_at := wind + fired * gap
	var k := clampf(1.0 - (next_at - t) / wind, 0.0, 1.0)
	if k <= 0.05:
		return
	var cv: CanvasItem = boss.ink
	for o in last_origins:
		CombatArt.node(cv, o, 14.0 + 22.0 * k)
		CombatArt.DotFx.arc(cv, o, 54.0 * (1.0 - k) + 18.0, V[5 if k > 0.7 else 4], 1.0, 0.0, TAU, 0.0)
