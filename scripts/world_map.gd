extends CanvasLayer
## 월드 맵 (스테이지 사이, ESC 메뉴에서도): 도약지 9곳과 목적지(10번째)를 굽은 점선 항로로 잇고, 기체가 고른 도약지 위에 떠 있다.
## 깬 곳은 다시 골라 재전투할 수 있고 최단 클리어 기록이 붙는다. 아직 갈 수 없는 곳은 자물쇠와 번호만 보인다.
## 아래 명판: 고른 도약지 + [뒤로] [동력 코어] [FTL 도약]. 좌우 = 도약지, 위아래 = 단추. 동력 코어는 따로 장착 화면(BlueprintView + CoreTile)에서 끼운다
const UiFont := preload("res://scripts/ui_font.gd")
const UiStyle := preload("res://scripts/ui_style.gd")
const Score := preload("res://scripts/score.gd")
const CoreIcon := preload("res://scripts/core_icon.gd")

const Loc := preload("res://scripts/loc.gd")
signal jump_requested
signal ui_cue(name: String)          # 버튼이 아닌 조작의 소리 (ui_sound.gd)
signal back_requested               # 타이틀에서 열었을 때만 (allow_back)

const Upgrades := preload("res://scripts/upgrades.gd")
const Stages := preload("res://scripts/stages.gd")
const DotFx := preload("res://scripts/dot_fx.gd")
const Ui := preload("res://scripts/pixel_ui.gd")
const P := Ui.P
const C_TAKEN := UiStyle.C_GOLD
const C_LOCKED := UiStyle.C_DIM
const C_INFO := UiStyle.C_TEXT

var profile                          # main.gd 가 연결 (profile.gd)
var ui_scale := 1.0
var font: Font
var stage: Control                   # 기준 화면 (640×360칸)
var map: MapView
var panel: Control                   # 아래 명판: 고른 도약지
var jump_button: Button
var back_button: Button
var cores_button: Button
var allow_back := false
var cores_view: Control              # 동력 코어 장착 화면 (항로도 위에 덮는다)
var cores_title: Label
var cores_back: Button
var blueprint: BlueprintView
var core_tiles := {}                 # 코어 id → CoreTile
var core_name_l: Label
var core_desc_l: Label
var focus_core := ""                 # 설명을 보여 줄 코어 (올린 것, 없으면 장착한 것)


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	font = UiFont.make()

	var back_fill := ColorRect.new()
	back_fill.color = P.STEEL[0]
	back_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back_fill)
	stage = Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	map = MapView.new()
	map.world = self
	stage.add_child(map)
	Ui.place(map, 0, 0, 640, 360)
	panel = Ui.Canvas.new(_draw_panel)
	stage.add_child(panel)
	back_button = Ui.DotButton.new()
	cores_button = Ui.DotButton.new()
	jump_button = JumpButton.new()
	for e in [[back_button, back], [cores_button, open_cores], [jump_button, jump]]:
		e[0].pressed.connect(e[1])
		stage.add_child(e[0])
	_build_cores()


## 화면 여백 + 세로 상자
func _screen(parent: Node) -> VBoxContainer:
	var margin := UiStyle.ResponsiveScreen.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, int(28 * ui_scale))
	parent.add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", int(12 * ui_scale))
	margin.add_child(root)
	return root


## 버튼: 글자 길이에 맞춰 늘어난다 (영어로 바꿔도 화면 밖으로 나가지 않게 최소 폭만 준다)
func _button(parent: Control, cb: Callable) -> Button:
	var b := UiStyle.TextMenuButton.new()
	b.custom_minimum_size = Vector2(132, 56) * ui_scale
	UiStyle.menu_button(b, font, int(24 * ui_scale))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


