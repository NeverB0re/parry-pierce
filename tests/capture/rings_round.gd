extends SceneTree
## 같은 정사각 표시 크기로 이전/보정 링을 직접 비교한다.
const Art := preload("res://scripts/effect_art.gd")
const Combat := preload("res://scripts/combat_art.gd")
var tick := 0

class Board extends Node2D:
	var before: Array[Texture2D] = []
	func _ready() -> void:
		for family in ["shock","sync"]:
			for frame in 6:
				var path := "res://logs/fx144-baseline/art/original/effects/%s_%d.png"%[family,frame]
				before.append(ImageTexture.create_from_image(Image.load_from_file(path)))
	func _draw() -> void:
		draw_rect(Rect2(0,0,1280,680),Color("101e2c"))
		draw_string(ThemeDB.fallback_font,Vector2(24,30),"RING ROUNDNESS / same scale / before and after",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("fff8d8"))
		for row in 4:
			var y := 55+row*150
			draw_rect(Rect2(220,y,1040,140),Color("344f60") if row%2==0 else Color("172b3a"))
			var family := "shock" if row<2 else "sync"
			draw_string(ThemeDB.fallback_font,Vector2(22,y+76),("BEFORE / " if row%2==0 else "AFTER / ")+family,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("adc6c0"))
			for frame in 6:
				var at := Vector2(310+frame*170,y+70)
				# 보정 중심·외곽 가이드: 도트가 같은 원주를 따르는지 확인한다.
				if row%2==1:
					draw_line(at-Vector2(8,0),at+Vector2(8,0),Color("63858a"))
					draw_line(at-Vector2(0,8),at+Vector2(0,8),Color("63858a"))
				var texture: Texture2D = before[(0 if row<2 else 6)+frame] if row%2==0 else Art.texture(family,frame)
				Combat.stamp_texture(self,texture,at,Vector2.ONE*128,Color.WHITE,0)

func _initialize() -> void:
	Art.warm()
	root.title = "Ring comparison / auto-close"
	var board := Board.new()
	board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(board)

func _process(_dt: float) -> bool:
	tick += 1
	if tick==2:
		root.size = Vector2i(1280,680)
		root.content_scale_size = Vector2i(1280,680)
	if tick==5: _capture()
	return false

func _capture() -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/effects-v0144-rings-compare.png")
	print("ROUND RING CAPTURE ",err)
	quit(err)
