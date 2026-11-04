## 역할별 UI: 글꼴·팔레트는 공유하고 메뉴·양식·계기는 서로 다른 형태로 만든다.
const UiFont := preload("res://scripts/ui_font.gd")
const C_BG := Color("172b3a")
const C_BG_HOVER := Color("294553")
const C_BG_PRESS := Color("3b443e")
const C_EDGE := Color("63858a")
const C_GOLD := Color("f1cf8d")
const C_TEXT := Color("f1deba")
const C_DIM := Color("9aafad")
const C_TITLE := Color("fff0ce")
const C_INK := Color("0c1822")
static var _button_boxes := {}
static var _knob: Texture2D

## 선택 표시를 그려도 글자와 클릭 영역은 움직이지 않는 텍스트 메뉴.
class TextMenuButton extends Button:
	func _ready() -> void:
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
	func _draw() -> void:
		if disabled or not (has_focus() or is_hovered()): return
		var color := Color("f1cf8d") if not is_pressed() else Color("fff0ce")
		var width := get_theme_font("font").get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,get_theme_font_size("font_size")).x
		var x := size.x*0.5
		var y := floorf(size.y*0.5)
		var offset := minf(width*0.5+20,size.x*0.5-8)
		for side in [-1,1]:
			var at := Vector2(floorf(x+offset*side),y)
			draw_colored_polygon(PackedVector2Array([at+Vector2(0,-4),at+Vector2(4,0),at+Vector2(0,4),at-Vector2(4,0)]),color)
		draw_line(Vector2(floorf(x-minf(width*0.3,48)),size.y-4),Vector2(ceilf(x+minf(width*0.3,48)),size.y-4),Color(color,0.65),2)

static func menu_button(b: Button, font: Font, size: int) -> void:
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",size)
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 32
	empty.content_margin_right = 32
	for state in ["normal","hover","pressed","focus","disabled"]: b.add_theme_stylebox_override(state,empty)
	for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state,C_TITLE if state!="font_color" else C_TEXT)
	b.add_theme_color_override("font_disabled_color",C_DIM.darkened(0.35))
	b.add_theme_color_override("font_outline_color",C_INK)
	b.add_theme_constant_override("outline_size",3)

## 작은 창이나 터치 메뉴의 큰 글자가 화면을 벗어나지 않게 전체 판만 맞춘다.
class FitCenter extends CenterContainer:
	var bottom_inset := 0.0
	var vertical_clearance := 32.0
	var _last_view := Vector2.ZERO
	var _last_min := Vector2.ZERO
	func _ready() -> void:
		set_anchors_preset(Control.PRESET_TOP_LEFT)
	func _process(_dt: float) -> void:
		if not is_visible_in_tree(): return
		var vp := get_viewport_rect().size
		var minimum := get_combined_minimum_size()
		if vp==_last_view and minimum==_last_min: return
		_last_view = vp
		_last_min = minimum
		var factor := minf(1.0,minf((vp.x-32)/maxf(1,minimum.x),(vp.y-vertical_clearance-bottom_inset)/maxf(1,minimum.y)))
		scale = Vector2.ONE*factor
		size = Vector2(vp.x,vp.y-bottom_inset)/factor

class ResponsiveScreen extends MarginContainer:
	var _last_view := Vector2.ZERO
	var _last_min := Vector2.ZERO
	func _ready() -> void:
		set_anchors_preset(Control.PRESET_TOP_LEFT)
	func _process(_dt: float) -> void:
		if not is_visible_in_tree(): return
		var vp := get_viewport_rect().size
		var minimum := get_combined_minimum_size()
		if vp==_last_view and minimum==_last_min: return
		_last_view = vp
		_last_min = minimum
		var factor := minf(1.0,minf((vp.x-8)/maxf(1,minimum.x),(vp.y-8)/maxf(1,minimum.y)))
		scale = Vector2.ONE*factor
		size = vp/factor

