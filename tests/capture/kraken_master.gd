extends "res://tests/capture/kraken_study.gd"
## Compare the static master to the live boss with matching camera and projectiles.
const SOURCE := "res://art/source/kraken/master-v1.png"
const OUTPUT := "res://logs/kraken-master/"
const EYE := Vector2(767, 453)
const WORLD_UNITS_PER_PIXEL := 2.50
var master: ImageTexture
var master_layer: Node2D
var show_master := false

func _initialize() -> void:
	super._initialize()
	cases = ["close", "dense", "combat"]
	show_master = OS.get_cmdline_user_args().has("--from-master")
	var source := Image.load_from_file(SOURCE)
	if source == null or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT)) != OK:
		push_error("Kraken master or capture directory unavailable")
		quit(1)
		return
	master = ImageTexture.create_from_image(source)
	master_layer = Node2D.new()
	master_layer.hide()
	master_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	master_layer.draw.connect(_draw_master)
	main.add_child(master_layer)

func _setup(which: String) -> void:
	super._setup(which)
	main.player.position = Vector2(-330, -1800) if which != "combat" else Vector2(460, -1280)
	main.player.vel = Vector2.ZERO
	for frame in 120:
		main._update_camera(1.0 / 60.0)
	main.cam.force_update_scroll()
	main.player.queue_redraw()
	main.boss.visible = not show_master
	main.boss.queue_redraw()
	master_layer.visible = show_master
	master_layer.position = main.boss.position
	master_layer.z_index = main.boss.z_index
	main.move_child(master_layer, main.boss.get_index())
	master_layer.queue_redraw()

func _draw_master() -> void:
	var eye_center: Vector2 = main.boss.CORE_POS
	var origin := eye_center - EYE * WORLD_UNITS_PER_PIXEL
	master_layer.draw_texture_rect(master, Rect2(origin, master.get_size() * WORLD_UNITS_PER_PIXEL), false)
	main.boss.shots.draw(master_layer)

func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var mode := "master" if show_master else "live"
	var path := OUTPUT + "%s-%s.png" % [mode, which]
	var error := root.get_texture().get_image().save_png(path)
	audit_failed = audit_failed or error != OK
	print("KRAKEN MASTER ", path, " zoom=", main.cam.zoom, " result=", error)
