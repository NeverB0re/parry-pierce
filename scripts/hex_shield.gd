extends RefCounted
## 무적은 청백 벌집 실드, 잔탄 전용 방어는 작고 옅게. 기존 호출·크기·점멸 시점 유지.
const Sprites := preload("res://scripts/sprites.gd")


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
