extends Control
## 튜토리얼 설명 그림: 종류(kind)마다 짧은 장면을 되풀이해 그린다. 도트 한 칸 = 화면 2칸 (docs/ART_PIXEL.md).
## 장면은 폭 860 의 옛 좌표로 적고, 그릴 때 _origin 만큼 옮겨 가운데에 둔다.
const Loc := preload("res://scripts/loc.gd")
const Ui := preload("res://scripts/pixel_ui.gd")
const Snipe := preload("res://scripts/attacks/snipe.gd")
const CombatArt := preload("res://scripts/combat_art.gd")
const DotFx := CombatArt.DotFx
const P := CombatArt.P
const D := 2.0                       # 도트 한 칸 (화면 픽셀)
const BAR := 20                      # 위쪽 설명 줄 높이 (도트)
const LAVA := 13                     # 바닥 용암 높이 (도트)
const UP := 9.0                      # _target 의 포신 방향: 위 (그 밖의 값 = 왼쪽으로 겨눈 기울기)
const MUZZLE := 91.0                 # 포탑 가운데에서 포구 끝까지
const REACH := 50.0                  # 기체가 포탑에 부딪혀 멈추는 거리
const DEAD := Color(0.3, 0.31, 0.36)

var kind := ""
var t := 0.0
var _origin := Vector2.ZERO


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(dt: float) -> void:
	t += dt
	queue_redraw()


func _draw() -> void:
	_origin = Vector2(roundf((size.x - 860.0) * 0.25), roundf((40.0 + (size.y - 66.0) * 0.5 - 137.0) * 0.5)) * D
	var w := size.x / D
	var h := size.y / D
	var slow := kind == "parry" and _parry_slow(fmod(t, PARRY_T))
	Ui.box(self, 0, 0, w, h, P.CYAN[0] if slow else P.STEEL[0])
	for i in 70:
		var at := Vector2(floorf(_noise(i, 1) * w), BAR + floorf(_noise(i, 2) * (h - BAR - LAVA - 4)))
		Ui.box(self, at.x, at.y, 1, 1, P.STEEL[4 if _noise(i, 3) > 0.8 else 2])
	draw_set_transform(_origin)
	var note := ""
	match kind:
		"dodge": note = _dodge()
		"charge": note = _charge(fmod(t, 3.6))
		"parry": note = _parry(fmod(t, PARRY_T))
		"unparry": note = _unparry()
		"intercept": note = _intercept(fmod(t, 4.4))
		"barrage": note = _barrage()
		"dashparry": note = _dashparry()
		"purple_bolt": note = _purple_bolt()
		"tentacle": note = _tentacle()
		"purple_snipe": note = _purple_snipe()
	draw_set_transform(Vector2.ZERO)
	_lava(w, h)
	Ui.box(self, 0, 0, w, BAR, P.IRON[1])
	Ui.box(self, 0, BAR - 1, w, 1, P.IRON[4])
	Ui.write(self, note, 10, 4, P.CYAN[4])


func _lava(w: float, h: float) -> void:
	var x := 0
	while x < int(w):                                 # 물결은 6도트 단위 계단
		var y := h - LAVA + roundf(sin(x * 0.07) * 1.5 + sin(x * 0.19))
		var n := minf(6.0, w - x)
		Ui.box(self, x, y, n, h - y, P.EMBER[2])
		Ui.box(self, x, y, n, 5, P.EMBER[3])
		Ui.box(self, x, y, n, 2, P.EMBER[5])
		Ui.box(self, x, y, n, 1, P.EMBER[6])
		x += 6


static func _noise(i: int, k: int) -> float:
	return fposmod(sin(i * 127.1 + k * 311.7) * 43758.5453, 1.0)


# ═══ 도우미 ══════════════════════════════════════════
func _smooth(a: float, b: float, x: float) -> float:
	return clampf((x - a) / (b - a), 0.0, 1.0)


## 도트 칸 가운데로 맞춘다
func _g(p: Vector2) -> Vector2:
	return (p / D).floor() * D + Vector2.ONE


## 떨림: 한 칸씩만 움직인다
func _shake() -> Vector2:
	var k := int(t * 24.0)
	return Vector2(k % 2 * 2 - 1, (k / 2) % 2) * D


## 화면 밖으로 나가지 않는 글자. p = 글자 가운데
## side: 0 = p 가 글의 가운데, 1 = 왼쪽 끝, -1 = 오른쪽 끝 (영어처럼 길어져도 그림 쪽으로 자라지 않게)
func _txt(s: String, p: Vector2, col: Color, bold := false, side := 0.0) -> void:
	var half := Ui.width(s, bold) * 0.5 + 5.0
	var left := -_origin.x / D
	var top := -_origin.y / D
	var x := clampf(p.x / D + half * side, left + half, left + size.x / D - half)
	var y := clampf(p.y / D - 6.0, top + BAR + 3.0, top + size.y / D - LAVA - 16.0)
	Ui.write(self, s, roundf(x), roundf(y), col, bold, 0.5, P.IRON[0])


## 기체 옆의 조작 안내: 마우스 단추 그림(누르기 전엔 어둡게) + 글
func _hint(ship: Vector2, s: String, left: bool, right: bool, down: bool, gap := 24.0, drop := 12.0) -> void:
	var x := floorf(ship.x / D) + gap
	var y := floorf(ship.y / D) + drop
	for id in (["mouse_l"] if left else []) + (["mouse_r"] if right else []):
		Ui.put(self, id, x, y, Color.WHITE if down else Color(0.6, 0.6, 0.6))
		x += 15.0
	if s != "": Ui.write(self, s, x, y, P.CYAN[4], true, 0.0, P.IRON[0])


func _ship(p: Vector2, heading := -PI * 0.5) -> void:
	DotFx.put(self, DotFx.Dots.SHIP[DotFx.turn(heading + PI * 0.5)], _g(p), Color.WHITE, D)


func _immune_ship(p: Vector2, heading: float) -> void:
	DotFx.put(self, DotFx.Dots.EDGE[DotFx.turn(heading + PI * 0.5)], _g(p), Color.WHITE, D)
	_ship(p, heading)


## 돌진 잔상: 진행 방향 뒤로 셋, 멀수록 어둡게
func _ghosts(p: Vector2, heading: float) -> void:
	for k in [3, 2, 1]:
		DotFx.put(self, DotFx.Dots.MASK[DotFx.turn(heading + PI * 0.5)], _g(p - Vector2.from_angle(heading) * 26.0 * k), P.CYAN[0 if k == 3 else 1], D)


func _flame(p: Vector2, heading: float, step := 3) -> void:
	DotFx.put(self, DotFx.Dots.FLAME[step - int(t * 12.0) % 2][DotFx.turn(heading + PI * 0.5)], _g(p), Color.WHITE, D)


