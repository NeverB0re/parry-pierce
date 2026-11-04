extends CanvasLayer
## 메인 화면: 시작 / 이어하기(ESC 메뉴에서 왔을 때: 멈춰 둔 판으로 돌아감) / 스테이지 선택 / 조작법 / 종료. 우하단의 미국·한국 국기 버튼으로 영어·한국어를 고른다.
## 처음 켰을 때·항로도에서 돌아왔을 때는 전용 배경(우주·행성·리버스 드라이브 궤적·멀리 선 콜로서스 실루엣)이 게임을 완전히 가린다.
## ESC 메뉴에서 왔을 때(이어하기)만 멈춘 판이 어둡게 비친다. 입력은 막힌다 (main.gd 가 title.visible 을 본다).
## 새 게임은 저장된 진행이 있으면 한 번 더 눌러야 시작한다 (확인).
const UiFont := preload("res://scripts/ui_font.gd")
const UiStyle := preload("res://scripts/ui_style.gd")
const AudioSettings := preload("res://scripts/audio_settings.gd")
const LOGO := preload("res://art/original/ui/logo.png")

const Loc := preload("res://scripts/loc.gd")

signal start_requested               # 새 게임 (진행 초기화 후 첫 스테이지로)
signal continue_requested            # 스테이지 선택: 항로도
signal resume_requested              # 이어하기: 멈춰 둔 판으로 돌아간다
signal quit_requested

var profile                          # main.gd 가 연결
var tutorial                         # main.gd 가 연결: 조작법 목록
var ui_scale := 1.0
var font: Font
var root: Control
var _confirm_new := false
var _help := false
var _sound := false
var can_resume := false              # ESC 메뉴에서 왔다 = 멈춰 둔 판이 있다 (main.gd 가 정한다)
var _layout_view := Vector2.ZERO


func _ready() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	font = UiFont.make()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	Loc.on_change(_on_lang)


func open() -> void:
	_confirm_new = false
	_help = false
	_sound = false
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()


func close() -> void:
	visible = false

func _process(_dt: float) -> void:
	if visible and root.get_viewport_rect().size!=_layout_view: _build()


func _on_lang() -> void:
	if visible:
		_build()


func _has_progress() -> bool:
	return profile != null and not profile.cleared.is_empty()


