extends "res://tests/capture/fortress_study.gd"
## Compare the open master with the live body at the default combat zoom.
const MASTER_PATH := "res://art/source/fortress/master-v2.png"
const OUTPUT_DIR := "res://logs/fortress-master/"
const MASTER_CORE := Vector2(580, 730)
const MASTER_SCALE := Vector2(2.47, 1.82)
const PLACEMENTS := [Vector2(440, -1830), Vector2(-570, -2580)]
const VIEW_NAMES := ["casemate", "rear-battery"]
var master: Texture2D
var master_layer: Node2D
var from_master := false

func _initialize() -> void:
	super._initialize()
	from_master = OS.get_cmdline_user_args().has("--from-master")
	var source := Image.load_from_file(MASTER_PATH)
	if source == null or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR)) != OK:
		push_error("Fortress master or capture directory unavailable")
		quit(1)
		return
	master = ImageTexture.create_from_image(source)
	master_layer = Node2D.new()
	master_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	master_layer.draw.connect(_draw_master)
	main.add_child(master_layer)

func _process(dt: float) -> bool:
	if index == PLACEMENTS.size() - 1 and (tick - 4) % 16 == 15:
		quit(1 if failed else 0)
		return false
	return super._process(dt)

func _setup(_which: String) -> void:
	seed(181)
	super._setup("combat")
	main.player.position = PLACEMENTS[index]
	main.player.vel = Vector2.ZERO
	for frame in 120:
		main._update_camera(1.0 / 60.0)
	main.cam.force_update_scroll()
	main.player.queue_redraw()
	main.boss.queue_redraw()
	main.boss.visible = not from_master
	master_layer.position = main.boss.position
	master_layer.z_index = main.boss.z_index
	main.move_child(master_layer, main.boss.get_index())
	master_layer.visible = from_master
	master_layer.queue_redraw()

func _draw_master() -> void:
	var top_left := preload("res://scripts/fortress_layout.gd").REACTOR_POS - MASTER_CORE * MASTER_SCALE
	master_layer.draw_texture_rect(master, Rect2(top_left, master.get_size() * MASTER_SCALE), false)
	main.boss.shots.draw(master_layer)

func _capture(_which: String) -> void:
	await RenderingServer.frame_post_draw
	var mode := "master" if from_master else "live"
	var path := OUTPUT_DIR + "%s-%s.png" % [mode, VIEW_NAMES[index]]
	var error := root.get_texture().get_image().save_png(path)
	failed = failed or error != OK
	print("FORTRESS MASTER ", path, " zoom=", main.cam.zoom, " result=", error)