func _tail(p: Vector2, v: Vector2, length: float, width: float, ramp: Array = P.AMBER) -> void:
	var n := int(length / D)
	var back := -v.normalized() * D
	for layer in 3:
		var cut: float = n * [1.0, 0.8, 0.5][layer]
		for i in int(cut):
			var w := DotFx.odd(maxf((width / D * [1.0, 0.7, 0.35][layer]) * (1.0 - i / cut) + [2.0, 0.0, 0.0][layer], 1.0))
			var at := ((p + back * i) / D).floor() - Vector2.ONE * floorf(w * 0.5)
			Ui.box(self, at.x, at.y, w, w, ramp[[0, 3, 5][layer]])


func _small(p: Vector2, v := Vector2.LEFT) -> void:
	_tail(p, v, 16.0, 4.0, P.BLOOD)
	DotFx.put(self, DotFx.Dots.ONE["small"], _g(p), Color.WHITE, D)


func _bolt(p: Vector2, v := Vector2.LEFT) -> void:
	_tail(p, v, 44.0, 12.0)
	DotFx.put(self, DotFx.Dots.ONE["bolt"], _g(p), Color.WHITE, D)


func _ring(p: Vector2, r: float, col: Color, w := 1.0) -> void:
	DotFx.arc(self, _g(p), r, col, w, 0.0, TAU, 0.0, D)


## 패리 자세 고리: 막 눌렀을 때는 금색(PERFECT), 그 뒤 청록 (게임과 같다)
func _guard(p: Vector2, since: float) -> void:
	_ring(p, 40.0 + (4.0 if int(t * 10.0) % 2 == 0 else 0.0), P.AMBER[6] if since < 0.15 else P.CYAN[3], 2.0)


## 방향 지정선: 흘러가는 점선
func _aim_line(from: Vector2, to: Vector2) -> void:
	var d := from.direction_to(to)
	var far := from.distance_to(to)
	var x := fmod(t * 60.0, 20.0) - 20.0
	while x < far:
		var a := maxf(x, 0.0)
		var b := minf(x + 12.0, far)
		if b - a >= D: DotFx.line(self, _g(from + d * a), _g(from + d * b), P.CYAN[3], 1.0, 0.0, D)
		x += 20.0


func _spark(p: Vector2, k: float) -> void:
	if k >= 0.0 and k < 1.0: DotFx.put(self, DotFx.seq("parry", k), _g(p), Color.WHITE, D)


## 적중: 불꽃 + 흩어지는 쇳조각. level 0 = 약함, 1 = 강함, 2 = 요격
func _impact(p: Vector2, k: float, level: int) -> void:
	if k < 0.0 or k >= 1.0: return
	if level > 0: DotFx.put(self, DotFx.seq("fire_18" if level == 2 else "fire_14", k), _g(p), Color.WHITE, D)
	DotFx.put(self, DotFx.seq("intercept" if level == 2 else "hit", k), _g(p), Color.WHITE, D)
	if k > 0.8: return
	for i in 5 + level * 2:
		var far := [34.0, 56.0, 70.0][level] * sqrt(k) as float
		var at := ((p + Vector2.from_angle(i * TAU / (5 + level * 2) + 0.3) * far + Vector2(0, 30.0 * k * k)) / D).floor()
		Ui.box(self, at.x, at.y, 2, 2, P.IRON[7] if i % 2 else P.BONE[4])


## 겹친 원으로 그린 빛 (r = 도트)
func _glow(p: Vector2, r: float, ramp: Array) -> void:
	var top := ramp.size() - 1
	for band in [[1.0, 1], [0.75, 3], [0.5, top - 1], [0.25, top]]:
		if roundf(r * band[0]) >= 1.0: DotFx.disc(self, _g(p), roundi(r * band[0]), ramp[band[1]], D)


## 포구 섬광
func _muzzle(p: Vector2, k: float) -> void:
	if k < 0.0 or k >= 1.0: return
	_ring(p, lerpf(8.0, 24.0, k), P.AMBER[4])
	if k < 0.8: DotFx.disc(self, _g(p), roundi(5.0 * (1.0 - k)), P.AMBER[6], D)


## 표적: 기둥 위의 포탑. aim = 왼쪽으로 겨눈 기울기 또는 UP. broken: 0 멀쩡, 1 금 감, 2 포신이 부러짐
func _target(p: Vector2, aim := UP, flash := 0.0, broken := 0) -> void:
	var c := (p / D).floor()
	var bottom := (size.y - _origin.y) / D
	var x := c.x - 8
	var y := c.y + 12
	Ui.box(self, x, y, 17, bottom - y, P.IRON[0])
	Ui.box(self, x + 1, y, 3, bottom - y, P.IRON[5])
	Ui.box(self, x + 4, y, 7, bottom - y, P.IRON[3])
	Ui.box(self, x + 11, y, 5, bottom - y, P.IRON[2])
	var band := c.y + 34
	while band < bottom - LAVA - 5:
		Ui.box(self, x + 1, band, 15, 1, P.IRON[0])
		Ui.box(self, x + 1, band + 1, 15, 1, P.IRON[5])
		band += 14
	Ui.box(self, c.x - 15, c.y + 15, 31, 9, P.IRON[0])
	Ui.box(self, c.x - 14, c.y + 16, 29, 7, P.BONE[3])
	Ui.box(self, c.x - 14, c.y + 16, 29, 1, P.BONE[5])
	Ui.box(self, c.x - 14, c.y + 22, 29, 1, P.BONE[1])
	for dx in [-12, 11]: Ui.rivet(self, c.x + dx, c.y + 18)
	if broken < 2:
		_barrel(c, aim, 10, 24, 7, P.IRON[6], P.IRON[4], P.IRON[2])
		_barrel(c, aim, 24, 38, 5, P.IRON[6], P.IRON[4], P.IRON[2])
		_barrel(c, aim, 37, 45, 7, P.BONE[5], P.BONE[3], P.BONE[1])
	else:                                             # 밑동만 남고 끝이 들쭉날쭉하다
		_barrel(c, aim, 10, 21, 7, P.IRON[5], P.IRON[3], P.IRON[1])
		for i in 4:
			var v := -6 + i * 4
			var n: int = [3, 1, 4, 2][i]
			var at := Vector2(v, -21 - n) if aim == UP else Vector2(-21 - n, v + roundf(16.0 * aim))
			var s := Vector2(2, n) if aim == UP else Vector2(n, 2)
			Ui.box(self, c.x + at.x, c.y + at.y, s.x, s.y, P.IRON[2])
	Ui.put(self, "turret", c.x, c.y)
	if flash > 0.5:
		DotFx.disc(self, c * D + Vector2.ONE, 16, P.BONE[5], D)
		return
	for i in broken * 2:                              # 금: 어두운 틈에 불씨 한 줄
		var a := 0.5 + i * 1.7
		var from := c * D + Vector2.ONE + Vector2.from_angle(a) * 12.0
		var mid := c * D + Vector2.ONE + Vector2.from_angle(a + 0.35) * 20.0
		var to := c * D + Vector2.ONE + Vector2.from_angle(a + 0.1) * 29.0
		for seg in [[from, mid], [mid, to]]: DotFx.line(self, _g(seg[0]), _g(seg[1]), P.EMBER[4], 1.0, 1.0, D, P.IRON[0])


