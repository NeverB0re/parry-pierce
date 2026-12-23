extends RefCounted
## 메뉴·HUD 공용 도트 부품 (규격: docs/ART_PIXEL.md). 좌표는 모두 화면 도트(1칸 = 2유닛, 기준 화면 640×360칸)이고,
## 그리는 노드는 texture_filter 가 NEAREST 여야 한다. 그림은 ui_dots.gd, 글자는 갈무리11 을 그대로 쓴다
const UiFont := preload("res://scripts/ui_font.gd")
const Dots := preload("res://scripts/ui_dots.gd")
const DotFx := preload("res://scripts/dot_fx.gd")
const P := preload("res://scripts/dot_palette.gd")
const Me := preload("res://scripts/pixel_ui.gd")   # 안쪽 클래스에서 위 함수를 부를 때
const U := 2.0                       # 도트 한 칸의 유닛
const VIEW := Vector2(1280, 720)     # 기준 화면
const I := P.IRON
const B := P.BONE
const C := P.CYAN
const S := P.STEEL
const FONT_SIZE := 24                # 글꼴 도트 1개 = 화면 도트 1개

static var _fonts := []
static var _heads := {}


static func box(ci: CanvasItem, x: float, y: float, w: float, h: float, col: Color) -> void:
	if w > 0.0 and h > 0.0: ci.draw_rect(Rect2(x * U, y * U, w * U, h * U), col)


static func put(ci: CanvasItem, id: String, x := 0.0, y := 0.0, tint := Color.WHITE) -> void:
	var f: Array = Dots.ONE[id]
	ci.draw_texture_rect_region(Dots.SHEET, Rect2((x + f[4]) * U, (y + f[5]) * U, f[2] * U, f[3] * U), Rect2(f[0], f[1], f[2], f[3]), tint)


## 기준 화면을 창 가운데에 둔다. 창이 기준보다 작을 때만 줄인다
static func fit(stage: Control) -> void:
	var vp := stage.get_viewport_rect().size
	var k := minf(1.0, minf(vp.x / VIEW.x, vp.y / VIEW.y))
	stage.size = VIEW
	stage.scale = Vector2.ONE * k
	stage.position = ((vp - VIEW * k) * 0.5 / U).round() * U


# ═══ 글자 ═══════════════════════════════════════════
static func font(bold := false) -> Font:
	if _fonts.is_empty(): _fonts = [UiFont.make(), UiFont.bold()]
	return _fonts[int(bold)]


static func width(s: String, bold := false) -> float:
	return ceilf(font(bold).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x / U)


## 보통 글자. (x, y) = 글자 칸의 왼쪽 위, al = 0 왼쪽 · 0.5 가운데 · 1 오른쪽, out = 1도트 외곽선
static func write(ci: CanvasItem, s: String, x: float, y: float, col: Color, bold := false, al := 0.0, out := Color.TRANSPARENT) -> void:
	var f := font(bold)
	var at := Vector2(roundf(x - al * width(s, bold)), y + 12.0) * U
	if out.a > 0.0:
		for o in [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1)]:
			ci.draw_string(f, at + o * U, s, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, out)
	ci.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, col)


## 색이 섞인 문장을 낱말 단위로 줄바꿈한다. parts = [[글, 색], …], 띄어쓰지 않고 붙은 조각(조사)은 앞 낱말과 함께 옮긴다.
## 돌려주는 것 = [[몇째 줄, 줄 안의 x, 글, 색], …]
static func flow(parts: Array, w: float) -> Array:
	var words := []                          # 낱말 = 조각들
	var open := false
	for part in parts:
		for piece in (part[0] as String).split(" ", true):
			if open and piece != "": words[-1].append([piece, part[1]])
			elif piece != "": words.append([[piece, part[1]]])
			open = false
		open = not (part[0] as String).ends_with(" ")
	var out := []
	var x := 0.0
	var line := 0
	for word in words:
		var ww := 0.0
		for q in word: ww += width(q[0])
		if x > 0.0 and x + ww > w:
			x = 0.0
			line += 1
		for q in word:
			out.append([line, x, q[0], q[1]])
			x += width(q[0])
		x += width(" ")
	return out


