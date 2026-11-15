extends RefCounted
## Final-cell retouch for the Observer's sword, tower shield and cuirass.
## The contours and facets are traced from the v1 master against the live anchors.
const INK := Color("101e2c")
const SEAM := Color("172b3a")
const RECESS := Color("233b49")
const FACE := Color("385965")
const TOP := Color("577883")
const SIDE := Color("2c4755")
const IVORY := Color("c4b99f")
const BONE := Color("e8d6ad")
const BRASS_SHADE := Color("92846c")
const OUTLINE_WIDTH := 4
const BOUNDS := {
	"sword": Rect2i(16,16,160,491),
	"shield": Rect2i(20,20,280,600),
	"torso": Rect2i(88,56,462,662),
}


static func retouch(name: String, image: Image) -> void:
	if name == "hand_grip":
		_grip(image)
		return
	image.fill(Color.TRANSPARENT)
	var box: Rect2i = BOUNDS[name]
	match name:
		"sword": _sword(image, box)
		"shield": _shield(image, box)
		"torso": _torso(image, box)


static func _sword(image: Image, box: Rect2i) -> void:
	# 192×544, guard center y=96 and tip y=506. Blade and fuller share straight runs.
	_poly(image, box, [54,100, 138,100, 138,436, 98,507, 94,507, 54,436], BONE, 3)
	_poly(image, box, [117,100, 138,100, 138,436, 98,507, 96,507, 104,462, 119,432], IVORY, 3)
	_poly(image, box, [78,103, 114,103, 114,426, 96,468, 78,426], FACE, 3)
	_poly(image, box, [78,103, 86,103, 86,429, 96,468, 78,426], TOP, 3)
	_poly(image, box, [107,104, 114,104, 114,426, 96,468, 107,426], SIDE, 3)
	# Recessed grip, steel bands and pommel stay separate from the crossguard.
	_poly(image, box, [78,26, 114,26, 114,81, 78,81], RECESS, 2)
	for y in [36,48,60]:
		image.fill_rect(Rect2i(84,y,23,6), FACE)
		image.fill_rect(Rect2i(84,y,5,4), TOP)
	_poly(image, box, [68,24, 78,16, 114,16, 124,24, 124,33, 115,40, 77,40, 68,33], IVORY, 2)
	_poly(image, box, [72,33, 120,33, 114,40, 78,40], RECESS, 2)
	_poly(image, box, [16,84, 35,75, 71,75, 82,68, 110,68, 121,75, 157,75, 176,84,
		176,99, 161,111, 127,111, 113,122, 79,122, 65,111, 31,111, 16,99], BRASS_SHADE, 2)
	# Let the brass underside turn into a narrow seam where it meets the blade.
	_poly(image, box, [56,105, 68,105, 80,116, 112,116, 124,105, 136,105,
		127,111, 113,122, 79,122, 65,111], SEAM, 2)
	_poly(image, box, [22,87, 37,81, 74,81, 84,74, 108,74, 118,81, 155,81, 170,87,
		165,94, 117,94, 106,102, 86,102, 75,94, 27,94], BONE, 2)
	# Small bevels carry the warm metal down both sides of the setting.
	_poly(image, box, [73,97, 78,104, 88,116, 82,116, 70,104], IVORY, 2)
	_poly(image, box, [119,97, 114,104, 104,116, 110,116, 122,104], IVORY, 2)
	_poly(image, box, [83,86, 109,86, 119,97, 108,113, 84,113, 73,97], SEAM, 2)
	_poly(image, box, [87,90, 105,90, 112,97, 103,107, 89,107, 80,97], Color("bd803f"), 2)
	_poly(image, box, [87,90, 103,90, 98,96, 82,99, 80,97], Color("dcaa65"), 2)
	_outline(image, box)

static func _outline(image: Image, box: Rect2i, width := OUTLINE_WIDTH) -> void:
	# Ink the assembled alpha once. A circular inset measures depth across
	# the edge, so a diagonal does not get an arbitrary row-based width.
	var offsets: Array[Vector2i] = []
	var canvas := Rect2i(Vector2i.ZERO, image.get_size())
	for dy in range(-width,width+1):
		for dx in range(-width,width+1):
			var offset := Vector2i(dx,dy)
			if offset.length_squared() <= width*width:
				offsets.append(offset)
	for y in range(box.position.y,box.end.y):
		for x in range(box.position.x,box.end.x):
			var pixel := Vector2i(x,y)
			if image.get_pixelv(pixel).a == 0.0:
				continue
			for offset in offsets:
				var neighbor := pixel + offset
				if not canvas.has_point(neighbor) or image.get_pixelv(neighbor).a == 0.0:
					image.set_pixelv(pixel,INK)
					break