## 포신 한 마디 (가운데에서 a~b 도트, 반폭 w)
func _barrel(c: Vector2, aim: float, a: int, b: int, w: int, lit: Color, face: Color, dark: Color) -> void:
	if aim == UP:
		Ui.box(self, c.x - w, c.y - b, w * 2 + 1, b - a + 1, P.IRON[0])
		Ui.box(self, c.x - w + 1, c.y - b + 1, 2, b - a - 1, lit)
		Ui.box(self, c.x - w + 3, c.y - b + 1, w * 2 - 5, b - a - 1, face)
		Ui.box(self, c.x + w - 2, c.y - b + 1, 2, b - a - 1, dark)
		return
	for i in range(a, b + 1):                          # 기울기는 한 줄씩 어긋나는 계단으로
		var x := c.x - i
		var y := c.y + roundf(i * aim)
		Ui.box(self, x, y - w, 1, w * 2 + 1, P.IRON[0])
		if i == a or i == b: continue
		Ui.box(self, x, y - w + 1, 1, 2, lit)
		Ui.box(self, x, y - w + 3, 1, w * 2 - 5, face)
		Ui.box(self, x, y + w - 2, 1, 2, dark)


func _muzzle_at(p: Vector2, aim: float) -> Vector2:
	return _g(p) + Vector2(-MUZZLE, roundf(41.0 * aim) * D)


## 맞은 순간부터 번쩍이는 세기
func _flash(at: float, x: float) -> float:
	return 1.0 if x >= at and x < at + 0.09 else 0.0


## 마름모 표시: 빈 것과 찬 것
func _mark(p: Vector2, on: bool, col: Color, off: Color) -> void:
	var c := (p / D).floor()
	for i in range(-4, 5):
		var w := 4 - absi(i)
		Ui.box(self, c.x - w, c.y + i, w * 2 + 1, 1, col if on else off)
		if not on and w > 0: Ui.box(self, c.x - w + 1, c.y + i, w * 2 - 1, 1, P.IRON[1])


# ═══ 장면: 설명 줄에 쓸 글을 돌려준다 ═══════════════════════
func _dodge() -> String:
	var tt := fmod(t, 6.0)
	var tap := Loc.t("좌클릭!")
	if tt < 3.0:
		var y := 150.0
		var pos := Vector2(220.0 + 260.0 * _smooth(1.0, 1.28, tt), y)
		if tt >= 1.0 and tt < 1.28: _ghosts(pos, 0.0)
		if tt < 1.0: _flame(pos, 0.0)
		_bolt(Vector2(384.0 - 560.0 * (tt - 1.06), y))
		if tt >= 1.0 and tt < 1.16: _immune_ship(pos, 0.0)
		else: _ship(pos, 0.0)
		if tt > 0.4 and tt < 1.15: _hint(Vector2(220, y), tap, true, false, tt >= 1.0)
		return Loc.t("① 돌진 초반의 무적으로 탄을 통과")
	var u := tt - 3.0
	var sp := Vector2(200, 170)
	var tgt := Vector2(520, 150)
	var stop := tgt - Vector2(REACH, -4)
	var pos := sp.lerp(stop, _smooth(0.6, 0.85, u))
	if u >= 0.85:
		var k := _smooth(0.85, 1.65, u)
		pos = stop + Vector2(-60.0 * k, -70.0 * sin(k * PI * 0.5))
	var ang := (stop - sp).angle()
	_target(tgt, UP, _flash(0.85, u), 1 if u >= 0.85 else 0)
	if u >= 0.6 and u < 0.85: _ghosts(pos, ang)
	if u < 0.6: _flame(pos, ang)
	_ship(pos, ang if u < 0.85 else -PI * 0.5)
	if u >= 0.2 and u < 0.75: _hint(sp, tap, true, false, u >= 0.6)
	if u >= 0.85 and u < 1.75:
		_impact(tgt - Vector2(32, 0), _smooth(0.85, 1.35, u), 0)
		_txt(Loc.t("적중!"), tgt + Vector2(92, -20), P.AMBER[4], true)
	return Loc.t("② 돌진으로 표적에 부딪히면 피해 + 튕겨 오른다")


const PARRY_T := 6.4
const PARRY_HIT := 2.06              # 게임과 같은 세 박자: 1박 → 2박(번쩍) → 3박에 누른다
const PARRY_PRESS := PARRY_HIT - 0.035    # 3박 = 발사. 맞물린 조준경과 누르는 손이 잠깐 보인 뒤 막는다


func _parry_slow(tt: float) -> bool:
	return tt >= PARRY_HIT and tt < 4.0


func _parry(tt: float) -> String:
	var sp := Vector2(150, 175)
	var tgt := Vector2(540, 90)
	var to := sp.direction_to(tgt)
	var stop := tgt - to * REACH
	var slope := -to.y / to.x
	var muzzle := _muzzle_at(tgt, slope)
	var aim_point := sp + Vector2(18, -4)
	var first_at := PARRY_PRESS - 2.0 * Snipe.BEAT
	var flash_at := first_at + Snipe.BEAT
	var fire_at := first_at + Snipe.FIRE_AT
	var press_at := PARRY_PRESS
	var flashing := tt >= flash_at and tt < flash_at + Snipe.FLASH
	var parried := tt >= PARRY_HIT
	var holding := tt >= press_at and tt < 4.0
	var pos := sp.lerp(stop, _smooth(4.0, 4.25, tt))
	var heading := to.angle()
	if tt < 4.0: heading = lerp_angle(-PI * 0.5, to.angle(), _smooth(2.1, 3.0, tt)) if parried else -PI * 0.5
	if tt >= 2.3 and tt < 4.0:                         # 방향 지정: 조준선이 표적 쪽으로 돌아간다
		var d := Vector2.from_angle(heading)
		_aim_line(sp + d * 30.0, sp + d * 330.0)
	_target(tgt, slope, _flash(4.25, tt), 2 if tt >= 4.25 else 0)
	if tt >= 4.0 and tt < 4.25: _ghosts(pos, heading)
	if tt < 4.0: _flame(pos, heading, 2)
	_ship(pos, heading)
	if tt < fire_at:
		var end := aim_point + Vector2(0, 42.0 * (1.0 - tt / fire_at))
		var hot := Snipe.warning_pulse((tt - first_at) / Snipe.TICK_FLASH) * 0.6 if tt >= first_at else 0.0
		if flashing: hot = maxf(hot, Snipe.warning_pulse((tt - flash_at) / Snipe.FLASH))
		Snipe.draw_aim(self, muzzle, end, minf(tt / first_at, 1.0), hot, D)
		_glow(muzzle, 4.0 + 3.0 * hot, P.AMBER)
	elif not parried:
		var dir := muzzle.direction_to(aim_point)
		var bullet := muzzle.lerp(aim_point, clampf((tt - fire_at) / (PARRY_HIT - fire_at), 0.0, 1.0))
		_muzzle(muzzle, (tt - fire_at) / Snipe.MUZZLE_FLASH)
		_tail(bullet, dir, minf(44.0, muzzle.distance_to(bullet)), 12.0)
		DotFx.put(self, DotFx.Dots.HOMING[0][0][DotFx.turn(dir.angle())], _g(bullet), Color.WHITE, D)
	if tt >= first_at and not parried:                   # 락온 조준경
		var k := clampf((tt - first_at) / (press_at - first_at), 0.0, 1.0)
		Snipe.draw_lock(self, _g(sp), k, 72.0, 34.0, flashing or k >= 1.0, D)
	if tt < PARRY_HIT + 0.5:                            # 세 박자: 앞 둘은 경고, 셋째가 누를 때
		for i in 3: _mark(sp + Vector2((i - 1) * 26.0, -92.0), tt >= [first_at, flash_at, press_at][i], P.CYAN[4] if i == 2 else P.BLOOD[5], P.CYAN[2] if i == 2 else P.BLOOD[3])
	if holding: _guard(sp, tt - press_at)
	if parried and tt < PARRY_HIT + 0.45:
		_spark(sp + Vector2(20, -4), (tt - PARRY_HIT) / 0.4)
		_txt(Loc.t("막았다!"), sp + Vector2(0, -62), P.AMBER[4], true)
	if tt < 4.3:
		var word := Loc.t("꾹") if holding else ""
		if tt >= 2.3: word = Loc.t("방향 지정 (슬로우)")
		if tt >= 4.0: word = Loc.t("뗀다")
		_hint(sp, word, false, true, holding, 36.0)
	if tt >= 4.25 and tt < 5.8:
		_impact(tgt - to * 30.0, _smooth(4.25, 4.8, tt), 1)
		_txt(Loc.t("적중!"), tgt + Vector2(96, 0), P.AMBER[4], true)
	return Loc.t("우클릭 꾹 → 막으면 슬로우 → 방향 정하고 떼면 리버스 드라이브")