## 두 배 제목: 글꼴 도트를 늘리되 계단을 1도트 단위로 다시 깎는다 (EPX). 윗부분은 hi 색
static func head(ci: CanvasItem, s: String, x: float, y: float, hi := P.AMBER[4], al := 0.0, bold := false, col := B[5]) -> void:
	var key := [s, hi, bold, col]
	if not _heads.has(key): _heads[key] = _head(s, hi, bold, col)
	var t: Texture2D = _heads[key]
	ci.draw_texture_rect(t, Rect2(Vector2(roundf(x - al * (t.get_width() - 3)) - 1.0, y - 1.0) * U, t.get_size() * U), false)


static func head_width(s: String, bold := false) -> float:
	return _mask(s, bold)[0].size() * 2.0


## 글자 모양을 칸으로 (14줄, 바탕선은 12번째 줄)
static func _mask(s: String, bold: bool) -> Array:
	var f: FontFile = font(bold)
	var px := Vector2i(12, 0)
	var glyphs := []
	var wide := 0
	for ch in s:
		var g := f.get_glyph_index(12, ch.unicode_at(0), 0)
		f.render_glyph(0, px, g)
		glyphs.append([g, wide])
		wide += roundi(f.get_glyph_advance(0, 12, g).x)
	var rows := []
	for j in 14:
		var row := PackedByteArray()
		row.resize(wide)
		rows.append(row)
	for e in glyphs:
		var uv := f.get_glyph_uv_rect(0, px, e[0])
		if uv.size.x < 1.0: continue
		var off := f.get_glyph_offset(0, px, e[0])
		var img := f.get_texture_image(0, px, f.get_glyph_texture_idx(0, px, e[0]))
		for j in int(uv.size.y):
			for i in int(uv.size.x):
				var at := Vector2i(int(e[1]) + int(off.x) + i, 12 + int(off.y) + j)
				if at.x >= 0 and at.x < wide and at.y >= 0 and at.y < 14 and img.get_pixel(int(uv.position.x) + i, int(uv.position.y) + j).a > 0.5: rows[at.y][at.x] = 1
	return rows


static func _head(s: String, hi: Color, bold: bool, col: Color) -> Texture2D:
	var m := _mask(s, bold)
	var h := m.size()
	var w: int = m[0].size()
	var at := func(x: int, y: int) -> int: return 0 if x < 0 or y < 0 or x >= w or y >= h else m[y][x]
	var big := []
	for y in h:
		var one := PackedByteArray()
		var two := PackedByteArray()
		for x in w:
			var p: int = m[y][x]
			var a: int = at.call(x, y - 1)
			var b: int = at.call(x + 1, y)
			var c: int = at.call(x - 1, y)
			var d: int = at.call(x, y + 1)
			one.append(a if c == a and c != d and a != b else p)
			one.append(b if a == b and a != c and b != d else p)
			two.append(c if d == c and d != b and c != a else p)
			two.append(d if b == d and b != a and d != c else p)
		big.append(one)
		big.append(two)
	var img := Image.create(w * 2 + 3, h * 2 + 4, false, Image.FORMAT_RGBA8)
	var spots: Array[Vector2i] = []
	for y in big.size():
		for x in w * 2 + 1:
			if (x < w * 2 and big[y][x]) or (not bold and x > 0 and big[y][x - 1]): spots.append(Vector2i(x, y))   # 가는 글꼴은 가로로 1도트 굵게
	for q in spots: img.fill_rect(Rect2i(q.x, q.y, 3, 4), I[0])
	for q in spots: img.set_pixel(q.x + 1, q.y + 1, hi if q.y < 9 else col)
	return ImageTexture.create_from_image(img)


# ═══ 부품 ═══════════════════════════════════════════
static func rivet(ci: CanvasItem, x: float, y: float) -> void:
	box(ci, x, y, 2, 2, I[5])
	box(ci, x, y, 1, 1, I[7])
	box(ci, x + 1, y + 1, 1, 1, I[0])