## 동력 코어 장착 화면: 왼쪽 기체 설계도(장착 칸), 오른쪽 코어 아이콘들과 설명, 아래 [뒤로]
func _build_cores() -> void:
	cores_view = ColorRect.new()
	(cores_view as ColorRect).color = UiStyle.C_INK
	cores_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	cores_view.visible = false
	add_child(cores_view)
	var root := _screen(cores_view)
	cores_title = _label("", 36, UiStyle.C_TITLE)
	UiStyle.title(cores_title, int(36 * ui_scale))
	root.add_child(cores_title)
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", int(20 * ui_scale))
	root.add_child(mid)
	blueprint = BlueprintView.new()
	blueprint.world = self
	blueprint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	blueprint.size_flags_stretch_ratio = 1.15
	mid.add_child(blueprint)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", int(14 * ui_scale))
	mid.add_child(side)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", int(12 * ui_scale))
	grid.add_theme_constant_override("v_separation", int(12 * ui_scale))
	side.add_child(grid)
	for id in Upgrades.CORES:
		var tile := CoreTile.new()
		tile.world = self
		tile.id = id
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(0, 132) * ui_scale
		UiStyle.menu_button(tile, font, int(12 * ui_scale))
		tile.toggle_mode = true
		tile.pressed.connect(func() -> void: equip(id))
		tile.mouse_entered.connect(func() -> void:
			focus_core = id
			_show_core())
		tile.mouse_exited.connect(func() -> void:
			if focus_core == id:
				focus_core = ""
			_show_core())
		tile.focus_entered.connect(func() -> void:
			focus_core = id
			_show_core())
		grid.add_child(tile)
		core_tiles[id] = tile
	var divider := HSeparator.new()
	divider.modulate = Color(UiStyle.C_EDGE,0.4)
	side.add_child(divider)
	var dbox := VBoxContainer.new()
	dbox.add_theme_constant_override("separation", int(8 * ui_scale))
	dbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(dbox)
	core_name_l = _label("", 24, C_TAKEN)
	core_name_l.add_theme_font_override("font", UiFont.bold())
	dbox.add_child(core_name_l)
	core_desc_l = _label("", 16, C_INFO)
	core_desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	core_desc_l.add_theme_constant_override("line_spacing", int(4 * ui_scale))
	dbox.add_child(core_desc_l)
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(bottom)
	cores_back = _button(bottom, close_cores)


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", int(size * ui_scale))
	l.add_theme_color_override("font_color", col)
	return l


var _last_ui_view := Vector2.ZERO
func _process(_dt: float) -> void:
	if not visible: return
	var view := get_viewport().get_visible_rect().size
	if view==_last_ui_view: return
	_last_ui_view = view
	Ui.fit(stage)
	map.queue_redraw()
	for tile in core_tiles.values():
		tile.custom_minimum_size.y = clampf((view.y-350)/3.0,76,104)*ui_scale


func open() -> void:
	visible = true
	cores_view.visible = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	map.ship_at = float(profile.stage)
	stage.visible = true
	refresh()
	jump_button.grab_focus()


func close() -> void:
	visible = false


## 타이틀로 돌아간다 (타이틀에서 연 경우만)
func back() -> void:
	if not visible or not allow_back:
		return
	close()
	ui_cue.emit("ui_back")
	back_requested.emit()


func jump() -> void:
	if not visible:
		return
	close()
	ui_cue.emit("ui_ok")
	jump_requested.emit()


func open_cores() -> void:
	if not visible:
		return
	cores_view.visible = true
	stage.visible = false                # 가려진 단추가 키를 받지 않게
	focus_core = ""
	ui_cue.emit("ui_open")
	refresh()


func close_cores() -> void:
	cores_view.visible = false
	stage.visible = true
	cores_button.grab_focus()
	ui_cue.emit("ui_back")
	refresh()


## 코어 장착·교체 (얻은 코어만)
func equip(id: String) -> bool:
	if not profile.toggle_equip(id):
		ui_cue.emit("ui_deny")
		refresh()
		return false
	ui_cue.emit("ui_on" if id in profile.equipped else "ui_off")
	refresh()
	return true