## 돌진패리: 금탄을 받아내고, 리버스 드라이브를 발사할 때 돌진 쿨다운이 돌아온다.
func _dashparry() -> String:
	var tt := fmod(t, 6.0)
	var y := 150.0
	var x0 := 170.0
	var tgt := Vector2(650, y)
	var muzzle := _muzzle_at(tgt, 0.0)
	var d0 := 1.5                                       # 돌진 시작
	var tm := d0 + 0.14                                  # 돌진 무적 구간에서 탄을 받아낸다
	var release := 3.0
	var land := release + 0.28
	var fired := tm - (muzzle.x - 350.0) / 180.0          # 탄이 포구에 있던 시각
	var sx := x0 + 300.0 * _smooth(d0, d0 + 0.28, minf(tt, tm))
	var pos := Vector2(lerpf(sx, tgt.x - REACH, _smooth(release, land, tt)), y)
	var parried := tt >= tm
	var dashing := tt >= d0 and not parried
	if parried and tt < release: _aim_line(Vector2(sx + 30.0, y), Vector2(muzzle.x - 6.0, y))
	_target(tgt, 0.0, _flash(land, tt), 2 if tt >= land else 0)
	if tt < fired: _glow(muzzle, 2.0 + 5.0 * tt / fired, P.AMBER)
	elif not parried:                                    # 큰 금색 주탄 + 둘레를 도는 호위탄 고리
		_muzzle(muzzle, (tt - fired) / Snipe.MUZZLE_FLASH)
		var at := Vector2(350.0 + 180.0 * (tm - tt), y)
		_tail(at, Vector2.LEFT, minf(56.0, muzzle.x - at.x), 24.0)
		DotFx.put(self, DotFx.Dots.ONE["shell"], _g(at), Color.WHITE, D)
		var r := 46.0 * _smooth(fired, fired + 0.3, tt)
		if r > 20.0:
			for j in 10:
				var a := t * 1.3 + j * TAU / 10.0
				_small(at + Vector2.from_angle(a) * r, Vector2.from_angle(a + PI * 0.5))
	if dashing or (tt >= release and tt < land): _ghosts(pos, 0.0)
	if tt < d0: _flame(pos, 0.0)
	if dashing: _immune_ship(pos, 0.0)
	else: _ship(pos, 0.0)
	if dashing: _ring(pos, 46.0, P.CYAN[4], 2.0)
	if tt >= d0 - 0.6 and tt < d0: _hint(pos, Loc.t("돌진 + 패리!"), true, true, false, -10.0, 32.0)
	elif tt >= d0 and tt < release: _hint(Vector2(sx, y), Loc.t("꾹") if parried else "", false, true, true, -10.0, 32.0)
	elif tt >= release and tt < land: _hint(Vector2(sx, y), Loc.t("뗀다"), false, true, false, -10.0, 32.0)
	if parried and tt < release:
		_spark(Vector2(sx + 30.0, y), _smooth(tm, tm + 0.5, tt))
		_txt(Loc.t("돌진패리!"), Vector2(sx, y - 58.0), P.AMBER[4], true)
	if tt >= land:
		_impact(tgt - Vector2(30, 0), _smooth(land, land + 0.55, tt), 1)
		if tt < 5.6: _txt(Loc.t("돌진 쿨다운 초기화"), Vector2(430.0, y + 56.0), P.CYAN[4], true)
	if not parried: return Loc.t("① 다가오는 탄막을 보고 스스로 돌진하며 패리를 누른다")
	return Loc.t("② 금탄을 막고 방향을 정한다") if tt < release else Loc.t("③ 버튼을 떼면 리버스 드라이브")


func _charge(tt: float) -> String:
	var sp := Vector2(150, 170)
	var tgt := Vector2(580, 160)
	var stop := tgt - Vector2(REACH, -4)
	var pos := sp
	if tt < 1.4:                                         # 일반 돌진: 부딪히고 되돌아온다
		if tt < 0.65: pos = sp.lerp(stop, _smooth(0.4, 0.65, tt))
		else: pos = stop.lerp(sp, _smooth(0.9, 1.4, tt)) - Vector2(0, 40.0 * sin(_smooth(0.65, 1.4, tt) * PI))
		_target(tgt, UP, _flash(0.65, tt))
		if tt >= 0.4 and tt < 0.65: _ghosts(pos, 0.0)
		elif tt < 0.4: _flame(pos, 0.0)
		_ship(pos, 0.0)
		if tt < 0.6: _hint(sp, "", true, false, tt >= 0.4)
		if tt >= 0.65 and tt < 1.35:
			_impact(tgt - Vector2(32, 0), _smooth(0.65, 1.0, tt), 0)
			_txt(Loc.t("약한 일격"), tgt + Vector2(110, -20), P.BONE[4])
		return Loc.t("모으면 더 강하다 — 일반 돌진보다")
	var u := tt - 1.4
	if u < 1.1: pos = sp + (_shake() if u > 0.4 else Vector2.ZERO)
	else: pos = sp.lerp(stop, _smooth(1.1, 1.35, u))
	_target(tgt, UP, _flash(1.35, u), 2 if u >= 1.35 else 0)
	if u < 1.1:
		_flame(pos, 0.0, 2)
		_ring(sp, 58.0, P.STEEL[2])
		DotFx.arc(self, _g(sp), 58.0, P.CYAN[5 if u > 0.95 else 3], 2.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(u / 0.95, 0.02, 1.0), 0.0, D)
		_hint(sp, Loc.t("꾹"), true, false, true, 32.0)
	elif u < 1.35: _ghosts(pos, 0.0)
	_ship(pos, 0.0)
	if u >= 1.1 and u < 1.5: _hint(sp, Loc.t("뗀다"), true, false, false, 32.0)
	if u >= 1.35:
		_impact(tgt - Vector2(32, 0), _smooth(1.35, 1.9, u), 2)
		_txt(Loc.t("강한 일격"), tgt + Vector2(110, -20), P.AMBER[4], true)
	return Loc.t("모으면 더 강하다 — 일반 돌진보다")


