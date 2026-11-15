extends "res://tests/capture/observer_audit.gd"

func _initialize() -> void:
	super._initialize()
	cases = ["observe","fortress","kraken","satellite","carrier"]
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://logs/route-art-review")) != OK:
		quit(1)

func _setup(which: String) -> void:
	seed(185)
	main.start_stage(state)
	main.world.close()
	main.hud.clear_banner()
	main.hud.flash_a = 0.0
	var boss = main.boss
	var at: Vector2 = [Vector2(390,-2020),Vector2(440,-1830),Vector2(-340,-1790),Vector2(400,-1750),Vector2(100,-1570)][state]
	main.player.reset(at,false)
	boss.next_t = 999.0
	match which:
		"fortress":
			boss.gun_open = 1.0
			boss.gun_exposed = true
			boss.gun_heat = 0.6
		"kraken":
			boss.damage_part(0,99)
		"satellite":
			boss._open()
	if which != "fortress":
		for frame in (150 if which == "carrier" else 30):
			boss.step(1.0/60.0,at)
	for i in 18:
		boss.shots.spawn(at+Vector2(-570+i*73, -380+i%4*155),Vector2.DOWN*140,4,0.0,0.0,
			boss.shots.Kind.BOLT if i%3 == 0 else boss.shots.Kind.SMALL)
	for frame in 120:
		main._update_camera(1.0/60.0)
	main.cam.force_update_scroll()
	main.bg.cam = main.cam.position
	main.hud.step(1.0/60.0)
	main.hud.queue_redraw()
	main.player.queue_redraw()
	boss.queue_redraw()

func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var path := "res://logs/route-art-review/"+which+".png"
	var error := root.get_texture().get_image().save_png(path)
	audit_failed = audit_failed or error != OK
	print("ROUTE ART ",which," zoom=",main.cam.zoom," status=",error)