static func _oct(ci: CanvasItem, x: float, y: float, w: float, h: float, cut: int, col: Color) -> void:
	box(ci, x, y + cut, w, h - cut * 2, col)
	for j in cut:
		box(ci, x + cut - j, y + j, w - (cut - j) * 2, 1, col)
		box(ci, x + cut - j, y + h - 1 - j, w - (cut - j) * 2, 1, col)


## 철 명판: 모서리 3칸을 깎고 위·왼쪽에 밝은 줄. cap = 뼈 모서리쇠
static func plate(ci: CanvasItem, x: float, y: float, w: float, h: float, cap := true, rivets := true, face := I[2], light := I[5], dark := I[1]) -> void:
	_oct(ci, x, y, w, h, 3, I[0])
	_oct(ci, x + 1, y + 1, w - 2, h - 2, 2, light)
	box(ci, x + w - 2, y + floorf(h * 0.5), 1, ceilf(h * 0.5) - 3, dark)
	box(ci, x + w - 3, y + h - 3, 1, 1, dark)
	box(ci, x + 3, y + h - 2, w - 6, 1, dark)
	_oct(ci, x + 2, y + 2, w - 4, h - 4, 1, face)
	if rivets:
		for q in [Vector2(6, 6), Vector2(w - 8, 6), Vector2(6, h - 8), Vector2(w - 8, h - 8)]: rivet(ci, x + q.x, y + q.y)
	if cap:
		put(ci, "cap_tl", x - 2, y - 2)
		put(ci, "cap_tr", x + w + 1, y - 2)
		put(ci, "cap_bl", x - 2, y + h + 1)
		put(ci, "cap_br", x + w + 1, y + h + 1)


## 비스듬한 띠 (세로 4칸에 가로 1칸). 고른 항목과 도약 단추
static func band(ci: CanvasItem, x: float, y: float, w: float, h: int, face := C[1], light := C[3], dark := C[0]) -> void:
	for j in h:
		var sx := x + (h - 1 - j) / 4
		box(ci, sx, y + j, w, 1, I[0])
		if j > 0 and j < h - 1: box(ci, sx + 1, y + j, w - 2, 1, light if j == 1 else (dark if j == h - 2 else face))


## 오른쪽을 보는 기체 커서. (x, y) = 가운데 칸
static func cursor(ci: CanvasItem, x: float, y: float) -> void:
	DotFx.put(ci, DotFx.Dots.SHIP[DotFx.turn(PI * 0.5)], (Vector2(x, y) + Vector2(0.5, 0.5)) * U, Color.WHITE, U)


## 열 칸 음량 막대. v = 0..1 (반 칸까지 보인다)
static func gauge(ci: CanvasItem, x: float, y: float, v: float, on: bool) -> void:
	var ramp: Array = [C[2], C[3], C[4]] if on else [S[4], S[5], S[6]]
	for k in 10:
		var gx := x + k * 11.0
		box(ci, gx, y, 10, 10, I[0])
		box(ci, gx + 1, y + 1, 8, 8, I[1])
		var fill := roundf(clampf(v * 10.0 - k, 0.0, 1.0) * 8.0)
		box(ci, gx + 1, y + 1, fill, 8, ramp[1])
		box(ci, gx + 1, y + 1, fill, 1, ramp[2])
		box(ci, gx + 1, y + 8, fill, 1, ramp[0])


## 키 그림. 폭을 돌려준다
static func key(ci: CanvasItem, x: float, y: float, s: String) -> float:
	var w := width(s) + 8.0
	box(ci, x + 1, y, w - 2, 17, I[0])
	box(ci, x, y + 1, w, 15, I[0])
	box(ci, x + 1, y + 1, w - 2, 13, I[7])
	box(ci, x + 1, y + 1, w - 2, 1, I[8])
	box(ci, x + 1, y + 14, w - 2, 1, I[5])
	write(ci, s, x + 4, y + 1, I[0])
	return w


