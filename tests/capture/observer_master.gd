extends "res://tests/capture/observer_audit.gd"
## 실제 플레이어 카메라에서 기존 조립과 마스터 파츠 조립을 비교한다.
const Art := preload("res://scripts/observer_art.gd")
const DERIVED := "res://art/source/observer/master-v3-derived/"
const CAPTURE_DIR := "res://logs/observer-master/"
const CLOSE_UP := ["combat", "swing", "homing-pair", "rings-pair", "dense-plain", "sleep", "awake"]
const SHOULDER_ATTACKS := ["sniper-left", "sniper-right"]
const CASES := ["combat", "look-left", "look-right", "damaged", "platform", "swing",
	"stuck-close", "broken", "sleep", "awake", "homing-pair", "rings-pair", "dense-plain",
	"sniper-left", "sniper-right"]
var master_preview := false

func _initialize() -> void:
	super._initialize()
	var args := Array(OS.get_cmdline_user_args())
	if not args.any(func(arg: String) -> bool: return arg.begins_with("--states=")):
		cases.assign(CASES)
	master_preview = OS.get_cmdline_user_args().has("--from-master")
	audit_tag = "master" if master_preview else "base"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CAPTURE_DIR)) != OK:
		push_error("Could not create " + CAPTURE_DIR)
		quit(1)

func _setup(which: String) -> void:
	super._setup("awake" if which in SHOULDER_ATTACKS else which)
	if which in CLOSE_UP:
		main.player.position = Vector2(350, -2070)
	elif which == "damaged":
		main.player.position = Vector2(-610, -1450)
	elif which in SHOULDER_ATTACKS:
		var side := SHOULDER_ATTACKS.find(which)
		main.player.position = Vector2(-480.0 if side == 0 else 480.0, -2000.0)
		var boss = main.boss
		var snipe = boss.Snipe.new(side)
		boss.start_attack(snipe)
		snipe.start(main.player.position)
		for frame in 77:
			boss.step(1.0 / 60.0, main.player.position)
	main.player.vel = Vector2.ZERO
	for frame in 120:
		main._update_camera(1.0 / 60.0)
	main.cam.force_update_scroll()
	main.player.queue_redraw()
	if master_preview and state == 0:
		for file in DirAccess.get_files_at(DERIVED):
			if not file.ends_with(".png"):
				continue
			var name := file.trim_suffix(".png")
			var part := Image.load_from_file(DERIVED + file)
			if part == null or not Art.cache.has(name):
				push_error("Invalid master preview part " + name)
				audit_failed = true
				continue
			Art.cache[name] = ImageTexture.create_from_image(part)
			Art.bounds[name] = Rect2(part.get_used_rect())
	main.boss.queue_redraw()

func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(CAPTURE_DIR + "assembly-%s-%s.png" % [audit_tag, which])
	audit_failed = audit_failed or err != OK
	print("OBSERVER ASSEMBLY ", audit_tag, " ", which, " ", err)