## 월드 맵에서 스테이지를 고른다 (고를 수 없는 곳이면 false)
func select(i: int) -> bool:
	if not profile.select_stage(i):
		ui_cue.emit("ui_deny")
		return false
	ui_cue.emit("ui_move")
	refresh()
	jump_button.grab_focus()             # 고르고 바로 Enter 로 떠날 수 있게
	return true


## 숨은 개발자 명령 (안내 없음, 모든 빌드): Ctrl+Shift+O = 모든 스테이지를 고를 수 있게 (main.gd 와 같다 — 월드 맵은 일시정지 중이라 여기서도 받는다)
func _input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo and e.ctrl_pressed and e.shift_pressed and e.keycode == KEY_O and profile != null:
		profile.open_all = true
		profile.save()
		refresh()
		get_viewport().set_input_as_handled()
	elif visible and not cores_view.visible and e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_LEFT, KEY_RIGHT]:
		select(profile.stage + (1 if e.keycode == KEY_RIGHT else -1))      # 단추에 초점이 있어도 좌우는 도약지를 고른다
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	if cores_view.visible:
		match e.keycode:
			KEY_ESCAPE, KEY_BACKSPACE, KEY_ENTER, KEY_KP_ENTER:
				close_cores()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:   # 숫자 키: 그 번째 코어 장착·교체
				var ids := Upgrades.CORES.keys()
				var k: int = e.keycode - KEY_1
				if k < ids.size():
					equip(ids[k])
		get_viewport().set_input_as_handled()
		return
	match e.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			jump()
		KEY_ESCAPE, KEY_BACKSPACE:
			back()
	get_viewport().set_input_as_handled()            # 맵을 연 동안엔 다른 키(ESC 메뉴 등)를 막는다. 나가는 길은 FTL 도약


func refresh() -> void:
	cores_title.text = Loc.t("동력 코어 장착")                 # 언어가 바뀌었을 수 있으니 열 때마다 다시
	jump_button.text = Loc.t("FTL 도약")
	back_button.text = Loc.t("뒤로")
	cores_back.text = Loc.t("뒤로")
	cores_button.text = Loc.t("동력 코어")
	back_button.visible = allow_back
	Ui.place(jump_button, 480, 294, 127, 30)
	var x := 474.0
	for b in [cores_button, back_button]:
		x -= b.need()
		Ui.place(b, x, 297, b.need(), 24)
	var row: Array[Button] = [back_button, cores_button, jump_button]
	if not allow_back: row.pop_front()
	for i in row.size():                 # 위아래와 Tab 으로 단추를 옮긴다 (좌우는 도약지)
		row[i].focus_neighbor_top = row[i].get_path_to(row[maxi(i - 1, 0)])
		row[i].focus_neighbor_bottom = row[i].get_path_to(row[mini(i + 1, row.size() - 1)])
	panel.queue_redraw()
	for id in core_tiles:
		var tile: CoreTile = core_tiles[id]
		tile.set_pressed_no_signal(profile.equipped.has(id))
		tile.disabled = not profile.cores.has(id)
		tile.queue_redraw()
	_show_core()
	map.queue_redraw()
	blueprint.queue_redraw()


## 아래 명판: 고른 도약지의 휘장·번호·이름·최단 기록
func _draw_panel(c: Control) -> void:
	var i: int = profile.stage
	var best: float = profile.best_time(i)
	Ui.plate(c, 12, 268, 616, 82)
	Ui.put(c, "plaque_" + sign_of(i), 50, 309)
	Ui.write(c, Loc.t("도약지 %d") % (i + 1), 88, 282, P.CYAN[4], true)
	Ui.head(c, Loc.t(Stages.LIST[i]["name"]), 86, 300)
	Ui.write(c, Loc.t("최단 %s") % fmt_time(best) if best > 0.0 else Loc.t("최단 기록 없음"), 89, 328, P.IRON[7])
	var top: int = profile.best_score(i)
	if top < 0: return
	var id: String = Stages.LIST[i]["id"]
	Ui.write(c, Loc.t("최고 점수 %s") % Score.comma(top), 200, 328, P.AMBER[5])
	Ui.write(c, Score.rank(id, top), 208 + Ui.width(Loc.t("최고 점수 %s") % Score.comma(top)), 328, P.AMBER[6], true)


