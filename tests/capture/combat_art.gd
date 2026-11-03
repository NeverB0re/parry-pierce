extends SceneTree
## 카탈로그와 실제 줌의 명암 대비를 렌더한 뒤 자동 종료한다.
const Art := preload("res://scripts/combat_art.gd")
const Projectiles := preload("res://scripts/projectiles.gd")
const MeleeWarn := preload("res://scripts/melee_warn.gd")
const Player := preload("res://scripts/player.gd")
var tick := 0
var catalog := false

class Context extends Node2D:
	const HEAT_MAX := 3
	var heat := 0
	var wingman_t := 0.0
	func heat_level() -> float: return 0.0

class Board extends Node2D:
	var catalog := false
	func _draw() -> void:
		if catalog:
			draw_rect(Rect2(0, 0, 1280, 750), Color("172b3a"))
			var names: Array = Art.NAMES.duplicate()
			names.append_array(["warning_purple", "energy_neutral", "crack_low", "crack_high", "muzzle"])
			for kind in range(1, 4):
				for frame in (11 if kind == 1 else 9): names.append("explosion_%d_%02d" % [kind, frame])
			for i in names.size():
				var p := Vector2((i % 11) * 116, (i / 11) * 145)
				Art.stamp(self, names[i], p + Vector2(56, 58), Vector2.ONE * 96.0)
				draw_string(ThemeDB.fallback_font, p + Vector2(4, 127), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
			return
		for row in 2:
			for col in 2:
				var p := Vector2(col * 640, row * 375)
				draw_rect(Rect2(p, Vector2(640, 375)), Color("172b3a") if row == 0 else Color("aeb7ae"))
				draw_rect(Rect2(p + Vector2(0, 345), Vector2(640, 30)), Color("172b3a"))
				draw_string(ThemeDB.fallback_font, p + Vector2(10, 366), "ZOOM 0.54" if col == 0 else "AIM ZOOM 0.459", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)

class Signals extends Node2D:
	var shots := Projectiles.new()
	func _draw() -> void:
		shots.draw(self)
		Art.beam(self, Vector2(60, 300), Vector2(600, 300), 28.0)
		Art.stamp(self, "beam_end", Vector2(600, 300), Vector2.ONE * 32.0)
		Art.arc(self, Vector2(860, 320), 95.0, 0.0, TAU, 48, 28.0)
		MeleeWarn.zone(self, PackedVector2Array([Vector2(80, 430), Vector2(500, 430), Vector2(500, 600), Vector2(80, 600)]), 2, 1.0)
		MeleeWarn.tag(self, Vector2(290, 505), 1, 1.0)
		MeleeWarn.arc_trace(self, Vector2(650, 460), 110.0, 0.0, PI, 1.0)
		Art.charge(self, Vector2(650, 430), 0.8, Color("ffda52"))
		Art.beam(self, Vector2(1030, 250), Vector2(1030, 600), 210.0, 0.9)

func _initialize() -> void:
	root.size = Vector2i(1280, 750)
	root.title = "Combat art / auto-close"
	catalog = OS.get_cmdline_user_args().has("--catalog")
	Art.warm()
	var b := Board.new()
	b.catalog = catalog
	root.add_child(b)
	if catalog: return
	for row in 2:
		for col in 2:
			var signals := Signals.new()
			signals.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			signals.position = Vector2(col * 640 + 12, row * 375 + 10)
			signals.scale = Vector2.ONE * (0.54 if col == 0 else 0.459)
			root.add_child(signals)
			for k in 5:
				for mine in 2:
					signals.shots.spawn(Vector2(120 + k * 205, 70 + mine * 110), Vector2.DOWN * 150, 4, 0.0, 0.0, k)
					if mine == 1: signals.shots.mine[signals.shots.size() - 1] = 1
			var context := Context.new()
			signals.add_child(context)
			var p := Player.new()
			p.main = context
			context.add_child(p)
			p.reset(Vector2(770, 520), false)
			p.position = Vector2(770, 520)
			p.aim = Vector2.UP
			p.invuln = 1.0

func _process(_dt: float) -> bool:
	tick += 1
	if tick == 5: _capture()
	return false

func _capture() -> void:
	await RenderingServer.frame_post_draw
	var name := "combat-catalog-v0134" if catalog else "combat-visibility-v0134"
	var err := root.get_texture().get_image().save_png("res://docs/art/" + name + ".png")
	print("COMBAT CAPTURE ", name, " ", err)
	quit(err)
