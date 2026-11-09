extends SceneTree
## 갱도 에셋과 전환 격리를 실제 무대 진입 경로에서 확인한다.
const Art := preload("res://scripts/kraken_stage_art.gd")
const Loc := preload("res://scripts/loc.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	Loc.persist = false
	call_deferred("_run")


func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	main.profile.persist = false
	main.tutorial.enabled = false
	main.tele.enabled = false
	for stage in [0, 1, 2, 3, 2, 0]:
		main.start_stage(stage)
		_check(main.bg.kraken == (stage == 2) and main.lava.kraken == (stage == 2), "theme isolated at stage " + str(stage))
		_check(main.bg.orbit == (stage == 3) and main.bg.observer == (stage == 0) and main.bg.fortress == (stage == 1), "neighbor theme restored")
	_check(Art.textures.size() == 6, "six stage textures cached")
	for name in Art.NAMES:
		var image := Art.textures[name].get_image()
		var used := image.get_used_rect()
		_check(used.has_area() and used.position.x >= 4 and used.position.y >= 4
			and used.end.x <= image.get_width() - 4 and used.end.y <= image.get_height() - 4, "complete crop and gutter " + name)
		_check(image.detect_alpha() == Image.ALPHA_BIT, "binary alpha " + name)
		var brightest := 0.0
		for y in range(used.position.y, used.end.y):
			for x in range(used.position.x, used.end.x):
				var color := image.get_pixel(x, y)
				if color.a == 1.0:
					brightest = maxf(brightest, color.get_luminance())
		_check(brightest < (0.75 if name == "platform" else 0.36), "role-specific brightness " + name)
	main.free()
	if OS.get_cmdline_user_args().has("--packaged"):
		_check(not FileAccess.file_exists("res://art/source/kraken_stage/shaft-parts-v1.png"), "production source excluded")
		_check(not ResourceLoader.exists("res://tools/art/export_kraken_stage.gd"), "production tool excluded")
	print("KRAKEN STAGE checked ", checks, " FAILS ", failures)
	quit(0 if failures == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL  ", label)
