extends "res://scripts/attacks/attack.gd"
## 공용 3박자 저격 보라 광선 (패리 불가 = 보라):
## 저격(snipe.gd)과 같은 세 박자 리듬("똑(1박) → 똑(2박) → 빵!(3박 발사 = 돌진 회피)").
## 발사 직전까지 계속 추적하므로 단순 이동으로는 못 피하며, 3박(+0.10초 유예)에 맞춰 돌진하면 퍼펙트 회피(완전 동조 + 광선 흡수)로 뚫는다.
## 3·4·5·6스테이지가 동일한 리듬·판정·락온 조준경을 공유한다.

const DotFx := CombatArt.DotFx
const P := CombatArt.P
const TRACK := 0.48                  # 첫 발 1박 전 따라오는 조준
const TRACK_NEXT := 0.36             # 연발 후속 발 조준 (발사 간격 약 1.4초 > 돌진 쿨다운 0.9초)
const PRE_LOCK := 0.30               # 1박 전 바깥 조준경 사전 예고
const BEAT := 0.42                   # 박자 간격 (snipe.gd · bird_cut.gd 와 통일)
const FIRE_AT := 2.0 * BEAT          # 발사 시각 (3박)
const TICK_FLASH := 0.14             # 1박 점멸
const FLASH := 0.16                  # 2박 번쩍임
const GRACE := 0.10                  # 3박 맞물림 뒤 +0.10초 유예 후 실제 발사·고정
const FIRE := 0.34                   # 광선 지속 (GRACE 포함)
const HALF := 28.0                   # 판정 반폭 (폭 56 <= EVADE_CROSS_MAX 200 → 퍼펙트 회피 흡수 가능)
const RING_FROM := 170.0             # 보라 락온 조준경 시작·도달 반지름
const RING_TO := 38.0
const LOCK_SPIN := PI * 1.5
const ARC_HALF := 0.54
const C_CORE := Color("dba9f6")      # VIOLET[5]

var origin_fn: Callable              # (shot_idx: int) -> Vector2 (발사점)
var glow_fn: Callable                # (shot_idx: int, v: float) -> void (선택적 포구 발광)
var shots_total := 1
var shot_idx := 0
var track := TRACK
var th := 0.0
var beat_t := -1.0
var warned := false
var locked := false
var ship := Vector2.ZERO
var _from := Vector2.ZERO


func _init(orig: Callable, count := 1, glow_cb := Callable()) -> void:
	kind = "purple_snipe"
	phase = "track"
	origin_fn = orig
	shots_total = maxi(1, count)
	glow_fn = glow_cb


func strand_width() -> float:
	return HALF * 2.0


func _origin() -> Vector2:
	if origin_fn.is_valid():
		_from = origin_fn.call(shot_idx)
	return _from


func step(_dt: float, ppos: Vector2) -> void:
	ship = ppos
	var o := _origin()
	if o == Vector2.INF:
		boss.finish_attack()
		return
	var span := track + FIRE_AT
	match phase:
		"track":
			th = (ppos - o).angle()
			if glow_fn.is_valid():
				glow_fn.call(shot_idx, clampf(t / span, 0.0, 0.95))
			if t >= track:
				beat_t = 0.0
				warned = false
				boss.emit(Ev.SNIPER_WARN, o, {"purple": true})
				set_phase("beats")
		"beats":
			beat_t += boss.frame_dt
			th = (ppos - o).angle()
			if glow_fn.is_valid():
				glow_fn.call(shot_idx, clampf((track + beat_t) / span, 0.0, 1.0))
			if not warned and beat_t >= BEAT:
				warned = true
				boss.emit(Ev.SNIPER_WARN, o, {"beat": 2, "purple": true})
			if beat_t >= FIRE_AT:
				dodged = false
				locked = false
				set_phase("fire")
		"fire":
			if not locked and not dodged:
				th = (ppos - o).angle()
				if t >= GRACE:
					locked = true
					boss.emit(Ev.BEAM, o)
					if glow_fn.is_valid():
						glow_fn.call(shot_idx, 0.0)
			if t >= FIRE:
				shot_idx += 1
				if shot_idx >= shots_total:
					boss.finish_attack()
				else:
					track = TRACK_NEXT
					beat_t = -1.0
					warned = false
					locked = false
					dodged = false
					set_phase("track")


