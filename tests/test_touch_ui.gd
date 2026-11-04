extends SceneTree
## 실제 화면 터치 이벤트로 버튼 역할·스틱·정지·승리 후 항로 연결을 검사한다.
var main
var touch
var started := false
var checks := 0
var fails := 0
func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func _process(_dt: float) -> bool:
	if started: return false
	started = true
	main.set_physics_process(false)
	main.tele.enabled = false
	main.tutorial.enabled = false
	if main.tutorial.visible: main.tutorial._close()
	main.title.close()
	main.world.close()
	main.profile.persist = false
	paused = false
	main.player.reset(Vector2(0,-1500),false)
	touch = main.TouchControls.new()
	touch.main = main
	root.add_child(touch)
	main.touch_ui = touch
	_event(10,touch.parry_center(),true)
	check(touch.dash_down and touch.fingers.get(10)=="dash","large button keeps dash/charge mapping")
	check(main.player.charging,"large button starts actual charge")
	_event(10,touch.parry_center(),false)
	check(not touch.dash_down,"large button releases")
	_event(11,touch.dash_center(),true)
	check(touch.parry_down and main.player.parry_held,"small button holds actual parry")
	_event(11,touch.dash_center(),false)
	check(not touch.parry_down and not main.player.parry_held,"small button releases actual parry")
	_event(12,Vector2(100,300),true)
	var drag := InputEventScreenDrag.new()
	drag.index = 12
	drag.position = Vector2(400,300)
	root.push_input(drag,true)
	check(touch.stick.is_equal_approx(Vector2.RIGHT),"floating stick follows bounded direction")
	_event(12,drag.position,false)
	check(touch.stick==Vector2.ZERO,"stick release clears direction")
	_event(13,touch.pause_center(),true)
	check(paused and main.menu.visible,"pause touch opens actual menu")
	main.menu.resume()
	_event(13,touch.pause_center(),false)
	main.state = main.State.WON
	main.win_t = 0.5
	_event(14,Vector2(500,350),true)
	check(not main.world.visible,"victory tap keeps original first-second guard")
	main.win_t = 1.2
	_event(15,Vector2(500,350),true)
	check(main.world.visible and paused,"victory tap opens route map after guard")
	print("TOUCH UI checked ",checks," FAILS ",fails)
	quit(0 if fails==0 else 1)
	return false
func _event(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	root.push_input(event,true)
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		fails+=1
		print("FAIL  ",label)
