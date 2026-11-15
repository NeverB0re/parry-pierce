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


## 양자화 뒤 잘게 끊긴 색면을 주변의 대표색으로 정리한다. 알파와 팔레트는 그대로 쓴다.
static func clean_faces(image: Image, radius: int) -> Image:
	var bounds := image.get_used_rect()
	var width := image.get_width()
	var pixels := PackedInt32Array()
	pixels.resize(width * image.get_height())
	var palette: Array[Color] = [Color.TRANSPARENT]
	var indices := {}
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var color := image.get_pixel(x, y)
			if color.a == 0:
				continue
			var key := color.to_rgba32()
			if not indices.has(key):
				indices[key] = palette.size()
				palette.append(color)
			pixels[y * width + x] = indices[key]
	var result: Image = image.duplicate()
	for y in range(bounds.position.y, bounds.end.y):
		var top := maxi(bounds.position.y, y - radius)
		var bottom := mini(bounds.end.y, y + radius + 1)
		var counts := PackedInt32Array()
		counts.resize(palette.size())
		for x in range(bounds.position.x, mini(bounds.end.x, bounds.position.x + radius)):
			for row in range(top, bottom):
				counts[pixels[row * width + x]] += 1
		for x in range(bounds.position.x, bounds.end.x):
			if x + radius < bounds.end.x:
				for row in range(top, bottom):
					counts[pixels[row * width + x + radius]] += 1
			if x - radius > bounds.position.x:
				for row in range(top, bottom):
					counts[pixels[row * width + x - radius - 1]] -= 1
			var current := pixels[y * width + x]
			if current == 0:
				continue
			var best := current
			for i in range(1, counts.size()):
				if counts[i] > counts[best]:
					best = i
			if best != current:
				result.set_pixel(x, y, palette[best])
	return result


## 같은 셀에서 색면만 계단으로 맞춘다. 투명 경계와 분리선은 새로 그리지 않는다.
static func step_faces(image: Image, step: Vector2i, radius: int, outline: Color, keep_outline := false) -> Image:
	var used := image.get_used_rect()
	var cleaned := clean_faces(image, radius)
	var result: Image = image.duplicate()
	for y in range(used.position.y, used.end.y, step.y):
		for x in range(used.position.x, used.end.x, step.x):
			var tile := Rect2i(Vector2i(x, y), step).intersection(used)
			var ink := cleaned.get_pixelv(tile.get_center())
			for row in range(tile.position.y, tile.end.y):
				for col in range(tile.position.x, tile.end.x):
					var original := image.get_pixel(col, row)
					if original.a == 0.0 or (keep_outline and original == outline):
						continue
					var color := cleaned.get_pixel(col, row)
					var use_center := ink.a > 0.0 and ink != outline and color != outline
					result.set_pixel(col, row, ink if use_center else color)
	return result
