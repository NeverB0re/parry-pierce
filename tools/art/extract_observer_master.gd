extends SceneTree
## 관측자 마스터의 보이는 파츠를 기존 회전 셀로 등록한다.
const Contour := preload("res://tools/art/sprite_contour.gd")
const PlateFinish := preload("res://tools/art/observer_plate_finish.gd")
const SOURCE := "res://art/source/observer/master-v3.png"
const DESIGN := "res://art/source/observer/master-v1.png"
const LIVE := "res://art/original/observer/"
const PREVIEW := "res://art/source/observer/master-v3-derived/"
const FRAMES := "res://art/source/observer/frame-reference/"
const REVIEW := "res://logs/observer-plate-review/"
const DESIGN_CROPS := {
	"sword": Rect2i(997,488,158,445),
	"shield": Rect2i(112,516,317,756),
	"torso": Rect2i(410,397,395,455),
	"pauldron": Rect2i(696,340,192,114),
	"arm": Rect2i(697,346,353,364),
	"hand_grip": Rect2i(185,468,190,174),
	"hand_control": Rect2i(854,579,184,134),
}
const STEEL := ["101e2c", "172b3a", "233b49", "344350", "385965", "4b6b75", "63858a", "7b9ba1"]
const BRASS := ["8b806d", "a89c83", "c4b99f", "f1deb6", "9b652e", "ce842e"]
const DULLED_TRIM := ["8b806d", "a89c83", "c4b99f"]
const RUBY := ["551f2b", "7e2832", "a53737", "ce503d", "e9794c", "f2b269", "fff0cf"]
const FABRIC := ["101e2c", "272b3d", "35384e", "42465c"]
# 기존 셀의 확대 비율에 맞춰 색면을 기본 전투 줌에서 약 3px 단위로 정리한다.
const ARMOR_DOTS := {
	"head": Vector2i(4, 4), "bezel": Vector2i(3, 3),
	"thigh": Vector2i(4, 4), "shin": Vector2i(4, 4),
	"boot": Vector2i(4, 4),
}
const STEEL_PLANES := {
	Color("344350"): Color("385965"),
	Color("4b6b75"): Color("385965"),
	Color("7b9ba1"): Color("63858a"),
}
# Outer cutout relative to the sword crop in master v1. The hand at its left is separate.
const SWORD_MASK := [
	Vector2(51,19), Vector2(57,11), Vector2(66,5), Vector2(90,5), Vector2(103,12),
	Vector2(107,18), Vector2(103,25), Vector2(98,29), Vector2(98,60), Vector2(106,65),
	Vector2(119,73), Vector2(137,73), Vector2(144,78), Vector2(149,85), Vector2(148,98),
	Vector2(140,105), Vector2(128,106), Vector2(117,109), Vector2(117,365), Vector2(114,375),
	Vector2(103,394), Vector2(89,419), Vector2(81,432), Vector2(77,432), Vector2(69,418),
	Vector2(57,393), Vector2(46,374), Vector2(43,366), Vector2(43,109), Vector2(37,106),
	Vector2(16,105), Vector2(10,101), Vector2(8,94), Vector2(9,84), Vector2(15,77),
	Vector2(24,74), Vector2(40,74), Vector2(50,70), Vector2(61,64), Vector2(61,28), Vector2(55,25),
]
const SHIELD_MASK := [
	Vector2(10,106), Vector2(77,24), Vector2(226,24), Vector2(301,104),
	Vector2(303,706), Vector2(298,723), Vector2(277,742),
	Vector2(33,742), Vector2(11,725), Vector2(9,713),
]
const SHIELD_GRIP_MASK := [
	Vector2(97,24), Vector2(246,24), Vector2(250,38), Vector2(222,41),
	Vector2(218,55), Vector2(208,65), Vector2(193,74), Vector2(188,108),
	Vector2(176,124), Vector2(90,124), Vector2(84,114), Vector2(82,85),
	Vector2(84,67), Vector2(91,51), Vector2(99,37),
]
const SHIELD_MOUNT_MASK := [
	Vector2(156,226), Vector2(213,363), Vector2(156,489), Vector2(99,363),
]
const CUIRASS_MASK := [
	Vector2(80,21), Vector2(96,12), Vector2(287,12), Vector2(302,23),
	Vector2(335,47), Vector2(339,70), Vector2(360,104), Vector2(357,134),
	Vector2(350,167), Vector2(340,208), Vector2(337,229), Vector2(326,258),
	Vector2(306,300), Vector2(306,330), Vector2(83,330), Vector2(76,299),
	Vector2(62,263), Vector2(54,227), Vector2(45,211), Vector2(37,177),
	Vector2(31,145), Vector2(27,122), Vector2(38,98), Vector2(50,75), Vector2(60,49),
]
const CUIRASS_CORE_MASK := [
	Vector2(143,110), Vector2(182,108), Vector2(208,108), Vector2(245,110),
	Vector2(272,137), Vector2(274,166), Vector2(280,174), Vector2(280,194),
	Vector2(273,198), Vector2(270,219), Vector2(249,239), Vector2(226,259),
	Vector2(201,286), Vector2(189,286), Vector2(161,266), Vector2(140,243),
	Vector2(117,217), Vector2(115,196), Vector2(110,190), Vector2(110,172),
	Vector2(115,166), Vector2(116,139),
]
const HEAD := [Vector2(421, 151), Vector2(455, 139), Vector2(501, 155), Vector2(539, 209),
	Vector2(564, 198), Vector2(634, 198), Vector2(663, 211), Vector2(696, 156),
	Vector2(748, 140), Vector2(782, 151), Vector2(745, 177), Vector2(714, 240),
	Vector2(700, 274), Vector2(711, 299), Vector2(713, 347), Vector2(705, 365),
	Vector2(688, 380), Vector2(662, 399), Vector2(656, 405), Vector2(546, 405),
	Vector2(524, 392), Vector2(497, 369), Vector2(483, 347), Vector2(483, 301),
	Vector2(498, 282), Vector2(483, 253), Vector2(457, 192)]
