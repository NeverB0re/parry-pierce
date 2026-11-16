extends SceneTree
## Extract the close master at 1:1. Seated parts use the master pixels on both sides of the seam.
const Art := preload("res://scripts/observer_machine_art.gd")
const SOURCE := "res://art/source/observer/"
const BODY := [[0,840],[104,842],[141,794],[160,705],[193,651],[227,590],
	[251,564],[269,539],[274,522],[304,514],[498,521],[544,542],
	[555,501],[572,496],[583,467],[599,455],[606,438],[768,434],
	[783,451],[802,496],[823,532],[872,520],[1079,515],[1100,541],
	[1133,565],[1160,621],[1188,658],[1208,792],[1208,1205],
	[1242,1950],[1250,2095],[0,2095]]
const HAND := [[984,936],[1003,925],[1039,933],[1067,928],[1107,927],[1119,911],
	[1126,877],[1156,880],[1180,903],[1170,934],[1187,951],
	[1192,973],[1179,1018],[1144,1050],[1052,1070],[1005,1051],[980,1001]]
const CORE := [[691,693],[728,665],[778,679],[802,702],[808,766],[795,804],
	[764,843],[692,888],[622,845],[589,811],[576,776],[578,702],[616,665],
	[659,666]]
const FACET_AXES := [Vector2(0,-0.55),Vector2(0.38,-0.95),Vector2(0.78,-0.88),
	Vector2(1,-0.5),Vector2(0.95,-0.05),Vector2(0.5,0.5),Vector2(0,1),
	Vector2(-0.5,0.5),Vector2(-0.95,-0.05),Vector2(-1,-0.5),
	Vector2(-0.78,-0.88),Vector2(-0.38,-0.95)]

var master: Image
var saved := true

func _initialize() -> void:
	master = Image.load_from_file(SOURCE+"observer-machine-giant-close-master.png")
	if master == null or master.get_size() != Vector2i(Art.SIZE):
		push_error("Invalid close Observer master")
		quit(1)
		return
	master.convert(Image.FORMAT_RGBA8)
	var body := _cut(_polygon(BODY),Rect2i(Vector2i.ZERO,master.get_size()))
	for side in 2:
		_gun(body,side)
	_hand(body)
	_shield(body)
	_eyes(body)
	_core(body)
	_save("body",body)
	_lens()
	_save("sword",Image.load_from_file(SOURCE+"observer-machine-giant-sword.png"))
	quit(0 if saved else 1)

func _gun(body: Image, side: int) -> void:
	var box: Rect2i = Art.GUN_BOXES[side]
	var contour := PackedVector2Array(Art.GUN_OUTLINES[side])
	var image := _cut(contour,box)
	var damaged := image.duplicate() as Image
	for y in image.get_height():
		for x in image.get_width():
			var point := Vector2i(x,y)+box.position
			var color := image.get_pixel(x,y)
			if point.y >= 510 and color.r > color.g*1.28 and color.r > color.b*1.45:
				image.set_pixel(x,y,Color.TRANSPARENT)
				damaged.set_pixel(x,y,Color.TRANSPARENT)
				body.set_pixelv(point,color)
				continue
			if color.a > 0.0:
				body.set_pixelv(point,Color.TRANSPARENT)
				var crack := absf(float(x)-0.64*float(y)-22.0)<2.4 and color.get_luminance()>0.38
				damaged.set_pixel(x,y,color.darkened(0.64 if crack else 0.25))
	var name := "gun_left" if side==0 else "gun_right"
	_save(name,image)
	_save(name+"_damaged",damaged)

func _hand(body: Image) -> void:
	var box := Rect2i(Vector2i(Art.HAND_AT),Vector2i(235,212))
	var image := _cut(_polygon(HAND),box)
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x,y).a <= 0.0:
				continue
			var point := box.position+Vector2i(x,y)
			# Underpaint the overlapping cuff so the seam stays closed at every wrist angle.
			var underlay := Color.TRANSPARENT
			if point.x < 1023 and point.y < 991:
				underlay = Color("252731")
			elif point.x < 1009:
				underlay = master.get_pixel(970,point.y)
			body.set_pixelv(point,underlay)
	_save("hand",image)

func _shield(body: Image) -> void:
	var center := Vector2i(Art.SHIELD_PIXEL)
	for y in range(-82,83):
		for x in range(-82,83):
			var point := center+Vector2i(x,y)
			var pixel := body.get_pixelv(point)
			if pixel.b > pixel.g*1.13 and pixel.b > pixel.r*1.08:
				body.set_pixelv(point,Color(pixel.r*0.46,pixel.g*0.40,pixel.b*0.53,pixel.a))

func _eyes(body: Image) -> void:
	# Preserve the bezel, but clear the full lamp and its warm halo from the lens glass.
	for y in range(503,533):
		var glass := master.get_pixel(690,y)
		for x in range(626,756):
			body.set_pixel(x,y,glass)

func _core(body: Image) -> void:
	var layers: Array[Image] = []
	for k in 13:
		layers.append(Image.create_empty(256,256,false,Image.FORMAT_RGBA8))
	var polygon := _polygon(CORE)
	for y in 256:
		for x in 256:
			var point := Vector2i(Art.CORE_PIXEL)+Vector2i(x-128,y-128)
			if not Geometry2D.is_point_in_polygon(Vector2(point),polygon):
				continue
			var pixel := master.get_pixelv(point)
			if pixel.r < 0.31 or pixel.r < pixel.g*1.035 or pixel.r < pixel.b*1.13:
				continue
			var delta := Vector2(x-128,y-128)
			var inner := y >= 92 and delta.length() < 54.0 and pixel.r > 0.84 and pixel.g > 0.50
			var layer := 12 if inner else _facet(delta)
			layers[layer].set_pixel(x,y,pixel)
			body.set_pixelv(point,Color("261a22").lerp(Color("392027"),pixel.get_luminance()))
	for k in 12:
		_save("heart_facet_%02d" % k,layers[k])
	_save("heart_inner",layers[12])

func _facet(delta: Vector2) -> int:
	for k in 12:
		var a: Vector2 = FACET_AXES[k]
		var b: Vector2 = FACET_AXES[(k+1)%12]
		if a.cross(delta)>=0.0 and delta.cross(b)>=0.0:
			return k
	return 0

func _lens() -> void:
	var image := Image.create_empty(82,82,false,Image.FORMAT_RGBA8)
	for y in 82:
		for x in 82:
			var offset := Vector2i(x-41,y-41)
			var distance := Vector2(offset).length()
			if distance <= 38.0:
				var color := master.get_pixelv(Vector2i(694,84)+offset)
				if distance < 23.0:
					color = Color("453230").lerp(color,0.16)
				image.set_pixel(x,y,color)
	_save("lens",image)

func _polygon(points: Array) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	for point: Array in points:
		polygon.append(Vector2(point[0],point[1]))
	return polygon

func _cut(polygon: PackedVector2Array, box: Rect2i) -> Image:
	var output := Image.create_empty(box.size.x,box.size.y,false,Image.FORMAT_RGBA8)
	for y in box.size.y:
		for x in box.size.x:
			var point := box.position+Vector2i(x,y)
			if Geometry2D.is_point_in_polygon(Vector2(point),polygon):
				var color := master.get_pixelv(point)
				if color.a >= 0.27:
					output.set_pixel(x,y,color)
	return output

func _save(name: String, image: Image) -> void:
	if image == null or not image.get_used_rect().has_area() or image.save_png(Art.BASE+name+".png")!=OK:
		push_error("Could not save machine Observer layer "+name)
		saved = false