## 근접공격(그림은 대검): 떠오름(요격 불가) → 자세 고정·붉게 점멸(지금!) → 차지 강습으로 부딪힘 → 공격이 튕겨 나간다
func _intercept(u: float) -> String:
	var base := Vector2(380, 34)
	var rise := _smooth(0.0, 1.2, u)
	var back := _smooth(2.4, 3.3, u)
	var piv := (base + Vector2(-150, 150)).lerp(base, rise) + Vector2(-70, 20) * back
	var ang := lerpf(-0.6, 0.45, rise) - 0.45 * back
	var set_up := u >= 1.2 and u < 2.4
	var blink := int(t * 8.0) % 2 == 0
	if set_up:                                          # 예고: 쓸고 지나갈 자리 (붉게 점멸)
		for i in 6: DotFx.arc(self, _g(base), 70.0 + i * 28.0, P.BLOOD[3 if blink else 2], 2.0 if i == 5 else 1.0, 0.45, 1.65, 0.0, D)
	_blade(piv, ang, set_up, blink)
	var mid := base + Vector2.from_angle(0.45) * 120.0
	var from := base + Vector2.from_angle(1.05) * 175.0     # 기체는 대검이 쓸고 지나갈 띠 한가운데 (검이 기체를 노린다)
	var stop := mid + Vector2(14, 26)
	var ang2 := (stop - from).angle()
	var pos := from.lerp(stop, _smooth(2.15, 2.4, u)) + Vector2(60, 40) * back
	if u >= 1.5 and u < 2.15:
		pos += _shake()
		DotFx.arc(self, _g(from), 58.0, P.CYAN[5 if u > 2.0 else 3], 2.0, -PI * 0.5, -PI * 0.5 + TAU * _smooth(1.45, 2.0, u), 0.0, D)
	if u >= 2.15 and u < 2.4: _ghosts(pos, ang2)
	_ship(pos, ang2)
	if u >= 1.4 and u < 2.15: _hint(from, Loc.t("꾹"), true, false, u >= 1.5, 34.0)
	elif u >= 2.15 and u < 2.5: _hint(from, Loc.t("뗀다"), true, false, false, 34.0)
	if set_up: _txt(Loc.t("자세 고정 · 붉게 점멸 = 지금!"), base + Vector2(-24, 90), P.BLOOD[4], true, -1.0)
	if u >= 2.4 and u < 3.8:
		_impact(mid, _smooth(2.4, 3.0, u), 2)
		_txt(Loc.t("요격!"), mid + Vector2(110, 6), P.AMBER[4], true)
	return Loc.t("멈춘 근접 공격에 차지 강습으로 부딪히면 요격!")


## 근접공격 그림 (대검): 회전축 piv 에서 ang 방향으로 손잡이·날밑·날. hot = 진홍 테두리
func _blade(piv: Vector2, ang: float, hot: bool, blink: bool) -> void:
	var d := Vector2.from_angle(ang)
	var n := d.orthogonal()
	if n.y > 0.0: n = -n                                 # 빛은 위에서
	var root := piv + d * 26.0
	var steel := [[0.0, 150.0, 11], [150.0, 164.0, 9], [164.0, 174.0, 7], [174.0, 181.0, 5], [181.0, 187.0, 3]]
	var rim: Color = P.BLOOD[4 if blink else 3] if hot else P.IRON[0]
	for part in steel: DotFx.line(self, _g(root + d * part[0]), _g(root + d * part[1]), rim, part[2] + 2, 0.0, D)
	for part in steel: DotFx.line(self, _g(root + d * part[0]), _g(root + d * part[1]), P.IRON[5], part[2], 0.0, D)
	DotFx.line(self, _g(root + n * 7.0), _g(root + n * 7.0 + d * 152.0), P.IRON[7], 2.0, 0.0, D)
	DotFx.line(self, _g(root - n * 8.0), _g(root - n * 8.0 + d * 150.0), P.IRON[4], 2.0, 0.0, D)
	DotFx.line(self, _g(root + d * 14.0), _g(root + d * 140.0), P.IRON[3], 1.0, 0.0, D)
	DotFx.line(self, _g(piv - d * 12.0), _g(root), P.IRON[3], 5.0, 1.0, D, P.IRON[0])
	DotFx.line(self, _g(root - n * 30.0), _g(root + n * 30.0), P.BONE[3], 5.0, 1.0, D, P.IRON[0])
	DotFx.line(self, _g(root - n * 28.0 - d * 2.0), _g(root + n * 28.0 - d * 2.0), P.BONE[5], 1.0, 0.0, D)
	DotFx.disc(self, _g(piv - d * 14.0), 5, P.IRON[0], D)
	DotFx.disc(self, _g(piv - d * 14.0), 4, P.BONE[3], D)


