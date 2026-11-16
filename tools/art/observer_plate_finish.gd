extends RefCounted
## Final-cell retouch for the Observer's cuirass.
## The contours and facets are traced from the v1 master against the live anchors.
const INK := Color("101e2c")
const FACE := Color("385965")
const TOP := Color("577883")
const BOUNDS := {
	"torso": Rect2i(88,56,462,662),
}


static func retouch(name: String, image: Image) -> void:
	image.fill(Color.TRANSPARENT)
	var box: Rect2i = BOUNDS[name]
	match name:
		"torso": _torso(image, box)

static func outline_torso(image: Image, box: Rect2i) -> void:
	# The master meets the arms and cape at these edges. Restore the exposed rim
	# from the registered silhouette after transferring the original armor faces.
	const DEPTH := 5
	var offsets: Array[Vector2i] = []
	for y in range(-DEPTH, DEPTH + 1):
		for x in range(-DEPTH, DEPTH + 1):
			var offset := Vector2i(x,y)
			if offset.length_squared() <= DEPTH * DEPTH:
				offsets.append(offset)
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var pixel := Vector2i(x,y)
			if image.get_pixelv(pixel).a == 0.0:
				continue
			for offset in offsets:
				if image.get_pixelv(pixel + offset).a == 0.0:
					image.set_pixelv(pixel,INK)
					break


static func _torso(image: Image, box: Rect2i) -> void:
	_poly(image, box, [248,56, 392,56, 454,75, 478,125, 520,165, 550,238,
		539,320, 515,400, 479,489, 480,578, 463,641, 478,710, 412,718,
		224,718, 165,709, 176,640, 157,578, 156,490, 120,399, 94,320,
		88,238, 118,166, 161,123, 179,82], INK, 3)
	# Upper collar bridge and abdominal plates surround the master breastplate.
	_plate(image, box, [177,95, 249,67, 390,67, 460,93, 385,113, 341,214,
		300,214, 253,113], FACE)
	_plate(image, box, [174,539, 195,529, 222,549, 246,598, 237,680,
		208,687, 181,669, 175,622], Color("314c59"))
	_plate(image, box, [466,539, 445,529, 418,549, 394,598, 403,680,
		432,687, 459,669, 465,622], Color("2c4452"))
	_plate(image, box, [246,552, 394,552, 386,599, 369,611, 271,611, 254,599], Color("304a58"))
	_plate(image, box, [264,629, 376,629, 389,645, 373,703, 267,703, 251,646], Color("2b4451"))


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
