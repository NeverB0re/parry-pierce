extends SceneTree
## 실제 UI를 언어·상태별로 렌더한다. 저장·텔레메트리·자연 플레이는 실행하지 않는다.
const Loc := preload("res://scripts/loc.gd")
const STATES := ["title","progress","confirm","resume","help","options","pause","map","cores","tutorial","hp-full","hp-half","hp-low","hp-empty","hud-heat","hud-lost","aim","death","banner","ftl","touch"]
var states: Array = STATES.duplicate()
var main
var tick := 0
var index := -1
var language := "ko"
var compact := false
var bounds_checks := 0
var bounds_fails := 0
var geometry_checks := 0
var geometry_fails := 0
var tag := "ui-v0150"
var mobile := false
var touch_control

func _initialize() -> void:
	language = "en" if OS.get_cmdline_user_args().has("--en") else "ko"
	compact = OS.get_cmdline_user_args().has("--compact")
	mobile = OS.get_cmdline_user_args().has("--touch")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--states="): states = Array(arg.trim_prefix("--states=").split(","))
		if arg.begins_with("--tag="): tag = arg.trim_prefix("--tag=")
	Loc.persist = false
	root.title = "UI overview / auto-close"
	main = load("res://main.tscn").instantiate()
	main.set_physics_process(false)
	root.add_child(main)

func _process(_dt: float) -> bool:
	tick += 1
	if tick==2:
		if main.get("title")==null or main.get("world")==null:
			push_error("UI fixture did not initialize")
			quit(1)
			return false
		main.set_physics_process(false)
		main.tele.enabled = false
		main.tutorial.enabled = false
		main.AudioSettings.persist = false
		touch_control = main.touch_ui
		var profile = main.Profile.new()
		profile.persist = false
		for i in 3: profile.record_clear(i,72.0+i*8)
		main.profile = profile
		main.world.profile = profile
		main.title.profile = profile
		Loc.persist = false
		Loc.set_lang(language)
		if compact:
			root.size = Vector2i(960,540)
			root.content_scale_size = Vector2i(960,540)
	if tick>=4 and (tick-4)%16==0:
		index += 1
		if index>=states.size():
			print("UI BOUNDS ",bounds_checks," FAILS ",bounds_fails)
			print("UI GEOMETRY ",geometry_checks," FAILS ",geometry_fails)
			quit(0 if bounds_fails==0 and geometry_fails==0 else 1)
			return false
		_setup(states[index])
	if index>=0 and (tick-4)%16==10: _capture(states[index])
	return false

