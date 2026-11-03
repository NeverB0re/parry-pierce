extends SceneTree
## 현재 기본 줌(0.54)에서 배경 밝기별 주인공·무적·잔탄 방어를 직접 렌더한다.
const Player := preload("res://scripts/player.gd")
var tick := 0
var states := false
class Context extends Node:
	const HEAT_MAX := 3
	var wingman_t := 0.0
	func heat_level() -> float: return 0.0

class Backdrop extends Node2D:
	var states := false
	func _draw() -> void:
		var colors := [Color("142d3c"), Color("56818b"), Color("b6bdaf"), Color("ee982d")]
		var labels := ["DARK", "TEAL METAL", "LIGHT METAL", "HOT BACKGROUND"]
		for row in 3:
			for col in 4:
				var p := Vector2(col * 320, row * 240)
				draw_rect(Rect2(p, Vector2(320, 240)), colors[col])
				for k in 5:
					draw_rect(Rect2(p + Vector2(k * 70, 35), Vector2(26, 150)), colors[col].darkened(0.2))
				draw_rect(Rect2(p + Vector2(0, 194), Vector2(320, 46)), Color("172b3a"))
				var status: String = (["PARRY", "SYNC", "COOLDOWNS"] if states else ["NORMAL", "INVULNERABLE", "SMALL GUARD"])[row]
				draw_string(ThemeDB.fallback_font, p + Vector2(14, 214), status + " / " + labels[col], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)

func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	root.title = "Visibility at gameplay zoom / auto-close"
	states = OS.get_cmdline_user_args().has("--states")
	var backdrop := Backdrop.new()
	backdrop.states = states
	root.add_child(backdrop)
	for row in 3:
		for col in 4:
			var context := Context.new()
			root.add_child(context)
			var p := Player.new()
			p.main = context
			context.add_child(p)
			p.reset(Vector2(col * 320 + 160, row * 240 + 90), false)
			p.aim = Vector2.DOWN
			p.scale = Vector2.ONE * 0.54
			p.invuln = 2.0 if row == 1 else 0.0
			p.small_guard = 0.3 if row == 2 else 0.0
			if states:
				p.invuln = 0.0
				p.small_guard = 0.0
				if row == 0:
					p.parry_active = true
					p.parry_t = 0.2
				elif row == 1:
					p.buffed = true
					p.buff_t = 3.0
				else:
					p.dash_cd = 0.5
					p.charge_cd = 0.6
					p.heat_cells = 1
					p.heat_vis = 1.0

func _process(_dt: float) -> bool:
	tick += 1
	if tick == 5:
		_capture()
	return false

func _capture() -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/player-%svisibility-v0132.png" % ("status-" if states else ""))
	print("VISIBILITY ", err)
	quit(err)