## 왼쪽의 비스듬한 어두운 판과 뼈 날. edge = 맨 아래 줄에서 날이 끝나는 x, 바닥은 기준 화면 아래. 화면 밖까지 넉넉히 덮는다
static func blade(ci: CanvasItem, edge: float, left: float, top: float, bottom: float) -> void:
	for band_y in range(int(floorf(top / 4.0)), int(ceilf(bottom / 4.0))):
		var y := band_y * 4.0
		var x := edge + 89 - band_y
		box(ci, left, y, x - 7 - left, 4, S[0])
		var cols: Array = [I[0], B[2], B[4], B[3], B[2], I[0], I[0]]
		for i in 7: box(ci, x - 7 + i, y, 1, 4, cols[i])


## 화면 도트 좌표로 자리를 정한다
static func place(c: Control, x: float, y: float, w: float, h: float) -> void:
	c.position = Vector2(x, y) * U
	c.custom_minimum_size = Vector2(w, h) * U
	c.size = Vector2(w, h) * U


# ═══ 누르는 것 ═══════════════════════════════════════
## 도트 메뉴 단추. text 는 전체 이름이고 화면에는 괄호 앞까지만 그린다. 마우스를 올리면 바로 골라진다
class DotButton extends Button:
	enum { LIST, CENTER }
	var kind := CENTER
	var alert := false               # 되돌릴 수 없는 일: 선홍 띠
	var dim := I[6]                  # 못 누를 때의 글자색

	func _init(caption := "", look := CENTER) -> void:
		text = caption
		kind = look
		clip_text = true
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_theme_font_override("font", Me.font())
		add_theme_font_size_override("font_size", FONT_SIZE)
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]: add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
			add_theme_color_override(state, Color.TRANSPARENT)
		mouse_entered.connect(func() -> void:
			if not disabled and focus_mode == Control.FOCUS_ALL: grab_focus())
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func label() -> String:
		return text.get_slice(" (", 0)

	## 고른 모습까지 다 들어가는 폭 (칸)
	func need() -> float:
		return Me.width(label(), true) + 42.0

	func _draw() -> void:
		var s := label()
		var w := size.x / U
		var h := int(size.y / U)
		var y := floorf((h - 13) * 0.5)
		if disabled or not has_focus():
			var col: Color = dim if disabled else B[4]
			if kind == LIST: Me.write(self, s, 22, y, col, false, 0.0, I[0])
			else: Me.write(self, s, floorf(w * 0.5), y, col, false, 0.5, I[0])
			return
		var tw := Me.width(s, true)
		var bw := w - 6.0
		var x := 1.0 if kind == CENTER else 0.0
		if alert: Me.band(self, x, 0, bw, h, P.BLOOD[2], P.BLOOD[4], P.BLOOD[1])
		else: Me.band(self, x, 0, bw, h, C[2] if is_pressed() else C[1])
		var nose := x + 17.0 if kind == LIST else x + floorf((bw - tw - 30.0) * 0.5) + 13.0
		Me.cursor(self, nose, floorf(h * 0.5))
		Me.write(self, s, nose + 17.0, y, B[5], true, 0.0, P.BLOOD[0] if alert else C[0])


## 열 칸 막대로 보이는 음량 슬라이더. 고르면 청록
class DotSlider extends HSlider:
	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for state in ["slider", "grabber_area", "grabber_area_highlight"]: add_theme_stylebox_override(state, StyleBoxEmpty.new())
		var none := ImageTexture.create_from_image(Image.create(2, 2, false, Image.FORMAT_RGBA8))
		for state in ["grabber", "grabber_highlight", "grabber_disabled"]: add_theme_icon_override(state, none)
		mouse_entered.connect(grab_focus)

	func _draw() -> void:
		Me.gauge(self, 0, floorf((size.y / U - 10.0) * 0.5), value, has_focus())


## 그리는 함수를 밖에서 받는 판. 마우스는 통과한다
class Canvas extends Control:
	var paint: Callable

	func _init(how: Callable) -> void:
		paint = how
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		paint.call(self)