## 휘장 그림 이름 (ui_dots.gd)
static func sign_of(i: int) -> String:
	var id: String = Stages.LIST[i]["id"]
	return "ward" if id == "satellite" else id


## 오른쪽 설명 칸: 올린 코어, 없으면 처음 장착한 코어, 그것도 없으면 안내
func _show_core() -> void:
	var id := focus_core
	if id == "" and not profile.equipped.is_empty():
		id = profile.equipped[0]
	if id == "":
		core_name_l.text = Loc.t("장착 칸이 비어 있습니다")
		core_name_l.add_theme_color_override("font_color", C_LOCKED)
		core_desc_l.text = Loc.t("콜로서스를 처리하면 그 동력 코어를 얻습니다. 코어를 눌러 장착하세요 — 장착한 코어만 작동합니다.")
		return
	var c: Dictionary = Upgrades.CORES[id]
	if profile.cores.has(id):
		core_name_l.text = Loc.t(c["name"]) + ("  " + Loc.t("[장착]") if profile.equipped.has(id) else "")
		core_name_l.add_theme_color_override("font_color", c["color"])
		core_desc_l.text = Loc.t(c["desc"])
	else:
		core_name_l.text = "???"
		core_name_l.add_theme_color_override("font_color", C_LOCKED)
		core_desc_l.text = Loc.t("콜로서스 「%s」를 처리하면 얻습니다") % _stage_name(c["from"])


static func _stage_name(id: String) -> String:
	for st in Stages.LIST:
		if st["id"] == id:
			return Loc.t(st["name"])
	return id


## 초 → "1:23.4"
static func fmt_time(sec: float) -> String:
	var m := int(sec / 60.0)
	return "%d:%04.1f" % [m, sec - m * 60.0]