## 촉수 요격: 겨누고 멈춘 촉수에 차지 강습 → 움츠러든다 → 세 번째에 끊어져 떨어진다
func _tentacle() -> String:
	var tt := fmod(t, 7.4)
	var root := Vector2(640, -60)
	var sp := Vector2(400, 200)
	var hit_y := 108.0                                  # 촉수 끝이 내려와 멈추는 높이 (요격 지점)
	var t0 := 0.5
	var gap := 1.7
	var cut_at := t0 + 2.0 * gap + 1.0                    # 세 번째를 받아친 뒤 끊어진다
	var cut := tt >= cut_at
	var idx := clampi(int((tt - t0) / gap), 0, 2)
	var u := tt - (t0 + idx * gap)                       # 이번 타 안의 시각: 0~0.5 내려옴, 0.5~1.0 멈춰 점멸, 1.0 요격, 이후 튕겨 오름
	var tip := Vector2(sp.x, hit_y)
	if tt < t0: tip = Vector2(sp.x + 40.0, 40.0).lerp(Vector2(sp.x, 40.0), tt / t0)
	elif u < 0.5: tip.y = lerpf(40.0, hit_y, _smooth(0.0, 0.5, u))
	elif u >= 1.0 and not cut: tip.y = hit_y - 68.0 * _smooth(1.0, 1.3, u)
	var aiming := not cut and tt >= t0 and u >= 0.5 and u < 1.0
	var blink := int(t * 8.0) % 2 == 0
	if aiming:                                          # 내려칠 자리: 붉은 세로 띠
		var x := floorf(sp.x / D)
		var y := floorf(hit_y / D) + 6.0
		var h := (sp.y - hit_y) / D + 8.0
		for side in [-13, 13]: Ui.box(self, x + side, y, 1, h, P.BLOOD[4 if blink else 3])
		for i in int(h / 9.0):
			for j in 4:
				Ui.box(self, x - 9 + j * 2, y + i * 9 + j, 2, 2, P.BLOOD[3 if blink else 2])
				Ui.box(self, x + 8 - j * 2, y + i * 9 + j, 2, 2, P.BLOOD[3 if blink else 2])
	var pts := []
	var curve := Curve2D.new()                           # 마디 간격이 고르게
	curve.add_point(root, Vector2.ZERO, Vector2(-10, 90))
	curve.add_point(tip, Vector2(60, -70))
	for q in 31: pts.append(curve.sample_baked(curve.get_baked_length() * q / 30.0))
	if cut:                                             # 뿌리 쪽은 남아 오그라들고, 끝 토막은 용암으로 떨어진다
		var k := tt - cut_at
		_arm(pts.slice(0, 15), 11, 8, false)
		if int(t * 10.0) % 3 != 0: DotFx.disc(self, _g(pts[14] + Vector2(-4, 8)), 2, P.EMBER[6], D)
		var off := Vector2(-40.0 * minf(k, 1.0), 260.0 * k * k)
		if off.y < 220.0:
			var piece := []
			for q in pts.slice(17): piece.append(q + off)
			_arm(piece, 8, 5, true)
	else: _arm(pts, 11, 5, true, P.BLOOD[4 if blink else 3] if aiming else P.IRON[0])
	var pos := sp
	var meet := tip + Vector2(0, 34)
	if not cut and tt >= t0:
		if u >= 0.4 and u < 0.85: pos += _shake()
		elif u >= 0.85 and u < 1.0: pos = sp.lerp(meet, _smooth(0.85, 1.0, u))
	if (u >= 1.0 or cut) and tt - (t0 + idx * gap) < 1.4: pos = Vector2(sp.x, hit_y + 34.0).lerp(sp, _smooth(1.0, 1.4, u))
	if tt >= t0 and u >= 0.85 and u < 1.0: _ghosts(pos, -PI * 0.5)
	_ship(pos)
	var done := clampi(int((tt - t0 - 1.0) / gap) + 1, 0, 3) if tt >= t0 + 1.0 else 0
	for q in 3: _mark(Vector2(sp.x - 210.0 + q * 28.0, sp.y), q < done, P.AMBER[4], P.IRON[5])     # 이번 연속 공격의 타 (요격한 타는 금빛)
	if not cut and tt >= t0 and u >= 0.4 and u < 0.85: _hint(sp, Loc.t("꾹"), true, false, true)
	if tt >= t0 and u >= 1.0 and u < 1.6:
		_impact(Vector2(sp.x, hit_y + 8.0), _smooth(1.0, 1.4, u), 2)
		if not cut: _txt(Loc.t("요격! 차지 즉시 회복"), sp + Vector2(62, -34), P.AMBER[4], true, 1.0)
	return Loc.t("② 끝까지 요격 → 촉수가 끊어지고 방어막이 약해진다") if cut else Loc.t("① 이어지는 내려치기를 한 타씩 차지 강습으로 요격")


## 촉수: 겹친 쇠구슬 마디. a → b 도트 반지름으로 가늘어지고 끝에 뼈 발톱
func _arm(pts: Array, a: int, b: int, claw: bool, rim: Color = P.IRON[0]) -> void:
	var n := pts.size() - 1
	var r := []
	for q in n + 1: r.append(roundi(lerpf(a, b, float(q) / n)))
	if claw:
		var d: Vector2 = (pts[n] - pts[n - 1]).normalized()
		for q in 6:
			var c := _g(pts[n] + d * (q * 3.0 + 2.0))
			DotFx.disc(self, c, maxi(4 - int(q * 0.6), 1), rim, D)
		for q in 5: DotFx.disc(self, _g(pts[n] + d * (q * 3.0 + 2.0)), maxi(3 - int(q * 0.6), 0) if q < 4 else 0, P.BONE[4], D)
	for q in n + 1: DotFx.disc(self, _g(pts[q]), r[q] + 1, rim, D)
	for q in n + 1: DotFx.disc(self, _g(pts[q]), r[q], P.IRON[3], D)
	for q in n + 1:
		if r[q] >= 4: DotFx.disc(self, _g(pts[q] - Vector2(D, D)), r[q] - 3, P.IRON[5], D)
	for q in range(2, n, 3): DotFx.disc(self, _g(pts[q]), maxi(r[q] - 4, 1), P.BONE[2], D)


func _unparry() -> String:
	var tt := fmod(t, 7.0)
	var gem := Vector2(40, 145)                             # 보라 수정: 모았다가(0~1.2초) 동심원을 쏜다
	var ship := Vector2(470, 145)
	var speed := 260.0
	var reach := 1.2 + (ship.x - gem.x) / speed              # 고리가 기체에 닿는 시각
	var dash := reach - 0.14                                # 닿기 직전, 고리가 오는 쪽(왼쪽)으로 달려든다
	var r := (tt - 1.2) * speed
	if tt < 1.2:
		var k := tt / 1.2
		for i in 2: DotFx.arc(self, _g(gem), lerpf(84.0, 30.0, fmod(k * 2.0 + i * 0.5, 1.0)), P.VIOLET[3 if k > 0.5 else 2], 1.0, 0.0, TAU, 0.0, D)
	elif r > 20.0 and r < 1010.0: _wave(gem, r)
	_gem(gem, tt < 1.4 and (tt > 0.9 or int(t * 8.0) % 2 == 0))
	var pos := ship - Vector2(90.0 * _smooth(dash, dash + 0.28, tt), 0)
	var strong := tt >= dash + 0.15
	if tt >= dash and tt < dash + 0.28: _ghosts(pos, PI)
	if tt < dash: _flame(pos, PI, 2)
	if strong and tt < 6.6: _tail(pos + Vector2(26, 0), Vector2.LEFT, 84.0 + 8.0 * (int(t * 12.0) % 2), 20.0)
	if tt >= dash and tt < dash + 0.28: _immune_ship(pos, PI)
	else: _ship(pos, PI)
	if tt >= dash - 0.7 and tt < dash + 0.15: _hint(ship, Loc.t("돌진!"), true, false, tt >= dash)
	if strong and tt < 6.6:
		_txt(Loc.t("완전 동조!"), pos + Vector2(0, -62.0 - 6.0 * _smooth(dash + 0.15, dash + 0.4, tt)), P.AMBER[4], true)
		_txt(Loc.t("다음 차지 크게 강화 · 무적"), pos + Vector2(156, 62), P.BONE[4], false, -1.0)
	return Loc.t("보라색 = 패리 불가 → 돌진으로 통과")


