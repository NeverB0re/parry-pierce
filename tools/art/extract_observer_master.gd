extends SceneTree
## 관측자 마스터에서 대검을 추출해 기존 회전 셀로 등록한다.
const Contour := preload("res://tools/art/sprite_contour.gd")
const SOURCE := "res://art/source/observer/master-v3.png"
const OUT := "res://art/source/observer/master-v3-derived/sword.png"
const PALETTE := ["101e2c", "172b3a", "233b49", "385965", "4b6b75", "63858a",
	"8b806d", "a89c83", "c4b99f", "f1deb6", "9b652e", "ce842e"]
# 원본 1197×1314에서 검은 독립 실루엣이다. 손과 수평 투영이 겹치는 행은 분리한다.
const CROP := Rect2i(986, 496, 154, 443)

func _initialize() -> void:
	var master := Image.load_from_file(SOURCE)
	if master == null or master.get_size() != Vector2i(1197, 1314):
		push_error("Master source missing or wrong size")
		quit(1)
		return
	var selection := master.get_region(CROP)
	for y in selection.get_height():
		for x in selection.get_width():
			var color := selection.get_pixel(x, y)
			if color.a < 0.72 or (y + CROP.position.y >= 609 and x + CROP.position.x < 1022):
				selection.set_pixel(x, y, Color.TRANSPARENT)
			else:
				selection.set_pixel(x, y, _nearest_color(color))
	var region := selection.get_used_rect()
	var sword := Contour.clean_faces(selection.get_region(region), 3)
	# 원래 게임의 세로 셀 544px, 날밑 y=96, 칼끝 y=506에 대응한다.
	# 손잡이와 칼날을 따로 종방향 등록해 기존 검의 회전과 코어 가림을 보존한다.
	var guard_y := 595 - CROP.position.y - region.position.y
	var result := Image.create(192, 544, false, Image.FORMAT_RGBA8)
	for y in range(16, 507):
		var v := remap(y, 16, 96, 0, guard_y) if y < 96 else remap(y, 96, 506, guard_y, sword.get_height() - 1)
		for x in range(16, 176):
			var u := remap(x, 16, 175, 0, sword.get_width() - 1)
			result.set_pixel(x, y, sword.get_pixel(roundi(u), roundi(v)))
	var err := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	if err == OK:
		err = result.save_png(OUT)
	print("MASTER SWORD ", region, " -> ", result.get_used_rect(), " guard=", guard_y, " error=", err)
	quit(0 if err == OK else 1)

func _nearest_color(color: Color) -> Color:
	var best := Color(PALETTE[0])
	var distance := INF
	for hex in PALETTE:
		var candidate := Color(hex)
		var d := Vector3(color.r - candidate.r, color.g - candidate.g, color.b - candidate.b).length_squared()
		if d < distance:
			distance = d
			best = candidate
	return best
