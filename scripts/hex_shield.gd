extends RefCounted
## 무적은 청백 벌집 실드, 잔탄 전용 방어는 작고 옅게. 기존 호출·크기·점멸 시점 유지.
const Sprites := preload("res://scripts/sprites.gd")


static func draw(ci: CanvasItem, center: Vector2, r: float, a: float, now: float) -> void:
	var pulse := 0.82 + 0.18 * sin(now * 7.0)
	var size := Vector2.ONE * (r * 2.08)
	ci.draw_texture_rect(Sprites.player_tex("shield"), Rect2(center - size * 0.5, size), false,
		Color(0.5, 0.9, 1.0, a * pulse * 0.8))
