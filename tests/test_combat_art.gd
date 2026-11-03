extends SceneTree
## 실제 PNG와 반환형·고리의 정보 보존 및 애니메이션 수명 검증.
const Art := preload("res://scripts/combat_art.gd")
const Fx := preload("res://scripts/fx.gd")
const Sprites := preload("res://scripts/sprites.gd")
var fails := 0
var checks := 0

func _initialize() -> void:
	Art.warm()
	check(Art.cache.size() == 54, "54 runtime textures cached")
	for name in Art.cache:
		var img: Image = Art.tex(name).get_image()
		check(img.get_used_rect().has_area(), name + " nonempty")
		var binary := true
		for y in img.get_height():
			for x in img.get_width():
				var a := img.get_pixel(x, y).a
				if a != 0.0 and a != 1.0: binary = false
		check(binary, name + " crisp alpha")
	for i in 5:
		var enemy := Art.tex(Art.NAMES[i]).get_image()
		var friendly := Art.tex(Art.NAMES[i + 5]).get_image()
		var e := enemy.get_pixel(16, 16)
		var f := friendly.get_pixel(16, 16)
		check(e.r > 0.9 and e.g > 0.9 and e.b > 0.8, "enemy white core")
		check(f.r > 0.8 and f.g > 0.9 and f.b > 0.9, "friendly white core")
		var gold := 0
		var cyan := 0
		for y in 32:
			for x in 32:
				var ec := enemy.get_pixel(x, y)
				var fc := friendly.get_pixel(x, y)
				if ec.a > 0.0 and ec.r > ec.b + 0.25: gold += 1
				if fc.a > 0.0 and fc.b > fc.r + 0.25: cyan += 1
		check(gold > 10 and cyan > 10, "hostility palette " + str(i))
	var small := Art.tex("small").get_image()
	check(small.get_pixel(8, 8).a == 0 and small.get_pixel(23, 23).a == 0, "four-point star diagonal gaps")
	for kind in range(1, 4):
		var count := 11 if kind == 1 else 9
		check(Sprites.explosion_frames(kind) == count, "animation frame count")
		for frame in count:
			var img := Sprites.explosion(kind, frame).get_image()
			check(img.get_size() == Vector2i(48, 48), "fixed frame cell")
			if kind > 1: check(img.get_pixel(24, 24).a == 0.0, "ring center clear")
		check(Sprites.explosion(kind, -4) == Sprites.explosion(kind, 0), "first frame clamp")
		check(Sprites.explosion(kind, 99) == Sprites.explosion(kind, count - 1), "last frame clamp")
	var fx := Fx.new()
	fx.sprite(Vector2.ZERO, 3, 100, 0.3, true, Color.WHITE, 0.1)
	fx.mark("impact", Vector2.ZERO, 50, 0.2)
	fx.absorb(PackedVector2Array([Vector2(100, 0)]), Vector2.ZERO)
	fx.step(0.05)
	check(float(fx.sprites[0]["life"]) == 0.3, "delayed animation does not tick")
	for i in 20: fx.step(0.05)
	check(fx.sprites.is_empty() and fx.marks.is_empty() and fx.absorbs.is_empty(), "all effects expire")
	fx.free()
	if OS.get_cmdline_user_args().has("--packaged"):
		check(not ResourceLoader.exists("res://art/SpaceRage/SpaceRage/Explosions/explosion_1_01.png"), "legacy pack excluded")
		check(not FileAccess.file_exists("res://art/source/combat/combat-source.png"), "source excluded")
	print("COMBAT ART checked ", checks, " FAILS ", fails)
	quit(0 if fails == 0 else 1)

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  ", label)