func _build() -> void:
	_layout_view = root.get_viewport_rect().size
	var compact := _layout_view.y<=600
	for c in root.get_children():                     # 누른 버튼 자신의 신호 처리 중일 수 있으니 바로 떼고 나중에 지운다
		root.remove_child(c)
		c.queue_free()
	if can_resume:                                    # ESC 메뉴에서: 멈춘 판이 어둡게 비친다
		var dim := ColorRect.new()
		dim.color = Color(0.02, 0.025, 0.04, 0.62)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(dim)
	else:                                             # 메인 화면: 전용 배경 (게임을 가린다)
		var bd := Backdrop.new()
		bd.set_anchors_preset(Control.PRESET_FULL_RECT)
		bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bd)

	var center := UiStyle.FitCenter.new()
	center.name = "MenuCenter"
	center.vertical_clearance = 168
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.name = "MenuComposition"
	box.add_theme_constant_override("separation", int((6 if compact else 10) * ui_scale))
	if _sound:
		var shell := PanelContainer.new()
		shell.add_theme_stylebox_override("panel",UiStyle.panel(int(24*ui_scale)))
		center.add_child(shell)
		shell.add_child(box)
	else:
		center.add_child(box)

	if _sound:                                        # 옵션: 소리(음량 슬라이더 셋)
		var stl := _label(Loc.t("옵션"), 36, UiStyle.C_TITLE)
		UiStyle.title(stl, int(36 * ui_scale))
		box.add_child(stl)
		box.add_child(AudioSettings.section_label(font, ui_scale))
		AudioSettings.build_rows(box, font, ui_scale)
		_button(box, Loc.t("뒤로"), func() -> void:
			AudioSettings.save()
			_sound = false
			_build())
		box.find_children("*","HSlider",true,false)[0].grab_focus()
	elif _help and tutorial != null:                    # 조작법 목록: 제목 대신 목록만 (화면에 다 들어오게 촘촘히)
		box.add_theme_constant_override("separation", int(8 * ui_scale))
		var ht := _label(Loc.t("조작법"), 36, UiStyle.C_TITLE)
		UiStyle.title(ht, int(36 * ui_scale))
		box.add_child(ht)
		var lessons := GridContainer.new()
		lessons.columns = 2 if compact else 1
		lessons.add_theme_constant_override("h_separation",int(8*ui_scale))
		lessons.add_theme_constant_override("v_separation",int(8*ui_scale))
		box.add_child(lessons)
		for id in tutorial.ORDER:
			var sid: String = id
			var hb := _button(lessons, tutorial.page_title(sid), func() -> void: tutorial.replay(sid))
			hb.custom_minimum_size = Vector2(280 if compact else 560, 46) * ui_scale
		var back := _button(box, Loc.t("뒤로"), func() -> void:
			_help = false
			_build())
		back.custom_minimum_size = Vector2(560, 46) * ui_scale
		box.find_children("*","Button",true,false)[0].grab_focus()
	else:
		var logo := TextureRect.new()
		logo.name = "Logo"
		logo.texture = LOGO
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		logo.custom_minimum_size = Vector2(760,(80 if can_resume else 104) if compact else 138)*ui_scale
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(logo)
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, (8 if compact else 18) * ui_scale)
		box.add_child(gap)
		var items := VBoxContainer.new()
		items.name = "MenuItems"
		items.add_theme_constant_override("separation",int((0 if compact else 4)*ui_scale))
		box.add_child(items)
		var new_text := Loc.t("시작")
		if _has_progress():
			new_text = Loc.t("처음부터 시작 (진행 초기화)")
		var b_new := _button(items, new_text, _on_new)
		if _confirm_new:
			b_new.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
			var note := _label(Loc.t("정말 초기화하고 시작합니다 — 한 번 더 누르세요"),14,Color("f5a88a"))
			note.name = "ResetWarning"
			items.add_child(note)
		var b_res: Button = null
		if can_resume:
			b_res = _button(items, Loc.t("이어하기"), func() -> void:
				close()
				resume_requested.emit())
		var b_cont := _button(items, Loc.t("스테이지 선택 (항로도)"), func() -> void:
			close()
			continue_requested.emit())
		b_cont.disabled = not _has_progress()
		b_cont.focus_mode = Control.FOCUS_NONE if b_cont.disabled else Control.FOCUS_ALL
		_button(items, Loc.t("조작법"), func() -> void:
			_confirm_new = false
			_help = true
			_build())
		_button(items, Loc.t("옵션"), func() -> void:
			_confirm_new = false
			_sound = true
			_build())
		if not OS.has_feature("web"):                          # 브라우저에서는 창을 닫을 수 없다
			_button(items, Loc.t("종료"), func() -> void: quit_requested.emit())
		if _confirm_new:
			b_new.grab_focus()
		elif b_res != null:
			b_res.grab_focus()
		elif not _has_progress():
			b_new.grab_focus()
		else:
			b_cont.grab_focus()

	# 좌하단: 전체 화면 안내
	var hint := _label("F11: " + Loc.t("전체 화면"), 15, Color(0.7, 0.75, 0.85, 0.7))
	var footer_scale := 1.0 if compact else minf(ui_scale,1.2)
	hint.add_theme_font_size_override("font_size",int(15*footer_scale))
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position = Vector2(24, -44 * footer_scale)
	root.add_child(hint)

	# 아래 가운데: 자체 도트·글꼴 출처
	var ver := str(ProjectSettings.get_setting("application/config/version", ""))
	var credit := _label("v"+ver+" · Art: Parry Pierce original · Font: Galmuri (OFL 1.1)", 12, Color(0.7, 0.75, 0.85, 0.55))
	credit.add_theme_font_size_override("font_size",int(12*footer_scale))
	credit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	credit.offset_top = -34.0 * footer_scale
	credit.offset_bottom = -10.0 * footer_scale
	root.add_child(credit)

	# 우하단: 국기 버튼 (미국 = 영어, 한국 = 한국어)
	var flags := HBoxContainer.new()
	flags.add_theme_constant_override("separation", int(14 * footer_scale))
	flags.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	flags.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	flags.grow_vertical = Control.GROW_DIRECTION_BEGIN
	flags.position = Vector2(-24, -24)
	root.add_child(flags)
	for l in ["en", "ko"]:
		var f := FlagButton.new()
		f.lang = l
		f.selected = Loc.lang == l
		f.ui_scale = footer_scale
		f.tooltip_text = "English" if l == "en" else "한국어"
		f.chosen.connect(_on_flag)
		flags.add_child(f)


func _on_flag(l: String) -> void:
	_confirm_new = false
	if Loc.lang != l:
		Loc.set_lang(l)                          # 등록된 메뉴들이 글자를 다시 만든다 (이 메뉴 포함)
	else:
		_build()


func _on_new() -> void:
	if _has_progress() and not _confirm_new:
		_confirm_new = true
		_build()
		return
	_confirm_new = false
	close()
	start_requested.emit()


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", int(size * ui_scale))
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 5)
	return l


