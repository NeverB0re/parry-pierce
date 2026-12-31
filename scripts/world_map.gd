extends CanvasLayer
## 월드 맵 (스테이지 사이, ESC 메뉴에서도): 도약지 9곳과 목적지(10번째)를 굽은 점선 항로로 잇고, 기체가 고른 도약지 위에 떠 있다.
## 깬 곳은 다시 골라 재전투할 수 있고 최단 클리어 기록이 붙는다. 아직 갈 수 없는 곳은 자물쇠와 번호만 보인다.
## 아래 명판: 고른 도약지 + [뒤로] [동력 코어] [FTL 도약]. 좌우 = 도약지, 위아래 = 단추. 동력 코어는 따로 장착 화면(BlueprintView + CoreTile)에서 끼운다
const Score := preload("res://scripts/score.gd")
const Loc := preload("res://scripts/loc.gd")
signal jump_requested
signal ui_cue(name: String)          # 버튼이 아닌 조작의 소리 (ui_sound.gd)
signal back_requested               # 타이틀에서 열었을 때만 (allow_back)

const Upgrades := preload("res://scripts/upgrades.gd")
const Stages := preload("res://scripts/stages.gd")
const DotFx := preload("res://scripts/dot_fx.gd")
const Ui := preload("res://scripts/pixel_ui.gd")
const P := Ui.P

var profile                          # main.gd 가 연결 (profile.gd)
var stage: Control                   # 기준 화면 (640×360칸)
var map: MapView
var panel: Control                   # 아래 명판: 고른 도약지
var jump_button: Button
var back_button: Button
var cores_button: Button
var allow_back := false
var cores_view: Control              # 동력 코어 장착 화면 (항로도 위에 덮는다)
var cores_back: Ui.DotButton
var blueprint: BlueprintView
var core_tiles := {}                 # 코어 id → CoreTile
var focus_core := ""                 # 고른 코어 (설명을 보여 준다)
var demo_notice := false             # 웹 데모에서 3~7스테이지를 눌렀을 때 안내 표시


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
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


## 동력 코어 장착 화면: 왼쪽 기체 설계도(장착 칸), 오른쪽 코어 여섯 개와 고른 코어의 설명
func _build_cores() -> void:
	cores_view = Ui.Canvas.new(_draw_cores)
	cores_view.visible = false
	add_child(cores_view)
	blueprint = BlueprintView.new()
	blueprint.world = self
	cores_view.add_child(blueprint)
	Ui.place(blueprint, 34, 72, 212, 230)
	var i := 0
	for id in Upgrades.CORES:
		var tile := CoreTile.new()
		tile.world = self
		tile.id = id
		tile.pressed.connect(func() -> void: equip(id))
		tile.focus_entered.connect(func() -> void:
			focus_core = id
			cores_view.queue_redraw())
		cores_view.add_child(tile)
		Ui.place(tile, CORES_AT.x + (i % 3) * 118, 46 + (i / 3) * 76, 112, 74)
		core_tiles[id] = tile
		i += 1
	cores_back = Ui.DotButton.new()
	cores_back.pressed.connect(close_cores)
	cores_view.add_child(cores_back)


const CORES_AT := Vector2(268, 276)      # 설명 명판의 왼쪽 위 (코어 칸의 왼쪽 끝과 같다)
func _draw_cores(c: Control) -> void:
	for e in map.dust: Ui.box(c, e[0].x, e[0].y, 1, 1, e[1])
	Ui.head(c, Loc.t("동력 코어 장착"), 24, 12)
	Ui.plate(c, 24, 46, 232, 266)
	Ui.write(c, "PP-01", 40, 54, P.CYAN[4], true)
	Ui.write(c, Loc.t("장착 칸 %d / %d") % [profile.equipped.size(), profile.slots()], 240, 54, P.BONE[4], false, 1.0)
	Ui.key(c, cores_back.position.x / Ui.U + cores_back.need() + 4.0, 327, "Esc")
	Ui.plate(c, CORES_AT.x, CORES_AT.y, 348, 72, false)
	var info := core_info()
	var y := CORES_AT.y + 6.0
	Ui.write(c, info[0], CORES_AT.x + 14, y, P.AMBER[4] if info[2] else P.IRON[6], true)
	Ui.write(c, info[3], CORES_AT.x + 334, y, P.IRON[7], false, 1.0)
	for e in Ui.flow([[info[1], P.BONE[4]]], 320.0): Ui.write(c, e[2], CORES_AT.x + 14 + e[1], y + 18.0 + e[0] * 15.0, e[3])


