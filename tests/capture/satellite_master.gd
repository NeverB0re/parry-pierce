extends "res://tests/capture/observer_audit.gd"
## Satellite references at the regular combat zoom, with a wider framing for the wings.
const OUTPUT := "res://logs/satellite-master/"
const SOURCE := "res://art/source/satellite/master-v1.png"
const CORE_SAMPLE := Vector2(842,493)
const WORLD_UNITS_PER_PIXEL := 2.29
var master: ImageTexture
var show_master := false
const MasterSatellite := preload("res://tests/capture/satellite_master_preview.gd")

func _initialize() -> void:
	super._initialize()
	root.title = "Satellite master / auto-close"
	cases = ["wide", "sealed", "orbit-sweep", "cracked", "open", "resealing", "node"]
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT)) != OK:
		audit_failed = true
		quit(1)
		return
	show_master = OS.get_cmdline_user_args().has("--from-master")
	if show_master:
		var image := Image.load_from_file(SOURCE)
		if image == null:
			audit_failed = true
			quit(1)
			return
		master = ImageTexture.create_from_image(image)

func _setup(which: String) -> void:
	seed(183)
	main.start_stage(3,MasterSatellite if show_master else null)
	main.world.close()
	main.hud.clear_banner()
	main.hud.flash_a = 0
	var boss = main.boss
	if show_master:
		boss.master = master
		boss.master_origin = boss.CORE_POS - CORE_SAMPLE * WORLD_UNITS_PER_PIXEL
		boss.master_scale = WORLD_UNITS_PER_PIXEL
	var player_at := Vector2(400, -1750)
	boss.next_t = 999.0
	match which:
		"orbit-sweep":
			boss.start_attack(boss.OrbitBeam.new(boss,player_at))
		"cracked":
			boss.cracks = boss.CRACKS_TO_OPEN - 1
		"open", "resealing":
			boss._open()
			if which == "resealing":
				boss.open_left = 0.64
		"node":
			player_at = Vector2(-830, -2230)
			boss.start_attack(boss.NodeSpray.new())
	main.player.reset(player_at,false)
	for frame in (110 if which == "orbit-sweep" else (45 if which == "node" else 30)):
		boss.step(1.0/60.0,player_at)
	for frame in 120:
		main._update_camera(1.0/60.0)
	if which == "wide":
		main.cam.position = Vector2(0,-2150)
		main.cam.zoom = Vector2.ONE * 0.27
	main.cam.force_update_scroll()
	main.bg.cam = main.cam.position
	main.hud.step(1.0/60.0)
	main.hud.queue_redraw()
	main.player.queue_redraw()
	boss.queue_redraw()

func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var path := OUTPUT + "%s-%s.png" % [audit_tag,which]
	var error := root.get_texture().get_image().save_png(path)
	audit_failed = audit_failed or error != OK
	print("SATELLITE MASTER ",path," zoom=",main.cam.zoom," result=",error)
