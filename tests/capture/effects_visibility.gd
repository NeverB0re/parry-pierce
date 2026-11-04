extends SceneTree
## 기본/조준 줌, 어둡고 밝은 바탕의 실제 클래스 렌더 비교.
const Fx := preload("res://scripts/fx.gd")
const Player := preload("res://scripts/player.gd")
const Common := preload("res://tests/capture/combat_art.gd")
var tick := 0

class Board extends Node2D:
	func _draw() -> void:
		for row in 2:
			for col in 2:
				var at := Vector2(col*640,row*360)
				draw_rect(Rect2(at,Vector2(640,360)),Color("172b3a") if row==0 else Color("aeb7ae"))
				draw_rect(Rect2(at+Vector2(0,330),Vector2(640,30)),Color("101e2c"))
				draw_string(ThemeDB.fallback_font,at+Vector2(12,352),"ZOOM 0.54" if col==0 else "AIM ZOOM 0.459",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)

func _initialize() -> void:
	root.size = Vector2i(1280,720)
	root.title = "Effect visibility / auto-close"
	root.add_child(Board.new())
	for row in 2:
		for col in 2:
			var panel := Node2D.new()
			panel.position = Vector2(col*640+12,row*360+8)
			panel.scale = Vector2.ONE*(0.54 if col==0 else 0.459)
			root.add_child(panel)
			var fx := Fx.new()
			panel.add_child(fx)
			for i in 4:
				fx.mark(["impact","parry","intercept","deflect"][i],Vector2(160+i*280,110),120,0.18)
			fx.sprite(Vector2(170,350),1,200,0.45)
			fx.sprite(Vector2(450,350),2,220,0.45)
			fx.sprite(Vector2(730,350),3,220,0.45)
			fx.mark("smoke",Vector2(1000,350),160,0.7)
			fx.streak(Vector2(100,550),Vector2(650,550),Color("83f0ed"))
			fx.step(0.07)
			var context := Common.Context.new()
			panel.add_child(context)
			var player := Player.new()
			player.main = context
			context.add_child(player)
			player.reset(Vector2(650,550),false)
			player.aim = Vector2.UP
			player.invuln = 1.0

func _process(_dt: float) -> bool:
	tick += 1
	if tick==5: _capture()
	return false

func _capture() -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/effects-v0143-visibility.png")
	print("EFFECT VISIBILITY ",err)
	quit(err)
