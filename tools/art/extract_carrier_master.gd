extends SceneTree
## Separate the carrier's animated hardware and foreground craft from the assembled master.
const SOURCE := "res://art/source/carrier/master-v1.png"
const OUTPUT := "res://art/original/carrier/"
const Contour := preload("res://tools/art/sprite_contour.gd")
const INK := Color("101523")
const PALETTE := ["101523","181e2b","212737","2a3243","343d50","424d60",
	"525e71","687888","8492a0","a9afaa","6f5737","947441","ba9456","48303e",
	"67363e","8d4c4e","b36859","44344c","654964","876483","a981a2","d2b292"]
const FACE_STEPS := {
	"hull":Vector2i(3,3), "deck":Vector2i(2,3), "bridge":Vector2i(3,3),
	"mast":Vector2i(2,2), "deck_pivot":Vector2i(2,2),
	"gun_socket":Vector2i(2,2), "mantlet":Vector2i(2,2), "gun_barrels":Vector2i(2,3),
}
const STEEL_PLANES := {
	Color("2a3243"):Color("2c374a"), Color("343d50"):Color("354358"),
	Color("424d60"):Color("46556b"), Color("525e71"):Color("46556b"),
	Color("687888"):Color("647589"), Color("8492a0"):Color("647589"),
}
var master: Image
var colors: Dictionary = {}
var parts: Dictionary = {}

func _initialize() -> void:
	master = Image.load_from_file(SOURCE)
	if master == null or master.get_size() != Vector2i(2172,724):
		push_error("Carrier master is unavailable")
		quit(1)
		return
	_extract_hull()
	_extract_hardware()
	_extract_fighters()
	_finish_hull(parts.hull)
	_finish_bridge(parts.bridge)
	_finish_hangar(parts.hangar)
	for name: String in FACE_STEPS:
		parts[name] = _finish_steel(parts[name],FACE_STEPS[name])
	var output := OUTPUT if OS.get_cmdline_user_args().has("--install") else "res://logs/carrier-master/parts/"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output)) != OK:
		quit(1)
		return
	for part: String in parts:
		var image: Image = parts[part]
		if not image.get_used_rect().has_area() or image.save_png(output+part+".png") != OK:
			push_error("Could not save Carrier part " + part)
			quit(1)
			return
	print("CARRIER MASTER extracted ",parts.size()," parts to ",output)
	quit()

func _finish_hull(image: Image) -> void:
	# Work in the registered cell. Continue the open plating across the two
	# stray painted shapes at the center seam, underneath the animated split.
	for y in range(2,162):
		var face := image.get_pixel(655,y)
		for x in range(614,648):
			if image.get_pixel(x,y).a > 0.0 and face.a > 0.0:
				image.set_pixel(x,y,face)
	# Low-contrast bevels give the broadside one continuous set of plate edges.
	for x in range(1,1298):
		for y in [7,8,9,86,87,88]:
			if image.get_pixel(x,y) == Color("2a3243"):
				image.set_pixel(x,y,Color("354358"))

func _finish_bridge(image: Image) -> void:
	# The runtime lights a four-by-five grid. Register the metal recesses
	# below those lights and keep the large control room window above them.
	for y in range(54,140):
		for x in range(40,154):
			var color := image.get_pixel(x,y)
			if color.a > 0.0 and color != INK:
				image.set_pixel(x,y,Color("343d50") if y < 114 else Color("2a3243"))
	for row in 4:
		for col in 5:
			var window := Rect2i(44+19*col,56+19*row,12,5)
			for y in range(window.position.y,window.end.y):
				for x in range(window.position.x,window.end.x):
					if image.get_pixel(x,y).a > 0.0:
						image.set_pixel(x,y,Color("212737"))

func _finish_hangar(image: Image) -> void:
	image.fill_rect(Rect2i(6,6,148,60),Color("101523"))
	# Each shutter rail sits below the matching runtime squad marker.
	for y: int in [11,25,38,52]:
		image.fill_rect(Rect2i(12,y,136,10),Color("212737"))
		image.fill_rect(Rect2i(12,y,136,2),Color("343d50"))

func _finish_steel(image: Image, step: Vector2i) -> Image:
	var used := image.get_used_rect()
	for y in range(used.position.y,used.end.y):
		for x in range(used.position.x,used.end.x):
			var color := image.get_pixel(x,y)
			if STEEL_PLANES.has(color):
				image.set_pixel(x,y,STEEL_PLANES[color])
	return Contour.step_faces(image,step,2,INK)

func _extract_hull() -> void:
	var rect := Rect2i(133,247,1940,197)
	var hull := _crop(rect, [
		Vector2(133,248),Vector2(2071,248),Vector2(1986,329),
		Vector2(1859,436),Vector2(1820,442),Vector2(235,442),
		Vector2(175,416),Vector2(133,369)])
	var masked := [Rect2i(506,320,220,83),Rect2i(939,319,259,85),
		Rect2i(1398,318,214,86),Rect2i(1666,364,189,80)]
	# Continue the broadside under the detached hangars and gun socket.
	for cover: Rect2i in masked:
		for y in range(cover.position.y,cover.end.y):
			for x in range(cover.position.x,cover.end.x):
				var at := Vector2i(x,y)-rect.position
				if hull.get_pixelv(at).a == 0:
					continue
				var steel := _color(Vector2i(1619,y))
				hull.set_pixelv(at,steel if steel.a > 0 else INK)
	for y in [43,99]:
		for x in rect.size.x:
			for row in 3:
				var p := Vector2i(x,y+row)
				var color := hull.get_pixelv(p)
				if color.a > 0 and color.r < color.b*1.04:
					hull.set_pixelv(p,color.darkened(0.25))
	_save("hull",hull,Vector2i(1300,166),3)
	# The continuous flight deck is drawn under the five separate turrets.
	var deck := _blank(Vector2i(600,32))
	var clear_deck := _crop(Rect2i(612,224,172,28))
	clear_deck.resize(150,32,Image.INTERPOLATE_NEAREST)
	for x in range(0,600,150):
		deck.blit_rect(clear_deck,Rect2i(0,0,150,32),Vector2i(x,0))
	_save("deck",deck,deck.get_size())
	_add("bridge",Rect2i(1557,89,231,135),Vector2i(184,144),[
		Vector2(1640,90),Vector2(1714,90),Vector2(1738,139),
		Vector2(1757,173),Vector2(1787,173),Vector2(1787,223),Vector2(1557,223),
		Vector2(1585,179),Vector2(1605,141),Vector2(1623,140)])
	_add("mast",Rect2i(1654,16,54,77),Vector2i(48,80))
	_add("hangar",Rect2i(528,324,181,75),Vector2i(160,72))

