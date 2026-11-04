extends SceneTree
## 실제 PNG와 반환형·고리의 정보 보존 및 애니메이션 수명 검증.
const Art := preload("res://scripts/combat_art.gd")
const Fx := preload("res://scripts/fx.gd")
const Sprites := preload("res://scripts/sprites.gd")
const Shots := preload("res://scripts/projectiles.gd")
const Effects := preload("res://scripts/effect_art.gd")
var fails := 0
var checks := 0

func _initialize() -> void:
	Art.warm()
	check(Art.cache.size() == 33 and Effects.cache.size() == 52, "85 shared textures cached without legacy explosions")
	for name in Art.cache:
		var img: Image = Art.tex(name).get_image()
		check(img.get_used_rect().has_area(), name + " nonempty")
		var binary := true
		for y in img.get_height():
			for x in img.get_width():
				var a := img.get_pixel(x, y).a
				if a != 0.0 and a != 1.0: binary = false
		check(binary, name + " crisp alpha")
	for family in Effects.FAMILIES:
		var last: Image
		for frame in Effects.FAMILIES[family]:
			var img := Effects.texture(family,frame).get_image()
			check(img.get_size() == Vector2i(64,64),family+" fixed registered cell")
			var used := img.get_used_rect()
			check(used.has_area() and used.size.x < 63 and used.size.y < 63,family+" empty gutters")
			var binary := true
			var area := 0
			for y in 64:
				for x in 64:
					var a := img.get_pixel(x,y).a
					if a != 0.0 and a != 1.0: binary = false
					if a > 0: area += 1
			check(binary and area < 2400,family+" sharp alpha, no glow-filled cell")
			if last: check(img.get_data() != last.get_data(),family+" successive frames differ")
			last = img
		check(Effects.texture(family,-1)==Effects.texture(family,0),family+" first clamp")
		check(Effects.texture(family,99)==Effects.texture(family,Effects.FAMILIES[family]-1),family+" last clamp")
	for family in ["charge","shock","sync"]:
		for frame in Effects.FAMILIES[family]:
			check(Effects.texture(family,frame).get_image().get_pixel(32,32).a==0,family+" center stays clear")
	check(Effects.frame_at(0.0,4)==0 and Effects.frame_at(0.2,4)==1 and Effects.frame_at(0.6,4)==2 and Effects.frame_at(1.0,4)==3,"contact to breakup timing")
	var radii := [6.5,12.5,21.5,26.5,26.5,26.5]
	var ring_widths := [2.5,4.5,6.5,5.0,3.0,2.0]
	for frame in 6:
		var orange := Effects.texture("shock",frame).get_image()
		var cyan := Effects.texture("sync",frame).get_image()
		var radial := true
		var symmetric := true
		var colors_match := true
		for y in 64:
			for x in 64:
				var alpha := orange.get_pixel(x,y).a
				if alpha != cyan.get_pixel(x,y).a: colors_match = false
				if alpha > 0:
					var radius := Vector2(x-31.5,y-31.5).length()
					if radius > radii[frame] or radius < radii[frame]-ring_widths[frame]: radial = false
				if frame < 3 and (alpha != orange.get_pixel(63-x,y).a or alpha != orange.get_pixel(x,63-y).a or alpha != orange.get_pixel(y,x).a): symmetric = false
		check(radial,"ring pixels stay on common circular band "+str(frame))
		check(symmetric,"whole ring has equal horizontal/vertical curvature "+str(frame))
		check(colors_match,"orange/cyan rings share geometry "+str(frame))
	var cyan_fire := Effects.texture("fire_cyan",2).get_image()
	var cyan_pixels := 0
	for y in 64:
		for x in 64:
			var c := cyan_fire.get_pixel(x,y)
			if c.a > 0 and c.b > c.r+0.15: cyan_pixels += 1
	check(cyan_pixels > 100,"sync fire uses real cyan palette instead of green tint")
	for frame in 11:
		var warm_fire := Effects.explosion(1,frame).get_image()
		var cool_fire := Effects.explosion(1,frame,true).get_image()
		var same := true
		for y in 64:
			for x in 64:
				if warm_fire.get_pixel(x,y).a != cool_fire.get_pixel(x,y).a: same = false
		check(same,"cyan fire keeps silhouette and animation phase "+str(frame))
	for i in 5:
		var enemy := Art.projectile(i, false).get_image()
		var friendly := Art.projectile(i, true).get_image()
		var e := enemy.get_pixel(22 if i == Shots.Kind.HOMING else 16, 16)
		var f := friendly.get_pixel(22 if i == Shots.Kind.HOMING else 16, 16)
		check(e.r > 0.9 and e.g > 0.6 and (i == Shots.Kind.HOMING or e.b > 0.8), "enemy bright core")
		check(f.r > (0.4 if i == Shots.Kind.HOMING else 0.8) and f.g > 0.9 and f.b > 0.9, "friendly bright core")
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
	for name in ["bolt","small","homing_round"]:
		for prefix in ["","return_"]:
			var original := Art.tex(prefix+name).get_image()
			var outlined := Art.tex(prefix+name+"_contrast").get_image()
			var intact := true
			for y in 32:
				for x in 32:
					if original.get_pixel(x,y).a > 0 and original.get_pixel(x,y) != outlined.get_pixel(x,y): intact = false
			check(intact and outlined.get_used_rect().size.x > original.get_used_rect().size.x,"contrast edge preserves original projectile colors "+prefix+name)
	var widths: Array[float] = []
	for k in [Shots.Kind.SMALL, Shots.Kind.BOLT, Shots.Kind.HOMING, Shots.Kind.SHELL]:
		var img := Art.projectile(k, false).get_image()
		widths.append(img.get_used_rect().size.x / 32.0 * Shots.DRAW_SIZES[k].x)
	check(widths[1] > widths[0] * 1.5 and widths[2] > widths[1] and widths[3] > widths[2], "visible size hierarchy")
	check(Art.projectile(Shots.Kind.BOLT, false) == Art.projectile(Shots.Kind.LAVA, false), "one main projectile family")
	var a := Art.tex("homing_round").get_image()
	var b := Art.tex("return_homing_round").get_image()
	check(a.get_used_rect().size == Vector2i(28, 28), "round homing proportions")
	check(a.get_pixel(2, 2).a == 0 and a.get_pixel(29, 29).a == 0, "round homing corners clear")
	var same_alpha := true
	for y in 32:
		for x in 32:
			if a.get_pixel(x, y).a != b.get_pixel(x, y).a: same_alpha = false
	check(same_alpha, "return homing silhouette")
	var shots := Shots.new()
	shots.spawn(Vector2(100, -500), Vector2.RIGHT * 200, 0.01)
	shots.spawn(Vector2(0, -500), Vector2.RIGHT * 200, 4, 0.5, 0, Shots.Kind.HOMING)
	shots.step(0.02, Vector2(0, -1000), Vector2(0, -900))
	check(shots.size() == 1 and shots.wake.size() == 1, "wake compaction after earlier shot expires")
	check(shots.wake[0][0] == Vector2(0, -500), "wake keeps actual spawn position")
	var visited := PackedVector2Array([Vector2(0, -500), shots.pos[0]])
	for frame in 120:
		shots.step(1.0 / 60.0, Vector2(150, -1000), Vector2(0, -900))
		visited.append(shots.pos[0])
	var follows_path := true
	for p in shots.wake[0]:
		if not visited.has(p): follows_path = false
	check(follows_path and shots.wake[0].size() > 2 and shots.wake[0].size() <= Shots.WAKE_POINTS, "bounded wake contains only visited positions")
	shots.spawn(Vector2(500, -500), Vector2.LEFT * 200, 4, 0.5, 0, Shots.Kind.HOMING)
	shots.step(0.05, Vector2(0, -1000), Vector2(0, -900))
	var second_history := shots.wake[1].duplicate()
	shots.reflect_one(0, Vector2(-100, -500))
	check(shots.wake[0] == PackedVector2Array([shots.pos[0]]), "reflection wake resets at current position")
	check(shots.wake[1] == second_history, "reflection preserves other shot history")
	shots.step(0.02, Vector2(0, -1000), Vector2(-100, -500))
	check(shots.wake[0].size() == 2, "reflected shot records new path")
	var kept_history := shots.wake[1].duplicate()
	shots.remove(0)
	check(shots.wake.size() == 1 and shots.wake[0] == kept_history, "wake removal preserves next shot")
	shots.remove(0)
	check(shots.wake.is_empty(), "wake removal")
	shots.spawn(Vector2(0, -500), Vector2.RIGHT * 200, 4, 0.4, 0, Shots.Kind.HOMING)
	shots.reflect_one(0, Vector2(1000, -1000))
	for frame in 30: shots.step(1.0 / 60.0, Vector2.ZERO, Vector2(1000, -1000))
	var wake_length := 0.0
	for j in range(1, shots.wake[0].size()): wake_length += shots.wake[0][j - 1].distance_to(shots.wake[0][j])
	check(wake_length <= Shots.WAKE_LENGTH and shots.wake[0].size() > 1, "fast reflected trail stays short")
	shots.clear()
	shots.spawn(Vector2.ZERO, Vector2.RIGHT, 4)
	check(shots.wake[0].is_empty(), "ordinary shots do not store positions")
	shots.clear()
	check(shots.wake.is_empty(), "wake clear")
	for kind in range(1, 4):
		var count := 11 if kind == 1 else 9
		check(Sprites.explosion_frames(kind) == count, "animation frame count")
		for frame in count:
			var img := Sprites.explosion(kind, frame).get_image()
			check(img.get_size() == Vector2i(64, 64), "fixed frame cell")
			if kind > 1: check(img.get_pixel(32, 32).a == 0.0, "ring center clear")
		check(Sprites.explosion(kind, -4) == Sprites.explosion(kind, 0), "first frame clamp")
		check(Sprites.explosion(kind, 99) == Sprites.explosion(kind, count - 1), "last frame clamp")
	var fx := Fx.new()
	seed(145)
	fx.rays_burst(Vector2.ZERO,18,Color.WHITE,400)
	var next_after_rays := randf()
	seed(145)
	fx.shards_burst(Vector2.ZERO,18,Color.WHITE,400)
	check(randf()==next_after_rays,"shards replacement preserves gameplay RNG stream")
	check(fx.parts.size()==18 and fx.parts[0].get("debris",false) and fx.parts[0]["grav"]>0,"destruction uses falling metal shards")
	fx.clear()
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
		check(not FileAccess.file_exists("res://art/source/combat/homing-round-source.png"), "round source excluded")
		check(not FileAccess.file_exists("res://art/source/effects/impact-source.png"), "effect source excluded")
	print("COMBAT ART checked ", checks, " FAILS ", fails)
	quit(0 if fails == 0 else 1)

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  ", label)
