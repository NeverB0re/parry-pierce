extends RefCounted
## 무적은 청백 벌집 실드, 잔탄 전용 방어는 작고 옅게. 기존 호출·크기·점멸 시점 유지.
const Sprites := preload("res://scripts/sprites.gd")


static func draw_damage(ci: CanvasItem, center: Vector2, r: float, hits: int, flash: float, now: float) -> void:
	if hits <= 0 or (hits >= 2 and flash <= 0.0):
		return
	var zoom := maxf(0.1, absf(ci.get_global_transform_with_canvas().get_scale().x))
	if hits == 1:
		var offset := Vector2(sin(now * 90.0), cos(now * 73.0)) * flash * 3.5
		var c := center + offset
		for k in 3:
			var start := k * TAU / 3.0 + 0.07
			var end := (k + 1) * TAU / 3.0 - 0.07
			ci.draw_arc(c, r, start, end, 24, Color(0.01, 0.03, 0.07, 0.85), 4.5 / zoom)
			ci.draw_arc(c, r, start, end, 24, Color(0.55, 0.9, 1.0, 0.7 + flash * 0.3), 1.8 / zoom)
		var size := Vector2.ONE * r * 2.0
		ci.draw_texture_rect(Sprites.player_tex("shield"), Rect2(c - size * 0.5, size), false, Color(0.5, 0.85, 1.0, 0.18))
		# 외곽 틈과 이어지는 균열 세 줄. 무적 몸체 테두리와 구별한다.
		for k in 3:
			var d := Vector2.from_angle(k * TAU / 3.0)
			var points := PackedVector2Array([c + d * r, c + d.rotated(0.12) * r * 0.76, c + d.rotated(-0.05) * r * 0.5])
			ci.draw_polyline(points, Color(0.5, 0.9, 1.0, 0.85), 1.5 / zoom)
	else:
		for k in 6:
			var angle := k * TAU / 6.0
			var at := center + Vector2.from_angle(angle) * r * (1.0 + (1.0 - flash) * 0.35)
			var size := Vector2.ONE * 12.0 * flash
			ci.draw_texture_rect(Sprites.player_tex("spark"), Rect2(at - size * 0.5, size), false, Color(0.55, 0.9, 1.0, flash))


static func draw(ci: CanvasItem, center: Vector2, r: float, a: float, now: float, full := true) -> void:
	# 화면 축소에도 끊기지 않는 외곽이 무적의 주 표시다. 벌집은 안쪽 질감으로만 쓴다.
	var zoom := maxf(0.1, absf(ci.get_global_transform_with_canvas().get_scale().x))
	var pulse := 0.94 + 0.06 * sin(now * 7.0)
	var opacity := a * pulse
	ci.draw_circle(center, r, Color(0.1, 0.65, 0.95, opacity * (0.1 if full else 0.04)))
	ci.draw_arc(center, r, 0.0, TAU, 64, Color(0.015, 0.04, 0.09, opacity), (6.5 if full else 4.0) / zoom)
	ci.draw_arc(center, r, 0.0, TAU, 64, Color(0.25, 0.85, 1.0, opacity), (3.5 if full else 1.6) / zoom)
	if full:
		ci.draw_arc(center, r - 0.5 / zoom, 0.0, TAU, 64, Color(0.85, 1.0, 1.0, opacity), 1.5 / zoom)
	var size := Vector2.ONE * (r * 2.08)
	ci.draw_texture_rect(Sprites.player_tex("shield"), Rect2(center - size * 0.5, size), false,
		Color(0.5, 0.9, 1.0, opacity * (0.22 if full else 0.1)))
