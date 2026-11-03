extends SceneTree
## 승인된 A 유도탄 본체의 셀·색·반환형을 오프라인으로 정리한다.
const OUT := "res://art/original/combat/"
const COLORS := ["172b3a", "b93e24", "ed7625", "ffad24", "ffda52", "fff8d8"]
const RETURN := ["172b3a", "19607a", "24bed4", "54d9e2", "83f0ed", "d6ffff"]

func _initialize() -> void:
	var src := Image.load_from_file("res://art/source/combat/homing-a-source.png")
	for y in src.get_height():
		for x in src.get_width():
			if src.get_pixel(x, y).a < 0.92: src.set_pixel(x, y, Color.TRANSPARENT)
	var shape := src.get_region(src.get_used_rect())
	shape.resize(28, 20, Image.INTERPOLATE_NEAREST)
	var body := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var friendly := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 20:
		for x in 28:
			var c := shape.get_pixel(x, y)
			if c.a == 0.0: continue
			var nearest := 0
			var distance := INF
			for i in COLORS.size():
				var p := Color(COLORS[i])
				var d := Vector3(c.r - p.r, c.g - p.g, c.b - p.b).length_squared()
				if d < distance:
					distance = d
					nearest = i
			body.set_pixel(x + 2, y + 6, Color(COLORS[nearest]))
			friendly.set_pixel(x + 2, y + 6, Color(RETURN[nearest]))
	assert(body.save_png(OUT + "homing_a.png") == OK)
	assert(friendly.save_png(OUT + "return_homing_a.png") == OK)
	print("HOMING A EXPORTED 2 PNG / 32px cell / 28x20 body")
	quit()