# ═══ 항로도 그림 ════════════════════════════════════════
class MapView extends Control:
	var world                                    # 바깥 world_map
	var live: Control                            # 매 프레임 다시 그리는 것 (기체, 고른 곳, 항로의 빛)
	var ship_at := 0.0                           # 기체가 떠 있는 위치 (스테이지 번호, 고르면 항로를 따라 미끄러져 간다)
	var hover := -1
	var t := 0.0
	var dust := []                               # 별과 멀리 있는 별무리: [칸, 색]
	var routes := []                             # 구간마다 항로가 지나는 칸들 (휘장 자리는 빼고)
	# 도약지 9곳 + 목적지 (화면 도트)와 구간마다 휘는 정도 (구간 길이 비)
	const NODES := [Vector2(62, 188), Vector2(122, 120), Vector2(190, 178), Vector2(250, 92), Vector2(316, 146),
		Vector2(350, 212), Vector2(414, 170), Vector2(452, 96), Vector2(518, 160), Vector2(584, 110)]
	const BEND := [-0.4, -0.25, -0.32, -0.12, -0.3, -0.3, -0.35, -0.2, -0.3]
	const CLEAR := 20.0                          # 휘장 둘레를 비워 두는 반지름

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_exited.connect(func() -> void: hover = -1)
		live = Ui.Canvas.new(_draw_live)
		add_child(live)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for k in 260:                            # 별무리 둘: 점만으로
			var right := k % 2 == 0
			var a := rng.randf() * TAU
			var r := rng.randf()
			var tilt := cos(a) * r
			if rng.randf() > r * 0.8:
				dust.append([(Vector2(500 + tilt * 120, 60 + sin(a) * r * 30 - tilt * 26) if right else Vector2(90 + tilt * 90, 60 + sin(a) * r * 30 + tilt * 18)).floor(), P.STEEL[3] if right else P.CLOTH[5]])
		for k in 700:                            # 별: 넓은 창에서도 비지 않게 기준 화면 밖까지
			var at := Vector2(rng.randi_range(-320, 959), rng.randi_range(-180, 539))
			var v := rng.randf()
			if v > 0.93:
				for o in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]: dust.append([at + o, P.STEEL[4]])
			dust.append([at, P.BONE[4] if v > 0.8 else P.STEEL[5] if v > 0.45 else P.STEEL[3]])
		for i in NODES.size() - 1:
			var cells: Array[Vector2] = []
			for k in 601:
				var q := route_at(i, k / 600.0).floor()
				if not cells.is_empty() and cells[-1] == q: continue
				if cells.size() > 1 and absf(q.x - cells[-2].x) == 1.0 and absf(q.y - cells[-2].y) == 1.0: cells.pop_back()   # ㄱ자로 꺾인 칸을 뺀다
				cells.append(q)
			routes.append(cells.filter(func(q: Vector2) -> bool: return (q + Vector2(0.5, 0.5)).distance_to(NODES[i]) > CLEAR and (q + Vector2(0.5, 0.5)).distance_to(NODES[i + 1]) > CLEAR))

	func _process(dt: float) -> void:
		if not is_visible_in_tree():
			return
		t += dt
		ship_at = lerpf(ship_at, float(world.profile.stage), 1.0 - exp(-6.0 * dt))
		live.queue_redraw()

	## i 번째 지점(0~8 도약지, 9 목적지)의 가운데 (유닛)
	func node_pos(i: int) -> Vector2:
		return NODES[clampi(i, 0, NODES.size() - 1)] * Ui.U

	## 구간 i → i+1 의 곡선 위 점 (u 0~1, 화면 도트)
	func route_at(i: int, u: float) -> Vector2:
		var a: Vector2 = NODES[i]
		var b: Vector2 = NODES[i + 1]
		var d := b - a
		var c: Vector2 = (a + b) * 0.5 + Vector2(-d.y, d.x) * BEND[i]
		return a.lerp(c, u).lerp(c.lerp(b, u), u)

	func _pick(p: Vector2) -> int:
		for i in Stages.MAP_STAGES:
			if node_pos(i).distance_to(p) < 44.0:
				return i
		return -1

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion:
			hover = _pick(e.position)
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var i := _pick(e.position)
			if i >= 0:
				world.select(i)

	func _draw() -> void:
		var pr = world.profile
		for e in dust: Ui.box(self, e[0].x, e[0].y, 1, 1, e[1])
		for i in routes.size():                  # 다섯 칸 긋고 세 칸 쉬는 점선. 깬 구간은 청록
			var col: Color = P.CYAN[3] if pr.is_cleared(i) else P.STEEL[4]
			for k in routes[i].size():
				if k % 8 < 5: Ui.box(self, routes[i][k].x, routes[i][k].y, 1, 1, col)
		Ui.head(self, Loc.t("항로도"), 22, 16)
		Ui.write(self, Loc.t("퇴각 항로"), 30.0 + Ui.head_width(Loc.t("항로도")), 28, P.IRON[7])
		for i in Stages.MAP_STAGES: _node(i, pr)
		var goal: Vector2 = NODES[-1]            # 목적지: 아직 닿을 수 없다
		Ui.put(self, "medal_goal_0", goal.x, goal.y)
		_label(Loc.t(Stages.DESTINATION), goal + Vector2(1, 21), P.STEEL[5], false)

	## 도약지 하나: 휘장, 이름, 최단 기록. 갈 수 없는 곳은 자물쇠와 번호만
	func _node(i: int, pr) -> void:
		var at: Vector2 = NODES[i]
		var cleared: bool = pr.is_cleared(i)
		if i >= Stages.LIST.size() or not (cleared or pr.can_play(i)):
			Ui.put(self, "medal_lock_0", at.x, at.y)
			_label(str(i + 1), at + Vector2(1, 21), P.STEEL[5], false)
			return
		var on: bool = i == pr.stage
		Ui.put(self, "medal_%s_%d" % [world.sign_of(i), 2 if on else 1 if cleared else 3], at.x, at.y)
		var name := Loc.t(Stages.LIST[i]["name"])
		var lines := name.split(" ") if Ui.width(name, on) > 72.0 else PackedStringArray([name])   # 긴 영어 이름은 두 줄로
		var y := 25                              # 꺾쇠 아래
		for s in lines:
			_label(s, at + Vector2(1, y), P.CYAN[4] if on else P.BONE[4], on)
			y += 14
		var best: float = pr.best_time(i)
		if cleared and best > 0.0: _label(world.fmt_time(best), at + Vector2(1, y), P.AMBER[5], false)

	## 가운데 맞춘 글. 뒤의 별과 항로를 지우고 쓴다
	func _label(s: String, at: Vector2, col: Color, bold: bool) -> void:
		var w := Ui.width(s, bold)
		Ui.box(self, at.x - floorf(w * 0.5) - 3, at.y, w + 6, 14, P.STEEL[0])
		Ui.write(self, s, at.x, at.y, col, bold, 0.5)

	func _draw_live(c: Control) -> void:
		var pr = world.profile
		for i in routes.size():                  # 깬 구간에는 빛이 흐른다
			if not pr.is_cleared(i): continue
			var head: int = int(t * 45.0 + i * 37) % (routes[i].size() + 30)
			for k in 4:
				if head - k >= 0 and head - k < routes[i].size(): Ui.box(c, routes[i][head - k].x, routes[i][head - k].y, 1, 1, P.CYAN[5 if k < 2 else 4])
		for i in Stages.LIST.size():             # 다음에 갈 곳은 꺾쇠가 깜빡이고, 마우스를 올린 곳은 켜져 있다
			if i == pr.stage or not pr.can_play(i): continue
			if i == hover or (not pr.is_cleared(i) and fmod(t, 1.2) < 0.7): _corners(c, NODES[i], P.BONE[4])
		_corners(c, NODES[pr.stage], P.CYAN[4])
		var last := Stages.LIST.size() - 1
		var i0 := clampi(int(ship_at), 0, last - 1)
		var at := (route_at(i0, clampf(ship_at - i0, 0.0, 1.0)) + Vector2(0, -38 + roundf(sin(t * 3.0)))).floor()
		var turn := DotFx.turn(PI)
		DotFx.put(c, DotFx.Dots.FLAME[1 + int(t * 10.0) % 2][turn], (at + Vector2(0.5, 0.5)) * Ui.U, Color.WHITE, Ui.U)
		DotFx.put(c, DotFx.Dots.SHIP[turn], (at + Vector2(0.5, 0.5)) * Ui.U, Color.WHITE, Ui.U)

	## 네 모서리 꺾쇠
	func _corners(c: Control, at: Vector2, col: Color) -> void:
		for x in [-21, 15]:
			for y in [-21, 20]: Ui.box(c, at.x + x, at.y + y, 6, 1, col)
		for x in [-21, 20]:
			for y in [-21, 15]: Ui.box(c, at.x + x, at.y + y, 1, 6, col)