func _extract_hardware() -> void:
	_add("engine",Rect2i(76,250,50,43),Vector2i(52,52),[
		Vector2(89,251),Vector2(113,251),Vector2(125,261),Vector2(123,279),
		Vector2(113,290),Vector2(88,290),Vector2(76,278),Vector2(77,262)])
	_add("keel",Rect2i(285,435,35,40),Vector2i(32,42))
	_add("deck_pivot",Rect2i(275,202,52,45),Vector2i(58,52),[
		Vector2(286,202),Vector2(318,203),Vector2(326,219),Vector2(320,238),
		Vector2(308,246),Vector2(285,244),Vector2(275,230),Vector2(275,215)])
	var small := _crop(Rect2i(295,169,43,47),[
		Vector2(314,170),Vector2(326,170),Vector2(337,178),Vector2(322,204),
		Vector2(307,215),Vector2(295,210),Vector2(308,182)])
	small.rotate_90(CLOCKWISE)
	_save("deck_barrels",small,Vector2i(64,36))
	_add("gun_socket",Rect2i(1668,369,183,76),Vector2i(160,66))
	var mantlet := _crop(Rect2i(1689,377,138,91),[
		Vector2(1689,378),Vector2(1827,378),Vector2(1827,446),Vector2(1810,467),
		Vector2(1712,467),Vector2(1689,446)])
	mantlet.rotate_90(COUNTERCLOCKWISE)
	_save("mantlet",mantlet,Vector2i(100,140))
	var barrel := _crop(Rect2i(1707,465,106,214))
	barrel.rotate_90(COUNTERCLOCKWISE)
	_save("gun_barrels",barrel,Vector2i(224,104))

func _extract_fighters() -> void:
	var crops := [Rect2i(326,526,176,156),Rect2i(258,574,92,106),
		Rect2i(891,527,119,167),Rect2i(800,571,92,109),
		Rect2i(1398,524,141,155),Rect2i(1305,568,94,111)]
	for i in crops.size():
		var fighter := _crop(crops[i])
		fighter.rotate_90(COUNTERCLOCKWISE)
		var used := fighter.get_used_rect()
		fighter = fighter.get_region(used)
		# Keep thin cool edges visible against the hull and reserve warm light for live engines.
		for y in fighter.get_height():
			for x in fighter.get_width():
				var color := fighter.get_pixel(x,y)
				if color.a == 0:
					continue
				if color.get_luminance() < 0.48 and color.r < color.b*1.13 and color != INK:
					fighter.set_pixel(x,y,color.lightened(0.15))
		var name := "fighter_%d"%i
		_save(name,_connected(fighter),Vector2i(132,124) if i%2==0 else Vector2i(100,94),1)
		parts[name] = Contour.step_faces(parts[name],Vector2i(3,3),2,INK,true)

func _connected(image: Image) -> Image:
	var center := image.get_size()/2
	var visited := {center:true}
	var queue: Array[Vector2i] = [center]
	var output := _blank(image.get_size())
	var cursor := 0
	var bounds := Rect2i(Vector2i.ZERO,image.get_size())
	while cursor < queue.size():
		var p := queue[cursor]
		cursor += 1
		output.set_pixelv(p,image.get_pixelv(p))
		for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var q: Vector2i = p+offset
			if bounds.has_point(q) and not visited.has(q) and image.get_pixelv(q).a>0:
				visited[q] = true
				queue.append(q)
	return output.get_region(output.get_used_rect())

func _add(name: String, rect: Rect2i, size: Vector2i, points: Array = []) -> void:
	_save(name,_crop(rect,points),size)

func _crop(rect: Rect2i, points: Array = []) -> Image:
	var image := _blank(rect.size)
	var polygon := PackedVector2Array(points)
	for y in rect.size.y:
		for x in rect.size.x:
			var p := rect.position+Vector2i(x,y)
			if polygon.is_empty() or Geometry2D.is_point_in_polygon(Vector2(p),polygon):
				image.set_pixel(x,y,_color(p))
	return image

func _color(point: Vector2i) -> Color:
	var color := master.get_pixelv(point)
	if color.a < 0.74:
		return Color.TRANSPARENT
	var key := color.to_rgba32() >> 8
	if colors.has(key):
		return colors[key]
	var best := INK
	var cost := INF
	for hex in PALETTE:
		var candidate := Color(hex)
		var score := Vector3(color.r-candidate.r,color.g-candidate.g,color.b-candidate.b).length_squared()
		if score < cost:
			cost = score
			best = candidate
	colors[key] = best
	return best

func _save(name: String, image: Image, size: Vector2i, clean := 0) -> void:
	image.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
	parts[name] = Contour.clean_faces(image,clean) if clean>0 else image

func _blank(size: Vector2i) -> Image:
	var image := Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	return image
