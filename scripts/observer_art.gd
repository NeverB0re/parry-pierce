extends RefCounted
## 관측자 부품의 그림만 담당한다. 관절·표적·발사점·공격 상태는 보스 코드가 소유한다.
static var QUAD := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
const BASE := "res://art/original/observer/"
const SWORD_GUARD_OFFSET := 220.0 # Master cutout guard at cell row 110, two world units per pixel.
const NAMES := ["head","torso","pauldron","pedestal","cannon_housing","cannon_housing_damaged","barrel","cannon_broken","bezel","upper_arm","forearm","thigh","shin","hand_open","boot","shield","sword","cloak","cloak_edge","joint","halo_segment","hand_closed","lens","heart","heart_inner","hand_grip","hand_control"]
static var cache := {}
static var bounds := {}

static func warm() -> void:
	for name in NAMES: tex(name)
	for k in 12: tex("heart_facet_%02d" % k)

static func tex(name: String) -> Texture2D:
	if not cache.has(name):
		var texture: Texture2D = load(BASE + name + ".png")
		cache[name] = texture
		bounds[name] = Rect2(texture.get_image().get_used_rect())
	return cache[name]

static func fixed(ci: CanvasItem, name: String, rect: Rect2, tint := Color.WHITE) -> void:
	ci.draw_texture_rect(tex(name), rect, false, tint)

static func torso(ci: CanvasItem, lean: float) -> void:
	# 가슴의 중심은 고정하고 외장만 조금 비튼다.
	var points := PackedVector2Array([Vector2(-640+lean,-2462),Vector2(640+lean,-2462),Vector2(640-lean*0.35,-926),Vector2(-640-lean*0.35,-926)])
	ci.draw_primitive(points,PackedColorArray([Color.WHITE]),QUAD,tex("torso"))

## 사용 영역의 중심을 at에 놓는다. 투명 여백을 부품 크기에 포함하지 않는다.
static func fit(ci: CanvasItem, name: String, at: Vector2, extent: Vector2, angle := 0.0, tint := Color.WHITE) -> void:
	var texture := tex(name)
	var used: Rect2 = bounds[name]
	var scale := extent / used.size
	var size := texture.get_size() * scale
	var offset := (texture.get_size()*0.5-used.get_center())*scale
	_stamp(ci,texture,at+offset.rotated(angle),size,tint,angle)

static func limb(ci: CanvasItem, name: String, a: Vector2, b: Vector2, width: float) -> void:
	fit(ci,name,(a+b)*0.5,Vector2(width,a.distance_to(b)+width*0.35),(b-a).angle()-PI*0.5)

static func pauldron(ci: CanvasItem, at: Vector2, extent: Vector2) -> void:
	# Draw the registered cell uniformly and keep row 16 under the cannon pedestal.
	var texture := tex("pauldron")
	var scale := extent.x / 220.0
	var size := texture.get_size() * scale
	var origin := at - Vector2(size.x * 0.5, extent.y * 0.5 + 16.0 * scale)
	ci.draw_texture_rect(texture, Rect2(origin, size), false)

## 관절은 장갑 안에 들어간 무광 연결부다. 밝은 고리로 표적처럼 강조하지 않는다.
static func joint(ci: CanvasItem, at: Vector2, diameter: float) -> void:
	fit(ci,"joint",at,Vector2.ONE*diameter,0.0,Color(0.76,0.79,0.77))

## 생성 원본의 손목 중심을 팔 끝에 등록한다. 이미지 중심과 손목은 다르다.
static func hand_size(grip: bool) -> Vector2:
	return Vector2(400,360) if grip else Vector2(460,299)

static func hand_pivot(grip: bool) -> Vector2:
	return Vector2(0.80,0.18) if grip else Vector2(0.08,0.55)

static func hand(ci: CanvasItem, wrist: Vector2, grip: bool, angle: float) -> void:
	var extent := hand_size(grip)
	var center := wrist+((Vector2.ONE*0.5-hand_pivot(grip))*extent).rotated(angle)
	# The master cutouts already include the transparent registration margins.
	_stamp(ci,tex("hand_grip" if grip else "hand_control"),center,extent,Color.WHITE,angle)

static func cannon(ci: CanvasItem, name: String, base: Vector2, muzzle: Vector2) -> void:
	var direction := (muzzle-base).normalized()
	if name == "cannon_broken":
		fit(ci,name,base+Vector2(0,-4),Vector2(112,88))
		return
	var start := base+direction*30.0
	var end := muzzle
	fit(ci,"barrel",(start+end)*0.5,Vector2(start.distance_to(end),48),direction.angle())
	fit(ci,"cannon_housing_damaged" if name == "cannon_damaged" else "cannon_housing",base+Vector2(0,-4),Vector2(128,96))

static func sword(ci: CanvasItem, guard: Vector2, direction: Vector2, tint: Color, visible_length := 1088.0, texture: Texture2D = null) -> void:
	# 칼끝이 코어 안으로 들어갈 때 텍스처와 UV를 같은 비율로 자른다. 날 전체를 찌그러뜨리지 않는다.
	var length := clampf(visible_length,0,1088)
	var top := guard-direction*SWORD_GUARD_OFFSET
	var side := direction.orthogonal()*192.0
	var bottom := top+direction*length
	var uv := PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,length/1088.0),Vector2(0,length/1088.0)])
	ci.draw_primitive(PackedVector2Array([top-side,top+side,bottom+side,bottom-side]),PackedColorArray([tint]),uv,texture if texture != null else tex("sword"))

static func cloak(ci: CanvasItem, sway: float, edge_tint: Color) -> void:
	var points := PackedVector2Array([Vector2(-768,-2452),Vector2(768,-2452),Vector2(768+sway,-788),Vector2(-768-sway,-788)])
	ci.draw_primitive(points,PackedColorArray([Color.WHITE]),QUAD,tex("cloak"))
	ci.draw_primitive(points,PackedColorArray([edge_tint]),QUAD,tex("cloak_edge"))


static func _stamp(ci: CanvasItem, texture: Texture2D, at: Vector2, size: Vector2, tint: Color, angle: float) -> void:
	var d := Vector2.from_angle(angle) * size.x * 0.5
	var n := Vector2(-d.y, d.x).normalized() * size.y * 0.5
	ci.draw_primitive(PackedVector2Array([at - d - n, at + d - n, at + d + n, at - d + n]), PackedColorArray([tint]), QUAD, texture)