const PAULDRON_MASK := [
	Vector2(10,56), Vector2(22,43), Vector2(35,34), Vector2(50,29), Vector2(60,27),
	Vector2(123,27), Vector2(134,30), Vector2(147,34), Vector2(162,44),
	Vector2(173,55), Vector2(180,64), Vector2(180,96), Vector2(175,101),
	Vector2(163,101), Vector2(153,95), Vector2(142,89), Vector2(132,85),
	Vector2(120,82), Vector2(109,78), Vector2(67,78), Vector2(56,81),
	Vector2(45,87), Vector2(38,94), Vector2(35,100), Vector2(29,101),
	Vector2(23,96), Vector2(16,88), Vector2(10,81),
]
# The two plate masks share one master crop, meeting at the elbow above the forearm cap.
const ARM_CROP := Rect2i(700,390,350,320)
const UPPER_ARM_MASK := [
	Vector2(50,76), Vector2(61,55), Vector2(83,44), Vector2(103,35),
	Vector2(120,33), Vector2(132,38), Vector2(144,56), Vector2(152,83),
	Vector2(160,111), Vector2(165,136), Vector2(166,144), Vector2(174,152),
	Vector2(167,156), Vector2(151,156), Vector2(137,163), Vector2(123,174),
	Vector2(111,181), Vector2(103,172), Vector2(92,156), Vector2(83,139),
	Vector2(75,119), Vector2(64,107), Vector2(57,94),
]
const FOREARM_MASK := [
	Vector2(110,185), Vector2(121,169), Vector2(134,158), Vector2(148,154),
	Vector2(169,153), Vector2(181,157), Vector2(191,168), Vector2(200,185),
	Vector2(205,197), Vector2(204,205), Vector2(192,209), Vector2(180,214),
	Vector2(169,225), Vector2(163,234), Vector2(159,241), Vector2(153,243), Vector2(146,240),
	Vector2(134,237), Vector2(119,224), Vector2(108,212), Vector2(107,201),
]
# Outer cutout only, relative to DESIGN_CROPS["hand_grip"] on master v1.
const GRIP_MASK := [
	Vector2(13,125), Vector2(14,117), Vector2(18,109), Vector2(22,99), Vector2(28,89),
	Vector2(35,80), Vector2(43,71), Vector2(54,60), Vector2(67,57), Vector2(75,54),
	Vector2(84,51), Vector2(98,50), Vector2(108,44), Vector2(118,40), Vector2(125,32),
	Vector2(134,25), Vector2(142,23), Vector2(157,23), Vector2(168,27), Vector2(178,33),
	Vector2(185,44), Vector2(190,53), Vector2(190,70), Vector2(187,79), Vector2(182,86),
	Vector2(176,89), Vector2(164,88), Vector2(145,88), Vector2(143,97), Vector2(138,105),
	Vector2(130,112), Vector2(120,118), Vector2(116,125), Vector2(113,133), Vector2(111,145),
	Vector2(110,156), Vector2(107,162), Vector2(101,169), Vector2(87,169), Vector2(81,166),
	Vector2(76,159), Vector2(72,165), Vector2(68,169), Vector2(52,169), Vector2(46,165),
	Vector2(43,158), Vector2(39,164), Vector2(23,166), Vector2(17,162), Vector2(13,156),
	Vector2(12,148), Vector2(12,132),
]
const CONTROL_MASK := [
	Vector2(8,51), Vector2(10,39), Vector2(17,31), Vector2(24,25), Vector2(33,20),
	Vector2(42,15), Vector2(54,16), Vector2(62,20), Vector2(70,27), Vector2(79,24),
	Vector2(90,19), Vector2(101,19), Vector2(111,11), Vector2(118,8), Vector2(135,8),
	Vector2(143,14), Vector2(147,21), Vector2(147,30), Vector2(142,37), Vector2(135,42),
	Vector2(124,45), Vector2(110,49), Vector2(102,54), Vector2(117,60), Vector2(129,61),
	Vector2(142,60), Vector2(153,55), Vector2(165,54), Vector2(175,55), Vector2(180,62),
	Vector2(180,73), Vector2(173,81), Vector2(179,86), Vector2(180,94), Vector2(177,100),
	Vector2(169,107), Vector2(156,111), Vector2(150,117), Vector2(141,123), Vector2(131,126),
	Vector2(118,125), Vector2(108,128), Vector2(97,127), Vector2(86,124), Vector2(72,119),
	Vector2(58,113), Vector2(47,107), Vector2(40,100), Vector2(34,91), Vector2(24,87),
	Vector2(15,82), Vector2(9,75), Vector2(8,66),
]
const BEZEL := [Vector2(548, 522), Vector2(585, 506), Vector2(618, 507), Vector2(652, 520),
	Vector2(681, 547), Vector2(691, 580), Vector2(677, 618), Vector2(650, 649),
	Vector2(618, 677), Vector2(601, 687), Vector2(579, 674), Vector2(546, 645),
	Vector2(520, 618), Vector2(510, 582), Vector2(519, 551)]
