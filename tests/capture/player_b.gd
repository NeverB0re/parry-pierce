extends SceneTree
## B 기체 64×64 프레임 시각 검수. 사용자 저장을 읽거나 게임 씬을 실행하지 않는다.
## 창은 약 1초 후 캡처하고 자동 종료. 실행 인자: -- --out=<폴더>

const NAMES := ["l2", "l1", "m", "r1", "r2"]
var frames: Array[Texture2D] = []
var attacks: Array[Texture2D] = []
var compare := false
var out := "res://docs/art/"
var canvas: Board
var ticks := 0


class Board extends Node2D:
	var frames: Array[Texture2D]
	var attacks: Array[Texture2D]
	var compare := false
	var bank_index := 0
	var font: Font = ThemeDB.fallback_font

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1280, 720), Color("142b3b"))
		if compare:
			_draw_compare()
			return
		draw_string(font, Vector2(28, 36), "B INTERCEPTOR / 64 x 64 / IDLE BANKING", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f1deba"))
		var names := ["LEFT 2", "LEFT 1", "NEUTRAL", "RIGHT 1", "RIGHT 2"]
		for i in 5:
			var p := Vector2(152 + 244 * i, 200)
			draw_rect(Rect2(p - Vector2(112, 128), Vector2(224, 256)), Color("203b4b"))
			draw_texture_rect(frames[i], Rect2(p - Vector2(128, 128), Vector2(256, 256)), false)
			draw_line(p + Vector2(-4, 0), p + Vector2(4, 0), Color("63858a"))
			draw_string(font, p + Vector2(-40, 150), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("adc6c0"))
			# 실제 게임은 셀을 월드 72단위로 그린다. 줌 1.0 / 0.65 크기를 나란히 대조한다.
			draw_texture_rect(frames[i], Rect2(Vector2(p.x - 36, 390), Vector2(72, 72)), false)
			draw_texture_rect(frames[i], Rect2(Vector2(p.x - 23.4, 490), Vector2(46.8, 46.8)), false)
		draw_string(font, Vector2(28, 385), "72 px CELL / ZOOM 1.0", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("adc6c0"))
		draw_string(font, Vector2(28, 485), "72 px CELL / ZOOM 0.65", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("adc6c0"))
		draw_string(font, Vector2(28, 590), "ROTATION + BANK CYCLE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("adc6c0"))
		for i in 5:
			draw_set_transform(Vector2(152 + 244 * i, 650), i * PI / 4.0)
			draw_texture_rect(frames[bank_index], Rect2(-48, -48, 96, 96), false)
		draw_set_transform(Vector2.ZERO)

	func _draw_compare() -> void:
		draw_string(font, Vector2(28, 32), "B INTERCEPTOR / SAME SILHOUETTE / SELECTIVE ENERGY PANELS", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("f1deba"))
		draw_string(font, Vector2(28, 65), "IDLE / 3x", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("adc6c0"))
		draw_string(font, Vector2(28, 285), "ATTACK / 3x", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffe4a0"))
		draw_string(font, Vector2(28, 510), "72 px CELL / IDLE + ATTACK", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("adc6c0"))
		draw_string(font, Vector2(28, 615), "STATE SWITCH + ROTATION", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("adc6c0"))
		for i in 5:
			var x := 152.0 + 244.0 * i
			for row in 2:
				var p := Vector2(x, 165 + 220 * row)
				draw_rect(Rect2(p - Vector2(100, 96), Vector2(200, 192)), Color("203b4b"))
				var tex: Texture2D = frames[i] if row == 0 else attacks[i]
				draw_texture_rect(tex, Rect2(p - Vector2(96, 96), Vector2(192, 192)), false)
			draw_texture_rect(frames[i], Rect2(x - 76, 525, 72, 72), false)
			draw_texture_rect(attacks[i], Rect2(x + 4, 525, 72, 72), false)
			draw_set_transform(Vector2(x, 665), i * PI / 4.0)
			var tex: Texture2D = frames[i] if bank_index % 2 == 0 else attacks[i]
			draw_texture_rect(tex, Rect2(-40, -40, 80, 80), false)
			draw_set_transform(Vector2.ZERO)


func _initialize() -> void:
	compare = OS.get_cmdline_user_args().has("--compare")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	root.size = Vector2i(1280, 720)
	root.title = "Parry Pierce — B sprite check (auto-close)"
	for name in NAMES:
		var image := Image.load_from_file("res://art/original/player/player_b_idle_%s.png" % name)
		if image == null or image.get_size() != Vector2i(64, 64):
			push_error("64×64 프레임이 없음: " + name)
			quit(1)
			return
		frames.append(ImageTexture.create_from_image(image))
		if compare:
			var attack := Image.load_from_file("res://art/original/player/player_b_attack_%s.png" % name)
			if attack == null or attack.get_size() != Vector2i(64, 64):
				push_error("64×64 공격 프레임이 없음: " + name)
				quit(1)
				return
			attacks.append(ImageTexture.create_from_image(attack))
	canvas = Board.new()
	canvas.frames = frames
	canvas.attacks = attacks
	canvas.compare = compare
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(canvas)


func _process(_delta: float) -> bool:
	ticks += 1
	canvas.bank_index = [2, 1, 0, 1, 2, 3, 4, 3][int(ticks / 6.0) % 8]
	canvas.queue_redraw()
	if ticks == 55:
		await RenderingServer.frame_post_draw
		var path := out.path_join("player-b-attack-64-review-v1.png" if compare else "player-b-64-review-v1.png")
		var err := root.get_texture().get_image().save_png(path)
		print("REVIEW ", path, " result ", err)
		quit(0 if err == OK else 1)
	return false