func unparry_point(_ppos: Vector2) -> Vector2:
	return _origin()


func beam_hit(p: Vector2, r: float) -> Vector2:
	if phase != "fire" or t < GRACE or dodged:
		return Vector2.ZERO
	var dir := Vector2.from_angle(th)
	var rel := p - _origin()
	if rel.dot(dir) < -HALF or absf(rel.cross(dir)) > HALF + r:
		return Vector2.ZERO
	return dir.orthogonal() * (1.0 if dir.orthogonal().dot(rel) >= 0.0 else -1.0)


static func arena_end(o: Vector2, a: float) -> Vector2:
	var d := Vector2.from_angle(a)
	var k := 4000.0
	if absf(d.x) > 0.001:
		k = minf(k, ((1150.0 if d.x > 0.0 else -1150.0) - o.x) / d.x)
	if absf(d.y) > 0.001:
		k = minf(k, ((0.0 if d.y > 0.0 else -3080.0) - o.y) / d.y)
	return o + d * maxf(k, 0.0)


static func beat_pulse(progress: float) -> float:
	var w := sin(PI * clampf(progress, 0.0, 1.0))
	return w * w


func draw() -> void:
	if dodged:
		return
	var o := _origin()
	if o == Vector2.INF:
		return
	draw_beam_phase(boss.ink, o, arena_end(o, th), phase, t, track, beat_t, ship - boss.position, HALF)


## 3박자 저격 보라 광선 공용 그리기 (squad_veil.gd · bird_cut.gd 등 다른 공격 모듈에서도 직접 호출)
static func draw_beam_phase(c: CanvasItem, o: Vector2, e: Vector2, ph: String, tt: float, track_len: float, bt: float, lock_at: Vector2, half := HALF) -> void:
	match ph:
		"track":
			var k := clampf(tt / maxf(0.05, track_len), 0.0, 1.0)
			DotFx.line(c, o, e, Color(C_CORE, 0.3 + 0.35 * k), 1.0, 0.0)
			CombatArt.node(c, o, half * (0.4 + 0.6 * k))
			if tt >= maxf(0.0, track_len - PRE_LOCK):
				draw_lock(c, lock_at, 0.0, false, 0, true)
		"beats":
			var tick := beat_pulse(bt / TICK_FLASH)
			var p2 := beat_pulse((bt - BEAT) / FLASH) if bt >= BEAT else 0.0
			var hot := maxf(tick * 0.7, p2)
			var thick := roundf(2.0 * hot)
			DotFx.line(c, o, e, P.VIOLET[5 if hot > 0.2 else 4], 1.0, 1.0, DotFx.U, P.VIOLET[0], thick)
			if thick > 0.0:
				DotFx.line(c, o, e, P.VIOLET[6], 1.0, 0.0, DotFx.U, P.VIOLET[0], thick - 1.0)
			CombatArt.node(c, o, half * (1.0 + 0.6 * clampf(bt / FIRE_AT, 0.0, 1.0) + 0.4 * hot))
			var beats_on := 2 if bt >= BEAT else 1
			draw_lock(c, lock_at, clampf(bt / FIRE_AT, 0.0, 1.0), hot > 0.35, beats_on)
		"fire":
			if tt < GRACE:
				var q := clampf(tt / GRACE, 0.0, 1.0)
				DotFx.line(c, o, e, P.VIOLET[6], 1.0, 1.0, DotFx.U, P.VIOLET[0], 2.0)
				CombatArt.node(c, o, half * lerpf(1.4, 2.0, q))
				draw_lock(c, lock_at, 1.0, true, 3)
			else:
				var fade := 1.0 - smoothstep(0.68, 1.0, (tt - GRACE) / (FIRE - GRACE))
				CombatArt.beam(c, o, e, half * 2.0 * maxf(fade, 0.25))
				CombatArt.node(c, o, half * 1.7 * maxf(fade, 0.4))
				CombatArt.node(c, e, half * 2.2 * maxf(fade, 0.4))


