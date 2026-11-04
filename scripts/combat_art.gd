extends RefCounted
## 공용 전투 도트. 경로·판정은 호출자가 소유하고 이 클래스는 그림만 만든다.
const BASE := "res://art/original/combat/"
const EffectArt := preload("res://scripts/effect_art.gd")
const NAMES := ["bolt", "lava", "small", "homing", "shell", "return_bolt", "return_lava", "return_small", "return_homing", "return_shell", "beam", "beam_end", "beam_cross", "warning", "corner", "impact", "deflect", "debris", "smoke", "energy"]
const PROJECTILE_NAMES := ["bolt_contrast", "bolt_contrast", "small_contrast", "homing_round_contrast", "bolt_contrast"]
static var cache := {}
static var quad_uvs := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])

static func tex(name: String) -> Texture2D:
	if not cache.has(name): cache[name] = load(BASE + name + ".png")
	return cache[name]

static func warm() -> void:
	for name in NAMES: tex(name)
	tex("homing_round")
	tex("return_homing_round")
	for name in ["bolt_contrast","small_contrast","homing_round_contrast"]:
		tex(name)
		tex("return_"+name)
	for name in ["warning_purple", "energy_neutral", "crack_low", "crack_high", "muzzle"]: tex(name)
	EffectArt.warm()

static func projectile(kind: int, friendly: bool) -> Texture2D:
	return tex(("return_" if friendly else "") + PROJECTILE_NAMES[kind])

static func explosion(kind: int, frame: int) -> Texture2D:
	return EffectArt.explosion(kind, frame)

static func stamp(ci: CanvasItem, name: String, at: Vector2, size: Vector2, tint := Color.WHITE, angle := 0.0) -> void:
	stamp_texture(ci, tex(name), at, size, tint, angle)

static func stamp_texture(ci: CanvasItem, texture: Texture2D, at: Vector2, size: Vector2, tint: Color, angle: float) -> void:
	var d := Vector2.from_angle(angle) * size.x * 0.5
	var n := Vector2(-d.y, d.x).normalized() * size.y * 0.5
	ci.draw_primitive(PackedVector2Array([at - d - n, at + d - n, at + d + n, at - d + n]), PackedColorArray([tint]), quad_uvs, texture)

## 한 줄기당 사각형 하나. 가는 심은 연속되어 안전한 틈처럼 보이지 않는다.
static func beam(ci: CanvasItem, a: Vector2, b: Vector2, width: float, opacity := 1.0) -> void:
	stamp(ci, "beam", (a + b) * 0.5, Vector2(a.distance_to(b), width), Color(1, 1, 1, opacity), (b - a).angle())

static func charge(ci: CanvasItem, at: Vector2, strength: float, tint: Color) -> void:
	var frame := mini(3,int(clampf(strength,0.0,1.0)*4))
	stamp_texture(ci, EffectArt.texture("charge",frame), at, Vector2.ONE * (30.0 + 55.0 * strength), Color(tint, strength * 0.85), 0.0)

## 튜토리얼의 단독 탄도 같은 가늘어지는 꼬리로 표시한다.
static func tail(ci: CanvasItem, at: Vector2, direction: Vector2, length: float, width: float, color: Color) -> void:
	var d := direction.normalized()
	if d == Vector2.ZERO: return
	var n := Vector2(-d.y, d.x) * width * 0.5
	ci.draw_polygon(PackedVector2Array([at + n * 1.5, at - n * 1.5, at - d * length]), PackedColorArray([Color(Color("172b3a"),color.a), Color(Color("172b3a"),color.a), Color(0.09, 0.17, 0.23, 0.0)]))
	ci.draw_polygon(PackedVector2Array([at + n, at - n, at - d * length]), PackedColorArray([color, color, Color(color, 0.0)]))

## 실제 이동 궤적을 잇는 연속 띠. 분절 텍스처의 빈 여백을 반복하지 않는다.
static func ribbon(ci: CanvasItem, path: PackedVector2Array, width: float, color: Color) -> void:
	if path.size()<2: return
	var distances := PackedFloat32Array([0.0])
	for i in range(1,path.size()): distances.append(distances[-1]+path[i-1].distance_to(path[i]))
	var total := maxf(1.0,distances[-1])
	var indices := PackedInt32Array()
	for i in range(1,path.size()):
		var k := i*2
		indices.append_array(PackedInt32Array([k-2,k-1,k,k-1,k+1,k]))
	for layer in 3:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		var scale: float = [1.35,1.0,0.34][layer]
		var tint := Color(Color("101e2c"),color.a) if layer==0 else (color if layer==1 else color.lightened(0.7))
		for i in path.size():
			var d := path[maxi(0,i-1)]-path[mini(path.size()-1,i+1)]
			var normal := d.normalized().orthogonal()
			var remaining := 1.0-distances[i]/total
			var half_width := width*0.5*scale*remaining
			points.append(path[i]+normal*half_width)
			points.append(path[i]-normal*half_width)
			var c := Color(tint,tint.a*sqrt(remaining))
			colors.append(c)
			colors.append(c)
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(),indices,points,colors)

## 고리는 기존 분할 수를 보존한 하나의 텍스처 메시로 그린다.
static func arc(ci: CanvasItem, at: Vector2, radius: float, a0: float, a1: float, count: int, width: float, opacity := 1.0) -> void:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for j in count:
		var f := j / float(count - 1)
		for side in 2:
			points.append(at + Vector2.from_angle(lerpf(a0, a1, f)) * maxf(0.1, radius + width * (0.5 if side == 0 else -0.5)))
			uvs.append(Vector2(f, float(side)))
		if j > 0:
			var k := j * 2
			indices.append_array(PackedInt32Array([k - 2, k, k - 1, k - 1, k, k + 1]))
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), indices, points, PackedColorArray([Color(1, 1, 1, opacity)]), uvs, PackedInt32Array(), PackedFloat32Array(), tex("beam").get_rid())
