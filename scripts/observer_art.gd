extends RefCounted
## 관측자 부품의 그림만 담당한다. 관절·표적·발사점·공격 상태는 보스 코드가 소유한다.
const BASE := "res://art/original/observer/"
const CombatArt := preload("res://scripts/combat_art.gd")
const NAMES := ["head","torso","pauldron","pedestal","cannon_housing","cannon_housing_damaged","barrel","cannon_broken","bezel","upper_arm","forearm","thigh","shin","hand_open","boot","shield","sword","cloak","cloak_edge","joint","halo_segment","hand_closed","lens","heart","heart_inner"]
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
	ci.draw_primitive(points,PackedColorArray([Color.WHITE]),CombatArt.quad_uvs,tex("torso"))

## 사용 영역의 중심을 at에 놓는다. 투명 여백을 부품 크기에 포함하지 않는다.
static func fit(ci: CanvasItem, name: String, at: Vector2, extent: Vector2, angle := 0.0, tint := Color.WHITE) -> void:
	var texture := tex(name)
	var used: Rect2 = bounds[name]
	var scale := extent / used.size
	var size := texture.get_size() * scale
	var offset := (texture.get_size()*0.5-used.get_center())*scale
	CombatArt.stamp_texture(ci,texture,at+offset.rotated(angle),size,tint,angle)

static func limb(ci: CanvasItem, name: String, a: Vector2, b: Vector2, width: float) -> void:
	fit(ci,name,(a+b)*0.5,Vector2(width,a.distance_to(b)+width*0.35),(b-a).angle()-PI*0.5)

static func cannon(ci: CanvasItem, name: String, base: Vector2, muzzle: Vector2) -> void:
	var direction := (muzzle-base).normalized()
	if name == "cannon_broken":
		fit(ci,name,base+Vector2(0,-4),Vector2(112,88))
		return
	var start := base+direction*30.0
	var end := muzzle+direction*20.0
	fit(ci,"barrel",(start+end)*0.5,Vector2(start.distance_to(end),48),direction.angle())
	fit(ci,"cannon_housing_damaged" if name == "cannon_damaged" else "cannon_housing",base+Vector2(0,-4),Vector2(128,96))

static func sword(ci: CanvasItem, guard: Vector2, direction: Vector2, tint: Color) -> void:
	CombatArt.stamp_texture(ci,tex("sword"),guard+direction*352.0,Vector2(384,1088),tint,direction.angle()-PI*0.5)

static func cloak(ci: CanvasItem, sway: float, edge_tint: Color) -> void:
	var points := PackedVector2Array([Vector2(-768,-2452),Vector2(768,-2452),Vector2(768+sway,-788),Vector2(-768-sway,-788)])
	ci.draw_primitive(points,PackedColorArray([Color.WHITE]),CombatArt.quad_uvs,tex("cloak"))
	ci.draw_primitive(points,PackedColorArray([edge_tint]),CombatArt.quad_uvs,tex("cloak_edge"))