## 도약 단추: 두 겹 비스듬한 판. 초점이 없을 때도 눈에 띄게 청록을 남긴다
class JumpButton extends Ui.DotButton:
	func _draw() -> void:
		var on := has_focus()
		var s := label()
		if on: Ui.band(self, 0, 0, 120, 30)
		else: Ui.band(self, 0, 0, 120, 30, P.IRON[2], P.IRON[5], P.IRON[1])
		if on and not is_pressed(): Ui.band(self, 4, 3, 112, 24, P.CYAN[2], P.CYAN[4], P.CYAN[1])
		else: Ui.band(self, 4, 3, 112, 24)
		var x := floorf((127.0 - Ui.width(s, true) - 19.0) * 0.5)
		Ui.write(self, s, x, 9, P.BONE[5] if on else P.BONE[4], true, 0.0, P.CYAN[0])
		x += Ui.width(s, true) + 13.0
		for k in 6: Ui.box(self, x + k, 10 + k, 1, 11 - k * 2, P.BONE[5] if on else P.BONE[4])


# ═══ 동력 코어 화면: 기체 설계도 ════════════════════════════
## 푸른 모눈 위에 기체를 크게 그리고, 몸통에 장착 칸(보석 모양 빈 홈)을 둔다. 장착한 코어는 그 홈에 끼워져 빛난다.
## 홈을 누르면 그 코어를 뺀다. 아직 열리지 않은 칸은 잠김으로 보인다.
class BlueprintView extends Control:
	var world
	var t := 0.0
	const C_LINE := Color("83a6a2")
	const SLOTS_MAX := 2

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(dt: float) -> void:
		if not is_visible_in_tree():
			return
		t += dt
		queue_redraw()

	## 장착 칸 k 자리 (기체 몸통 위)
	func slot_pos(k: int) -> Vector2:
		var c := size * 0.5 + Vector2(0, 10)
		var s := _ship_size()
		return c + Vector2(0, s * 0.06) + Vector2((k - 0.5) * s * 0.28, 0) if SLOTS_MAX > 1 else c

	func _ship_size() -> float:
		return minf(size.x, size.y) * 0.72

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var eq: Array = world.profile.equipped
			for k in mini(eq.size(), SLOTS_MAX):
				if e.position.distance_to(slot_pos(k)) < 34.0:
					world.equip(eq[k])                # 끼운 코어를 누르면 뺀다
					return

	func _draw() -> void:
		var pr = world.profile
		var font: Font = world.font
		# 설계도 영역은 희미한 모눈, 실제 장착 홈만 분명한 경계를 갖는다.
		var g := 24.0                                # 모눈
		var x := 0.0
		while x <= size.x:
			draw_line(Vector2(x, 0), Vector2(x, size.y), Color(C_LINE, 0.12 if int(x / g) % 4 == 0 else 0.05), 1.0)
			x += g
		var y := 0.0
		while y <= size.y:
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(C_LINE, 0.12 if int(y / g) % 4 == 0 else 0.05), 1.0)
			y += g
		var c := size * 0.5 + Vector2(0, 10)
		var s := _ship_size()
		var dot := maxf(1.0, floorf(s / 23.0))                       # 기체 그림 21×23 도트를 정수배로
		var r := Rect2(c - Vector2(21, 23) * dot * 0.5, Vector2(21, 23) * dot)
		DotFx.put(self, DotFx.Dots.SHIP[0], c.round(), Color.WHITE, dot)
		var top := r.position.y - 4.0                          # 치수선
		draw_line(Vector2(r.position.x, r.end.y + 8), Vector2(r.end.x, r.end.y + 8), Color(C_LINE, 0.5), 1.0)
		for ex in [r.position.x, r.end.x]:
			draw_line(Vector2(ex, r.end.y + 2), Vector2(ex, r.end.y + 14), Color(C_LINE, 0.5), 1.0)
		_text(font, "PP-01  PARRY PIERCE", Vector2(c.x, r.end.y + 30), Color(C_LINE, 0.7))
		_text(font, Loc.t("장착 칸 %d / %d") % [pr.equipped.size(), pr.slots()], Vector2(c.x, top - 6), Color(C_LINE, 0.85))
		for k in SLOTS_MAX:                          # 장착 칸
			var p := slot_pos(k)
			var side := -1.0 if k == 0 else 1.0
			var lab := p + Vector2(side * s * 0.42, -s * 0.18)           # 지시선 → 이름표
			draw_polyline(PackedVector2Array([p + Vector2(side * 30, 0), Vector2(lab.x - side * 30, lab.y + 14), lab + Vector2(side * 30, 14)]), Color(C_LINE, 0.5), 1.0)
			var label := ""
			var col := Color(C_LINE, 0.8)
			if k >= pr.slots():                      # 잠긴 칸
				_socket(p, Color(0.35, 0.38, 0.45, 0.6), true)
				label = Loc.t("잠김")
				col = Color(0.5, 0.52, 0.58)
			elif k < pr.equipped.size():
				var id: String = pr.equipped[k]
				var cc: Color = Upgrades.CORES[id]["color"]
				draw_circle(p, 36.0, Color(cc, 0.12 + 0.06 * sin(t * 3.0)))
				CoreIcon.draw(self, p, 22.0, cc, true, 0.5 + 0.5 * sin(t * 3.0))
				label = Loc.t(Upgrades.CORES[id]["name"])
				col = cc
			else:
				_socket(p, Color(C_LINE, 0.55 + 0.3 * sin(t * 4.0)), false)
				label = Loc.t("빈 칸")
			_text(font, label, lab + Vector2(side * 30, 6), col)

	## 빈 홈: 보석 모양 점선 테두리 (잠긴 칸은 가위표)
	func _socket(p: Vector2, col: Color, locked: bool) -> void:
		var pts := PackedVector2Array()
		for q in CoreIcon.Observer.HEART_SHAPE:
			pts.append(p + q * 26.0)
		draw_colored_polygon(pts, Color(0.01, 0.03, 0.07, 0.9))
		for k in pts.size():
			var a := pts[k]
			var b := pts[(k + 1) % pts.size()]
			draw_line(a, a.lerp(b, 0.6), col, 2.0)
		if locked:
			draw_line(p + Vector2(-9, -9), p + Vector2(9, 9), col, 2.0)
			draw_line(p + Vector2(9, -9), p + Vector2(-9, 9), col, 2.0)

	func _text(font: Font, s: String, p: Vector2, c: Color) -> void:
		var fs := int(12*world.ui_scale)
		var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var o := (p - Vector2(w * 0.5, 0)).floor()
		draw_string(font, o + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.85))
		draw_string(font, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)