func _gem(p: Vector2, hot: bool) -> void:
	var c := (p / D).floor()
	var up := int(hot)
	for i in range(-18, 19):                                # 세로로 긴 마름모: 왼쪽 면은 밝고 오른쪽 면은 어둡다
		var w := roundf((18 - absi(i)) * 0.66)
		Ui.box(self, c.x - w - 1, c.y + i, w * 2 + 3, 1, P.VIOLET[0])
		if absi(i) == 18: continue
		Ui.box(self, c.x - w, c.y + i, w + 1, 1, P.VIOLET[(4 if i < 0 else 3) + up])
		Ui.box(self, c.x + 1, c.y + i, w, 1, P.VIOLET[(3 if i < 0 else 2) + up])
		if absi(i) < 10: Ui.box(self, c.x - 1, c.y + i, 2, 1, P.VIOLET[6 if hot else 5])


## 퍼져 나가는 보라 고리. 화면보다 커지면 줄마다 칸을 놓아 계단 모양을 지킨다
func _wave(c: Vector2, r: float) -> void:
	var beam := CombatArt._bands(5.0 * DotFx.U)
	for i in beam[0].size():
		var w: int = beam[0][i]
		if r < 170.0:
			DotFx.arc(self, _g(c), r, beam[1][i], w, -1.1, 1.1, 0.0, D)
			continue
		var o := (c / D).floor()
		var h := int(size.y / D * 0.6)
		var far := r / D + w * 0.5
		var near := r / D - w * 0.5
		var y := -h
		while y <= h:
			var x := floorf(sqrt(maxf(far * far - y * y, 0.0)))
			var x2 := floorf(sqrt(maxf(near * near - y * y, 0.0)))
			var n := 1
			while y + n <= h and floorf(sqrt(maxf(far * far - (y + n) * (y + n), 0.0))) == x and floorf(sqrt(maxf(near * near - (y + n) * (y + n), 0.0))) == x2: n += 1
			Ui.box(self, o.x + x2, o.y + y, x - x2, n, beam[1][i])
			y += n


## 과열 고리: 기체 둘레 세 칸, 맞을 때마다 한 칸씩 차오른다. brk = 셀이 깨진 순간 깜빡임
func _heat_ring(p: Vector2, filled: int, flash_k := -1, flash := 0.0, brk := 0.0) -> void:
	for k in 3:
		var a0 := -PI * 0.5 + k * TAU / 3.0 + 0.14
		var col: Color = P.IRON[4]
		if brk > 0.0: col = P.BLOOD[5 if fmod(brk * 8.0, 1.0) > 0.4 else 3]
		elif k < filled: col = P.AMBER[6] if k == flash_k and flash > 0.5 else P.EMBER[6]
		DotFx.arc(self, _g(p), 58.0, col, 2.0 if brk > 0.0 or k < filled else 1.0, a0, a0 + TAU / 3.0 - 0.28, 0.0, D)


## 실드 셀 (hud._draw_life 처럼): 깨진 셀은 어둡게 + 금, 다음에 깨질 셀은 과열만큼 달아오른다
func _lives(alive: int, heat := 0.0) -> void:
	for i in 3:
		var o := _life_at(i)
		if i >= alive:
			DotFx.put(self, DotFx.Dots.SHIP[0], o, DEAD, D)
			DotFx.put(self, DotFx.Dots.CRACK[1][0], o, P.STEEL[0], D)
			continue
		if i == alive - 1 and heat > 0.0:
			for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: DotFx.put(self, DotFx.Dots.MASK[0], o + d * D, P.EMBER[5 if heat > 0.5 else 4], D)
		_ship(o)


func _life_at(i: int) -> Vector2:
	return _g(Vector2(-58.0 + i * 46.0, (BAR * D + 34.0) - _origin.y))


func _barrage() -> String:
	var tt := fmod(t, 9.0)
	var sp := Vector2(330, 165)
	if tt < 2.8:
		var holding := tt >= 0.5 and tt < 2.5
		_lives(3)
		_flame(sp, 0.0, 2)
		_ship(sp, 0.0)
		if holding: _guard(sp, tt - 0.5)
		for k in 4:
			var bx := 990.0 - (tt - k * 0.32) * 560.0
			if bx > sp.x + 44.0: _small(Vector2(bx, sp.y + roundf(sin(k * 1.7) * 7.0) * D))
			elif bx > sp.x - 90.0:                             # 방어막에 닿아 스며든다
				var q := (sp.x + 44.0 - bx) / 134.0
				DotFx.arc(self, _g(sp + Vector2(44, roundf(sin(k * 1.7) * 7.0) * D)), 6.0 + 16.0 * q, P.BLOOD[5 if q < 0.6 else 3], 1.0, PI * 0.5, PI * 1.5, 0.0, D)
		if tt >= 1.1 and tt < 2.5: _txt(Loc.t("흡수"), sp + Vector2(0, -62), P.BLOOD[5], true)
		_hint(sp, Loc.t("꾹") if holding else "", false, true, holding, 26.0, 20.0)
		return Loc.t("① 잔탄은 패리하면 흡수만 — 리버스 드라이브는 없다")
	if tt < 6.2:
		var u := tt - 2.8
		var hits := [0.8, 1.6, 2.4]
		var n := 0
		for at in hits: n += int(u >= at)
		var last: float = hits[maxi(n - 1, 0)]
		var broke := n == 3
		_lives(2 if broke else 3, 0.0 if broke else n / 3.0)
		_heat_ring(sp, 0 if u >= 3.1 else n, n - 1, 1.0 - _smooth(last, last + 0.3, u), 3.1 - u if broke else 0.0)
		_flame(sp, 0.0, 2)
		_ship(sp, 0.0)
		for k in 3:                                          # 잔탄이 하나씩 날아와 맞는다
			if u < hits[k]: _small(Vector2(sp.x + 22.0 + (hits[k] - u) * 800.0, sp.y - 6.0 + k * 6.0))
			else: _impact(sp + Vector2(18, 0), _smooth(hits[k], hits[k] + 0.4, u), 0)
		if broke:
			_impact(_life_at(2), _smooth(2.4, 2.9, u), 0)
			_txt(Loc.t("실드 셀 깨짐"), _life_at(2) + Vector2(32, 0), P.BLOOD[5], true, 1.0)
		return Loc.t("② 맞을 때마다 과열이 한 칸씩 차오르고, 가득 차면 실드 셀 하나가 깨진다")
	var u := tt - 6.2
	var tgt := Vector2(690, 135)
	var to := sp.direction_to(tgt)
	var pos := sp.lerp(tgt - to * REACH, _smooth(0.6, 0.9, u))
	var hit := u >= 0.9
	_lives(3, (1.0 if hit else 2.0) / 3.0)
	if u < 0.6: _aim_line(sp + to * 34.0, sp + to * 300.0)
	_target(tgt, UP, _flash(0.9, u), 2 if hit else 0)
	if u >= 0.6 and not hit: _ghosts(pos, to.angle())
	_heat_ring(pos, 1 if hit else 2)
	_ship(pos, to.angle())
	if hit:
		_impact(tgt - to * 30.0, _smooth(0.9, 1.45, u), 1)
		_txt(Loc.t("과열 -1"), pos + Vector2(-40, 74), P.CYAN[4], true)
	return Loc.t("③ 리버스 드라이브·동조 드라이브로 적을 맞히면 과열이 한 칸 빠진다")


