extends CanvasLayer
## 메인 화면: 시작 / 이어하기(ESC 메뉴에서 왔을 때: 멈춰 둔 판으로 돌아감) / 스테이지 선택 / 조작법 / 종료. 우하단의 미국·한국 국기 버튼으로 영어·한국어를 고른다.
## 처음 켰을 때·항로도에서 돌아왔을 때는 전용 배경(title_scene.gd: 멈춘 거인과 가끔 돌진하는 기체)이 게임을 완전히 가린다. 메뉴는 그 아래 가로 한 줄.
## ESC 메뉴에서 왔을 때(이어하기)만 멈춘 판이 어둡게 비친다. 입력은 막힌다 (main.gd 가 title.visible 을 본다).
## 새 게임은 저장된 진행이 있으면 한 번 더 눌러야 시작한다 (확인).
const UiFont := preload("res://scripts/ui_font.gd")
const UiStyle := preload("res://scripts/ui_style.gd")
const AudioSettings := preload("res://scripts/audio_settings.gd")
const Ui := preload("res://scripts/pixel_ui.gd")
const TitleScene := preload("res://scripts/title_scene.gd")
const P := preload("res://scripts/dot_palette.gd")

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
var scene: Control                   # 움직이는 배경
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
	scene = TitleScene.new()
	root.add_child(scene)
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
	for c in root.get_children():                     # 누른 버튼 자신의 신호 처리 중일 수 있으니 바로 떼고 나중에 지운다
		if c == scene: continue                       # 배경은 이어서 움직인다
		root.remove_child(c)
		c.queue_free()
	scene.visible = not can_resume
	scene.modulate = Color(0.42, 0.42, 0.5) if _sound or _help else Color.WHITE
	if can_resume:                                    # ESC 메뉴에서: 멈춘 판이 어둡게 비친다
		var shade := ColorRect.new()
		shade.color = Color(0.02, 0.025, 0.04, 0.62)
		shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(shade)
	if _help and tutorial != null:
		_build_help()
		return
	var stage := Control.new()
	stage.name = "MenuStage"
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stage)
	Ui.fit(stage)
	var logo := Ui.Canvas.new(func(c: Control) -> void: Ui.put(c, "logo", -137, -8))
	logo.name = "Logo"
	stage.add_child(logo)
	Ui.place(logo, 137, 8, 374, 71)
	if _sound:
		AudioSettings.build_panel(stage, func() -> void:
			_sound = false
			_build())
	else:
		_build_items(stage)
	_build_footer()


## 가로 한 줄 메뉴. 좌우로 고르고, 위아래로도 같은 순서로 움직인다
func _build_items(stage: Control) -> void:
	var row := Control.new()
	row.name = "MenuItems"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(row)
	var list: Array[Button] = []
	var add := func(caption: String, cb: Callable) -> Button:
		var b := Ui.DotButton.new(caption)
		b.dim = P.IRON[5]
		b.pressed.connect(cb)
		row.add_child(b)
		list.append(b)
		return b
	var b_new: Button = add.call(Loc.t("처음부터 시작 (진행 초기화)") if _has_progress() else Loc.t("시작"), _on_new)
	b_new.alert = _confirm_new
	if _confirm_new:
		var note := Ui.Canvas.new(func(c: Control) -> void:
			Ui.write(c, Loc.t("정말 초기화하고 시작합니다 — 한 번 더 누르세요"), 2, 1, P.BLOOD[6], false, 0.0, P.IRON[0]))
		note.name = "ResetWarning"
		stage.add_child(note)
		Ui.place(note, 34, 324, 400, 15)
	var b_res: Button = null
	if can_resume:
		b_res = add.call(Loc.t("이어하기"), func() -> void:
			close()
			resume_requested.emit())
	var b_cont: Button = add.call(Loc.t("스테이지 선택 (항로도)"), func() -> void:
		close()
		continue_requested.emit())
	b_cont.disabled = not _has_progress()
	b_cont.focus_mode = Control.FOCUS_NONE if b_cont.disabled else Control.FOCUS_ALL
	add.call(Loc.t("조작법"), func() -> void:
		_confirm_new = false
		_help = true
		_build())
	add.call(Loc.t("옵션"), func() -> void:
		_confirm_new = false
		_sound = true
		_build())
	if not OS.has_feature("web"):                          # 브라우저에서는 창을 닫을 수 없다
		add.call(Loc.t("종료"), func() -> void: quit_requested.emit())
	# 칸 폭: 보통은 똑같이 나누고, 넘치는 글이 있으면 글 길이에 맞춰 나눈다
	var cell := minf(120.0, 620.0 / list.size())
	var needs := list.map(func(b: Button) -> float: return b.need())
	var total: float = needs.reduce(func(a: float, b: float) -> float: return a + b)
	var spare := floorf((cell * list.size() - total) / list.size())
	var even: bool = needs.max() <= cell
	var x := floorf(320.0 - (cell * list.size() if even else total + spare * list.size()) * 0.5)
	for i in list.size():
		var w: float = floorf(cell) if even else needs[i] + spare
		Ui.place(list[i], x, 299, w, 23)
		x += w
	var open: Array = list.filter(func(b: Button) -> bool: return not b.disabled)
	for i in open.size():
		var prev: NodePath = open[i].get_path_to(open[maxi(i - 1, 0)])
		var next: NodePath = open[i].get_path_to(open[mini(i + 1, open.size() - 1)])
		open[i].focus_neighbor_left = prev
		open[i].focus_neighbor_top = prev
		if i < open.size() - 1:                       # 마지막 칸에서는 국기로 넘어간다
			open[i].focus_neighbor_right = next
			open[i].focus_neighbor_bottom = next
	if _confirm_new or (b_res == null and not _has_progress()): b_new.grab_focus()
	elif b_res != null: b_res.grab_focus()
	else: b_cont.grab_focus()


