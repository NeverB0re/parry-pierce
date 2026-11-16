extends SceneTree
## Slice the approved registered master into the layers used by the fight.
const SOURCE := "res://art/source/observer/"
const OUTPUT := "res://art/original/observer/machine/"
const LEGACY := "res://art/original/observer/"
const BODY := [[4,638],[122,652],[128,612],[164,584],[182,542],[240,510],
	[401,510],[458,490],[518,461],[527,405],[683,405],
	[704,450],[753,496],[800,515],[976,515],[992,527],[1004,587],
	[1027,666],[1000,723],[1002,852],[1127,884],[1170,1105],[1068,1124],
	[990,1135],[1078,1998],[0,2005]]
const LEFT_GUN := [[279,370],[308,368],[329,410],[392,391],[432,416],
	[456,453],[453,502],[407,515],[360,506],[315,497],[301,473],[317,443],[283,424]]
const RIGHT_GUN := [[756,459],[767,425],[810,399],[883,407],[916,368],
	[947,366],[960,400],[929,444],[929,477],[911,513],[821,511],[777,502]]
const HAND := [[896,960],[924,943],[961,936],[993,947],[1012,957],
	[1040,903],[1085,906],[1118,935],[1103,977],[1149,984],[1169,1040],
	[1147,1098],[1080,1124],[911,1124],[885,1045]]

var master: Image
var saved := true

func _initialize() -> void:
	master = Image.load_from_file(SOURCE + "observer-machine-giant-registered.png")
	if master == null or master.get_size() != Vector2i(1320,2006):
		push_error("Invalid registered Observer master")
		quit(1)
		return
	master.convert(Image.FORMAT_RGBA8)
	if DirAccess.make_dir_recursive_absolute(OUTPUT) != OK:
		quit(1)
		return
	var body := _cut(BODY, Rect2i(Vector2i.ZERO, master.get_size()))
	_split(body, "gun_left", LEFT_GUN, Rect2i(267,354,202,170))
	_split(body, "gun_right", RIGHT_GUN, Rect2i(747,354,218,170))
	_split(body, "hand", HAND, Rect2i(878,892,298,240))
	# The lamps and emitter are animated by the game.
	for box in [Rect2i(559,466,44,35),Rect2i(634,466,43,35)]:
		body.fill_rect(box, master.get_pixel(618,480))
	for y in range(1118,1273):
		for x in range(132,284):
			var pixel := body.get_pixel(x,y)
			if pixel.b > pixel.g*1.12 and pixel.b > pixel.r*1.08:
				body.set_pixel(x,y,Color(pixel.r*0.45,pixel.g*0.40,pixel.b*0.53,pixel.a))
	# Open receiver behind the detachable plates.
	for y in range(691,909):
		for x in range(527,709):
			var pixel := body.get_pixel(x,y)
			if pixel.r > 0.36 and pixel.r > pixel.g*1.2 and pixel.r > pixel.b*1.4:
				body.set_pixel(x,y,Color("241b23").lerp(Color("38242a"), pixel.get_luminance()))
	_save("body",body)
	_lens()
	_core_parts()
	var sword := Image.load_from_file(SOURCE + "observer-machine-giant-sword.png")
	if sword == null or sword.get_size() != Vector2i(192,544):
		saved = false
	else:
		_save("sword",sword)
	quit(0 if saved else 1)

func _split(body: Image, name: String, points: Array, box: Rect2i) -> void:
	var image := _cut(points,box)
	var damaged := image.duplicate() as Image
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x,y)
			if color.a == 0.0:
				continue
			var destination := box.position + Vector2i(x,y)
			# A short dark overlap keeps the moving hand seated in its cuff.
			if name == "hand" and destination.x < 957 and destination.y < 1023:
				body.set_pixelv(destination,Color("25262f"))
			else:
				body.set_pixelv(destination,Color.TRANSPARENT)
			if name.begins_with("gun"):
				var crack := absf(float(x) - 0.72*float(y) - 20.0) < 2.5 and color.get_luminance() > 0.32
				damaged.set_pixel(x,y,color.darkened(0.66 if crack else 0.26))
	_save(name,image)
	if name.begins_with("gun"):
		_save(name+"_damaged",damaged)

func _core_parts() -> void:
	# Retain the registered 12 facet masks and sample the new crystal's colors.
	var names: Array[String] = ["heart_inner"]
	for k in 12:
		names.append("heart_facet_%02d" % k)
	for name in names:
		var image := Image.load_from_file(LEGACY + name + ".png")
		if image == null:
			saved = false
			continue
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x,y).a == 0.0:
					continue
				var sample := master.get_pixel(618+(x-48)*2,803+(y-48)*2)
				if name == "heart_inner":
					sample = Color("ffc67e").lerp(Color("ffecb1"),sample.get_luminance()*0.7)
				elif sample.r < 0.44 or sample.r < sample.g*1.24:
					sample = Color("b3282f") if y < 57 else Color("7f1c29")
				sample.a = 1.0
				image.set_pixel(x,y,sample)
		_save(name,image)

func _lens() -> void:
	var image := Image.create_empty(82,82,false,Image.FORMAT_RGBA8)
	for y in 82:
		for x in 82:
			var distance := Vector2(x-41,y-41).length()
			if distance > 40.0:
				continue
			var color := master.get_pixel(109+x,469+y)
			if distance < 26.0:
				color = Color("483631").lerp(color,0.20)
			image.set_pixel(x,y,color)
	_save("lens",image)

func _cut(points: Array, box: Rect2i) -> Image:
	var polygon := PackedVector2Array()
	for point: Array in points:
		polygon.append(Vector2(point[0],point[1]))
	var output := Image.create_empty(box.size.x,box.size.y,false,Image.FORMAT_RGBA8)
	for y in box.size.y:
		for x in box.size.x:
			var source := box.position + Vector2i(x,y)
			if Geometry2D.is_point_in_polygon(Vector2(source),polygon):
				var color := master.get_pixelv(source)
				if color.a >= 0.30:
					output.set_pixel(x,y,color)
	return output

func _save(name: String, image: Image) -> void:
	if not image.get_used_rect().has_area() or image.save_png(OUTPUT + name + ".png") != OK:
		push_error("Could not save machine Observer layer " + name)
		saved = false
