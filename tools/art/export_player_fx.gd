extends SceneTree
## 이미지 생성 원본을 게임용 셀로 분리·정규화하는 오프라인 도구.

const BASE := "res://art/source/player/"
const OUT := "res://art/original/player/"
const FX_NAMES := ["shield", "parry", "flash", "spark", "aura", "hook", "charge", "tail", "crack_low", "crack_high", "smoke_0", "smoke_1"]
const WARM := [Color("d45b18"), Color("f68d20"), Color("ffd044"), Color("fff4c2")]
const GRAY := [Color("666b70"), Color("959b9d"), Color("c9cfcf"), Color("f4ffff")]
const CRACK := [Color("172b3a"), Color("6e4529"), Color("d8862b"), Color("ffd076")]
const FX_REGIONS := [Rect2i(50, 60, 300, 300), Rect2i(402, 60, 300, 300),
	Rect2i(790, 95, 235, 235), Rect2i(1160, 100, 220, 240),
	Rect2i(65, 430, 280, 260), Rect2i(465, 440, 200, 260),
	Rect2i(780, 430, 270, 285), Rect2i(1200, 370, 160, 335),
	Rect2i(140, 730, 120, 305), Rect2i(445, 730, 220, 320),
	Rect2i(800, 800, 210, 190), Rect2i(1150, 780, 270, 230)]
var count := 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var flame := Image.load_from_file(BASE + "exhaust-source.png")
	print("SOURCE flame ", flame.get_size())
	# 원본의 행은 생성 도구가 서로 다른 높이로 배치했다. 실제 경계로 분리한다.
	var rows := [Vector2i(20, 245), Vector2i(250, 520), Vector2i(525, 1000)]
	var columns := [Vector2i(20, 410), Vector2i(415, 765), Vector2i(770, 1120), Vector2i(1125, 1515)]
	for strength in 3:
		for f in 4:
			var crop := flame.get_region(Rect2i(columns[f].x, rows[strength].x,
				columns[f].y - columns[f].x, rows[strength].y - rows[strength].x))
			var clean := _clean(crop, WARM, 0.9)
			var used := clean.get_used_rect()
			var result := Image.create(16, 48, false, Image.FORMAT_RGBA8)
			var shape := clean.get_region(used)
			# 4프레임의 끝 차이를 남기고 루트는 동일 위치에 둔다.
			var h: int = [10, 21, 39][strength] + [0, 1, -1, 0][f]
			shape.resize(10, h, Image.INTERPOLATE_NEAREST)
			result.blit_rect(shape, Rect2i(Vector2i.ZERO, shape.get_size()), Vector2i(3, 1))
			_save(result, "exhaust_%d_%d" % [strength, f])
	var effects := Image.load_from_file(BASE + "effects-source.png")
	print("SOURCE effects ", effects.get_size())
	for i in FX_NAMES.size():
		var crop := effects.get_region(FX_REGIONS[i])
		var palette := CRACK if i in [8, 9] else GRAY
		var clean := _clean(crop, palette, 0.88)
		clean.resize(48, 48, Image.INTERPOLATE_NEAREST)
		if i == 0:
			clean = _clean(Image.load_from_file(BASE + "shield-source.png").get_region(Rect2i(145, 145, 970, 970)), [Color("85dbe8"), Color("e8ffff")], 0.9)
			clean.resize(48, 48, Image.INTERPOLATE_NEAREST)
		# 고리는 가운데를 비워 시야를 보장하고 외부의 잡음은 제거한다.
		for y in 48:
			for x in 48:
				var d := Vector2(x - 23.5, y - 23.5).length()
				if i in [0, 1, 4, 6] and (d > 23.5 or (i != 0 and d < 17.0)):
					clean.set_pixel(x, y, Color.TRANSPARENT)
		if i in [8, 9]:
			# 균열은 선체 위에 놓일 좁은 중앙 오버레이다.
			var line := clean.get_region(clean.get_used_rect())
			line.resize(12, 32, Image.INTERPOLATE_NEAREST)
			clean = Image.create(64, 64, false, Image.FORMAT_RGBA8)
			clean.blit_rect(line, Rect2i(Vector2i.ZERO, line.get_size()), Vector2i(26, 15))
		_save(clean, FX_NAMES[i])
	var wing := Image.load_from_file(BASE + "wingman-source.png")
	print("SOURCE wingman ", wing.get_size())
	for f in 4:
		var cell := Vector2i(wing.get_width() / 4, wing.get_height())
		var clean := _clean(wing.get_region(Rect2i(Vector2i(f * cell.x, 0), cell)),
			[Color("172b3a"), Color("315b68"), Color("588b91"), Color("b6b49c"), Color("f1deba"), Color("fff0ce"), Color("48cdd2"), Color("d5ffff"), Color("f9b540")], 0.88)
		var shape := clean.get_region(clean.get_used_rect())
		shape.resize(20, 18, Image.INTERPOLATE_NEAREST)
		var result := Image.create(24, 24, false, Image.FORMAT_RGBA8)
		result.blit_rect(shape, Rect2i(Vector2i.ZERO, shape.get_size()), Vector2i(2, 3))
		_save(result, "wingman_%d" % f)
	# 실제 기체의 투명 영역에 균열이 삐져나오지 않게 포즈별로 한 번만 마스킹한다.
	for bank in ["l2", "l1", "m", "r1", "r2"]:
		var hull := Image.load_from_file(OUT + "player_b_idle_" + bank + ".png")
		for level in ["low", "high"]:
			var crack := Image.load_from_file(OUT + "crack_" + level + ".png")
			for y in 64:
				for x in 64:
					if hull.get_pixel(x, y).a == 0.0:
						crack.set_pixel(x, y, Color.TRANSPARENT)
			_save(crack, "crack_" + level + "_" + bank)
	print("PLAYER FX EXPORTED ", count)
	quit()


func _clean(source: Image, palette: Array, threshold: float) -> Image:
	var result := Image.create(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8)
	for y in source.get_height():
		for x in source.get_width():
			var c := source.get_pixel(x, y)
			if c.a < threshold:
				continue
			var best: Color = palette[0]
			var dist := INF
			for p: Color in palette:
				var d := Vector3(c.r - p.r, c.g - p.g, c.b - p.b).length_squared()
				if d < dist:
					dist = d
					best = p
			result.set_pixel(x, y, best)
	return result


func _save(image: Image, name: String) -> void:
	if image.is_empty() or image.get_used_rect().size == Vector2i.ZERO or image.save_png(OUT + name + ".png") != OK:
		push_error("에셋 저장 실패: " + name)
		quit(1)
	count += 1
