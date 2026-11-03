extends SceneTree
## 생성 원본을 고정 셀·제한 팔레트·이진 알파로 정리한다. 런타임에서는 실행하지 않는다.
const SOURCE := "res://art/source/combat/"
const OUT := "res://art/original/combat/"
const NAMES := ["bolt", "lava", "small", "homing", "shell", "return_bolt", "return_lava", "return_small", "return_homing", "return_shell", "beam", "beam_end", "beam_cross", "warning", "corner", "impact", "deflect", "debris", "smoke", "energy"]
const PALETTE := ["172b3a", "344f60", "63858a", "adc6c0", "f1deba", "fff8d8", "ffffff", "a7491e", "ed7625", "ffad24", "ffda52", "19607a", "24bed4", "83f0ed", "d6ffff", "542468", "a440da", "e9b4ff", "d92b43", "ff5a62", "657183"]

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var src := Image.load_from_file(SOURCE + "combat-source.png")
	print("COMBAT SOURCE ", src.get_size())
	# 생성 시트의 실제 경계로 자른 뒤 각 형태의 사용 영역을 정규화한다.
	var xs := [0, 295, 565, 830, 1105, src.get_width()]
	var ys := [0, 300, 578, 838, src.get_height()]
	for i in NAMES.size():
		var col := i % 5
		var row := i / 5
		var crop := _clean(src.get_region(Rect2i(xs[col], ys[row], xs[col + 1] - xs[col], ys[row + 1] - ys[row])))
		var shape := crop.get_region(crop.get_used_rect())
		var result := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		var extent := 30 if i in [10, 11, 12] else (24 if i % 5 == 2 and i < 10 else 28)
		var ratio := extent / float(maxi(shape.get_width(), shape.get_height()))
		shape.resize(maxi(1, roundi(shape.get_width() * ratio)), maxi(1, roundi(shape.get_height() * ratio)), Image.INTERPOLATE_NEAREST)
		result.blit_rect(shape, Rect2i(Vector2i.ZERO, shape.get_size()), (Vector2i(32, 32) - shape.get_size()) / 2)
		if i == 10:
			# 가변 길이 띠는 양 끝을 맞춰 이음새를 없앤다.
			result = shape
			result.resize(16, 16, Image.INTERPOLATE_NEAREST)
		_save(result, NAMES[i])
		if i in [13, 19]:
			var variant: Image = result.duplicate()
			for y in variant.get_height():
				for x in variant.get_width():
					var c := variant.get_pixel(x, y)
					if c.a == 0.0: continue
					if i == 13 and c.r > c.g * 1.5:
						variant.set_pixel(x, y, Color("a440da"))
					elif i == 19:
						var v := maxf(c.r, maxf(c.g, c.b))
						variant.set_pixel(x, y, Color(v, v, v))
			_save(variant, "warning_purple" if i == 13 else "energy_neutral")
	var overlays := Image.load_from_file(SOURCE + "overlays-source.png")
	for i in 3:
		var cell := Vector2i(overlays.get_width() / 3, overlays.get_height())
		var clean := _clean(overlays.get_region(Rect2i(Vector2i(cell.x * i, 0), cell)))
		clean = clean.get_region(clean.get_used_rect())
		clean.resize(48, 48, Image.INTERPOLATE_NEAREST)
		if i == 2:
			for y in 48:
				for x in 48:
					if Vector2(x - 23.5, y - 23.5).length() < 15:
						clean.set_pixel(x, y, Color.TRANSPARENT)
		_save(clean, ["crack_low", "crack_high", "muzzle"][i])
	var explosions := Image.load_from_file(SOURCE + "explosions-source.png")
	print("EXPLOSION SOURCE ", explosions.get_size())
	var centers := [140, 370, 610]
	for kind in range(1, 4):
		var count := 11 if kind == 1 else 9
		for f in count:
			var x0 := roundi(f * explosions.get_width() / 11.0)
			var x1 := roundi((f + 1) * explosions.get_width() / 11.0)
			var clean := _clean(explosions.get_region(Rect2i(x0, centers[kind - 1] - (x1 - x0) / 2, x1 - x0, x1 - x0)))
			clean.resize(48, 48, Image.INTERPOLATE_NEAREST)
			# 링 중심을 비운다. 후반 프레임의 끊어진 호와 불씨는 남긴다.
			if kind > 1:
				var radius: float = [5.0, 9.0, 14.0, 18.0, 23.0, 23.0, 23.0, 23.0, 23.0][f]
				for y in 48:
					for x in 48:
						var d := Vector2(x - 23.5, y - 23.5).length()
						if d < maxf(0, radius - 5):
							clean.set_pixel(x, y, Color.TRANSPARENT)
			_save(clean, "explosion_%d_%02d" % [kind, f])
	print("COMBAT EXPORTED 54 PNG")
	quit()

func _clean(src: Image) -> Image:
	var out := Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	for y in src.get_height():
		for x in src.get_width():
			var c := src.get_pixel(x, y)
			if c.a < 0.93: continue
			var best := Color(PALETTE[0])
			var dist := INF
			for hex in PALETTE:
				var p := Color(hex)
				var d := Vector3(c.r - p.r, c.g - p.g, c.b - p.b).length_squared()
				if d < dist:
					dist = d
					best = p
			out.set_pixel(x, y, best)
	return out

func _save(img: Image, name: String) -> void:
	assert(img.save_png(OUT + name + ".png") == OK)