func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := UiStyle.TextMenuButton.new()
	b.text = text
	b.custom_minimum_size = Vector2(432, 44) * ui_scale
	UiStyle.menu_button(b, font, int(24 * ui_scale))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


# ═══ 메인 화면 배경 ═════════════════════════════════════
## 코드로 그린 움직이는 배경: 짙은 우주 + 반짝이는 별 + 성운 + 아래 행성 곡면 + 멀리 선 거대한 콜로서스 실루엣(고리 위성)
## + 가끔 화면을 가로지르는 금빛 리버스 드라이브 궤적
class Backdrop extends Control:
	var t := 0.0
	var stars: Array[Vector3] = []

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 2024
		for i in 260:
			stars.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.2, 1.0)))

	func _process(dt: float) -> void:
		t += dt
		queue_redraw()

	func _draw() -> void:
		var s := size
		var top := Color(0.015, 0.02, 0.05)
		var bot := Color(0.05, 0.06, 0.12)
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]), PackedColorArray([top, top, bot, bot]))
		for i in 3:                                     # 성운
			var c := Vector2(s.x * (0.15 + 0.35 * i), s.y * (0.22 + 0.12 * (i % 2)))
			draw_circle(c, s.x * 0.26, Color(0.4, 0.12, 0.42, 0.045))
			draw_circle(c + Vector2(60, 30), s.x * 0.14, Color(0.2, 0.35, 0.65, 0.05))
		for st in stars:                                 # 별 (반짝임)
			var tw := 0.6 + 0.4 * sin(t * (1.0 + st.z * 2.0) + st.x * 40.0)
			var p := Vector2(st.x * s.x, st.y * s.y * 0.85)
			draw_rect(Rect2(p, Vector2(2, 2) * (1.0 + st.z)), Color(0.85, 0.9, 1.0, (0.2 + 0.6 * st.z) * tw))
		# 멀리 선 콜로서스: 기울어진 고리 셋 + 보라 결계 (어둡게, 천천히 돈다)
		var cc := Vector2(s.x * 0.78, s.y * 0.36)
		var rs := s.y * 0.22
		draw_circle(cc, rs * 2.2, Color(0.5, 0.1, 0.35, 0.05))
		for k in 3:
			var pts := PackedVector2Array()
			for j in 49:
				var a := j * TAU / 48.0
				var q := Vector2(cos(a) * rs * (1.2 + 0.45 * k), sin(a) * rs * (1.2 + 0.45 * k) * (0.28 + 0.12 * k))
				pts.append(cc + q.rotated(0.4 + k * 0.5 + t * 0.03 * (1.0 if k % 2 == 0 else -1.0)))
			draw_polyline(pts, Color(0.25, 0.28, 0.38, 0.55), 6.0 - k)
		draw_circle(cc, rs * 0.55, Color(0.08, 0.06, 0.12))
		draw_arc(cc, rs * 0.55, 0.0, TAU, 48, Color(1.0, 0.62, 0.86, 0.35 + 0.15 * sin(t * 1.5)), 3.0)
		draw_circle(cc, rs * 0.12, Color(0.55, 0.95, 1.0, 0.6))
		# 아래 행성 곡면 (대기 띠가 빛난다)
		var pr := s.x * 1.3
		var pc := Vector2(s.x * 0.35, s.y + pr - s.y * 0.2)
		draw_circle(pc, pr + 28.0, Color(0.35, 0.6, 1.0, 0.16))
		draw_circle(pc, pr + 10.0, Color(0.5, 0.75, 1.0, 0.28))
		draw_circle(pc, pr, Color(0.05, 0.08, 0.15))
		draw_arc(pc, pr, PI * 1.2, PI * 1.8, 96, Color(0.6, 0.85, 1.0, 0.7), 3.0)
		# 리버스 드라이브: 3.6초마다 금빛 궤적이 화면을 대각선으로 꿰뚫고 사라진다
		var cyc := fmod(t, 3.6)
		if cyc < 1.2:
			var k := cyc / 1.2
			var a0 := Vector2(-s.x * 0.1, s.y * 0.92)
			var a1 := cc
			var head := a0.lerp(a1, minf(1.0, k * 4.0))
			var tail := a0.lerp(a1, maxf(0.0, k * 4.0 - 1.0) * 0.4 + k * 0.6)
			var fade := 1.0 - k
			draw_line(tail, head, Color(1.0, 0.8, 0.35, 0.25 * fade), 26.0)
			draw_line(tail, head, Color(1.0, 0.95, 0.75, 0.8 * fade), 5.0)
			if k * 4.0 >= 1.0:                           # 꽂힌 자리의 섬광
				draw_circle(a1, rs * 0.3 * fade + 6.0, Color(1.0, 0.9, 0.6, 0.5 * fade))


