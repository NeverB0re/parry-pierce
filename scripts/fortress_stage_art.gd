extends RefCounted
## 요새 무대의 고정 재질. 경계/발판/압착판 판정과 시간은 기존 코드가 담당한다.
const BASE := "res://art/original/fortress_stage/"
const NAMES := ["factory","gantry","pipe","wall","ceiling","platform","press_panel","press_edge"]
static var cache := {}
static var bounds := {}
static func warm() -> void:
	for name in NAMES: tex(name)
static func tex(name: String) -> Texture2D:
	if not cache.has(name):
		var texture: Texture2D = load(BASE+name+".png")
		cache[name]=texture
		bounds[name]=Rect2(texture.get_image().get_used_rect())
	return cache[name]
static func size_at_width(name: String, width: float) -> Vector2:
	tex(name)
	var used: Rect2 = bounds[name]
	return used.size*(width/used.size.x)
static func draw(ci: CanvasItem, name: String, rect: Rect2, tint := Color.WHITE) -> void:
	var texture := tex(name)
	var used: Rect2 = bounds[name]
	ci.draw_texture_rect_region(texture,rect,used,tint)
static func piece(ci: CanvasItem, name: String, uv: Rect2, rect: Rect2) -> void:
	var texture := tex(name)
	var used: Rect2 = bounds[name]
	ci.draw_texture_rect_region(texture,rect,Rect2(used.position+uv.position*used.size,uv.size*used.size))
static func pipe(ci: CanvasItem, at: Vector2, length: float, width := 28.0) -> void:
	# 파이프 몸통만 길이를 맞추고 캡/엘보는 고정 크기로 그린다.
	piece(ci,"pipe",Rect2(0.04,0.16,0.48,0.48),Rect2(at.x,at.y+18,width*0.55,maxf(1,length-46)))
	piece(ci,"pipe",Rect2(0,0,0.65,0.15),Rect2(at.x-2,at.y,width*0.8,22))
	piece(ci,"pipe",Rect2(0,0.73,1,0.27),Rect2(at.x,at.y+length-40,width,40))
static func press_tiles(top: float, bottom: float, half_width: float) -> Array[Rect2]:
	var result: Array[Rect2] = []
	var area := Rect2(-half_width,top-200,half_width*2,bottom-top+200)
	var y := bottom-100-520
	while y+520>area.position.y:
		for k in 4:
			var tile := Rect2(-half_width+k*half_width*0.5,y,half_width*0.5,520)
			var clipped := tile.intersection(area)
			if clipped.has_area(): result.append(clipped)
		y-=520
	return result
static func press(ci: CanvasItem, top: float, bottom: float, half_width: float) -> void:
	ci.draw_rect(Rect2(-half_width,top-200,half_width*2,bottom-top+200),Color("172b3a"))
	for tile in press_tiles(top,bottom,half_width):
		# 각 패널은 이동판 아래를 기준으로 반복한다. 천장 위쪽 잘림은 같은 UV 비율을 쓴다.
		var origin_y := bottom-620-ceilf((bottom-620-tile.position.y)/520-0.00001)*520
		var source_y := clampf((tile.position.y-origin_y)/520,0,1)
		piece(ci,"press_panel",Rect2(0,source_y,1,tile.size.y/520),tile)
	for k in 6:
		var x := -1050.0+k*420
		ci.draw_rect(Rect2(x-30,top-200,60,bottom-top+120),Color("10232d"))
		ci.draw_line(Vector2(x-30,top),Vector2(x-30,bottom-80),Color(0.39,0.52,0.54,0.5),3)
	for k in 5: draw(ci,"press_edge",Rect2(-half_width+k*half_width*0.4,bottom-100,half_width*0.4,100))