## 보라 락온 조준경: 청록 기준 원 + 3박자 점(■ ■ ◆) + 3박 도달 순간 청록 번쩍임
static func draw_lock(canvas: CanvasItem, at_local: Vector2, k: float, lit: bool, beats_on := -1, pre := false) -> void:
	var u := DotFx.U
	var at := DotFx.snap(at_local)
	var r := roundf(lerpf(RING_FROM, RING_TO, k) / u) * u
	var spin := LOCK_SPIN * pow(1.0 - k, 2.0)
	var tick := maxf(3.0, roundf(RING_TO / u * 0.2)) * u
	var press := k >= 1.0
	var inner_col: Color = P.CYAN[5] if press else (P.CYAN[3] if lit else Color(P.CYAN[2], 0.55 if pre else 0.9))
	DotFx.arc(canvas, at, RING_TO, inner_col, 2.0 if press else 1.0, 0.0, TAU, 1.0 if press else 0.0, u, P.CYAN[0])
	var ring: Color = P.CYAN[4] if press else (Color(P.VIOLET[4], 0.55) if pre else P.VIOLET[5 if lit else 4])
	var notch: Color = P.CYAN[5] if press else (Color(P.VIOLET[5], 0.55) if pre else P.VIOLET[6 if lit else 5])
	var out_col: Color = P.CYAN[0] if press else P.VIOLET[0]
	for i in 4:
		var turn := spin + i * PI * 0.5
		var mid := turn + PI * 0.25
		DotFx.arc(canvas, at, r, ring, 3.0 if (lit or press) else (1.0 if pre else 2.0), mid - ARC_HALF, mid + ARC_HALF, 0.0 if pre else 1.0, u, out_col)
		var dir := Vector2.from_angle(roundf(turn / (PI * 0.25)) * PI * 0.25).round()
		var mark := at + (Vector2.from_angle(turn) * r / u).round() * u
		var long := roundf(tick / dir.length() / u) * u
		DotFx.line(canvas, mark + dir * long, mark - dir * roundf(long / u * 0.7) * u, notch, 1.0, 0.0 if pre else 1.0, u, out_col)
	if beats_on >= 0:
		draw_beats(canvas, at + Vector2(0.0, -(RING_FROM + 26.0)), beats_on, u)


## 보라 저격 3박자 점 (■ ■ ◆): 1박·2박 보라 → 3박 청록 마름모
static func draw_beats(canvas: CanvasItem, at: Vector2, beats_on: int, u := DotFx.U) -> void:
	var c := (at / u).round() * u
	for i in 3:
		var bx := c.x + (i - 1) * 11.0 * u
		var by := c.y
		var on := i < beats_on
		if i == 2:
			var col: Color = P.CYAN[4] if on else P.CYAN[1]
			for dy in range(-3, 4):
				var hw := (3 - absi(dy)) * u
				canvas.draw_rect(Rect2(bx - hw - u, by + dy * u, hw * 2.0 + 3.0 * u, u), P.IRON[0])
			for dy in range(-2, 3):
				var hw := (2 - absi(dy)) * u
				canvas.draw_rect(Rect2(bx - hw, by + dy * u, hw * 2.0 + u, u), col)
			if on:
				canvas.draw_rect(Rect2(bx, by, u, u), P.CYAN[5])
		else:
			var col: Color = P.VIOLET[5] if on else P.VIOLET[1]
			canvas.draw_rect(Rect2(bx - 3.0 * u, by - 3.0 * u, 7.0 * u, 7.0 * u), P.IRON[0])
			canvas.draw_rect(Rect2(bx - 2.0 * u, by - 2.0 * u, 5.0 * u, 5.0 * u), col)
