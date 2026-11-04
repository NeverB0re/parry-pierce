extends SceneTree
## 실제 GUI 키·마우스 입력을 사용한다. 진행/설정은 디스크에 쓰지 않는다.
const Loc := preload("res://scripts/loc.gd")
var main
var tick := 0
var checks := 0
var fails := 0
var before_volume := 0.0
var starts := 0

func _initialize() -> void:
	Loc.persist = false
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func _process(_dt: float) -> bool:
	tick+=1
	match tick:
		2:
			main.set_physics_process(false)
			main.tele.enabled = false
			main.tutorial.enabled = false
			if main.tutorial.visible: main.tutorial._close()
			paused = false
			main.AudioSettings.persist = false
			main.profile.persist = false
			main.profile.cleared.clear()
			main.title.open()
			main.title.start_requested.connect(func(): starts+=1)
		8:
			check(root.gui_get_focus_owner() is Button and root.gui_get_focus_owner().text=="시작","fresh menu focuses Start")
			_key(KEY_DOWN)
		12:
			check(root.gui_get_focus_owner() is Button and root.gui_get_focus_owner().text=="조작법","Down skips disabled Stage Select: "+str(root.gui_get_focus_owner().get("text")))
			_key(KEY_ENTER)
		16:
			check(main.title._help,"Enter opens tutorial list")
			check(root.gui_get_focus_owner() is Button,"tutorial list keeps keyboard focus")
			_click(_button("뒤로"))
		20:
			check(not main.title._help and main.title.visible,"mouse Back returns to menu")
			_click(_button("옵션"))
		24:
			check(main.title._sound and root.gui_get_focus_owner() is HSlider,"options focuses first actual slider")
			before_volume = main.AudioSettings.vol["Master"]
			_key(KEY_RIGHT)
		28:
			check(main.AudioSettings.vol["Master"]>before_volume,"keyboard changes real audio value")
			main.AudioSettings.set_volume("Master",before_volume)
			_click(_button("뒤로"))
		32:
			check(not main.title._sound,"audio Back returns to menu")
			main.profile.cleared.append("observer")
			main.title.open()
		36: _click(_button("처음부터 시작 (진행 초기화)"))
		40:
			check(main.title._confirm_new and starts==0,"first mouse click requests reset confirmation")
			check(root.gui_get_focus_owner() is Button and root.gui_get_focus_owner().text=="처음부터 시작 (진행 초기화)","confirmation retains focus on unchanged action label")
			_click(_button("처음부터 시작 (진행 초기화)"))
		44:
			check(starts==1 and not main.title.visible,"second click starts once")
			main.menu.open()
		48:
			check(paused and root.gui_get_focus_owner() is Button and root.gui_get_focus_owner().text=="계속하기","pause opens focused on Resume")
			_key(KEY_ENTER)
		52:
			check(not paused and not main.menu.visible,"Enter resumes actual game")
			main.queue_free()
		56:
			print("UI INPUT checked ",checks," FAILS ",fails)
			quit(0 if fails==0 else 1)
	return false

func _button(text: String) -> Button:
	for b in main.title.root.find_children("*","Button",true,false):
		if b.text==text: return b
	return null

func _key(code: Key) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.key_label = code
		event.pressed = pressed
		Input.parse_input_event(event)

func _click(button: Button) -> void:
	assert(button!=null)
	var motion := InputEventMouseMotion.new()
	motion.position = button.get_global_rect().get_center()
	root.push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = button.get_global_rect().get_center()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event,true)

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		fails+=1
		print("FAIL  ",label)
