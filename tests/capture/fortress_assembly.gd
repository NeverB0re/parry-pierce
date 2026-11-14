extends "res://tests/capture/fortress_runtime.gd"
## Exercise the normal drawing path with repeatable combat-camera placements.
const Art := preload("res://scripts/fortress_art.gd")
const PARTS := "res://logs/fortress-master/parts/"
var capture_tag := "fortress"
var preview := false

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tag="):
			capture_tag = arg.trim_prefix("--tag=")
	preview = OS.get_cmdline_user_args().has("--preview")
	super._initialize()
	root.title = "Fortress assembly / auto-close"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://logs/fortress-master/")) != OK:
		failed = true
		quit(1)

func _setup(which: String) -> void:
	seed(182)
	super._setup(which)
	if preview and index == 0:
		for name in Art.NAMES:
			var image := Image.load_from_file(PARTS + name + ".png")
			if image == null:
				failed = true
				continue
			Art.cache[name] = ImageTexture.create_from_image(image)
			Art.bounds[name] = Rect2(image.get_used_rect())
	var place := Vector2(330, -1610)
	match which:
		"turrets":
			place = Vector2(-300, -2300)
		"pods":
			place = Vector2(-500, -1390)
		"combat":
			place = Vector2(440, -1830)
			main.boss.aim_cannon(-5, 0.6)
		"damaged":
			main.boss.gun_open = 0.5
			place = Vector2(-310, -1540)
		"press-warn", "press-drop", "press-jam":
			place = Vector2(210, -760)
	main.player.position = place
	main.player.vel = Vector2.ZERO
	for frame in 120:
		main._update_camera(1.0 / 60.0)
	main.cam.force_update_scroll()
	main.player.queue_redraw()
	main.boss.queue_redraw()

func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var path := "res://logs/fortress-master/%s-%s.png" % [capture_tag, which]
	var error := root.get_texture().get_image().save_png(path)
	failed = failed or error != OK
	print("FORTRESS ASSEMBLY ", capture_tag, " ", which, " zoom=", main.cam.zoom, " result=", error)