const GEM_SOCKET := [Vector2(542, 550), Vector2(564, 533), Vector2(583, 532),
	Vector2(601, 548), Vector2(617, 532), Vector2(640, 533), Vector2(658, 549),
	Vector2(662, 578), Vector2(658, 600), Vector2(600, 653), Vector2(545, 604),
	Vector2(539, 580)]
var source: Image
var out := PREVIEW
var failed := false
var parts := {}
var review := false

func _initialize() -> void:
	review = OS.get_cmdline_user_args().has("--plate-review")
	var master := Image.load_from_file(SOURCE)
	if master == null or master.get_size() != Vector2i(1197, 1314):
		push_error("Master source missing or wrong size")
		quit(1)
		return
	var design := Image.load_from_file(DESIGN)
	if design == null or design.get_size() != Vector2i(1208, 1302):
		push_error("Observer design master missing or wrong size")
		quit(1)
		return
	if OS.get_cmdline_user_args().has("--install"):
		out = LIVE
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out)) != OK:
		push_error("Could not create output directory")
		quit(1)
		return
	source = master
	if review:
		_capture_design_crops(design)
	_cutout_from_master(design, "sword", SWORD_MASK, Vector2i(192,544),
		Vector2(80.0,90.0), Vector2(96.0,110.0), 410.0/341.0)
	_head()
	_chest(design)
	_heart()
	_shield(design)
	_cloak()
	_halo()
	_cutout_from_master(design, "pauldron", PAULDRON_MASK, Vector2i(256,128),
		Vector2(95.0,27.0), Vector2(128.0,16.0), 1.29)
	_cutout_from_master(design, "hand_grip", GRIP_MASK, Vector2i(240,216),
		Vector2(157.0,43.0), Vector2(192.0,38.88), 1.32)
	_cutout_from_master(design, "hand_control", CONTROL_MASK, Vector2i(240,156),
		Vector2(22.0,73.0), Vector2(19.2,85.8), 1.29)
	_piece("boot", [Vector2(447, 1239), Vector2(455, 1208), Vector2(470, 1189),
		Vector2(477, 1174), Vector2(541, 1174), Vector2(552, 1189), Vector2(565, 1205),
		Vector2(573, 1268), Vector2(446, 1268)], Vector2i(224, 160), Rect2i(16, 16, 192, 128))
	_piece("shin", [Vector2(477, 888), Vector2(555, 887), Vector2(577, 926), Vector2(584, 982),
		Vector2(566, 1020), Vector2(545, 1114), Vector2(554, 1138), Vector2(552, 1151),
		Vector2(474, 1151), Vector2(471, 1134), Vector2(482, 1116), Vector2(466, 1010),
		Vector2(450, 979), Vector2(450, 932)], Vector2i(192, 384), Rect2i(20, 28, 152, 328))
	_thigh()
	var arm := design.get_region(ARM_CROP)
	_arm_plate(arm, "upper_arm", UPPER_ARM_MASK, Vector2(37,112),
		Vector2i(192,384), Rect2i(20,32,152,320))
	_arm_plate(arm, "forearm", FOREARM_MASK, Vector2(47,71),
		Vector2i(160,384), Rect2i(20,28,120,328))
	_turret()
	_lens()
	if not failed and out == LIVE:
		_install()
	quit(1 if failed else 0)

