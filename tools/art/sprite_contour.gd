extends RefCounted
## 오프라인 에셋 도구. 알파를 저역화한 뒤 이진화해 미세한 톱니를 정리한다.
## 셀과 피벗은 그대로 두고 기존 사용 영역 밖으로 새 픽셀을 추가하지 않는다.
static func smooth(image: Image, radius: int) -> Image:
	var bounds := image.get_used_rect()
	if not bounds.has_area() or radius <= 0:
		return image
	var width := bounds.size.x
	var height := bounds.size.y
	var stride := width + 1
	var coverage := PackedInt32Array()
	coverage.resize(stride * (height + 1))
	for y in height:
		var row := 0
		for x in width:
			if image.get_pixelv(bounds.position + Vector2i(x, y)).a > 0.0:
				row += 1
			var index := (y + 1) * stride + x + 1
			coverage[index] = coverage[index - stride] + row
	var result: Image = image.duplicate()
	for y in height:
		var top := maxi(0, y - radius)
		var bottom := mini(height, y + radius + 1)
		for x in width:
			var left := maxi(0, x - radius)
			var right := mini(width, x + radius + 1)
			var pixels := coverage[bottom * stride + right] - coverage[top * stride + right] \
				- coverage[bottom * stride + left] + coverage[top * stride + left]
			# 자산의 평평한 등록 경계에서는 영역 밖을 가상의 투명색으로 더하지 않는다.
			var area := (right - left) * (bottom - top)
			var point := bounds.position + Vector2i(x, y)
			var old := image.get_pixelv(point)
			if pixels * 2 < area:
				if old.a > 0.0:
					result.set_pixelv(point, Color.TRANSPARENT)
			elif old.a == 0.0:
				result.set_pixelv(point, _neighbor_color(image, point, bounds, radius))
	return result


static func _neighbor_color(image: Image, point: Vector2i, bounds: Rect2i, radius: int) -> Color:
	var nearest := Color.TRANSPARENT
	var distance := INF
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var p := point + Vector2i(dx, dy)
			var squared := dx * dx + dy * dy
			if squared >= distance or not bounds.has_point(p):
				continue
			var color := image.get_pixelv(p)
			if color.a > 0.0:
				distance = squared
				nearest = color
	return nearest
