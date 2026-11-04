extends SceneTree
## 실제 런타임 셀·원점·시간 순서를 렌더한 뒤 종료한다.
const Art := preload("res://scripts/effect_art.gd")
const Combat := preload("res://scripts/combat_art.gd")
var tick := 0

class Board extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(0,0,1280,1005),Color("101e2c"))
		draw_string(ThemeDB.fallback_font,Vector2(24,30),"PARRY PIERCE / COMBAT FX 0.143 / registered frames",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("fff8d8"))
		var row := 0
		for family in Art.FAMILIES:
			var y := 50+row*85
			draw_rect(Rect2(180,y,1080,80),Color("344f60") if row%2==0 else Color("172b3a"))
			draw_string(ThemeDB.fallback_font,Vector2(24,y+44),family,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("adc6c0"))
			for f in Art.FAMILIES[family]:
				var at := Vector2(270+f*180,y+40)
				Combat.stamp_texture(self,Art.texture(family,f),at,Vector2.ONE*76,Color.WHITE,0)
			row += 1

func _initialize() -> void:
	Art.warm()
	root.size = Vector2i(1280,1005)
	root.title = "Effects catalog / auto-close"
	var board := Board.new()
	board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(board)

func _process(_dt: float) -> bool:
	tick += 1
	if tick == 2:
		root.size = Vector2i(1280,1005)
		root.content_scale_size = Vector2i(1280,1005)
	if tick == 5: _capture()
	return false

func _capture() -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/effects-v0143-catalog.png")
	print("EFFECT CATALOG ",err)
	quit(err)
