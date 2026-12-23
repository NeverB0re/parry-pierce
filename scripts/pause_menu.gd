extends CanvasLayer
## ESC 메뉴. 플레이 중에는 마우스가 창 밖으로 못 나가고, 메뉴를 열어야 풀린다. 열 때마다(그리고 언어를 바꿀 때) 글자를 새로 만든다.
const UiFont := preload("res://scripts/ui_font.gd")
const UiStyle := preload("res://scripts/ui_style.gd")
const AudioSettings := preload("res://scripts/audio_settings.gd")
const Ui := preload("res://scripts/pixel_ui.gd")
const P := preload("res://scripts/dot_palette.gd")

const Loc := preload("res://scripts/loc.gd")

signal restart_requested
signal world_requested
signal title_requested

var font: Font
var ui_scale := 1.0                  # 터치 기기에서는 키운다
var tutorial                         # main.gd 가 연결: 조작법 다시 보기
var title                            # main.gd 가 연결: 타이틀이 열려 있으면 ESC 는 무시한다
var root: Control
var view := Vector2.ZERO
var place := ""                      # 지금 스테이지 이름과 지난 시간
var clock := ""
var info: Callable                   # main.gd 가 연결: [스테이지 이름, 시간]
var main_box: Control
var help_box: Control
var sound_box: Control


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	font = UiFont.make()

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build()
	Loc.on_change(_rebuild_if_open)


func _rebuild_if_open() -> void:
	if is_inside_tree():
		_build()


func _build() -> void:
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()
	view = root.get_viewport_rect().size
	main_box = _stage()
	var left := -main_box.position.x / main_box.scale.x / Ui.U      # 기준 화면 밖(넓은 창)까지 판을 편다
	var top := -main_box.position.y / main_box.scale.y / Ui.U
	var bottom := top + view.y / main_box.scale.y / Ui.U
	main_box.add_child(Ui.Canvas.new(func(c: Control) -> void:
		Ui.blade(c, 190, left, top, bottom)
		Ui.head(c, Loc.t("일시정지"), 28, 26)
		Ui.write(c, place, 30, 60, P.CYAN[4], true)
		Ui.write(c, clock, 40.0 + Ui.width(place, true), 60, P.IRON[7])))
	var y := 88.0
	for e in [["계속하기", resume], ["처음부터 다시", func() -> void:
			restart_requested.emit()
			resume()], ["항로도 (스테이지 선택)", func() -> void:
			visible = false
			world_requested.emit()], ["조작법", func() -> void: _show_help(true)], ["옵션", func() -> void: _show_sound(true)], ["타이틀 화면", func() -> void:
			visible = false
			get_tree().paused = false
			title_requested.emit()], ["종료", func() -> void: get_tree().quit()]]:
		if e[0] == "종료" and OS.has_feature("web"): continue       # 브라우저에서는 창을 닫을 수 없다
		var b := Ui.DotButton.new(Loc.t(e[0]), Ui.DotButton.LIST)
		b.pressed.connect(e[1])
		main_box.add_child(b)
		Ui.place(b, 34, y, 184, 23)
		y += 26.0

	help_box = UiStyle.FitCenter.new()                         # 조작법 목록: 새 그림을 정하기 전까지는 예전 부품을 쓴다
	help_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	help_box.visible = false
	root.add_child(help_box)
	var hbox := VBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	help_box.add_child(hbox)
	var ht := Label.new()
	ht.text = Loc.t("조작법")
	ht.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.title(ht, int(36 * ui_scale))
	hbox.add_child(ht)
	if tutorial != null:
		for id in tutorial.ORDER:
			var sid: String = id
			_button(hbox, tutorial.page_title(sid), func() -> void: tutorial.replay(sid))
	_button(hbox, Loc.t("뒤로"), func() -> void: _show_help(false))

	sound_box = _stage()
	sound_box.visible = false
	AudioSettings.build_panel(sound_box, func() -> void: _show_sound(false))


func _stage() -> Control:
	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stage)
	Ui.fit(stage)
	return stage


func _process(_dt: float) -> void:                             # 창 크기가 바뀌면 다시 맞춘다
	if not visible or root.get_viewport_rect().size == view: return
	var was := 2 if sound_box.visible else (1 if help_box.visible else 0)
	_build()
	if was == 2: _show_sound(true)
	else: _show_help(was == 1)


func _button(parent: Control, text: String, cb: Callable) -> void:
	var b := UiStyle.TextMenuButton.new()
	b.text = text
	b.custom_minimum_size = Vector2(432, 48) * ui_scale
	UiStyle.menu_button(b, font, int(24 * ui_scale))
	b.pressed.connect(cb)
	parent.add_child(b)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		if title != null and title.visible:
			return
		if visible:
			resume()
		else:
			open()
		get_viewport().set_input_as_handled()


func _show_help(on: bool) -> void:
	main_box.visible = not on
	help_box.visible = on
	sound_box.visible = false
	var active := help_box if on else main_box
	active.find_children("*","Button",true,false)[0].grab_focus()


func _show_sound(on: bool) -> void:
	main_box.visible = not on
	help_box.visible = false
	sound_box.visible = on
	if on: sound_box.find_children("*","HSlider",true,false)[0].grab_focus()
	else: main_box.find_children("*","Button",true,false)[0].grab_focus()
	if not on:
		AudioSettings.save()


func open() -> void:
	if info.is_valid():
		var now: Array = info.call()
		place = now[0]
		clock = now[1]
	_build()                         # 조작법 목록은 튜토리얼 장 제목에서 읽는다 (언어가 바뀐 뒤에도 맞게)
	_show_help(false)
	visible = true
	main_box.find_children("*","Button",true,false)[0].grab_focus()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func resume() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if OS.has_feature("web") else Input.MOUSE_MODE_CONFINED