## 창 아래쪽 구석: 전체 화면 안내, 판 번호와 글꼴 출처, 국기 단추 (미국 = 영어, 한국 = 한국어)
func _build_footer() -> void:
	var foot := Ui.Canvas.new(func(c: Control) -> void:
		var y := floorf(c.size.y / Ui.U) - 19.0
		var f11 := "F11 " + Loc.t("전체 화면")
		Ui.write(c, f11, 14, y, P.IRON[6])
		Ui.write(c, "v%s · Font: Galmuri (OFL 1.1)" % ProjectSettings.get_setting("application/config/version", ""), 28.0 + Ui.width(f11), y, P.IRON[5]))
	foot.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(foot)
	for i in 2:
		var f := FlagButton.new()
		f.lang = ["en", "ko"][i]
		f.tooltip_text = ["English", "한국어"][i]
		f.chosen.connect(_on_flag)
		root.add_child(f)
		var corner := (root.size / Ui.U).floor()
		Ui.place(f, corner.x - 85.0 + i * 41.0, corner.y - 32.0, FlagButton.SIZE.x, FlagButton.SIZE.y)


func _build_help() -> void:                         # 조작법 목록: 새 그림을 정하기 전까지는 예전 부품을 쓴다
	var center := UiStyle.FitCenter.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", int(8 * ui_scale))
	center.add_child(box)
	var title := Label.new()
	title.text = Loc.t("조작법")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.title(title, int(36 * ui_scale))
	box.add_child(title)
	var compact := _layout_view.y <= 600
	var lessons := GridContainer.new()
	lessons.columns = 2 if compact else 1
	lessons.add_theme_constant_override("h_separation", int(8 * ui_scale))
	lessons.add_theme_constant_override("v_separation", int(8 * ui_scale))
	box.add_child(lessons)
	for id in tutorial.ORDER:
		var sid: String = id
		var b := _button(lessons, tutorial.page_title(sid), func() -> void: tutorial.replay(sid))
		b.custom_minimum_size = Vector2(280 if compact else 560, 46) * ui_scale
	var back := _button(box, Loc.t("뒤로"), func() -> void:
		_help = false
		_build())
	back.custom_minimum_size = Vector2(560, 46) * ui_scale
	box.find_children("*", "Button", true, false)[0].grab_focus()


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


func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := UiStyle.TextMenuButton.new()
	b.text = text
	b.custom_minimum_size = Vector2(432, 44) * ui_scale
	UiStyle.menu_button(b, font, int(24 * ui_scale))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


## 언어 국기. 지금 언어는 청록 테, 고르는 중이면 바깥에 뼈색 테
class FlagButton extends Control:
	signal chosen(lang: String)
	const SIZE := Vector2(36, 26)
	var lang := "en"

	func _init() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_mode = Control.FOCUS_ALL
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for sig in [mouse_entered, mouse_exited, focus_entered, focus_exited]: sig.connect(queue_redraw)

	func _gui_input(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or e.is_action_pressed("ui_accept"):
			chosen.emit(lang)
			accept_event()

	func _draw() -> void:
		if has_focus() or is_hovered(): Ui.box(self, 0, 0, SIZE.x, SIZE.y, P.BONE[5])
		Ui.put(self, "flag_%s_%d" % ["us" if lang == "en" else "kr", int(Loc.lang == lang)], 5, 5)

	func is_hovered() -> bool:
		return Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
