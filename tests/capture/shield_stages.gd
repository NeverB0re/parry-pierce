extends SceneTree
const Player := preload("res://scripts/player.gd")
var tick := 0
class Context extends Node:
	const HEAT_MAX := 3
	var wingman_t := 0.0
	var heat := 0
	func heat_level() -> float: return heat * 0.5

class Board extends Node2D:
	func _draw() -> void:
		for row in 2:
			for col in 6:
				var p := Vector2(col * 213, row * 350)
				draw_rect(Rect2(p, Vector2(213, 350)), Color("172b3a") if row == 0 else Color("aeb7ae"))
				var labels := ["NORMAL", "INVULNERABLE", "1 HIT / CRACKED", "2 HITS / BREAK", "2 HITS / GONE", "3 HITS / DAMAGE"]
				draw_rect(Rect2(p + Vector2(0, 270), Vector2(213, 80)), Color("172b3a"))
				draw_string(ThemeDB.fallback_font, p + Vector2(8, 298), labels[col], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
				draw_string(ThemeDB.fallback_font, p + Vector2(8, 320), "ZOOM 0.54 / BODY 80", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("adc6c0"))

func _initialize() -> void:
	root.size = Vector2i(1280, 700)
	root.title = "Body invulnerability and graze stages / auto-close"
	root.add_child(Board.new())
	for row in 2:
		for col in 6:
			var c := Context.new()
			root.add_child(c)
			var p := Player.new()
			p.main = c
			c.add_child(p)
			p.reset(Vector2(col * 213 + 106, row * 350 + 120), false)
			p.scale = Vector2.ONE * 0.54
			p.aim = Vector2.DOWN
			if col in [1, 5]: p.invuln = 1.0
			if col == 2:
				c.heat = 1
				p.graze_flash = 0.6
			if col in [3, 4]: c.heat = 2
			if col == 3: p.graze_flash = 0.8
			if col > 1:
				p.heat_cells = c.heat
				p.heat_vis = 1.0
			if col == 5: p.heat_break = 0.5

func _process(_dt: float) -> bool:
	tick += 1
	if tick == 5: _capture()
	return false

func _capture() -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/body-shield-v0133.png")
	print("SHIELD STAGES ", err)
	quit(err)
