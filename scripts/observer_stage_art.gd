extends RefCounted
## 1스테이지의 고정 배경·경계 재질. 이동·용암·발판 판정은 원래 코드가 담당한다.
const BASE := "res://art/original/observer_stage/"
const NAMES := ["spire","arch","chain","wall","ceiling","platform"]
static var cache := {}
static var bounds := {}

static func warm() -> void:
	for name in NAMES: tex(name)

static func tex(name: String) -> Texture2D:
	if not cache.has(name):
		var texture: Texture2D = load(BASE+name+".png")
		cache[name] = texture
		bounds[name] = Rect2(texture.get_image().get_used_rect())
	return cache[name]

static func draw(ci: CanvasItem, name: String, rect: Rect2, tint := Color.WHITE) -> void:
	var texture := tex(name)
	var used: Rect2 = bounds[name]
	var scale := rect.size/used.size
	ci.draw_texture_rect(texture,Rect2(rect.position-used.position*scale,texture.get_size()*scale),false,tint)
