extends RefCounted
## Drawing for the registered machine-giant layers. Coordinates are in the source PNG.
const BASE := "res://art/original/observer/machine/"
const ORIGIN := Vector2(692,1665)
const SIZE := Vector2(1440,2096)
const CORE_PIXEL := Vector2(692,770)
const SHIELD_PIXEL := Vector2(255,1296)
const EYE_PIXELS := [Vector2(651,517),Vector2(727,517)]
const MUZZLE_PIXELS := [Vector2(312,403),Vector2(1066,403)]
const GUN_SEATS := [Vector2(419,535),Vector2(960,535)]
const GUN_TARGETS := [Vector2(409,457),Vector2(970,457)]
const HAND_AT := Vector2(965,865)
const WRIST := Vector2(1011,945)
const PALM := Vector2(1080,1001)
const GUN_BOXES := [Rect2i(275,370,251,172),Rect2i(850,370,251,172)]
const GUN_OUTLINES := [
	[Vector2(281,407),Vector2(290,386),Vector2(307,379),Vector2(326,380),
		Vector2(360,411),Vector2(399,407),Vector2(430,420),Vector2(471,437),
		Vector2(506,464),Vector2(513,488),Vector2(506,520),Vector2(485,539),
		Vector2(314,539),Vector2(312,525),Vector2(326,505),Vector2(316,493),
		Vector2(318,459),Vector2(305,444),Vector2(282,421)],
	[Vector2(1097,407),Vector2(1088,386),Vector2(1071,379),Vector2(1052,380),
		Vector2(1018,411),Vector2(979,407),Vector2(944,419),Vector2(905,439),
		Vector2(868,468),Vector2(863,492),Vector2(874,524),Vector2(895,539),
		Vector2(1061,539),Vector2(1063,525),Vector2(1049,506),Vector2(1058,493),
		Vector2(1057,461),Vector2(1073,445),Vector2(1096,422)],
]
const COLUMNS := [0.0,490.0,565.0,692.0,820.0,894.0,1440.0]
const ROWS := [0.0,554.0,646.0,770.0,917.0,1085.0,2096.0]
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
				var edge := p.x == 565.0 or p.x == 820.0
				var motion := Vector2(signf(p.x-692.0)*breath,-breath*0.65) if edge and p.y == 646.0 else Vector2.ZERO
				if edge and p.y == 917.0:
					motion = Vector2(signf(p.x-692.0)*breath*0.65,breath*0.45)
				points.append(world(p+motion))
				uv.append(p/SIZE)
			canvas.draw_primitive(points,PackedColorArray([Color.WHITE]),uv,texture)

static func gun(canvas: CanvasItem, side: int, damaged: bool) -> void:
	var name := "gun_left" if side == 0 else "gun_right"
	var texture := tex(name+"_damaged" if damaged else name)
	canvas.draw_texture_rect(texture,Rect2(world(Vector2(GUN_BOXES[side].position)),texture.get_size()*2.0),false)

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