func _head() -> void:
	var shape := _selection(HEAD)
	var region := shape.get_used_rect()
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			# 지름이 고정된 두 안광은 기존 스크립트에서 그린다.
			if Rect2i(561, 295, 32, 24).has_point(Vector2i(x, y)) or Rect2i(610, 295, 32, 24).has_point(Vector2i(x, y)):
				shape.set_pixel(x, y, Color("101e2c"))
	var result := Image.create(640, 448, false, Image.FORMAT_RGBA8)
	for y in range(72, 432):
		var sy := remap(y, 72, 278, region.position.y, 308) if y < 278 else remap(y, 278, 431, 308, region.end.y - 1)
		for x in range(60, 572):
			var sx := remap(x, 60, 571, region.position.x, region.end.x - 1)
			result.set_pixel(x, y, shape.get_pixel(roundi(sx), roundi(sy)))
	_save("head", result)

func _chest(design: Image) -> void:
	var result := Image.create(640, 768, false, Image.FORMAT_RGBA8)
	PlateFinish.retouch("torso", result)
	var crop := design.get_region(DESIGN_CROPS["torso"])
	var silhouette := PackedVector2Array(CUIRASS_MASK)
	var core := PackedVector2Array(CUIRASS_CORE_MASK)
	var ink := Color("101e2c")
	var box := result.get_used_rect()
	# Keep the registered torso and abdominal frame. Transfer the visible
	# breastplate at one scale around the live core, which is drawn separately.
	for y in range(88, 542):
		for x in range(box.position.x, box.end.x):
			if result.get_pixel(x,y).a == 0.0:
				continue
			var source_point := (Vector2(x + 0.5, y + 0.5) - Vector2(320,336)) / 1.45 + Vector2(194,182)
			var color := ink
			if Geometry2D.is_point_in_polygon(source_point, silhouette) and not Geometry2D.is_point_in_polygon(source_point, core):
				color = crop.get_pixelv(Vector2i(source_point.floor()))
				color.a = 1.0
			result.set_pixel(x,y,color)
	PlateFinish.outline(result, box)
	if review:
		_review_png("final-torso", result)
	_save("torso", result)
	var bezel := _selection(BEZEL)
	var use := bezel.get_used_rect()
	var gem := PackedVector2Array(GEM_SOCKET)
	for y in range(use.position.y, use.end.y):
		for x in range(use.position.x, use.end.x):
			if Geometry2D.is_point_in_polygon(Vector2(x, y), gem):
				bezel.set_pixel(x, y, Color.TRANSPARENT)
	_register("bezel", bezel.get_region(use), Vector2i(256, 256), Rect2i(12, 12, 232, 232))

func _heart() -> void:
	# 기존 픽셀 분할을 마스크로 사용해 12개 장갑과 노출된 심이 같은 위치를 공유한다.
	var colors := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var px := roundi(remap(x, 7, 88, 543, 657))
			var py := roundi(remap(y, 9, 88, 535, 648))
			var value := source.get_pixel(px, py)
			var pigment := _match_palette(value, RUBY)
			if value.r < value.b * 1.2:
				pigment = Color("a53737")
			colors.set_pixel(x, y, pigment)
	colors = Contour.clean_faces(colors, 1)
	var names := ["heart", "heart_inner"]
	for i in 12:
		names.append("heart_facet_%02d" % i)
	for name: String in names:
		var mask := Image.load_from_file(LIVE + name + ".png")
		if mask == null or mask.get_size() != colors.get_size():
			push_error("Invalid heart mask " + name)
			failed = true
			continue
		for y in 96:
			for x in 96:
				if mask.get_pixel(x, y).a == 1.0:
					mask.set_pixel(x, y, colors.get_pixel(x, y))
		_save(name, mask)

