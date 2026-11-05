extends SceneTree
## 아군 에셋의 누락·클리핑·상태 전환·프레임 정렬을 점검한다. 게임 진행을 실행하지 않는다.
const Sprites := preload("res://scripts/sprites.gd")
var fails := 0
var checked := 0


func _initialize() -> void:
	Sprites.warm_player()
	for i in 5:
		var bank := (i - 2) * 0.5
		var idle := Sprites.ship("b", bank).get_image()
		var attack := Sprites.ship("r", bank).get_image()
		_check(idle.get_size() == Vector2i(64, 64) and attack.get_size() == idle.get_size(), "64px cell")
		_check(idle.get_used_rect() == attack.get_used_rect(), "state bounds")
		_check(idle.get_used_rect().position.y == 12 and idle.get_used_rect().size.y == 40, "bank alignment")
		var inner := Sprites.outline(bank, false).get_image()
		var outer := Sprites.outline(bank, true).get_image()
		_check(inner.get_size() == Vector2i(64, 64), "outline cell")
		_check(inner.get_used_rect().encloses(idle.get_used_rect()), "inner outline covers ship")
		_check(outer.get_used_rect().encloses(inner.get_used_rect()), "outer outline covers inner")
		var diff := 0
		for y in 64:
			for x in 64:
				_check(idle.get_pixel(x, y).a == attack.get_pixel(x, y).a, "state silhouette")
				if idle.get_pixel(x, y) != attack.get_pixel(x, y):
					diff += 1
		_check(diff > 0 and diff <= 64, "small energy panels")
		for severe in [false, true]:
			var overlay := Sprites.damage(bank, severe).get_image()
			var count := 0
			for y in 64:
				for x in 64:
					if overlay.get_pixel(x, y).a > 0.0:
						count += 1
						_check(idle.get_pixel(x, y).a == 1.0, "damage clips to hull")
			_check(count > 0, "damage not empty")
	var previous := 0
	for strength in 3:
		var min_height := 999
		for f in 4:
			var image := Sprites.flame(strength, f).get_image()
			_check(image.get_size() == Vector2i(16, 48), "flame cell")
			var rect := image.get_used_rect()
			_check(rect.position.y == 1, "flame root")
			min_height = mini(min_height, rect.size.y)
		_check(min_height > previous, "thrust tiers")
		previous = min_height
	for name in Sprites.PLAYER_EFFECTS:
		var image := Sprites.player_tex(name).get_image()
		_check(image.get_used_rect().size != Vector2i.ZERO, "effect " + name)
	for f in 4:
		var image := Sprites.player_tex("wingman_%d" % f).get_image()
		_check(image.get_size() == Vector2i(24, 24), "wingman cell")
		_check(image.get_used_rect().size != Vector2i.ZERO, "wingman visible")
	if OS.get_cmdline_user_args().has("--packaged"):
		_check(ProjectSettings.get_setting("application/config/version", "") == "0.159", "package project settings")
		_check(ProjectSettings.get_setting("application/config/name", "") == "Parry Pierce (prototype)", "package save name")
		var scene: PackedScene = load("res://main.tscn")
		var game := scene.instantiate()
		_check(game != null, "package main scene compiles")
		game.free()
		_check(not FileAccess.file_exists("res://art/source/player/exhaust-source.png"), "source excluded")
		_check(not FileAccess.file_exists("res://tools/art/export_player_fx.gd"), "tool excluded")
		_check(not ResourceLoader.exists("res://logs/player_baseline.gd"), "benchmark fixture excluded")
		_check(not ResourceLoader.exists("res://docs/art/player-v0131-combat.png"), "review excluded")
	print("PLAYER ART checked ", checked, " FAILS ", fails)
	quit(0 if fails == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		fails += 1
		if fails < 8:
			print("FAIL ", label)