static func _grip(image: Image) -> void:
	# Trace the cuff and plates in master-hand_grip crop coordinates.
	image.fill(Color.TRANSPARENT)
	# The hinge behind the knuckles closes the gaps between the overlapping plates.
	var cell := Rect2i(Vector2i.ZERO, image.get_size())
	_raster(image, cell, _grip_points([35,88, 110,88, 113,99, 29,99], Vector2.ZERO), SEAM, 2)
	_grip_section(image, IVORY,
		[137,24, 158,24, 173,29, 183,39, 190,53, 190,70, 185,81, 177,88,
		161,87, 163,72, 159,59, 150,50, 139,44, 118,43, 122,35, 130,29], [
		[BONE, [132,27, 161,26, 179,38, 185,51, 166,62, 154,51, 141,43, 118,42]],
		[BRASS_SHADE, [185,49, 191,54, 191,72, 182,86, 163,87, 165,69]],
	])
	_grip_section(image, SIDE,
		[123,41, 139,41, 150,46, 160,55, 165,65, 165,80, 157,87, 140,89,
		130,80, 118,66, 104,55, 106,48], [
		[FACE, [115,43, 139,43, 151,51, 145,66, 130,68, 112,56, 104,50]],
		[TOP, [118,45, 138,44, 148,49, 143,53, 120,52, 109,52]],
	])
	_grip_section(image, FACE,
		[24,91, 41,72, 51,60, 75,54, 88,49, 108,49, 124,54, 136,63, 143,74,
		145,86, 141,98, 132,110, 119,117, 99,114, 78,103, 56,97, 36,99], [
		[TOP, [36,82, 54,63, 77,58, 90,54, 109,54, 125,59, 132,65, 125,84, 105,93, 65,88, 37,91]],
		[Color("719099"), [56,63, 77,56, 90,52, 109,52, 124,58, 118,61, 83,61, 63,68, 50,70]],
	])
	# All three fingers share the same knuckle and shaft. The shallower left
	# fingertip and the slight slant follow the master.
	for shift in [Vector2(0,-2), Vector2(29.5,0), Vector2(59,0)]:
		_grip_section(image, FACE,
			[33,87, 46,87, 52,91, 54,98, 51,108, 47,119, 47,151, 43,162, 37,170,
			24,170, 17,165, 13,156, 13,125, 15,116, 22,102, 27,93], [
			[TOP, [25,97, 34,90, 48,90, 49,96, 42,110, 40,119, 17,119, 21,105]],
			[Color("719099"), [27,96, 34,91, 46,91, 44,95, 31,98, 22,112, 19,112]],
			[INK, [12,118, 18,117, 47,117, 51,121, 47,122, 13,122]],
			[TOP, [17,125, 24,123, 38,123, 43,128, 43,140, 37,144, 17,144]],
			[Color("719099"), [17,125, 24,123, 38,123, 42,126, 39,131, 16,131]],
		], shift)


static func _grip_section(image: Image, base: Color, border: Array, planes: Array,
		shift := Vector2.ZERO) -> void:
	var cell := Rect2i(Vector2i.ZERO, image.get_size())
	var section := Image.create(cell.size.x, cell.size.y, false, Image.FORMAT_RGBA8)
	_raster(section, cell, _grip_points(border, shift), base, 2)
	var bounds := section.get_used_rect()
	var facets := section.duplicate() as Image
	for plane in planes:
		_raster(facets, cell, _grip_points(plane[1], shift), plane[0], 2)
	# Six cell pixels reproduce the master line weight at the hand's scale.
	_outline(section, bounds, 6)
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var edge := section.get_pixel(x,y)
			if edge.a > 0.0:
				image.set_pixel(x,y,edge if edge == INK else facets.get_pixel(x,y))


static func _grip_points(xy: Array, shift: Vector2) -> PackedVector2Array:
	var points := _points(xy)
	for i in points.size():
		points[i] = (points[i]+shift-Vector2(13,24))*Vector2(240.0/177.0,216.0/146.0)
	return points


static func _shield(image: Image, box: Rect2i) -> void:
	# The grip overlaps the straight crown. The diamond stays centered under the live gem.
	_poly(image, box, [78,20, 242,20, 300,84, 300,596, 277,620,
		43,620, 20,596, 20,84], IVORY, 3)
	# Light catches the raised rim at the crown and along the outer left bevel.
	_poly(image, box, [78,20, 242,20, 248,29, 83,29, 31,88,
		31,597, 20,591, 20,84], Color("d6c6a2"), 3)
	_poly(image, box, [242,20, 300,84, 300,596, 277,620, 43,620,
		28,604, 272,609, 290,589, 290,88], BRASS_SHADE, 3)
	# Slate bands cross the warm rim while its dark outside edge remains continuous.
	for y in [152,345]:
		_poly(image, box, [24,y+35, 59,y, 59,y+44, 24,y+79], FACE, 3)
		_poly(image, box, [261,y, 296,y+35, 296,y+79, 261,y+44], SIDE, 3)
	_poly(image, box, [99,54, 221,54, 266,105, 266,583, 247,609,
		73,609, 54,583, 54,105], SEAM, 3)
	_poly(image, box, [102,62, 218,62, 260,109, 260,584, 244,603,
		76,603, 60,584, 60,109], FACE, 3)
	_poly(image, box, [102,62, 218,62, 225,69, 107,69, 67,114, 67,584,
		60,584, 60,109], Color("4b6b75"), 3)
	_poly(image, box, [252,102, 260,109, 260,584, 244,603, 76,603,
		70,596, 241,596, 252,581], SIDE, 3)
	# The live jewel sits over a tall, recessed setting with a shaded right facet.
	_poly(image, box, [160,211, 218,320, 160,429, 102,320], SIDE, 3)
	_poly(image, box, [160,211, 218,320, 160,429, 168,320], RECESS, 3)
	_poly(image, box, [160,249, 213,320, 160,396, 107,320], SEAM, 3)
	_outline(image, box)