## 보라 유도탄: 비스듬히 발사된 보라 마름모 탄이 기체로 휘어든다 → 돌진 초반 무적으로 스쳐 흡수 + 동조(2배)
func _purple_bolt() -> String:
	var tt := fmod(t, 6.2)
	var gem := Vector2(80, 115)
	var ship := Vector2(540, 165)
	var fire_at := 0.7
	var meet := 2.35
	var dash := meet - 0.14
	var absorbed := tt >= meet
	_gem(gem, tt < fire_at + 0.2 and (tt > 0.45 or int(t * 8.0) % 2 == 0))
	if tt < fire_at:
		var k := tt / fire_at
		DotFx.arc(self, _g(gem), lerpf(64.0, 22.0, k), P.VIOLET[5 if k > 0.6 else 4], 1.0, 0.0, TAU, 0.0, D)
	elif not absorbed:
		var u := clampf((tt - fire_at) / (meet - fire_at), 0.0, 1.0)
		var ctrl := Vector2(310, 42)
		var bp := gem.lerp(ctrl, u).lerp(ctrl.lerp(ship - Vector2(30, 0), u), u)
		var bv := ((ctrl - gem) * (1.0 - u) + (ship - Vector2(30, 0) - ctrl) * u).normalized()
		_tail(bp, bv, 34.0, 10.0, P.VIOLET)
		DotFx.put(self, DotFx.Dots.PURPLE[DotFx.turn(bv.angle() + PI * 0.5)], _g(bp), Color.WHITE, D)
	else:
		var ak := _smooth(meet, meet + 0.45, tt)
		if ak < 1.0:
			_ring(ship - Vector2(30, 0), lerpf(16.0, 52.0, ak), P.CYAN[4], 2.0)
			_spark(ship - Vector2(30, 0), ak)
	var pos := ship - Vector2(110.0 * _smooth(dash, dash + 0.28, tt), 0.0)
	if tt >= dash and tt < dash + 0.28:
		_ghosts(pos, PI)
		_immune_ship(pos, PI)
	else:
		if tt < dash: _flame(pos, PI, 2)
		if absorbed and tt < 5.7: _tail(pos + Vector2(24, 0), Vector2.LEFT, 58.0, 14.0, P.CYAN)
		_ship(pos, PI)
	if tt >= dash - 0.65 and tt < dash + 0.16:
		_hint(ship, Loc.t("돌진!"), true, false, tt >= dash)
	if absorbed and tt < 5.7:
		_txt(Loc.t("동조!"), pos + Vector2(0, -58.0 - 6.0 * _smooth(meet, meet + 0.3, tt)), P.CYAN[4], true)
		_txt(Loc.t("탄 흡수 · 다음 차지 강화"), pos + Vector2(140, 58), P.BONE[4], false, -1.0)
	return Loc.t("보라 유도탄 = 패리 불가 → 돌진으로 스쳐 흡수")


## 3박자 저격 보라 광선: 발사 직전까지 추적 → 1박·2박 번쩍 → 3박에 돌진으로 퍼펙트 회피 (완전 동조 + 광선 흡수)
func _purple_snipe() -> String:
	var tt := fmod(t, 6.4)
	var gem := Vector2(70, 145)
	var sp := Vector2(540, 165)
	var first_at := 0.7
	var flash_at := first_at + Snipe.BEAT
	var fire_at := first_at + 2.0 * Snipe.BEAT
	var dash := fire_at - 0.06
	var hit_at := fire_at + 0.08
	var evaded := tt >= hit_at
	var flashing := tt >= flash_at and tt < flash_at + Snipe.FLASH
	var pos := sp - Vector2(0.0, 96.0 * _smooth(dash, dash + 0.28, tt))
	if tt < dash:
		pos.y = sp.y + 18.0 * sin(tt * 2.2)             # 살짝 움직여도 조준이 계속 따라온다
	_gem(gem, tt >= first_at and tt < hit_at + 0.25)
	var aim_to := pos if tt < fire_at else Vector2(sp.x, sp.y + 18.0 * sin(dash * 2.2))
	var dir := gem.direction_to(aim_to)
	var end := gem + dir * 760.0
	if tt < hit_at:
		var hot := Snipe.warning_pulse((tt - first_at) / Snipe.TICK_FLASH) * 0.7 if tt >= first_at else 0.0
		if flashing: hot = maxf(hot, Snipe.warning_pulse((tt - flash_at) / Snipe.FLASH))
		var press := tt >= fire_at
		DotFx.line(self, _g(gem), _g(end), P.VIOLET[6 if press else (5 if hot > 0.2 else 4)], 2.0 if press or hot > 0.2 else 1.0, 0.0, D)
		_glow(gem, 4.0 + 4.0 * maxf(hot, 1.0 if press else 0.0), P.VIOLET)
	elif tt < hit_at + 0.35:
		var ak := (tt - hit_at) / 0.35
		_ring(aim_to, lerpf(18.0, 60.0, ak), P.CYAN[4], 2.0)
		_spark(aim_to, ak)
	if tt >= first_at and not evaded:
		var k := clampf((tt - first_at) / (fire_at - first_at), 0.0, 1.0)
		var r := lerpf(72.0, 34.0, k)
		var spin := Snipe.LOCK_SPIN * pow(1.0 - k, 2.0)
		var col: Color = P.CYAN[4] if k >= 1.0 else P.VIOLET[5 if flashing else 4]
		for i in 4:
			var a := spin + i * PI * 0.5 + PI * 0.25
			DotFx.arc(self, _g(pos), r, col, 2.0 if flashing or k >= 1.0 else 1.0, a - 0.5, a + 0.5, 0.0, D)
	if tt < hit_at + 0.45:
		for i in 3:
			_mark(sp + Vector2((i - 1) * 26.0, -92.0), tt >= [first_at, flash_at, fire_at][i], P.CYAN[4] if i == 2 else P.VIOLET[5], P.CYAN[2] if i == 2 else P.VIOLET[3])
	if tt >= dash and tt < dash + 0.28:
		_ghosts(pos, -PI * 0.5)
		_immune_ship(pos, -PI * 0.5)
	else:
		if tt < dash: _flame(pos, -PI * 0.5, 2)
		if evaded and tt < 5.9: _tail(pos + Vector2(0, 26), Vector2.UP, 74.0, 18.0)
		_ship(pos, -PI * 0.5)
	if tt >= flash_at and tt < dash + 0.2:
		_hint(pos, Loc.t("돌진!"), true, false, tt >= dash, 34.0)
	if evaded and tt < 5.9:
		_txt(Loc.t("완전 동조!"), pos + Vector2(-110, -24), P.AMBER[4], true)
		_txt(Loc.t("광선 흡수 · 다음 차지 크게 강화"), pos + Vector2(-130, 34), P.BONE[4])
	return Loc.t("1박 · 2박 → 3박에 맞춰 돌진하면 퍼펙트 회피!")