var _last_ui_view := Vector2.ZERO
func _process(_dt: float) -> void:
	if not visible: return
	var view := get_viewport().get_visible_rect().size
	if view==_last_ui_view: return
	_last_ui_view = view
	Ui.fit(stage)
	Ui.fit(cores_view)
	map.queue_redraw()


func open() -> void:
	visible = true
	cores_view.visible = false
	demo_notice = false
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
	ui_cue.emit("ui_open")
	refresh()
	focus_core = ""
	var first: String = profile.equipped[0] if not profile.equipped.is_empty() else profile.cores[0] if not profile.cores.is_empty() else ""
	(core_tiles[first] if first != "" else cores_back).grab_focus()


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
		if Stages.is_web_demo() and i >= Stages.playable_count() and i < Stages.LIST.size():
			demo_notice = true
			panel.queue_redraw()
		ui_cue.emit("ui_deny")
		return false
	demo_notice = false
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
			KEY_ESCAPE, KEY_BACKSPACE:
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
	jump_button.text = Loc.t("FTL 도약")                        # 언어가 바뀌었을 수 있으니 열 때마다 다시
	back_button.text = Loc.t("뒤로")
	cores_back.text = Loc.t("뒤로")
	cores_button.text = Loc.t("동력 코어")
	Ui.place(cores_back, 24, 324, cores_back.need(), 24)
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
		tile.disabled = not profile.cores.has(id)
		tile.queue_redraw()
	cores_view.queue_redraw()
	map.queue_redraw()


## 아래 명판: 고른 도약지의 휘장·번호·이름·최단 기록
func _draw_panel(c: Control) -> void:
	var i: int = profile.stage
	var best: float = profile.best_time(i)
	Ui.plate(c, 12, 268, 616, 82)
	Ui.put(c, "plaque_" + sign_of(i), 50, 309)
	Ui.write(c, Loc.t("도약지 %d") % (i + 1), 88, 282, P.CYAN[4], true)
	Ui.head(c, Loc.t(Stages.LIST[i]["name"]), 86, 300)
	if demo_notice:
		Ui.write(c, Loc.t("웹 데모: 1~2스테이지 (전체 7보스는 Windows판)"), 89, 328, P.AMBER[4], true)
		return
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