static func _torso(image: Image, box: Rect2i) -> void:
	_poly(image, box, [248,56, 392,56, 454,75, 478,125, 520,165, 550,238,
		539,320, 515,400, 479,489, 480,578, 463,641, 478,710, 412,718,
		224,718, 165,709, 176,640, 157,578, 156,490, 120,399, 94,320,
		88,238, 118,166, 161,123, 179,82], INK, 3)
	# Upper collar and centered ivory mark from the master.
	_plate(image, box, [177,95, 249,67, 390,67, 460,93, 385,113, 341,214,
		300,214, 253,113], FACE)
	_poly(image, box, [292,91, 348,91, 320,147], IVORY, 3)
	# Radial armor. Keep the socket negative space between mirrored facets.
	for pair in [
		[161,135, 243,118, 285,218, 267,241, 122,203, 118,178],
		[109,222, 223,247, 245,273, 218,321, 186,344, 107,315, 97,252],
		[116,337, 181,357, 212,347, 243,389, 252,419, 179,471, 149,446],
	]:
		_plate(image, box, pair, FACE)
		var mirrored: Array = pair.duplicate()
		for i in range(0, mirrored.size(), 2):
			mirrored[i] = 640 - mirrored[i]
		_plate(image, box, mirrored, Color("355462"))
	_plate(image, box, [192,483, 268,436, 320,482, 372,436, 448,483,
		425,514, 402,533, 236,533, 214,515], FACE)
	_plate(image, box, [174,539, 195,529, 222,549, 246,598, 237,680,
		208,687, 181,669, 175,622], Color("314c59"))
	_plate(image, box, [466,539, 445,529, 418,549, 394,598, 403,680,
		432,687, 459,669, 465,622], Color("2c4452"))
	_plate(image, box, [246,552, 394,552, 386,599, 369,611, 271,611, 254,599], Color("304a58"))
	_plate(image, box, [264,629, 376,629, 389,645, 373,703, 267,703, 251,646], Color("2b4451"))
	# Light grazes the outer face of the curved plates on either side of the core.
	# Keep the opening clear for the separate conduits and bezel drawn in combat.
	for facet in [
		[126,246, 159,253, 146,281, 143,319, 118,309, 107,258],
		[134,361, 161,369, 160,395, 183,444, 170,452, 151,434],
	]:
		_poly(image, box, facet, Color("42636f"), 3)
		var mirrored: Array = facet.duplicate()
		for i in range(0, mirrored.size(), 2):
			mirrored[i] = 640 - mirrored[i]
		_poly(image, box, mirrored, Color("3d5a67"), 3)


static func _plate(image: Image, box: Rect2i, xy: Array, front: Color) -> void:
	var outer := _points(xy)
	var inset := Geometry2D.offset_polygon(outer, -9.0, Geometry2D.JOIN_MITER)
	_raster(image, box, outer, front.darkened(0.24), 3)
	if inset.is_empty():
		return
	var face: PackedVector2Array = inset[0]
	for i in face.size():
		face[i].y -= 3.0
	# Bright metal shoulder above the front plane, shadow on the underside.
	var lip := face.duplicate()
	for i in lip.size():
		lip[i] += Vector2(-3.0,-6.0)
	_raster(image, box, lip, front.lerp(TOP,0.52), 3)
	_raster(image, box, face, front, 3)


static func _points(xy: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		points.append(Vector2(xy[i], xy[i+1]))
	return points


static func _poly(image: Image, box: Rect2i, xy: Array, color: Color, step: int) -> void:
	_raster(image, box, _points(xy), color, step)


static func _raster(image: Image, box: Rect2i, shape: PackedVector2Array, color: Color, step: int) -> void:
	for y in range(box.position.y, box.end.y, step):
		for x in range(box.position.x, box.end.x, step):
			var dot := Rect2i(x,y,step,step).intersection(box)
			var center := Vector2(dot.position) + Vector2(dot.size) * 0.5
			if Geometry2D.is_point_in_polygon(center, shape):
				image.fill_rect(dot, color)