func _shield(design: Image) -> void:
	var crop := design.get_region(DESIGN_CROPS["shield"])
	var art := crop.duplicate() as Image
	var occluded := PackedVector2Array(SHIELD_GRIP_MASK)
	# The grip is rendered separately. Continue the rim and flat plate through its footprint.
	for y in range(24, 124):
		for x in range(82, 250):
			if not Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), occluded):
				continue
			var sample := Vector2i(x, 145)
			if y < 72:
				sample = Vector2i(78, clampi(y, 38, 60))
			elif y < 91:
				sample = Vector2i(203, y)
			art.set_pixel(x, y, crop.get_pixelv(sample))
	# Register the master jewel at the live firing point without stretching the shield.
	var mount := PackedVector2Array(SHIELD_MOUNT_MASK)
	var mount_shift := Vector2(0, 17)
	for y in range(226, 509):
		for x in range(99, 213):
			var point := Vector2(x + 0.5, y + 0.5)
			if Geometry2D.is_point_in_polygon(point - mount_shift, mount):
				art.set_pixel(x, y, crop.get_pixel(x, y - int(mount_shift.y)))
			elif Geometry2D.is_point_in_polygon(point, mount):
				art.set_pixel(x, y, crop.get_pixel(93, y))
	var outline := PackedVector2Array(SHIELD_MASK)
	for y in art.get_height():
		for x in art.get_width():
			if not Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), outline):
				art.set_pixel(x, y, Color.TRANSPARENT)
	_register_cutout(art, "shield", Vector2i(320,640), Vector2(156.0,382.0),
		Vector2(160.0,320.0), 5.0/6.0)

func _finish_shield_crown(cell: Image) -> void:
	# The master's crown meets the wrist and arm. Draw one continuous rim at final size.
	var ink := Color8(22, 36, 49)
	var brass := Color8(236, 216, 188)
	var left_normal := Vector2(68, 54).normalized()
	var right_normal := Vector2(-66, 62).normalized()
	for y in range(20, 94):
		for x in range(35, 285):
			var pixel := Vector2(x + 0.5, y + 0.5)
			var depth := minf(pixel.y - 22.0, minf(pixel.x - 40.0, 281.0 - pixel.x))
			depth = minf(depth, (pixel - Vector2(94, 22)).dot(left_normal))
			depth = minf(depth, (pixel - Vector2(219, 22)).dot(right_normal))
			if depth < 0.0:
				cell.set_pixel(x, y, Color.TRANSPARENT)
			elif depth < 5.0:
				cell.set_pixel(x, y, ink)
			elif depth < 11.0:
				var tone := cell.get_pixel(x, y)
				if tone.a < 0.98 or tone.r < 0.65:
					cell.set_pixel(x, y, brass)

func _thigh() -> void:
	var plate := Image.load_from_file(FRAMES + "thigh.png")
	if plate == null:
		push_error("Missing thigh frame")
		failed = true
		return
	# 마스터에서 보이는 무릎판의 재질을, 흉갑에 가려지는 허벅지 연결부까지 이어 준다.
	var mount := _nearest_color(source.get_pixel(513, 868))
	var face := _nearest_color(source.get_pixel(519, 950))
	var edge := _nearest_color(source.get_pixel(535, 1127), true)
	var bounds := plate.get_used_rect()
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var old := plate.get_pixel(x, y)
			if old.a <= 0.0:
				continue
			var value := old.get_luminance()
			var color := mount if value < 0.32 else face
			if value < 0.15:
				color = Color("101e2c")
			elif old.r > old.b * 1.15:
				color = edge
			plate.set_pixel(x, y, color)
	_save("thigh", plate)

func _cloak() -> void:
	var cloak := Image.load_from_file(FRAMES + "cloak.png")
	if cloak == null:
		push_error("Missing cloak frame")
		failed = true
		return
	# 마스터의 보이는 오른쪽 접힘을 따라 색을 읽어, 뒤에 가린 천에도 같은 재질을 이어 준다.
	var folds: Array[Color] = []
	for x in [746, 758, 800]:
		folds.append(_match_palette(source.get_pixel(x, 965), FABRIC))
	var bounds := cloak.get_used_rect()
	var hem := Image.create(cloak.get_width(), cloak.get_height(), false, Image.FORMAT_RGBA8)
	for x in range(bounds.position.x, bounds.end.x):
		var last := -1
		for y in range(bounds.position.y, bounds.end.y):
			var color := cloak.get_pixel(x, y)
			if color.a <= 0.0:
				continue
			var shade := color.get_luminance()
			var material := folds[0] if shade < 0.09 else (folds[1] if shade < 0.155 else folds[2])
			cloak.set_pixel(x, y, material)
			last = y
		if last >= 0:
			hem.set_pixel(x, last, Color.WHITE)
	_save("cloak", cloak)
	_save("cloak_edge", hem)

