extends SceneTree
## 같은 런타임 탄을 명암·카메라 배율·회전·밀집 상태에서 렌더한다.
const Art := preload("res://scripts/combat_art.gd")
const Shots := preload("res://scripts/projectiles.gd")
var tick := 0

class ProjectilePanel extends Node2D:
	var shots := Shots.new()
	func _draw() -> void: shots.draw(self)

class Background extends Node2D:
	func _draw() -> void:
		for row in 2:
			for col in 2:
				var p := Vector2(col * 640, row * 360)
				draw_rect(Rect2(p, Vector2(640, 360)), Color("172b3a") if row == 0 else Color("aeb7ae"))
				draw_rect(Rect2(p + Vector2(0, 328), Vector2(640, 32)), Color("172b3a"))
				draw_string(ThemeDB.fallback_font, p + Vector2(12, 350), "ZOOM 0.54 / SMALL < MAIN < HOMING < HEAVY" if col == 0 else "AIM 0.459 / ROTATION + DENSITY", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)

func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	root.title = "Projectile revision / auto-close"
	Art.warm()
	root.add_child(Background.new())
	for row in 2:
		for col in 2:
			var panel := ProjectilePanel.new()
			panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			panel.position = Vector2(col * 640 + 20, row * 360 + 10)
			panel.scale = Vector2.ONE * (0.54 if col == 0 else 0.459)
			root.add_child(panel)
			var kinds := [Shots.Kind.SMALL, Shots.Kind.BOLT, Shots.Kind.HOMING, Shots.Kind.SHELL]
			for k in 4:
				for friendly in 2:
					var at := Vector2(110 + k * 240, 90 + friendly * 130)
					var direction := Vector2.from_angle(-PI * 0.15 + k * 0.5) if col == 1 else Vector2.RIGHT
					panel.shots.spawn(at, direction * 200, 4, 0.4, 0.0, kinds[k])
					var last := panel.shots.size() - 1
					panel.shots.mine[last] = friendly
					if kinds[k] == Shots.Kind.HOMING:
						# 실제 조향을 진행한 기록을 최종 배치 위치로 평행 이동한다.
						var demo := Shots.new()
						var start := Vector2(0, -500)
						demo.spawn(start, direction * 200, 4, 0.4, 0, Shots.Kind.HOMING)
						for frame in 36: demo.step(1.0 / 60.0, start + direction.rotated(PI * 0.5) * 400, start + direction.rotated(PI * 0.5) * 400)
						var shift: Vector2 = at - demo.pos[0]
						var history: PackedVector2Array = demo.wake[0].duplicate()
						for j in history.size(): history[j] += shift
						panel.shots.wake[last] = history
						panel.shots.vel[last] = demo.vel[0]
			for i in 36:
				var at := Vector2(60 + (i % 12) * 82, 360 + (i / 12) * 65)
				panel.shots.spawn(at, Vector2(1, -0.1) * 200, 4, 0.3, 0.0, Shots.Kind.BOLT if i % 11 == 0 else Shots.Kind.SMALL)
			var ship: Texture2D = preload("res://scripts/sprites.gd").ship("b", 0.0)
			var marker := Sprite2D.new()
			marker.texture = ship
			marker.position = Vector2(940, 450)
			marker.scale = Vector2.ONE * 1.25
			panel.add_child(marker)

func _process(_dt: float) -> bool:
	tick += 1
	if tick == 5: _capture()
	return false

func _capture() -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/projectile-visibility-v0136.png")
	print("PROJECTILE CAPTURE ", err)
	quit(err)
