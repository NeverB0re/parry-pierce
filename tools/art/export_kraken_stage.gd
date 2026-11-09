extends SceneTree
## 정비 갱도 원본에서 여섯 부품을 분리한다. 오프라인 제작 도구다.
const OUT := "res://art/original/kraken_stage/"
const NAMES := ["recess", "bridge", "rib", "wall", "ceiling", "platform"]
const SIZES := [Vector2i(384, 384), Vector2i(384, 80), Vector2i(112, 384),
	Vector2i(132, 384), Vector2i(384, 84), Vector2i(192, 46)]
const SHAFT := ["17232d", "1d2b35", "25343e", "2c3c47", "34444f", "3c4d57"]
const STEEL := ["111b24", "18252f", "20303b", "293a46", "3e352f", "594436"]
const PLATFORM := ["0e1820", "182731", "263943", "384b56", "586865", "8a9082", "adb19e"]


func _initialize() -> void:
	var path := ProjectSettings.globalize_path("res://art/source/kraken_stage/shaft-parts-v1.png")
	var source := Image.load_from_file(path)
	if source == null or source.get_size() != Vector2i(1536, 1024):
		push_error("Unexpected Kraken shaft source dimensions")
		quit(1)
		return
	var frames := {}
	for i in NAMES.size():
		var start := Vector2i((i % 3) * 512 + 8, (i / 3) * 512 + 8)
		var image := source.get_region(Rect2i(start, Vector2i(496, 496)))
		var palette := SHAFT if i < 3 else (PLATFORM if i == 5 else STEEL)
		_prepare(image, palette)
		var used := image.get_used_rect()
		if not used.has_area():
			push_error("Empty Kraken shaft cell: " + NAMES[i])
			quit(1)
			return
		image = image.get_region(used)
		var cell: Vector2i = SIZES[i]
		var fit := minf(float(cell.x - 8) / used.size.x, float(cell.y - 8) / used.size.y)
		var size := Vector2i(Vector2(used.size) * fit)
		image.resize(size.x, size.y, Image.INTERPOLATE_NEAREST)
		_quiet_planes(image)
		var output := Image.create(cell.x, cell.y, false, Image.FORMAT_RGBA8)
		output.blit_rect(image, Rect2i(Vector2i.ZERO, size), (cell - size) / 2)
		if output.save_png(OUT + NAMES[i] + ".png") != OK:
			quit(1)
			return
		var bounds := output.get_used_rect()
		frames[NAMES[i]] = {"cell": [cell.x, cell.y],
			"used": [bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y]}
	var metadata := FileAccess.open(OUT + "frames.json", FileAccess.WRITE)
	if metadata == null:
		quit(1)
		return
	metadata.store_string(JSON.stringify(frames, "\t") + "\n")
	print("KRAKEN SHAFT EXPORTED ", frames.size(), " PNG")
	quit()


func _prepare(image: Image, palette: Array) -> void:
	var memo := {}
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a < 0.75:
				image.set_pixel(x, y, Color.TRANSPARENT)
				continue
			var key := color.to_rgba32()
			if not memo.has(key):
				var best := Color(palette[0])
				var distance := INF
				for hex in palette:
					var candidate := Color(hex)
					var d := Vector3(color.r - candidate.r, color.g - candidate.g, color.b - candidate.b).length_squared()
					if d < distance:
						best = candidate
						distance = d
				memo[key] = best
			image.set_pixel(x, y, memo[key])


## 팔레트 경계의 잔점을 줄인다. 원본의 알파 외곽과 얇은 교량 난간은 유지한다.
func _quiet_planes(image: Image) -> void:
	for pass_index in 2:
		var before: Image = image.duplicate()
		for y in range(2, image.get_height() - 2):
			for x in range(2, image.get_width() - 2):
				var current := before.get_pixel(x, y)
				if current.a == 0.0:
					continue
				var counts: Dictionary[Color, int] = {}
				for dy in range(-2, 3):
					for dx in range(-2, 3):
						var neighbor := before.get_pixel(x + dx, y + dy)
						counts[neighbor] = counts.get(neighbor, 0) + 1
				for color in counts:
					if color.a == 1.0 and counts[color] >= 14:
						image.set_pixel(x, y, color)
						break
