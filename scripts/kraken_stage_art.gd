extends RefCounted
## 정비 갱도 이미지의 유효 사각형을 등록 시 한 번만 읽는다.
const BASE := "res://art/original/kraken_stage/"
const NAMES := ["recess", "bridge", "rib", "wall", "ceiling", "platform"]
static var textures: Dictionary[String, Texture2D] = {}
static var bounds: Dictionary[String, Rect2] = {}


static func warm() -> void:
	if not textures.is_empty():
		return
	for name in NAMES:
		var texture: Texture2D = load(BASE + name + ".png")
		textures[name] = texture
		bounds[name] = Rect2(texture.get_image().get_used_rect())


static func draw(canvas: CanvasItem, name: String, rect: Rect2, tint := Color.WHITE) -> void:
	canvas.draw_texture_rect_region(textures[name], rect, bounds[name], tint)
