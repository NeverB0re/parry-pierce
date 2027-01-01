extends "res://scripts/attacks/attack.gd"
## 주포 (모함 본체, 패리 불가 = 보라): 뱃머리 아래 거대한 주포가 플레이어를 겨눈다 — 가는 조준선이 플레이어를 따라오다(aim) 멈추고 깜빡인 뒤(lock),
## 아주 굵은 광선 한 줄기를 한 번 쏘고 지나간다(fire). 모든 보라 공격과 통일해 퍼펙트 회피 시 완전 동조·흡수가 가능하다 (Phase 2).
## boss 에 필요한 것: cannon_world(), aim_cannon(p), cannon_aim, set_cannon_aim(a), set_cannon_glow(v), cannon_kick(), emit

const AIM := 1.8
const TRACK := 6.5                   # 조준점이 플레이어 예측 위치를 따라가는 빠르기
const LEAD := 0.28                   # 이동 방향 앞쪽으로 살짝 예측 조준 (단순 활공으로 저절로 빗나가지 않게)
const LOCK := 0.36
const FIRE := 0.5
const FADE := 0.35
const HALF := 110.0                  # 판정 반폭 (굵다)
const LEN := 4200.0
const C_UNPARRY := Color("7634ad")        # 공용 팔레트 VIOLET[3]

var origin := Vector2.ZERO
var aim_pt := Vector2.INF
var prev_ppos := Vector2.INF
var dir := Vector2.DOWN


func _init() -> void:
	kind = "cannon"
	phase = "aim"


func step(dt: float, ppos: Vector2) -> void:
	if t < 0.0:                                      # 편대 패턴과 함께 나올 때: 조금 늦게 시작 (그동안 아무것도 안 한다)
		return
	match phase:
		"aim":
			var pvel := Vector2.ZERO if prev_ppos == Vector2.INF or dt <= 0.0001 else ((ppos - prev_ppos) / dt).limit_length(750.0)
			prev_ppos = ppos
			var lim: float = (boss.arena_half() if boss != null else 1450.0) - 50.0
			var target := Vector2(clampf(ppos.x + pvel.x * LEAD, -lim, lim), clampf(ppos.y + pvel.y * LEAD, -2800.0, -80.0))
			if aim_pt == Vector2.INF:
				aim_pt = target
			aim_pt = aim_pt.lerp(target, 1.0 - exp(-TRACK * dt))
			boss.aim_cannon(aim_pt)                      # 포가에서 겨눈다 (포구에서 재면 가까운 표적에서 각도가 떨린다)
			origin = boss.cannon_world()
			dir = Vector2.from_angle(boss.cannon_aim)
			boss.set_cannon_glow(t / AIM * 0.6)
			if t >= AIM:
				set_phase("lock")
		"lock":
			boss.set_cannon_aim(dir.angle())
			boss.set_cannon_glow(0.6 + 0.4 * t / LOCK)
			if t >= LOCK:
				set_phase("fire")
				boss.emit(Ev.BEAM, origin)
				boss.cannon_kick()
		"fire":
			boss.set_cannon_aim(dir.angle())
			boss.set_cannon_glow(1.0)
			if t >= FIRE:
				set_phase("fade")
		"fade":
			if t >= FADE:
				boss.finish_attack()


func _end() -> Vector2:
	return origin + dir * LEN


## 모함 주포 거대 보라 광선: 굵기는 유지하되 게임 전체 보라 규칙 통일을 위해 퍼펙트 회피(완전 동조·흡수)를 허용한다
func strand_width() -> float:
	return HALF * 2.0


func absorbable() -> bool:
	return true


func beam_hit(p: Vector2, r: float) -> Vector2:
	if phase != "fire" or dodged:
		return Vector2.ZERO
	var q: Vector2 = boss.seg_closest(p, origin, _end())
	if q.distance_to(p) >= HALF + r:
		return Vector2.ZERO
	var n := dir.orthogonal()
	return n if n.dot(p - q) >= 0.0 else -n


func unparry_point(_ppos: Vector2) -> Vector2:
	return origin if phase != "fade" and t >= 0.0 and not dodged else Vector2.INF


func draw() -> void:
	if t < 0.0 or aim_pt == Vector2.INF or dodged:            # 아직 첫 진행 전이거나 퍼펙트 회피로 흡수됨
		return
	var c: CanvasItem = boss.ink
	var e := _end()
	var blink := 0.6 + 0.4 * sin(boss.t * 24.0)
	var lit: Color = CombatArt.P.VIOLET[5 if blink > 0.6 else 4]
	match phase:
		"aim":                                           # 가는 조준선 + 플레이어 쪽 조준 고리
			var at := CombatArt.DotFx.snap(aim_pt)
			CombatArt.DotFx.line(c, origin, e, lit)
			CombatArt.DotFx.arc(c, at, 70.0, lit)
			for d in [Vector2.LEFT, Vector2.RIGHT]:
				CombatArt.DotFx.line(c, at + d * 13.5 * CombatArt.U, at + d * 25.5 * CombatArt.U, CombatArt.P.VIOLET[5])
		"lock":                                          # 멈춤: 쏠 굵기만큼의 테두리가 빠르게 깜빡인다
			var n := dir.orthogonal() * HALF
			c.draw_colored_polygon(PackedVector2Array([origin + n, e + n, e - n, origin - n]), Color(C_UNPARRY, 0.1 + 0.12 * blink))
			CombatArt.DotFx.line(c, origin + n, e + n, lit)
			CombatArt.DotFx.line(c, origin - n, e - n, lit)
			CombatArt.muzzle_warn(c, origin, clampf(t / LOCK, 0.0, 1.0), t, CombatArt.P.VIOLET)
		"fire", "fade":
			if dodged:                                   # 퍼펙트 회피로 빨아들였다
				return
			var a := 1.0 if phase == "fire" else 1.0 - clampf(t / FADE, 0.0, 1.0)
			var fl := 0.92 + 0.16 * sin(boss.t * 40.0)
			CombatArt.beam(c, origin, e, HALF * 2.0, a)
			CombatArt.node(c, origin, HALF * 1.6 * fl * a)