# ═══ 국기 버튼 ═══════════════════════════════════════════
## 코드로 그린 작은 국기 (미국 / 한국). 고른 쪽은 밝은 테두리, 아닌 쪽은 어둡게
class FlagButton extends Control:
	signal chosen(lang: String)
	static var _tex := {}

	var lang := "en"
	var selected := false
	var ui_scale := 1.0

	func _ready() -> void:
		custom_minimum_size = Vector2(84, 56) * ui_scale
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_mode = Control.FOCUS_ALL

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			chosen.emit(lang)
			accept_event()
		elif e.is_action_pressed("ui_accept"):
			chosen.emit(lang)
			accept_event()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var hover := get_global_rect().has_point(get_global_mouse_position())
		var dim := 1.0 if (selected or hover or has_focus()) else 0.5
		draw_texture_rect(_texture(lang), r, false, Color(dim, dim, dim, 1.0))
		draw_rect(r, Color(1.0, 0.9, 0.55, 1.0) if selected else Color(0.6, 0.65, 0.75, 0.7), false, 4.0 if selected else 2.0)
		if has_focus(): draw_rect(r.grow(5),Color("f1cf8d"),false,2)

	func _process(_dt: float) -> void:
		queue_redraw()

	static func _texture(l: String) -> Texture2D:
		if not _tex.has(l):
			_tex[l] = ImageTexture.create_from_image(_us() if l == "en" else _kr())
		return _tex[l]

	const W := 84
	const H := 56

	static func _us() -> Image:
		var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
		var red := Color(0.70, 0.13, 0.20)
		var white := Color(0.97, 0.97, 0.97)
		var blue := Color(0.24, 0.23, 0.43)
		var sh := float(H) / 13.0
		for i in 13:
			img.fill_rect(Rect2i(0, int(i * sh), W, int(ceil(sh))), red if i % 2 == 0 else white)
		var cw := int(W * 0.4)
		var ch := int(sh * 7.0)
		img.fill_rect(Rect2i(0, 0, cw, ch), blue)
		for row in 5:                                     # 별 (점으로)
			for col in 6:
				if (row + col) % 2 == 0 or true:
					var x := 6 + col * (cw - 10) / 5
					var y := 5 + row * (ch - 10) / 4
					img.fill_rect(Rect2i(x - 1, y - 1, 3, 3), white)
		return img

	static func _kr() -> Image:
		var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.97, 0.97, 0.97))
		var cx := W * 0.5
		var cy := H * 0.5
		var r := 14.0
		var red := Color(0.80, 0.16, 0.22)
		var blue := Color(0.0, 0.20, 0.47)
		# 태극 (위 빨강 / 아래 파랑 + 좌 빨강 / 우 파랑 작은 원) 을 33도 돌려 그린다
		var ang := deg_to_rad(-33.0)
		var ca := cos(ang)
		var sa := sin(ang)
		for y in H:
			for x in W:
				var dx := x + 0.5 - cx
				var dy := y + 0.5 - cy
				var ux := dx * ca + dy * sa
				var uy := -dx * sa + dy * ca
				if ux * ux + uy * uy > r * r:
					continue
				var c := red if uy < 0.0 else blue
				if (ux + r * 0.5) * (ux + r * 0.5) + uy * uy <= (r * 0.5) * (r * 0.5):
					c = red
				elif (ux - r * 0.5) * (ux - r * 0.5) + uy * uy <= (r * 0.5) * (r * 0.5):
					c = blue
				img.set_pixel(x, y, c)
		# 4괘: 모서리마다 검은 막대 셋 (대각 방향)
		var black := Color(0.08, 0.08, 0.1)
		for corner in 4:
			var sx := -1.0 if corner % 2 == 0 else 1.0
			var sy := -1.0 if corner < 2 else 1.0
			var cc := Vector2(cx + sx * 27.0, cy + sy * 16.0)
			var dir := Vector2(sx * sy, 1.0).normalized().orthogonal()     # 막대가 늘어선 방향에 수직
			var along := Vector2(sx, sy).normalized()
			for k in 3:
				var o := cc + along.orthogonal() * float(k - 1) * 4.6
				for t in range(-7, 8):
					var p := o + along * float(t) * 0.7 * -1.0
					if (corner == 0 or corner == 3) and k == 1 and abs(t) < 2:      # 가운데 막대는 끊어 음효처럼
						continue
					img.fill_rect(Rect2i(int(p.x), int(p.y), 2, 2), black)
		return img
