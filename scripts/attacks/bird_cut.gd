extends "res://scripts/attacks/attack.gd"
## 저격형 조준 광선 (강철 새, 패리 불가 = 보라): 저격(snipe.gd)과 같은 세 박자 리듬("똑(1박) → 똑(2박) → 빵!(3박 발사 = 돌진 회피)").
## 발사 직전까지 플레이어를 계속 추적하므로 평소 이동만으로는 피할 수 없다 — 3박에 맞춰 좌클릭 돌진(퍼펙트 회피 → 완전 동조 + 광선 흡수)으로 뚫는다.
## 두 날개가 번갈아 쏜다 (발사 간격이 돌진 쿨다운 0.9초보다 넉넉해 모든 발을 퍼펙트 회피할 수 있다).

const PurpleSnipe := preload("res://scripts/attacks/purple_snipe.gd")
const DotFx := CombatArt.DotFx
const P := CombatArt.P
const TRACK := 0.50                  # 1박 전의 따라오는 조준
const TRACK_NEXT := 0.35             # 이어받는 줄기의 조준 (발사 간격 약 1.4초 > 돌진 쿨다운 0.9초)
const BEAT := 0.42                   # 박자 간격 (snipe.gd · purple_snipe.gd 와 통일)
const FIRE_AT := 2.0 * BEAT          # 발사 시각 (3박)
const TICK_FLASH := 0.14             # 1박 점멸
const FLASH := 0.16                  # 2박 번쩍임
const GRACE := 0.10                  # 3박 조준경 맞물림 뒤 0.10초 유예 후 실제 발사: 3박에 살짝 늦게 눌러도 완전 동조 + 흡수 (snipe.gd 와 동일 감각)
const FIRE := 0.34                   # 광선 지속 (GRACE 포함)
const HALF := 32.0                   # 반폭 (폭 64 <= EVADE_CROSS_MAX 200 → 퍼펙트 회피로 흡수 가능)
const NODE := Vector2(560, 330)      # 광선이 모이는 점 (몸 기준, 오른쪽 날개)
const RING_FROM := 170.0             # 보라 락온 조준경 시작·도달 반지름
const RING_TO := 38.0
const LOCK_SPIN := PI * 1.5
const ARC_HALF := 0.54
const C_CORE := Color("dba9f6")      # 공용 팔레트 VIOLET[5]

var side := 1
var left := 2
var track := TRACK
var th := 0.0
var beat_t := -1.0                   # 1박부터 흐른 실제 월드 시간
var warned := false
var locked := false
var ship := Vector2.ZERO             # 보라 조준경을 그릴 기체 위치


func _init(s: int, count := 2) -> void:
	kind = "bird_cut"
	phase = "track"
	side = s
	left = count


func strand_width() -> float:
	return HALF * 2.0


func node() -> Vector2:
	return boss.at + Vector2(NODE.x * (-1.0 if side == 0 else 1.0), NODE.y)


func step(_dt: float, ppos: Vector2) -> void:
	ship = ppos
	var span := track + FIRE_AT
	match phase:
		"track":
			boss.settle()
			th = (ppos - node()).angle()
			_charge(maxf(0.0, track - t) + FIRE_AT, span)
			if t >= track:
				beat_t = 0.0
				warned = false
				boss.emit(Ev.SNIPER_WARN, node(), {"purple": true})
				set_phase("beats")
		"beats":                             # 세 박자 카운트다운: 3박 발사 순간까지 계속 플레이어를 추적한다
			boss.settle()
			beat_t += boss.frame_dt
			th = (ppos - node()).angle()
			_charge(maxf(0.0, FIRE_AT - beat_t), span)
			if not warned and beat_t >= BEAT:
				warned = true
				boss.emit(Ev.SNIPER_WARN, node(), {"beat": 2, "purple": true})
			if beat_t >= FIRE_AT:
				dodged = false
				locked = false
				for g in 7:
					boss.fired(side * 7 + g, 0.35)
				set_phase("fire")
		"fire":
			if not locked and not dodged:    # 3박 직후 0.10초 유예 끝에 발사·고정: 3박에 맞추거나 살짝 늦게 눌러도 확정 흡수
				th = (ppos - node()).angle()
				if t >= GRACE:
					locked = true
					boss.emit(Ev.BEAM, node())
			if t >= FIRE:
				boss.cool[side] = 0.7
				left -= 1
				if left <= 0:
					boss.release()
					boss.finish_attack()
				else:
					side = 1 - side
					track = TRACK_NEXT
					beat_t = -1.0
					warned = false
					locked = false
					dodged = false
					set_phase("track")


func _charge(until: float, span: float) -> void:
	boss.pose_want = [0.4, -0.35] if side == 0 else [-0.35, 0.4]
	for g in 7:
		boss.arm(side * 7 + g, until, span)


func unparry_point(_ppos: Vector2) -> Vector2:
	return node()


func end_at(a: float) -> Vector2:
	var w: float = boss.arena_half() if boss != null else 1450.0
	var o := node()
	var d := Vector2.from_angle(a)
	var k := 4000.0
	if absf(d.x) > 0.001:
		k = minf(k, ((w if d.x > 0.0 else -w) - o.x) / d.x)
	if absf(d.y) > 0.001:
		k = minf(k, ((0.0 if d.y > 0.0 else -3080.0) - o.y) / d.y)
	return o + d * maxf(k, 0.0)


func beam_hit(p: Vector2, r: float) -> Vector2:
	if phase != "fire" or t < GRACE or dodged:
		return Vector2.ZERO
	var dir := Vector2.from_angle(th)
	var rel := p - node()
	if rel.dot(dir) < -HALF or absf(rel.cross(dir)) > HALF + r:
		return Vector2.ZERO
	return dir.orthogonal() * (1.0 if dir.orthogonal().dot(rel) >= 0.0 else -1.0)


static func _pulse(progress: float) -> float:
	var w := sin(PI * clampf(progress, 0.0, 1.0))
	return w * w


func draw() -> void:
	if dodged:
		return
	var c: CanvasItem = boss.ink
	var n := node()
	var e := end_at(th)
	var k := 1.0 if phase != "track" else clampf(t / track, 0.0, 1.0)
	for g in 7:                              # 포신들에서 한 점으로 모이는 가는 빛
		var o: Vector2 = boss.cannon_origin(side * 7 + g)
		DotFx.line(c, o, o.lerp(n, k), Color(C_CORE, 0.25 + 0.4 * k), 1.0, 0.0)
	PurpleSnipe.draw_beam_phase(c, n, e, phase, t, track, beat_t, ship - boss.position, HALF)
