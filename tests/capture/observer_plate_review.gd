extends "res://tests/capture/observer_audit.gd"
## Same input, zoom and viewport for the installed baseline and retouched textures.
const OUTPUT := "res://logs/observer-plate-review/"
const FIXED_STEP := 1.0 / 60.0


func _initialize() -> void:
	super._initialize()
	cases = ["shield", "cuirass", "rest", "stuck"]
	for frame in range(113, 147):
		cases.append("swing-%03d" % frame)
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT)) != OK:
		audit_failed = true
		quit(1)


func _setup(which: String) -> void:
	super._setup("awake")
	var boss = main.boss
	var player_at := Vector2(355,-1860)
	match which:
		"shield":
			player_at = Vector2(-660,-1325)
		"rest":
			player_at = Vector2(1050,-1880)
		"stuck":
			player_at = Vector2(360,-2040)
	main.player.reset(player_at, false)
	boss.look_at = player_at
	boss.sword_ang = boss.sword_rest_ang()
	if which.begins_with("swing-") or which == "stuck":
		var sword = boss.Greatsword.new()
		boss.start_attack(sword)
		sword.aim_at(player_at)
		var frames := 90 if which == "stuck" else which.trim_prefix("swing-").to_int()
		for frame in frames:
			boss.step(FIXED_STEP, player_at)
		if which == "stuck":
			sword.on_parried({"id":"arm","dmg":8})
			for frame in 80:
				boss.step(FIXED_STEP, player_at)
	for k in 12:
		var at := player_at + Vector2(-560 + k*107, -320 + (k%3)*150)
		boss.shots.spawn(at, Vector2.DOWN*120, 4, 0.4, 0,
			boss.shots.Kind.BOLT if k%3 == 0 else boss.shots.Kind.SMALL)
	for frame in 120:
		main._update_camera(FIXED_STEP)
	main.cam.force_update_scroll()
	main.player.queue_redraw()
	boss.queue_redraw()


func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var error := frame.save_png(OUTPUT + "%s-%s.png" % [audit_tag,which])
	var correct_camera: bool = frame.get_size() == Vector2i(1280,720) and main.cam.zoom.is_equal_approx(Vector2.ONE*0.54)
	audit_failed = audit_failed or error != OK or not correct_camera
	print("OBSERVER PLATES ", which, " ", frame.get_size(), " ", main.cam.zoom,
		" angle=", main.boss.sword_ang, " embedded=", main.boss.sword_embedded(), " error=", error)
