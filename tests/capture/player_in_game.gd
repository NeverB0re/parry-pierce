extends SceneTree
## 실제 게임의 새 기체 사용처를 확인하는 짧은 연출 캡처. 저장·텔레메트리는 끈다.
const Loc := preload("res://scripts/loc.gd")
var main
var ticks := 0
var idx := -1
var tag := "player-v0131"
const SCENES := ["combat", "map", "cores", "tutorial"]


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-tag="):
			tag = arg.trim_prefix("--out-tag=")
	Loc.persist = false
	Loc.lang = "en" if OS.get_cmdline_user_args().has("--en") else "ko"
	main = load("res://main.tscn").instantiate()
	main.set_physics_process(false)
	root.add_child(main)


func _process(_dt: float) -> bool:
	ticks += 1
	if ticks == 2:
		main.set_physics_process(false)
		main.tele.enabled = false
		main.tutorial.enabled = false
		main.title.close()
		var profile = main.Profile.new()
		profile.persist = false
		profile.record_clear(0, 72.0)
		profile.record_clear(1, 80.0)
		profile.record_clear(2, 90.0)
		main.profile = profile
		main.world.profile = profile
		main.title.profile = profile
		# main._ready의 Loc.init 이후 바꿔 저장된 OS 언어에 덮어쓰이지 않게 한다.
		Loc.persist = false
		Loc.set_lang("en" if OS.get_cmdline_user_args().has("--en") else "ko")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if ticks >= 4 and (ticks - 4) % 20 == 0:
		idx += 1
		if idx >= SCENES.size():
			quit()
			return false
		_setup(SCENES[idx])
	if idx >= 0 and ticks >= 4 and (ticks - 4) % 20 == 12:
		_capture(SCENES[idx])
	return false


func _setup(scene: String) -> void:
	match scene:
		"combat":
			main.start_stage(0)
			main.world.close()
			main.player.reset(Vector2(350, -1450), false)
			main.player.aim = Vector2.UP
			main.player.invuln = 2.0
			main.wingman_t = 3.0
			main.cam.position = Vector2(0, -1600)
			main.cam.zoom = Vector2.ONE * 0.54
			main.boss.awake = true
			main.boss.wake_k = 1.0
			main.boss.next_t = 999.0
			for i in 9:
				var at := Vector2(-500 + i * 130, -1800 + (i % 3) * 140)
				main.boss.shots.spawn(at, Vector2.DOWN * 100, 4.0, 0.0, 0.0, main.boss.shots.Kind.BOLT if i % 3 == 0 else main.boss.shots.Kind.SMALL)
			main.player.queue_redraw()
			main.boss.queue_redraw()
		"map": main.open_world()
		"cores": main.world.open_cores()
		"tutorial":
			main.world.close()
			main.tutorial.replay("parry")
			main.tutorial.stage.set("t", 0.65)


func _capture(scene: String) -> void:
	await RenderingServer.frame_post_draw
	var suffix := "-en" if OS.get_cmdline_user_args().has("--en") else ""
	var err := root.get_texture().get_image().save_png("res://docs/art/%s-%s%s.png" % [tag, scene, suffix])
	print("GAME CAPTURE ", scene, " ", err)