class ConsoleBox extends StyleBox:
	var bg := Color("172b3a")
	var edge := Color("63858a")
	var shadow := 4
	var selected := false
	func _draw(canvas: RID, r: Rect2) -> void:
		var cut := minf(6.0,minf(r.size.x,r.size.y)*0.15)
		var p := PackedVector2Array([r.position+Vector2(cut,0),r.position+Vector2(r.size.x-cut,0),r.position+Vector2(r.size.x,cut),r.end-Vector2(0,cut),r.end-Vector2(cut,0),r.position+Vector2(cut,r.size.y),r.position+Vector2(0,r.size.y-cut),r.position+Vector2(0,cut)])
		if shadow>0 and bg.a>0:
			var shifted := PackedVector2Array()
			for q in p: shifted.append(q+Vector2(shadow,shadow))
			RenderingServer.canvas_item_add_polygon(canvas,shifted,PackedColorArray([Color(0.02,0.04,0.06,0.8)]))
		if bg.a>0: RenderingServer.canvas_item_add_polygon(canvas,p,PackedColorArray([bg]))
		p.append(p[0])
		RenderingServer.canvas_item_add_polyline(canvas,p,PackedColorArray([edge]),2.0)
		var cap := Color("f1deba") if selected else Color("adc6c0")
		cap.a = edge.a*0.8
		for q in [r.position+Vector2(9,4),r.end-Vector2(27,6)]:
			RenderingServer.canvas_item_add_rect(canvas,Rect2(q,Vector2(18,2)),cap)
		if selected:
			RenderingServer.canvas_item_add_rect(canvas,Rect2(r.position+Vector2(5,10),Vector2(3,maxf(2,r.size.y-20))),edge)

static func _box(bg: Color, edge: Color, shadow := 4, selected := false) -> ConsoleBox:
	var sb := ConsoleBox.new()
	sb.bg = bg
	sb.edge = edge
	sb.shadow = shadow
	sb.selected = selected
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

static func panel(margin := 22) -> StyleBox:
	var sb := _box(Color("142733"),C_EDGE,6)
	sb.set_content_margin_all(margin)
	return sb

static func button(b: Button, font: Font, size: int) -> void:
	if _button_boxes.is_empty():
		_button_boxes = {"normal":_box(C_BG,C_EDGE),"hover":_box(C_BG_HOVER,C_GOLD,4,true),"pressed":_box(C_BG_PRESS,C_GOLD,2,true),"focus":_box(Color.TRANSPARENT,C_GOLD,0,true),"disabled":_box(Color("16242e"),Color("3c535b"),0)}
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",size)
	for state in _button_boxes: b.add_theme_stylebox_override(state,_button_boxes[state])
	for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state,C_TITLE if state!="font_color" else C_TEXT)
	b.add_theme_color_override("font_disabled_color",C_DIM.darkened(0.22))
	b.add_theme_color_override("font_outline_color",C_INK)
	b.add_theme_constant_override("outline_size",2)

static func title(l: Label, size: int, col := C_TITLE) -> void:
	l.add_theme_font_override("font",UiFont.bold())
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",col)
	l.add_theme_color_override("font_outline_color",C_INK)
	l.add_theme_constant_override("outline_size",4)

static func slider(s: HSlider) -> void:
	for state in ["slider","grabber_area","grabber_area_highlight"]:
		var box := StyleBoxFlat.new()
		box.bg_color = C_INK if state=="slider" else (C_GOLD if state=="grabber_area_highlight" else C_EDGE)
		box.set_border_width_all(1)
		box.border_color = C_INK
		box.content_margin_top = 4
		box.content_margin_bottom = 4
		s.add_theme_stylebox_override(state,box)
	if _knob==null:
		var img := Image.create(14,22,false,Image.FORMAT_RGBA8)
		img.fill(C_INK)
		img.fill_rect(Rect2i(2,2,10,18),C_TEXT)
		img.fill_rect(Rect2i(6,5,2,12),C_EDGE)
		_knob = ImageTexture.create_from_image(img)
	for state in ["grabber","grabber_highlight","grabber_disabled"]: s.add_theme_icon_override(state,_knob)

## HUD와 직접 그리는 화면에도 같은 장갑 틀을 쓴다. 치수·입력 판정은 호출자가 소유한다.
static var _plates := {}
static func plate(ci: CanvasItem, rect: Rect2, accent := C_EDGE, opacity := 1.0) -> void:
	var key := str(accent)+str(opacity)
	if not _plates.has(key): _plates[key] = _box(Color(C_BG,0.94*opacity),Color(accent,opacity),0)
	ci.draw_style_box(_plates[key],rect)
