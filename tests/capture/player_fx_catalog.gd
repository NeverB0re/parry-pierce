extends SceneTree
## 새 아군 효과 PNG를 원본 파일에서 읽어 렌더한다. 자동 캡처·종료.

class Catalog extends Node2D:
	var textures: Array[Texture2D] = []
	var names: Array[String] = []
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1280, 800), Color("172b3a"))
		for i in textures.size():
			var p := Vector2(120 + (i % 7) * 176, 78 + (i / 7) * 155)
			draw_texture_rect(textures[i], Rect2(p - Vector2(48, 48), Vector2(96, 96)), false)
			draw_string(ThemeDB.fallback_font, p + Vector2(-60, 66), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f1deba"))


func _initialize() -> void:
	root.size = Vector2i(1280, 800)
	root.title = "Player FX assets (auto-close)"
	var catalog := Catalog.new()
	catalog.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for strength in 3:
		for f in 4:
			catalog.names.append("exhaust_%d_%d" % [strength, f])
	catalog.names.append_array(["shield", "parry", "flash", "spark", "aura", "hook", "charge", "tail", "crack_low", "crack_high", "smoke_0", "smoke_1", "wingman_0", "wingman_1", "wingman_2", "wingman_3"])
	for name in catalog.names:
		catalog.textures.append(ImageTexture.create_from_image(Image.load_from_file("res://art/original/player/" + name + ".png")))
	root.add_child(catalog)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/player-fx-catalog-v1.png")
	print("CATALOG ", err)
	quit(err)
