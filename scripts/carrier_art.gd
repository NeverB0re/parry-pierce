extends RefCounted
## Drawing assets registered to the carrier's ship-local and drone-local axes.
const BASE := "res://art/original/carrier/"
const HULL := preload(BASE+"hull.png")
const DECK := preload(BASE+"deck.png")
const BRIDGE := preload(BASE+"bridge.png")
const MAST := preload(BASE+"mast.png")
const HANGAR := preload(BASE+"hangar.png")
const ENGINE := preload(BASE+"engine.png")
const KEEL := preload(BASE+"keel.png")
const DECK_PIVOT := preload(BASE+"deck_pivot.png")
const DECK_BARRELS := preload(BASE+"deck_barrels.png")
const GUN_SOCKET := preload(BASE+"gun_socket.png")
const MANTLET := preload(BASE+"mantlet.png")
const GUN_BARRELS := preload(BASE+"gun_barrels.png")
const FIGHTERS := [preload(BASE+"fighter_0.png"),preload(BASE+"fighter_1.png"),
	preload(BASE+"fighter_2.png"),preload(BASE+"fighter_3.png"),
	preload(BASE+"fighter_4.png"),preload(BASE+"fighter_5.png")]
const HULL_RECT := Rect2(-1820,-198,3680,460)
const DECK_RECT := Rect2(-1900,-238,3800,51)

static func panel(ci: CanvasItem, texture: Texture2D, rect: Rect2, spread: float = 0.0) -> void:
	if spread <= 0.0:
		ci.draw_texture_rect(texture,rect,false)
		return
	var x := -rect.position.x/rect.size.x*texture.get_width()
	var left_source := Rect2(0,0,x,texture.get_height())
	var right_source := Rect2(x,0,texture.get_width()-x,texture.get_height())
	ci.draw_texture_rect_region(texture,Rect2(rect.position-Vector2(spread,0),Vector2(-rect.position.x,rect.size.y)),left_source)
	ci.draw_texture_rect_region(texture,Rect2(spread,rect.position.y,rect.end.x,rect.size.y),right_source)
