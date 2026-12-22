extends Node
## 메뉴 소리: 타이틀·일시정지·항로도·튜토리얼의 조작에 소리를 붙인다.
## 버튼과 슬라이더는 씬 트리에 들어올 때 알아서 연결하므로 메뉴를 새로 만들어도 따로 부를 것이 없다.
## 버튼이 아닌 조작(항로 선택, 코어 장착, 숫자·방향 키)은 항로도가 ui_cue 신호로 알린다.
## 한 번의 조작이 여러 사건을 낳으므로(누름 → 창이 닫힘 → 초점 이동) 모아 두었다가 가장 중요한 하나만 낸다.

const RANK := {"ui_move": 1, "ui_back": 2, "ui_open": 3, "ui_ok": 4, "ui_on": 5, "ui_off": 5, "ui_deny": 5}
const TOLD_RANK := 6                 # 항로도가 직접 알린 소리는 버튼의 공통 소리보다 앞선다
const SETTLE_MS := 90                # 소리를 낸 직후 따라오는 초점·커서 이동은 조용히 넘긴다

var sfx
var pending := ""
var rank := 0
var settled_ms := -1000
var nav_frame := -1                  # 방향 키·패드로 초점을 옮긴 프레임


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_hook)
	get_viewport().gui_focus_changed.connect(_on_focus)


## 이미 만들어진 화면을 등록한다: 열리면 ui_open, 닫히면 ui_back
func watch(screen: CanvasLayer) -> void:
	screen.visibility_changed.connect(func() -> void: cue("ui_open" if screen.visible else "ui_back"))
	if screen.has_signal("ui_cue"):
		screen.connect("ui_cue", func(name: String) -> void: cue(name, TOLD_RANK))
	for c in screen.find_children("*", "Control", true, false):
		_hook(c)


func cue(name: String, order := 0) -> void:
	var r: int = order if order > 0 else RANK[name]
	if r > rank:
		rank = r
		pending = name


func _hook(node: Node) -> void:
	if node.has_meta("ui_sound"):
		return
	if node is BaseButton:
		node.pressed.connect(cue.bind("ui_ok"))
		node.mouse_entered.connect(func() -> void:
			if not node.disabled:
				cue("ui_move"))
	elif node is Slider:
		node.value_changed.connect(func(_v: float) -> void:
			if node.is_visible_in_tree():
				cue("ui_move"))
	elif node.has_signal("chosen"):            # 타이틀의 국기
		node.connect("chosen", func(_l) -> void: cue("ui_ok"))
		node.mouse_entered.connect(cue.bind("ui_move"))
	else:
		return
	node.set_meta("ui_sound", true)


func _input(e: InputEvent) -> void:
	for action in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_focus_next", "ui_focus_prev"]:
		if e.is_action_pressed(action, true):
			nav_frame = Engine.get_process_frames()


func _on_focus(_c: Control) -> void:
	if nav_frame == Engine.get_process_frames():
		cue("ui_move")


func _process(_dt: float) -> void:
	if pending == "":
		return
	var now := Time.get_ticks_msec()
	if pending != "ui_move" or now - settled_ms > SETTLE_MS:
		sfx.play_cue(pending)
		if pending != "ui_move":
			settled_ms = now
	pending = ""
	rank = 0