func _halo() -> void:
	# 렌즈 사이의 고리 재질만 추출한다. 16개 렌즈의 순환 위치는 기존 스크립트가 담당한다.
	var segment := Image.load_from_file(FRAMES + "halo_segment.png")
	if segment == null:
		push_error("Missing halo frame")
		failed = true
		return
	var rim := _nearest_color(source.get_pixel(778, 93))
	var face := _nearest_color(source.get_pixel(781, 99))
	var bounds := segment.get_used_rect()
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var old := segment.get_pixel(x, y)
			if old.a > 0.0:
				var shade := old.get_luminance()
				segment.set_pixel(x, y, Color("101e2c") if shade < 0.14 else (face if shade < 0.28 else rim))
	_save("halo_segment", segment)

func _lens() -> void:
	var shape := _selection([Vector2(579, 28), Vector2(590, 19), Vector2(611, 19),
		Vector2(622, 30), Vector2(623, 48), Vector2(613, 57), Vector2(589, 57), Vector2(579, 47)])
	for y in range(28, 51):
		for x in range(588, 614):
			var original := source.get_pixel(x, y)
			if original.r > original.b * 1.2:
				shape.set_pixel(x, y, Color("8b806d"))
	_register("lens", shape.get_region(shape.get_used_rect()), Vector2i(32, 32), Rect2i(4, 4, 24, 24))

func _turret() -> void:
	_piece("pedestal", [Vector2(751, 352), Vector2(811, 352), Vector2(820, 365),
		Vector2(821, 376), Vector2(746, 376), Vector2(746, 361)],
		Vector2i(48, 16), Rect2i(4, 4, 40, 8), true)
	_piece("cannon_housing", [Vector2(754, 348), Vector2(755, 326), Vector2(769, 310),
		Vector2(795, 308), Vector2(806, 324), Vector2(814, 339), Vector2(814, 355),
		Vector2(752, 355)], Vector2i(48, 40), Rect2i(8, 4, 32, 32))
	_rotated_piece("barrel", [Vector2(796, 318), Vector2(826, 290), Vector2(838, 293),
		Vector2(846, 305), Vector2(838, 315), Vector2(810, 339)], -0.69,
		Vector2i(32, 24), Rect2i(4, 4, 24, 16))
	var normal: Image = parts["cannon_housing"]
	var damaged := normal.duplicate() as Image
	var crater := PackedVector2Array([Vector2(21, 6), Vector2(25, 11), Vector2(23, 16),
		Vector2(28, 22), Vector2(24, 24), Vector2(19, 17), Vector2(20, 12)])
	for y in range(4, 36):
		for x in range(8, 40):
			var color := normal.get_pixel(x, y)
			if color.a > 0.0:
				var burnt := Color("344350") if Geometry2D.is_point_in_polygon(Vector2(x, y), crater) else color.darkened(0.28)
				damaged.set_pixel(x, y, burnt)
	_save("cannon_housing_damaged", damaged)
	var wreck := Image.create(80, 48, false, Image.FORMAT_RGBA8)
	var torn_edge := PackedVector2Array([Vector2(8, 30), Vector2(13, 17), Vector2(21, 23),
		Vector2(25, 14), Vector2(29, 25), Vector2(36, 28), Vector2(36, 36), Vector2(8, 36)])
	for y in range(14, 36):
		for x in range(8, 36):
			if not Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), torn_edge):
				continue
			var metal := normal.get_pixel(x + 2, mini(35, y + 5))
			var color := Color("101e2c") if metal.a == 0.0 else _match_palette(metal.darkened(0.62), STEEL)
			wreck.set_pixel(x, y, color)
	_save("cannon_broken", wreck)

func _piece(name: String, points: Array, cell: Vector2i, used: Rect2i, muted := false) -> void:
	var shape := _selection(points, muted)
	_register(name, shape.get_region(shape.get_used_rect()), cell, used)

