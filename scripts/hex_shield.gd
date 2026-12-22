extends RefCounted
## 피격 1회의 금 간 보호막과, 2회째 깨져 흩어지는 조각. 납작한 청록 도트로 그린다
const DotFx := preload("res://scripts/dot_fx.gd")
const P := DotFx.P


static func draw_damage(ci: CanvasItem, center: Vector2, r: float, hits: int, flash: float, now: float) -> void:
	if hits <= 0 or (hits >= 2 and flash <= 0.0):
		return
	if hits == 1:
		var c := center + Vector2(sin(now * 90.0), cos(now * 73.0)) * flash * 3.5
		var ring: Color = P.CYAN[5 if flash > 0.4 else 4]
		for k in 3:
			var start := k * TAU / 3.0 + 0.2
			DotFx.arc(ci, c, r, ring, 1.0, start, start + TAU / 3.0 - 0.4)
		# 외곽 틈과 이어지는 균열 세 줄. 무적 몸체 테두리와 구별한다.
		for k in 3:
			var d := Vector2.from_angle(k * TAU / 3.0)
			DotFx.path(ci, PackedVector2Array([c + d * r, c + d.rotated(0.12) * r * 0.82, c + d.rotated(-0.12) * r * 0.64, c + d.rotated(0.06) * r * 0.48]), P.CYAN[3], 1.0, 0.0)
	else:
		for k in 6:
			var at := center + Vector2.from_angle(k * TAU / 6.0) * r * (1.0 + (1.0 - flash) * 0.35)
			DotFx.spark(ci, at, maxf(1.0, roundf(3.0 * flash)), P.CYAN[5 if flash > 0.5 else 3])