func _setup(which: String) -> void:
	main.title.close()
	main.world.close()
	main.menu.visible = false
	if main.tutorial.visible: main.tutorial._close()
	main.ftl.visible = false
	main.ftl.t = -1
	main.ftl.set_process(false)
	paused = false
	main.start_stage(0)
	main.world.close()
	main.hud.clear_banner()
	main.hud.flash_a = 0
	main.touch_ui = touch_control if mobile else null
	if touch_control!=null:
		touch_control.visible = mobile
		touch_control.dash_down = false
		touch_control.parry_down = false
		touch_control.fingers.clear()
		touch_control.stick = Vector2.ZERO
	main.player.reset(Vector2(350,-1780),false)
	main.player.invuln = 1.0
	main.player.aim = Vector2.UP
	main.boss.awake = true
	main.boss.wake_k = 1
	main.boss.next_t = 999
	main.boss.t = 1.3
	main.cam.position = Vector2(0,-2000)
	main.cam.zoom = Vector2.ONE*0.54
	main.title.can_resume = false
	match which:
		"title","progress","confirm","resume","help","options":
			var saved: Array = main.profile.cleared.duplicate()
			if which=="title": main.profile.cleared.clear()
			main.title.can_resume = which=="resume"
			main.title.open()
			main.title._confirm_new = which=="confirm"
			main.title._help = which=="help"
			main.title._sound = which=="options"
			main.title._build()
			main.profile.cleared.assign(saved)
		"pause": main.menu.open()
		"map": main.open_world(true)
		"cores":
			main.open_world(true)
			main.world.open_cores()
		"tutorial","tutorial-dodge","tutorial-charge","tutorial-unparry","tutorial-intercept","tutorial-barrage","tutorial-dashparry","tutorial-tentacle":
			main.tutorial.replay("parry" if which=="tutorial" else which.trim_prefix("tutorial-"))
			main.tutorial.stage.set("t",2.65)
		"hp-full","hp-half","hp-low","hp-empty":
			var b = main.boss
			b.core.armor_hp = int(b.ARMOR_HP*({"hp-full":0.95,"hp-half":0.5,"hp-low":0.12,"hp-empty":0.0}[which]))
			b.gauge_vis = 2.0
			b.gauge_lag = minf(b.ARMOR_HP,b.core.armor_hp+b.ARMOR_HP*0.12)
			b.gauge_hit = 0.15
		"banner": pass
		"hud-heat": main.heat = 2
		"hud-lost": main.lives = 1
		"aim":
			main.player.aim_phase = true
			main.player.aim_left = 0.9
		"death":
			main.lives = 0
			main._die()
		"ftl","ftl-long":
			main.ftl.visible = true
			main.ftl.t = 0.75
			main.ftl.title = Loc.t("관측자")
			if which=="ftl-long": main.ftl.title = Loc.t("%s — 콜로서스 「%s」")%[Loc.t("퇴각 항로 5구간 — 정박지"),Loc.t("모함")]
			main.ftl.canvas.queue_redraw()
		"touch","touch-charge","touch-cooldown","touch-aim":
			if touch_control==null:
				touch_control = main.TouchControls.new()
				touch_control.main = main
				main.hud.get_parent().add_child(touch_control)
			touch_control.visible = true
			main.touch_ui = touch_control
			if which=="touch-charge":
				main.player.charging = true
				main.player.charge_t = main.player.charge_need()*0.7
				touch_control.dash_down = true
			if which=="touch-cooldown":
				main.player.dash_cd = 0.5
				main.player.parry_cd = 0.3
			if which=="touch-aim":
				main.player.aim_phase = true
				main.player.aim_left = 0.9
	if which=="banner":
		main.state = main.State.WON
		main.win_t = 3.0
		main.hud.banner(Loc.t("코어 에너지 확보"),"win",{"time":72.0,"record":false,"best":72.0,"lives":3,"core":"counter",
			"score":68450,"combo":37,"bonus":{"time":31200,"shield":15000,"no_hit":0},"total":114650,"top":114650,"score_record":true,"rank":"S"})
	main.boss.queue_redraw()
	main.player.queue_redraw()
	main.hud.queue_redraw()

func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	_check_buttons(main)
	if which in ["title","progress","confirm","resume","help","options"]: _check_menu_geometry()
	var suffix := "-compact" if compact else ""
	var err := root.get_texture().get_image().save_png("res://docs/art/%s-%s-%s%s.png"%[tag,which,language,suffix])
	print("UI CAPTURE ",which," ",language," ",err)
	if err!=OK: bounds_fails+=1

func _geometry(ok: bool, label: String) -> void:
	geometry_checks+=1
	if not ok:
		geometry_fails+=1
		print("FAIL UI GEOMETRY ",label)

func _check_menu_geometry() -> void:
	var stage: Control = main.title.root.find_child("MenuStage",true,false)
	var logo: Control = main.title.root.find_child("Logo",true,false)
	var middle := root.get_visible_rect().get_center()
	if stage!=null: _geometry(stage.get_global_rect().get_center().distance_to(middle)<2,"stage centered on whole viewport")
	if logo!=null: _geometry(absf(logo.get_global_rect().get_center().x-middle.x)<10,"logo on viewport center axis")   # 그림자까지 잰 폭이라 4도트 치우친다
	for b in main.title.root.find_children("*","Button",true,false):
		_geometry(b.size.y>=40,"usable menu target "+b.text)
		_geometry(b.get_global_rect().end.y<root.get_visible_rect().size.y-64*(stage.scale.y if stage!=null else 1.0),"menu clears footer "+b.text)
	var row: Control = main.title.root.find_child("MenuItems",true,false)
	if row==null: return
	for i in range(1,row.get_child_count()):        # 메인 메뉴는 가로 한 줄이다
		var a: Rect2 = row.get_child(i-1).get_global_rect()
		var b: Rect2 = row.get_child(i).get_global_rect()
		_geometry(absf(a.position.y-b.position.y)<2 and a.end.x<=b.position.x+1,"menu row "+row.get_child(i).text)

func _check_buttons(node: Node) -> void:
	if node is Button and node.is_visible_in_tree():
		bounds_checks += 1
		var viewport := Rect2(Vector2.ZERO,root.size).grow(2)
		if not viewport.encloses(node.get_global_rect()):
			bounds_fails += 1
			print("FAIL UI BOUNDS ",node.text," ",node.get_global_rect())
	for child in node.get_children(): _check_buttons(child)