func _cutout_from_master(design: Image, name: String, outline: Array, cell_size: Vector2i,
		source_anchor: Vector2, cell_anchor: Vector2, scale: float) -> void:
	var source_crop := design.get_region(DESIGN_CROPS[name])
	var cutout := Image.create(source_crop.get_width(), source_crop.get_height(), false, Image.FORMAT_RGBA8)
	var mask := PackedVector2Array(outline)
	for y in cutout.get_height():
		for x in cutout.get_width():
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), mask):
				cutout.set_pixel(x, y, source_crop.get_pixel(x, y))
	_register_cutout(cutout, name, cell_size, source_anchor, cell_anchor, scale)

func _register_cutout(cutout: Image, name: String, cell_size: Vector2i,
		source_anchor: Vector2, cell_anchor: Vector2, scale: float) -> void:
	var cell := Image.create(cell_size.x, cell_size.y, false, Image.FORMAT_RGBA8)
	var crop_bounds := Rect2i(Vector2i.ZERO, cutout.get_size())
	for y in cell.get_height():
		for x in cell.get_width():
			var master_point := (Vector2(x + 0.5, y + 0.5) - cell_anchor) / scale + source_anchor
			var pixel := Vector2i(master_point.floor())
			if crop_bounds.has_point(pixel):
				cell.set_pixel(x, y, cutout.get_pixelv(pixel))
	if name == "shield":
		_finish_shield_crown(cell)
	elif name == "pauldron":
		_finish_pauldron(cell)
	if review:
		_review_png("cutout-" + name, cutout)
		_review_png("final-" + name, cell)
	_save(name, cell)

func _finish_pauldron(cell: Image) -> void:
	var box := cell.get_used_rect()
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var face := cell.get_pixel(x,y)
			if face.a == 0.0:
				continue
			# Keep the destructible turret brighter. Replace any arm or turret rim
			# left inside the cut line with the darker brass from the lower face.
			if face.r > face.b * 1.08 and face.get_luminance() > 0.5:
				face = face.darkened(0.17)
				var light := face.get_luminance()
				if light > 0.74:
					face = face.darkened(1.0 - 0.74 / light)
			else:
				face = Color("8b806d")
			face.a = 1.0
			cell.set_pixel(x,y,face)
	PlateFinish.outline(cell, box, 4)

func _arm_plate(arm: Image, name: String, outline: Array, direction: Vector2,
		cell_size: Vector2i, used: Rect2i) -> void:
	var along := direction.normalized()
	var across := Vector2(along.y, -along.x)
	var mask := PackedVector2Array(outline)
	var span := Rect2(Vector2(mask[0].dot(across), mask[0].dot(along)), Vector2.ZERO)
	for point in mask:
		span = span.expand(Vector2(point.dot(across), point.dot(along)))
	var cell := Image.create(cell_size.x, cell_size.y, false, Image.FORMAT_RGBA8)
	for y in range(used.position.y, used.end.y):
		for x in range(used.position.x, used.end.x):
			var uv := (Vector2(x + 0.5, y + 0.5) - Vector2(used.position)) / Vector2(used.size)
			var axis_point := span.position + span.size * uv
			var master_point := across * axis_point.x + along * axis_point.y
			if not Geometry2D.is_point_in_polygon(master_point, mask):
				continue
			var face := arm.get_pixelv(Vector2i(master_point.floor()))
			# Carry the elbow trim in shaded steel so it reads as a joint on both arms.
			if face.r >= face.b * 0.98 and face.r >= face.g * 0.98:
				face = Color("334955").lerp(Color("577883"), clampf((face.get_luminance()-0.4)*0.7, 0.0, 0.3))
			face.a = 1.0
			cell.set_pixel(x, y, face)
	PlateFinish.outline(cell, cell.get_used_rect())
	_save(name, cell)

func _rotated_piece(name: String, points: Array, angle: float, cell: Vector2i, used: Rect2i) -> void:
	var shape := _selection(points)
	var bounds := shape.get_used_rect()
	var center := Vector2(bounds.get_center())
	var extent := maxi(bounds.size.x, bounds.size.y) * 2
	var aligned := Image.create(extent, extent, false, Image.FORMAT_RGBA8)
	var middle := Vector2.ONE * (extent * 0.5)
	for y in extent:
		for x in extent:
			var p := Vector2i((Vector2(x, y) - middle).rotated(angle) + center)
			aligned.set_pixel(x, y, shape.get_pixelv(p))
	var part := aligned.get_region(aligned.get_used_rect())
	_register(name, part, cell, used)

