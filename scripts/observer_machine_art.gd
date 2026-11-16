extends RefCounted
## Drawing for the registered machine-giant layers. Coordinates are in the source PNG.
const BASE := "res://art/original/observer/machine/"
const ORIGIN := Vector2(618,1698)
const SIZE := Vector2(1320,2006)
const HAND_AT := Vector2(878,892)
const WRIST := Vector2(929,979)
const PALM := Vector2(1030,1043)
const GUN_AT := [Vector2(267,354), Vector2(747,354)]
const GUN_OUTLINES := [
	[Vector2(279,382),Vector2(309,370),Vector2(350,417),Vector2(407,416),
		Vector2(451,444),Vector2(448,491),Vector2(401,510),Vector2(321,486),Vector2(313,446)],
	[Vector2(763,450),Vector2(814,416),Vector2(878,421),Vector2(922,369),
		Vector2(948,377),Vector2(953,402),Vector2(919,451),Vector2(921,492),Vector2(846,510),Vector2(780,493)],
]
const COLUMNS := [0.0,460.0,618.0,776.0,1320.0]
const ROWS := [0.0,604.0,803.0,1008.0,2006.0]
static var textures: Dictionary[String,Texture2D] = {}

static func tex(name: String) -> Texture2D:
	if not textures.has(name):
		textures[name] = load(BASE + name + ".png") as Texture2D
	return textures[name]

static func warm() -> void:
	for name in ["body","hand","gun_left","gun_right","gun_left_damaged","gun_right_damaged","lens","sword","heart_inner"]:
		tex(name)
	for k in 12:
		tex("heart_facet_%02d" % k)

static func world(pixel: Vector2) -> Vector2:
	return (pixel-ORIGIN)*2.0

static func body(canvas: CanvasItem, breath: float) -> void:
	var texture := tex("body")
	for y in range(ROWS.size()-1):
		for x in range(COLUMNS.size()-1):
			var source := PackedVector2Array([
				Vector2(COLUMNS[x],ROWS[y]),Vector2(COLUMNS[x+1],ROWS[y]),
				Vector2(COLUMNS[x+1],ROWS[y+1]),Vector2(COLUMNS[x],ROWS[y+1]),
			])
			var points := PackedVector2Array()
			var uv := PackedVector2Array()
			for p in source:
				var edge := p.x == 460.0 or p.x == 776.0
				var motion := Vector2(signf(p.x-618.0)*breath,-breath*0.65) if edge and p.y == 604.0 else Vector2.ZERO
				if edge and p.y == 1008.0:
					motion = Vector2(signf(p.x-618.0)*breath*0.65,breath*0.45)
				points.append(world(p+motion))
				uv.append(p/SIZE)
			canvas.draw_primitive(points,PackedColorArray([Color.WHITE]),uv,texture)

static func gun(canvas: CanvasItem, side: int, damaged: bool) -> void:
	var name := "gun_left" if side == 0 else "gun_right"
	var texture := tex(name+"_damaged" if damaged else name)
	canvas.draw_texture_rect(texture,Rect2(world(GUN_AT[side]),texture.get_size()*2.0),false)

static func hand(canvas: CanvasItem, angle: float) -> void:
	var texture := tex("hand")
	canvas.draw_set_transform(world(WRIST),angle)
	canvas.draw_texture_rect(texture,Rect2((HAND_AT-WRIST)*2.0,texture.get_size()*2.0),false)
	canvas.draw_set_transform(Vector2.ZERO)

static func gun_outline(side: int) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	for point: Vector2 in GUN_OUTLINES[side]:
		polygon.append(world(point))
	return polygon

static func palm(angle: float) -> Vector2:
	return world(WRIST)+((PALM-WRIST)*2.0).rotated(angle)

static func core_piece(canvas: CanvasItem, name: String, rect: Rect2, tint: Color) -> void:
	canvas.draw_texture_rect(tex(name),rect,false,tint)