## 설명 명판의 글: [이름, 설명, 얻었나, 누르면 무엇이 되나]. 고른 코어가 없으면 빈 칸 안내
func core_info() -> Array:
	if focus_core == "":
		return [Loc.t("장착 칸이 비어 있습니다"), Loc.t("콜로서스를 처리하면 그 동력 코어를 얻습니다. 코어를 눌러 장착하세요 — 장착한 코어만 작동합니다."), false, ""]
	var c: Dictionary = Upgrades.CORES[focus_core]
	if not profile.cores.has(focus_core):
		return ["???", Loc.t("콜로서스 「%s」를 처리하면 얻습니다") % _stage_name(c["from"]), false, ""]
	return [Loc.t(c["name"]), Loc.t(c["desc"]), true, Loc.t("누르면 해제") if profile.equipped.has(focus_core) else Loc.t("누르면 장착")]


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
		if Stages.is_web_demo():
			Ui.write(self, Loc.t("웹 데모 (1~2스테이지 · 전체 7보스는 Windows판)"), 618, 24, P.AMBER[4], true, 1.0)
		for i in Stages.MAP_STAGES: _node(i, pr)
		var goal: Vector2 = NODES[-1]            # 목적지: 아직 닿을 수 없다
		Ui.put(self, "medal_goal_0", goal.x, goal.y)
		_label(Loc.t(Stages.DESTINATION), goal + Vector2(1, 21), P.STEEL[5], false)

	## 도약지 하나: 휘장, 이름, 최단 기록. 갈 수 없는 곳은 자물쇠와 번호만
	func _node(i: int, pr) -> void:
		var at: Vector2 = NODES[i]
		var cleared: bool = pr.is_cleared(i)
		if i >= Stages.playable_count() or not (cleared or pr.can_play(i)):
			Ui.put(self, "medal_lock_0", at.x, at.y)
			var web_lock := Stages.is_web_demo() and i >= Stages.playable_count() and i < Stages.LIST.size()
			_label("WIN" if web_lock else str(i + 1), at + Vector2(1, 21), P.AMBER[5] if web_lock else P.STEEL[5], web_lock)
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
## 모눈 위의 기체 청사진에서 배선이 장착 칸으로 이어진다. 끼운 코어의 배선에는 빛이 흐른다.
## 칸을 누르면 그 코어를 뺀다. 아직 열리지 않은 칸은 자물쇠로 보인다.
class BlueprintView extends Control:
	var world
	var t := 0.0
	const SLOTS_MAX := 2
	const SHIP := Vector2(64, 115)                # 청사진 가운데 (이 칸 안의 도트 좌표)
	const BEND := 132.0                           # 배선이 꺾이는 x
	const SLOT_R := 31

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(dt: float) -> void:
		if not is_visible_in_tree(): return
		t += dt
		queue_redraw()

	## 장착 칸 k 의 가운데 (이 칸 안의 유닛)
	func slot_pos(k: int) -> Vector2:
		return Vector2(174, 66 + k * 98) * Ui.U

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var eq: Array = world.profile.equipped
			for k in mini(eq.size(), SLOTS_MAX):
				if e.position.distance_to(slot_pos(k)) < SLOT_R * Ui.U:
					world.equip(eq[k])                # 끼운 코어를 누르면 뺀다
					return

	func _draw() -> void:
		var w := size.x / Ui.U
		var h := size.y / Ui.U
		Ui.box(self, -1, -1, w + 2, h + 2, P.IRON[0])
		Ui.box(self, 0, 0, w, h, P.STEEL[0])
		for x in range(6, int(w), 20): Ui.box(self, x, 0, 1, h, P.STEEL[1])
		for y in range(3, int(h), 20):
			Ui.box(self, 0, y, w, 1, P.STEEL[1])
			for x in range(6, int(w), 20): Ui.box(self, x, y, 1, 1, P.STEEL[3])
		Ui.put(self, "blueprint", SHIP.x, SHIP.y)
		var eq: Array = world.profile.equipped
		for k in SLOTS_MAX:
			var on := k < eq.size()
			_wire(k, on)
			_socket(SHIP + Vector2(0, -4 + k * 34), on)
		for k in SLOTS_MAX: _slot(slot_pos(k) / Ui.U, eq[k] if k < eq.size() else "", k >= world.profile.slots())

	## 기체의 접점 → 꺾임 → 장착 칸
	func _wire(k: int, on: bool) -> void:
		var a := SHIP + Vector2(0, -4 + k * 34)
		var b := slot_pos(k) / Ui.U
		var path := [a, Vector2(BEND, a.y), Vector2(BEND, b.y), b]
		for grow in [1.0, 0.0]:
			for i in 3:
				var lo: Vector2 = path[i].min(path[i + 1])
				var hi: Vector2 = path[i].max(path[i + 1])
				Ui.box(self, lo.x - grow, lo.y - grow, hi.x - lo.x + 1 + grow * 2, hi.y - lo.y + 1 + grow * 2, P.IRON[0] if grow > 0.0 else P.CYAN[3] if on else P.IRON[5])
		if not on: return
		var total := (BEND - a.x) + absf(b.y - a.y) + (b.x - BEND)
		var head := fmod(t * 60.0, total + 40.0)          # 코어에서 기체로 흐르는 빛
		for q in 6:
			var s := total - head + q
			if s < 0.0 or s > total: continue
			var p: Vector2
			if s <= BEND - a.x: p = a + Vector2(s, 0)
			elif s <= total - (b.x - BEND): p = Vector2(BEND, a.y + signf(b.y - a.y) * (s - (BEND - a.x)))
			else: p = Vector2(b.x - (total - s), b.y)
			Ui.box(self, floorf(p.x), floorf(p.y), 1, 1, P.CYAN[5])

	## 동체 위의 마름모 접점
	func _socket(p: Vector2, on: bool) -> void:
		for e in [[4, P.IRON[0]], [3, P.CYAN[4] if on else P.IRON[6]], [2, P.BLOOD[4] if on else P.IRON[1]]]:
			for j in range(-e[0], e[0] + 1): Ui.box(self, p.x - (e[0] - absi(j)), p.y + j, (e[0] - absi(j)) * 2 + 1, 1, e[1])

	func _slot(p: Vector2, id: String, locked: bool) -> void:
		var ring: Color = P.CYAN[3] if id != "" else P.IRON[4] if locked else P.CYAN[1 + int(t * 2.0) % 2]
		for e in [[0, P.IRON[0]], [1, ring], [2, P.IRON[1]]]:
			var n: int = SLOT_R * 2 + 1 - e[0] * 2
			Ui._oct(self, p.x - SLOT_R + e[0], p.y - SLOT_R + e[0], n, n, 6, e[1])
		if locked:
			Ui.put(self, "padlock", p.x, p.y - 7)
			Ui.write(self, Loc.t("잠김"), p.x + 1, p.y + 4, P.IRON[6], false, 0.5)
		elif id == "":
			Ui.write(self, Loc.t("빈 칸"), p.x + 1, p.y - 6, P.IRON[6], false, 0.5)
		else:
			Ui.put(self, "core_" + id, p.x, p.y)
			Ui.write(self, Loc.t(Upgrades.CORES[id]["name"]).trim_suffix(" 코어").trim_suffix(" Core"), p.x + 1, p.y + 35, P.CYAN[4], true, 0.5, P.STEEL[0])


