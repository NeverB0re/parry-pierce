extends SceneTree
## 실제 Player 그리기로 PL-01~07 상태를 렌더한다. 게임 저장·진행·입력은 사용하지 않는다.
const Player := preload("res://scripts/player.gd")
const CASES := ["IDLE", "GLIDE", "DIVE", "HEAT LOW", "HEAT HIGH", "STUN", "SHIELD", "SMALL GUARD", "PARRY", "PERFECT PARRY", "CHARGING", "CHARGED", "EVADE", "CHARGE STRIKE", "DRIVE", "PERFECT DRIVE", "BOOSTED DRIVE", "SYNC", "SYNC STRONG", "SYNC STRIKE", "CHAIN INTERCEPT", "WINGMAN", "WINGMAN ENDING", "COOLDOWNS"]
var players: Array[Node2D] = []
var ticks := 0
var boards: Array[Control] = []

class Context extends Node:
	const HEAT_MAX := 3
	var heat := 0.0
	var wingman_t := 0.0
	var player: Node2D
	func heat_level() -> float:
		return heat
	func wingman_pos() -> Vector2:
		return player.position + Vector2(42, -28)


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	root.title = "Player states / actual renderer / auto-close"
	for page in 2:
		var board := Control.new()
		board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		board.draw.connect(func(): board.draw_rect(Rect2(0, 0, 1280, 720), Color("172b3a")))
		root.add_child(board)
		board.visible = page == 0
		boards.append(board)
	for i in CASES.size():
		var board: Control = boards[i / 12]
		var vp := SubViewport.new()
		vp.size = Vector2i(316, 195)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var context := Context.new()
		vp.add_child(context)
		var p := Player.new()
		p.main = context
		context.player = p
		context.add_child(p)
		p.reset(Vector2(158, 84), false)
		p.scale = Vector2.ONE * 1.45
		p.aim = Vector2.UP
		p.facing = -PI * 0.5
		_setup(p, context, CASES[i])
		players.append(p)
		var image := TextureRect.new()
		image.texture = vp.get_texture()
		image.position = Vector2((i % 4) * 320 + 2, ((i % 12) / 4) * 236 + 4)
		image.size = Vector2(316, 195)
		board.add_child(image)
		var label := Label.new()
		label.text = CASES[i]
		label.position = image.position + Vector2(18, 199)
		label.add_theme_color_override("font_color", Color("f1deba"))
		board.add_child(label)


func _setup(p: Node2D, c: Context, name: String) -> void:
	match name:
		"IDLE": p.aim = Vector2.DOWN
		"GLIDE": p.vel = Vector2(0, 400)
		"DIVE":
			p.aim = Vector2.DOWN
			p.facing = PI * 0.5
			p.vel = Vector2(0, 700)
		"HEAT LOW", "HEAT HIGH":
			c.heat = 0.45 if name == "HEAT LOW" else 0.95
			p.heat_cells = 1
			p.heat_vis = 1.0
		"STUN": p.stun = 0.8
		"SHIELD": p.invuln = 2.0
		"SMALL GUARD": p.small_guard = 0.3
		"PARRY", "PERFECT PARRY":
			p.parry_active = true
			p.parry_t = 0.2 if name == "PARRY" else 0.03
			p.parry_flash = 0.0 if name == "PARRY" else 0.5
		"CHARGING", "CHARGED":
			p.charging = true
			p.charge_t = 0.3 if name == "CHARGING" else 1.0
			p.aim = Vector2.RIGHT
			p.facing = 0.0
		"EVADE", "CHARGE STRIKE", "DRIVE", "PERFECT DRIVE", "BOOSTED DRIVE", "SYNC STRIKE":
			p.position = Vector2(228, 82)
			p.facing = 0.0
			p.aim = Vector2.RIGHT
			p.dash_kind = "dash" if name == "EVADE" else ("charge" if name in ["CHARGE STRIKE", "SYNC STRIKE"] else "power")
			p.dash_t = 0.15
			p.perfect_dash = name == "PERFECT DRIVE"
			p.power_boost = name == "BOOSTED DRIVE"
			p.sync_charge = name == "SYNC STRIKE"
			p.stats.reflect = p.perfect_dash
			for j in 14:
				p.trail.append(p.position - Vector2(j * 12, 0))
		"SYNC", "SYNC STRONG":
			p.buffed = true
			p.buff_t = 3.0
			p.buff_strong = name == "SYNC STRONG"
		"CHAIN INTERCEPT":
			p.chain = 3
			p.chain_t = 3.0
			p.quick_t = 2.0
		"WINGMAN", "WINGMAN ENDING": c.wingman_t = 3.0 if name == "WINGMAN" else 0.5
		"COOLDOWNS":
			p.dash_cd = p.stats.dash_cooldown * 0.5
			p.charge_cd = p.stats.charge_cooldown * 0.5


func _process(_dt: float) -> bool:
	ticks += 1
	for p in players:
		p.queue_redraw()
	if ticks in [12, 24]:
		_capture(ticks / 12)
	return false


func _capture(page: int) -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/player-states-v0131-%d.png" % page)
	print("PLAYER STATES page ", page, " capture ", err)
	if page == 1:
		boards[0].hide()
		boards[1].show()
	else:
		quit(err)
