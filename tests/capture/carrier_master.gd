extends "res://tests/capture/observer_audit.gd"
## Fixed-input carrier visuals, including the parallax deck and the foreground drones.
const OUTPUT := "res://logs/carrier-master/"
const SOURCE := "res://art/source/carrier/master-v1.png"
const MasterCarrier := preload("res://tests/capture/carrier_master_preview.gd")
var hull: ImageTexture
var fighters: Array[ImageTexture] = []
var preview := false
var boss_script: Script

func _initialize() -> void:
	super._initialize()
	root.title = "Carrier master / auto-close"
	cases = ["wide","deck","squad","cannon","cannon-fire","fling","split-flight","split","core"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--states="):
			cases = Array(arg.trim_prefix("--states=").split(","))
		elif arg.begins_with("--baseline="):
			boss_script = load(arg.trim_prefix("--baseline="))
			if boss_script == null:
				audit_failed = true
				quit(1)
				return
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT)) != OK:
		audit_failed = true
		quit(1)
		return
	preview = OS.get_cmdline_user_args().has("--from-master")
	if preview:
		var sheet := Image.load_from_file(SOURCE)
		if sheet == null or sheet.get_size() != Vector2i(2172,724):
			audit_failed = true
			quit(1)
			return
		var ship := sheet.get_region(Rect2i(75,16,2019,454))
		# Cover the illustrated gun with adjacent hull material, then draw the live pivot.
		ship.blit_rect(ship,Rect2i(1387,353,195,78),Vector2i(1583,353))
		ship.fill_rect(Rect2i(1583,428,195,26),Color.TRANSPARENT)
		hull = ImageTexture.create_from_image(ship)
		for rect in [Rect2i(326,526,176,156),Rect2i(258,574,92,106),
			Rect2i(889,523,123,174),Rect2i(801,571,91,109),
			Rect2i(1399,524,140,155),Rect2i(1305,566,94,113)]:
			var shiplet := sheet.get_region(rect)
			shiplet.rotate_90(COUNTERCLOCKWISE)
			shiplet = shiplet.get_region(shiplet.get_used_rect())
			fighters.append(ImageTexture.create_from_image(shiplet))

func _setup(which: String) -> void:
	seed(184)
	main.start_stage(4,MasterCarrier if preview else boss_script)
	main.world.close()
	main.hud.clear_banner()
	main.hud.flash_a = 0.0
	var p := Vector2(260,-1870)
	var boss = main.boss
	if preview:
		boss.hull = hull
		boss.fighters = fighters
	boss.next_t = 999.0
	match which:
		"cannon","cannon-fire":
			p = Vector2(820,-2170)
		"squad":
			p = Vector2(100,-1570)
		"split-flight", "split", "core":
			p = Vector2(230,-2080)
	main.player.reset(p,false)
	for frame in 120:
		boss.step(1.0/60.0,p)
	match which:
		"cannon","cannon-fire":
			boss.start_attack(boss.CarrierCannon.new())
		"squad":
			boss.start_attack(boss.SquadGun.new(0,"fan"))
		"fling":
			boss.damage_part(0,999)
		"split-flight","split","core":
			for i in boss.part_count():
				boss.damage_part(i,999)
	var frames := {"core":240,"split":90,"split-flight":72,"cannon-fire":148,"fling":28}
	for frame in int(frames.get(which,48)):
		boss.step(1.0/60.0,p)
	for frame in 120:
		main._update_camera(1.0/60.0)
	if which == "wide":
		main.cam.position = Vector2(0,-2390)
		main.cam.zoom = Vector2.ONE*0.34
	main.cam.force_update_scroll()
	main.bg.cam = main.cam.position
	main.hud.step(1.0/60.0)
	main.hud.queue_redraw()
	main.player.queue_redraw()
	boss.queue_redraw()

func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var path := OUTPUT+"%s-%s.png" % [audit_tag,which]
	var error := root.get_texture().get_image().save_png(path)
	audit_failed = audit_failed or error != OK
	print("CARRIER MASTER ",path," zoom=",main.cam.zoom," result=",error)