func _register(name: String, part: Image, cell: Vector2i, used: Rect2i) -> void:
	part.resize(used.size.x, used.size.y, Image.INTERPOLATE_NEAREST)
	var result := Image.create(cell.x, cell.y, false, Image.FORMAT_RGBA8)
	result.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), used.position)
	_save(name, result)

func _selection(points: Array, muted := false) -> Image:
	var outline := PackedVector2Array(points)
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	var result := Image.create(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8)
	for y in range(floori(bounds.position.y), ceili(bounds.end.y)):
		for x in range(floori(bounds.position.x), ceili(bounds.end.x)):
			if not Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), outline):
				continue
			var color := source.get_pixel(x, y)
			if color.a < 0.72:
				continue
			result.set_pixel(x, y, _nearest_color(color, muted))
	return Contour.clean_faces(result, 5)

func _save(name: String, part: Image) -> void:
	if ARMOR_DOTS.has(name):
		part = _cluster_armor(part, ARMOR_DOTS[name], name.begins_with("hand_"))
	var used := part.get_used_rect()
	if not used.has_area():
		push_error("Empty part " + name)
		failed = true
	elif out == PREVIEW and part.save_png(out + name + ".png") != OK:
		push_error("Could not save " + name)
		failed = true
	else:
		parts[name] = part
		print("MASTER ", name, " ", part.get_size(), " ", used)

func _capture_design_crops(design: Image) -> void:
	if DirAccess.make_dir_recursive_absolute(REVIEW) != OK:
		push_error("Could not prepare Observer master review")
		failed = true
		return
	for name: String in DESIGN_CROPS:
		_review_png("master-" + name, design.get_region(DESIGN_CROPS[name]))

func _review_png(name: String, part: Image) -> void:
	if part.save_png(REVIEW + name + ".png") != OK:
		push_error("Could not save review PNG " + name)
		failed = true

func _cluster_armor(part: Image, step: Vector2i, keep_fingers: bool) -> Image:
	var used := part.get_used_rect()
	if not keep_fingers:
		for y in range(used.position.y, used.end.y):
			for x in range(used.position.x, used.end.x):
				var color := part.get_pixel(x, y)
				if STEEL_PLANES.has(color):
					part.set_pixel(x, y, STEEL_PLANES[color])
	var radius := 2 if keep_fingers else maxi(step.x, step.y) * 2
	return Contour.step_faces(part, step, radius, Color("101e2c"), keep_fingers)

func _install() -> void:
	var frame_path := LIVE + "frames.json"
	var frames: Variant = JSON.parse_string(FileAccess.get_file_as_string(frame_path))
	if not frames is Dictionary or not frames.has("parts"):
		push_error("Missing observer frame registration")
		failed = true
		return
	for name: String in parts:
		var part: Image = parts[name]
		var cell := part.get_size()
		var registered: Array = frames.parts.get(name, {}).get("cell", [])
		if registered.size() != 2 or Vector2i(int(registered[0]), int(registered[1])) != cell:
			push_error("Cell mismatch for " + name)
			failed = true
	if failed:
		return
	for name: String in parts:
		var part: Image = parts[name]
		if part.save_png(LIVE + name + ".png") != OK:
			push_error("Could not install " + name)
			failed = true
			return
		var box := part.get_used_rect()
		frames.parts[name].used = [box.position.x, box.position.y, box.size.x, box.size.y]
	frames.body_world_units_per_pixel = int(frames.body_world_units_per_pixel)
	for registration: Dictionary in frames.parts.values():
		registration.cell = registration.cell.map(func(value: Variant) -> int: return int(value))
		registration.used = registration.used.map(func(value: Variant) -> int: return int(value))
	var file := FileAccess.open(frame_path, FileAccess.WRITE)
	if file == null:
		push_error("Could not save observer frame registration")
		failed = true
		return
	file.store_string(JSON.stringify(frames, "\t") + "\n")

func _nearest_color(color: Color, muted := false) -> Color:
	var palette := STEEL
	if color.r > color.b * 1.06 and color.get_luminance() > 0.22:
		palette = DULLED_TRIM if muted else BRASS
		if muted:
			color = color.darkened(0.17)
	return _match_palette(color, palette)

func _match_palette(color: Color, palette: Array) -> Color:
	var best := Color(palette[0])
	var distance := INF
	for hex in palette:
		var candidate := Color(hex)
		var d := Vector3(color.r - candidate.r, color.g - candidate.g, color.b - candidate.b).length_squared()
		if d < distance:
			distance = d
			best = candidate
	return best
