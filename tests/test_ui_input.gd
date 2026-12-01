extends SceneTree
## 실제 GUI 키·마우스 입력을 사용한다. 진행/설정은 디스크에 쓰지 않는다.
const Loc := preload("res://scripts/loc.gd")
var main
var tick := 0
var checks := 0
var fails := 0
var before_volume := 0.0
var starts := 0
var tutorial_pause := false
var swaps := 0
var arrivals := 0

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
			# 새 게임 클릭으로 시작한 FTL은 별도 하네스에서 검수한다. 여기서는 도착 후 메뉴 상태를 고정한다.
			main.ftl.t = -1
			main.ftl.visible = false
			main.ftl.set_process(false)
			for i in 3: main.profile.record_clear(i,80.0)
			main.open_world(true)
		56:
			check(main.world.visible,"route map opens")
			_click(main.world.cores_button)
		60:
			check(main.world.cores_view.visible,"mouse opens core equipment")
			_click(main.world.core_tiles["reflect"])
		64:
			check(main.profile.equipped.has("reflect"),"mouse equips actual owned core")
			_click_at(main.world.blueprint.get_global_transform()*main.world.blueprint.slot_pos(0))
		68:
			check(not main.profile.equipped.has("reflect"),"blueprint socket click removes equipped core")
			_click(main.world.core_tiles["radiator"])
		72:
			check(not main.profile.equipped.has("radiator"),"locked core cannot be equipped")
			_click(main.world.cores_back)
		76:
			check(not main.world.cores_view.visible,"equipment Back returns to route map")
			_click(main.world.back_button)
		80:
			check(main.title.visible and not main.world.visible,"map Back returns to title")
			tutorial_pause = paused
			main.tutorial.replay("parry")
		84:
			check(main.tutorial.visible and paused,"tutorial replay pauses and focuses learning")
			_key(KEY_ENTER)
		88:
			check(not main.tutorial.visible and paused==tutorial_pause,"Enter closes tutorial and restores pause state")
			main.ftl.arrived.connect(func(): arrivals+=1)
			main.ftl.play("fixture",func(): swaps+=1)
			main.ftl.set_process(false)
			main.ftl._process(1.225)
			check(swaps==1 and main.ftl.is_playing(),"FTL swaps once at original flash threshold")
			main.ftl._process(0.01)
			check(swaps==1,"FTL does not repeat swap")
			main.ftl._process(0.9)
			check(arrivals==1 and not main.ftl.visible and not paused,"FTL arrival restores game once")
			_check_focus_pause()
			main.queue_free()
		92:
			print("UI INPUT checked ",checks," FAILS ",fails)
			quit(0 if fails==0 else 1)
	return false

## 창을 벗어나면 일시정지 메뉴가 열리고, 누르고 있던 입력은 발사하지 않고 푼다
func _check_focus_pause() -> void:
	main.title.visible = false
	main.world.visible = false
	main.menu.visible = false
	paused = false
	var p = main.player
	p.on_platform = false
	p.stun = 0.0
	p.press_dash()
	p.parry_held = true
	check(p.charging,"focus fixture is charging")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(paused and main.menu.visible,"focus loss opens the pause menu")
	check(not p.charging and not p.dash_held and not p.parry_held and p.dash_t<=0.0,"focus loss releases held input without dashing")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(paused and main.menu.visible,"repeated focus loss keeps the menu open")
	main.menu.resume()
	main.title.visible = true
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not paused and not main.menu.visible,"focus loss on the title screen does nothing")
	main.title.visible = false
	paused = true                       # 튜토리얼·항로도처럼 이미 멈춘 화면
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not main.menu.visible,"focus loss does not stack over a paused screen")
	paused = false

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
	_click_at(button.get_global_rect().get_center())

func _click_at(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	root.push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event,true)

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		fails+=1
		print("FAIL  ",label)