## 코어 칸 하나 (버튼): 보석 아이콘 + 이름. 장착하면 눌린(금빛) 상태, 아직 얻지 못했으면 꺼진 회색 + ???
class CoreTile extends Button:
	var world
	var id := ""

	func _draw() -> void:
		var extent: Vector2 = size / world.ui_scale
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE*world.ui_scale)
		var pr = world.profile
		var c: Dictionary = Upgrades.CORES[id]
		var owned: bool = pr.cores.has(id)
		var col: Color = c["color"]
		var mid := Vector2(38, extent.y * 0.5)
		var selected: bool = pr.equipped.has(id)
		if selected or has_focus() or is_hovered():
			draw_rect(Rect2(0,0,extent.x,extent.y),Color(UiStyle.C_EDGE,0.08))
			draw_line(Vector2(0,extent.y-1),Vector2(extent.x,extent.y-1),C_TAKEN if selected else UiStyle.C_EDGE,2)
		if has_focus(): draw_rect(Rect2(0,12,3,extent.y-24),UiStyle.C_TEXT)
		if pr.equipped.has(id):
			draw_circle(mid, 34.0, Color(col, 0.15))
		CoreIcon.draw(self, mid, 22.0, col, owned)
		var name := Loc.t(c["name"]) if owned else "???"
		var f: Font = world.font
		var w := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var tc := (C_TAKEN if pr.equipped.has(id) else Color(0.88, 0.91, 0.96)) if owned else C_LOCKED
		draw_string(f, Vector2(74, extent.y*0.5+5), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tc)
		if pr.equipped.has(id):
			var tag := Loc.t("[장착]")
			var tw := f.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			draw_string(f, Vector2(extent.x - tw - 10.0, 22.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_TAKEN)
