extends "res://tests/capture/kraken_study.gd"
## Render the regular game drawing path, with optional extracted-part overrides for visual review.
const Art := preload("res://scripts/kraken_art.gd")
const PARTS := "res://logs/kraken-master/parts/"
var preview := false

func _initialize() -> void:
	super._initialize()
	if not Array(OS.get_cmdline_user_args()).any(func(arg: String) -> bool: return arg.begins_with("--states=")):
		cases = ["close","dense","combat","cut","settled","opening","exposed","eye-wind","eye-fire","combo","sweep","constrict","tip"]
	preview = OS.get_cmdline_user_args().has("--preview")
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://logs/kraken-master/")) != OK:
		audit_failed = true
		quit(1)

func _setup(which: String) -> void:
	var core_states := ["cut","settled","opening","exposed","tip"]
	super._setup("close" if which in core_states else which)
	var boss = main.boss
	if preview and state == 0:
		for name in Art.NAMES:
			var image := Image.load_from_file(PARTS + name + ".png")
			if image == null:
				audit_failed = true
				continue
			Art.cache[name] = ImageTexture.create_from_image(image)
			Art.bounds[name] = Rect2(image.get_used_rect())
	var at := Vector2(-360,-1880)
	match which:
		"tip":
			at = boss.spines[0][boss.N-1] + Vector2(-155,95)
		"combat","sweep","constrict","combo":
			at = Vector2(430,-1250)
		"cut","settled":
			boss.damage_part(0,99)
			boss.damage_part(3,8)
			for frame in (7 if which == "cut" else 38):
				boss.step(1.0/60.0,at)
		"opening","exposed":
			boss.damage({"kind":"shield","n":Vector2.DOWN},9999)
			for frame in (7 if which=="opening" else ceili(boss.open_time*60)+1):
				boss.step(1.0/60.0,at)
			if which == "exposed":
				boss.damage({"kind":"core"},999)
				for frame in 28:
					boss.step(1.0/60.0,at)
	main.player.position = at
	main.player.vel = Vector2.ZERO
	for frame in 120:
		main._update_camera(1.0/60.0)
	main.cam.force_update_scroll()
	main.hud.step(1.0/60.0)
	main.hud.queue_redraw()
	main.player.queue_redraw()
	boss.queue_redraw()

func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var path := "res://logs/kraken-master/%s-%s.png" % [audit_tag,which]
	var error := root.get_texture().get_image().save_png(path)
	audit_failed = audit_failed or error != OK
	print("KRAKEN ASSEMBLY ",audit_tag," ",which," zoom=",main.cam.zoom," result=",error)
