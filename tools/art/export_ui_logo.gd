extends SceneTree
## 생성 원본은 보존하고 알파의 빈 여백만 크롭해 독립 로고로 등록한다.
func _initialize() -> void:
	var source := Image.load_from_file("res://art/source/ui/logo-source.png")
	assert(source != null and source.detect_alpha() != Image.ALPHA_NONE)
	var used := source.get_used_rect()
	# 생성 원본의 거의 투명한 먼 픽셀이 로고 표시 크기를 줄이지 않게 주 실루엣에 등록한다.
	var low := source.get_size()
	var high := Vector2i.ZERO
	for y in source.get_height():
		for x in source.get_width():
			if source.get_pixel(x,y).a<0.5: continue
			low = low.min(Vector2i(x,y))
			high = high.max(Vector2i(x,y))
	used = Rect2i(low,high-low+Vector2i.ONE).grow(4).intersection(Rect2i(Vector2i.ZERO,source.get_size()))
	assert(used.size.x>100 and used.size.y>20)
	var cropped := source.get_region(used)
	var factor := minf(1120.0/cropped.get_width(),192.0/cropped.get_height())
	var dimensions := Vector2i(Vector2(cropped.get_size())*factor)
	cropped.resize(dimensions.x,dimensions.y,Image.INTERPOLATE_NEAREST)
	var result := Image.create(1152,208,false,Image.FORMAT_RGBA8)
	result.fill(Color.TRANSPARENT)
	result.blit_rect(cropped,Rect2i(Vector2i.ZERO,cropped.get_size()),Vector2i((1152-dimensions.x)/2,(208-dimensions.y)/2))
	DirAccess.make_dir_recursive_absolute("res://art/original/ui")
	assert(result.save_png("res://art/original/ui/logo.png")==OK)
	print("UI LOGO exported 1152x208 / alpha preserved / crop ",used)
	quit()