## 코어 칸 하나: 깎은 보석 코어 + 이름. 장착한 코어에는 E 표, 고른 칸은 청록 꺾쇠. 얻지 못한 코어는 꺼진 그림과 ???
class CoreTile extends Ui.DotButton:
	var world
	var id := ""

	func _draw() -> void:
		var w := size.x / Ui.U
		var h := size.y / Ui.U
		var owned: bool = world.profile.cores.has(id)
		var on := has_focus()
		if on: Ui.plate(self, 0, 0, w, h, false, false, P.CYAN[0], P.CYAN[3], P.CYAN[0])
		elif owned: Ui.plate(self, 0, 0, w, h, false, false)
		else: Ui.plate(self, 0, 0, w, h, false, false, P.IRON[1], P.IRON[3])
		Ui.put(self, "core_" + id + ("" if owned else "_off"), w * 0.5, 30)
		var name: String = Loc.t(Upgrades.CORES[id]["name"]) if owned else "???"
		if owned and Ui.width(name, on) > w - 8.0:
			name = name.trim_suffix(" 코어").trim_suffix(" Core")
		Ui.write(self, name, w * 0.5 + 1, 58, P.BONE[5] if on else P.BONE[4] if owned else P.IRON[5], on, 0.5, P.STEEL[0] if on else Color.TRANSPARENT)
		if world.profile.equipped.has(id):
			var q := Ui.width("E", true) + 9.0
			Ui.box(self, w - q - 4, 4, q, 16, P.IRON[0])
			Ui.box(self, w - q - 3, 5, q - 2, 14, P.CYAN[2])
			Ui.box(self, w - q - 3, 5, q - 2, 1, P.CYAN[4])
			Ui.write(self, "E", w - q + 1, 6, P.BONE[5], true)
		if not on: return
		for x in [-2.0, w - 6.0]:                # 꺾쇠
			for y in [-2.0, h]: Ui.box(self, x, y, 8, 2, P.CYAN[4])
		for x in [-2.0, w]:
			for y in [-2.0, h - 6.0]: Ui.box(self, x, y, 2, 8, P.CYAN[4])
