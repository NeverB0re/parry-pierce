extends SceneTree
## Cut visible panels and mechanisms from the assembled master. Keep existing cells and sockets.
const Boss := preload("res://scripts/colossi/fortress.gd")
const Art := preload("res://scripts/fortress_art.gd")
const Contour := preload("res://tools/art/sprite_contour.gd")
const LIVE := "res://art/original/fortress/"
const PREVIEW := "res://logs/fortress-master/parts/"
const SOURCE := "res://art/source/fortress/master-v2.png"
const REGISTRATION := "res://art/source/fortress/master-registration.json"
const INK := Color("0b1824")
const STEEL := Color("2d4752")
const PALETTE := ["09121d", "0b1824", "142633", "19303c", "213a47", "2d4752",
	"355460", "48626b", "577175", "6a8384", "7e9290", "9eada7", "8b7758",
	"b49268", "d0ae82", "e4c69b", "ffe1b4", "49352d", "704738", "8c5945",
	"a67055", "b57b42", "d38649", "f5792c", "ffa642", "ffd781"]
# Match the stepped surfaces at 0.54×. Keep the thin horizontal slats and vertical rail slots.
const PANELS := {
	"tier_upper": Vector2i(2,2), "tier_middle": Vector2i(2,2), "tier_lower": Vector2i(2,2),
	"bridge": Vector2i(2,2), "rear_tower": Vector2i(2,1), "track_frame": Vector2i(2,2),
	"grille": Vector2i(2,1), "conduit": Vector2i(2,1), "frame": Vector2i(2,2),
	"core_housing": Vector2i(2,2),
}
# Warm fixed trim stays darker than the destructible launcher housings and their attack cues.
const PANEL_COLORS := {
	Color("355460"): Color("344f5a"), Color("48626b"): Color("48636d"),
	Color("577175"): Color("48636d"), Color("6a8384"): Color("59747a"),
	Color("7e9290"): Color("59747a"), Color("9eada7"): Color("59747a"),
	Color("b49268"): Color("92785c"), Color("d0ae82"): Color("92785c"),
	Color("e4c69b"): Color("a78b67"), Color("ffe1b4"): Color("a78b67"),
	Color("a67055"): Color("865d4c"), Color("b57b42"): Color("865d4c"),
}
var sheet: Image
var manifest: Dictionary
var parts: Dictionary = {}
var colors: Dictionary = {}

func _initialize() -> void:
	sheet = Image.load_from_file(SOURCE)
	if sheet == null or sheet.get_size() != Vector2i(1159, 1358):
		push_error("Fortress master is missing or incorrectly sized")
		quit(1)
		return
	manifest = JSON.parse_string(FileAccess.get_file_as_string(REGISTRATION))
	_body()
	_mechanisms()
	_armor()
	for name: String in PANELS:
		parts[name] = _step_panel(parts[name], PANELS[name])
	_finish_grille(parts.grille)
	_emit(OS.get_cmdline_user_args().has("--install"))

func _body() -> void:
	var upper := _cut(Rect2i(283, 241, 593, 287), [Vector2(291,241), Vector2(867,241),
		Vector2(875,257), Vector2(875,526), Vector2(284,526), Vector2(284,256)])
	# The sides of the master are obscured by the moving gun collars and pedestals.
	for x in [2, 459]:
		_restore_panel(upper, Rect2i(x, 69, 132, 214), 182)
	# Movable grille, pipes and cap are drawn by the actual boss.
	_restore_panel(upper, Rect2i(103, 61, 388, 222), 182)
	for x in [0, 591]:
		upper.fill_rect(Rect2i(x, 71, 2, 212), INK)
	_register("tier_upper", upper)

	var middle := _cut(Rect2i(128, 518, 905, 347), [Vector2(209,518), Vector2(950,518),
		Vector2(990,575), Vector2(1014,596), Vector2(1027,634), Vector2(1031,860),
		Vector2(129,860), Vector2(135,634), Vector2(145,596), Vector2(169,575)])
	# Reconstruct the plate hidden behind both moving leaves and weapon pods.
	middle.fill_rect(Rect2i(85, 88, 735, 257), STEEL)
	middle.fill_rect(Rect2i(85, 88, 735, 6), Color("355460"))
	middle.fill_rect(Rect2i(85, 202, 735, 7), Color("19303c"))
	middle.fill_rect(Rect2i(85, 209, 735, 4), Color("355460"))
	middle.fill_rect(Rect2i(8, 248, 76, 97), Color("213a47"))
	middle.fill_rect(Rect2i(821, 248, 77, 97), Color("213a47"))
	# Continue the two center plates into the mounting area under the frame.
	for x in [190, 706]:
		middle.fill_rect(Rect2i(x, 93, 7, 251), Color("19303c"))
	for x in [8, 821]:
		middle.fill_rect(Rect2i(x, 248, 76, 7), STEEL)
	_register("tier_middle", middle)

	_register("tier_lower", _cut(Rect2i(55, 848, 1050, 321), [Vector2(141,848),
		Vector2(1019,848), Vector2(1076,888), Vector2(1085,956), Vector2(1104,991),
		Vector2(1104,1158), Vector2(1080,1168), Vector2(76,1168), Vector2(55,1129),
		Vector2(55,989), Vector2(78,956), Vector2(78,885)]))
	var bridge := _cut(Rect2i(283, 89, 594, 164), [Vector2(453,89), Vector2(707,89),
		Vector2(744,119), Vector2(794,221), Vector2(856,226), Vector2(876,252),
		Vector2(283,252), Vector2(307,226), Vector2(365,218), Vector2(418,119)])
	# Restore the panels behind the rotating roof gun and animated signal windows.
	bridge.fill_rect(Rect2i(248, 70, 97, 83), STEEL)
	for y in range(31, 68):
		for x in bridge.get_width():
			var color := bridge.get_pixel(x, y)
			if color.a > 0 and color.r > color.b * 1.16:
				bridge.set_pixel(x, y, Color("19303c"))
	_register("bridge", bridge)
	_register("stack", _cut(Rect2i(310, 4, 79, 221)))
	var tower := _cut(Rect2i(876, 249, 139, 331), [Vector2(897,249),
		Vector2(995,249), Vector2(1014,284), Vector2(1014,579), Vector2(877,579), Vector2(877,275)])
	# Continue the steel face underneath the forward barrel visible in the master.
	for y in range(57,112):
		for x in range(0,64):
			if tower.get_pixel(x,y).a > 0:
				tower.set_pixel(x,y,tower.get_pixel(x,122))
	_register("rear_tower",tower,true)

	var track := _cut(Rect2i(610, 1157, 495, 189))
	# Keep the belts and perimeter. All six rollers are separate moving layers.
	_clear(track, [Vector2(20, 70), Vector2(472, 70), Vector2(472, 128),
		Vector2(448, 145), Vector2(45, 145), Vector2(20, 127)])
	_register("track_frame", track)
	_register("wheel", _cut(Rect2i(644, 1225, 73, 70), [Vector2(662,1225),
		Vector2(698,1225), Vector2(716,1243), Vector2(716,1272), Vector2(695,1294),
		Vector2(663,1294), Vector2(644,1273), Vector2(644,1243)]))

func _mechanisms() -> void:
	_register("grille", _cut(Rect2i(472, 304, 216, 215)))
	_register("conduit", _cut(Rect2i(412, 493, 38, 111), [Vector2(426,493),
		Vector2(436,493), Vector2(449,503), Vector2(449,603), Vector2(412,603), Vector2(412,504)]))
	var shutter := _cut(Rect2i(274, 646, 147, 197), [Vector2(293,647),
		Vector2(420,647), Vector2(420,842), Vector2(288,842), Vector2(274,826), Vector2(274,664)])
	# Continue its top edge behind the clevis, which the runtime draws at the moving anchor.
	for y in range(1, 39):
		var color := shutter.get_pixel(95, y)
		shutter.fill_rect(Rect2i(117, y, 22, 1), color)
		shutter.fill_rect(Rect2i(139, y, 7, 1), INK)
	_register("shutter", shutter)
	var broken: Image = parts.shutter.duplicate()
	var used := broken.get_used_rect()
	_clear(broken, [Vector2(used.position), Vector2(used.position + Vector2i(28, 0)),
		Vector2(used.position + Vector2i(19, 16)), Vector2(used.position + Vector2i(6, 30)),
		Vector2(used.position + Vector2i(0, 24))])
	_tint(broken, 0.25)
	parts["shutter_broken"] = broken
	# The inner face is hidden behind the leaves in the master. Extend its drawn steel braces into the aperture.
	var frame := _cut(Rect2i(420, 634, 320, 216))
	frame.fill_rect(Rect2i(58, 1, 204, 191), Color("09121d"))
	frame.fill_rect(Rect2i(67, 191, 187, 23), Color("142633"))
	_register("frame", frame)

	var mount := _cut(Rect2i(811, 318, 89, 79), [Vector2(837,318), Vector2(875,318),
		Vector2(899,340), Vector2(899,374), Vector2(882,396), Vector2(830,396),
		Vector2(811,375), Vector2(811,341)])
	# Remove the diagonal barrel baked across the circular bearing.
	for y in mount.get_height():
		for x in mount.get_width():
			var p := Vector2(x-45, y-39)
			if p.length() <= 22:
				mount.set_pixel(x, y, INK if p.length() <= 15 else Color("355460"))
			elif y < 34 and x > 49 and x < 83:
				mount.set_pixel(x, y, mount.get_pixel(88-x, y))
	_register("turret", mount)
	_register("barrel", _barrel(Vector2(869, 348), Vector2(925, 322), 17))
	_damage("turret", true)
	var pod := _cut(Rect2i(954, 770, 84, 88), [Vector2(975,770), Vector2(1019,770),
		Vector2(1036,786), Vector2(1036,848), Vector2(1021,857), Vector2(970,857),
		Vector2(954,843), Vector2(954,788)])
	_register("pod", pod)
	_register("hatch", _cut(Rect2i(969, 781, 52, 16)))
	_damage("pod", false)

	var head := _cut(Rect2i(879, 140, 130, 117), [Vector2(925,140), Vector2(975,140),
		Vector2(1008,180), Vector2(1008,236), Vector2(988,256), Vector2(888,255), Vector2(879,227), Vector2(879,189)])
	# Mirror the clean housing so its bearing can be registered to the existing rear joint.
	_clear(head, [Vector2(91, 0), Vector2(130, 0), Vector2(130, 63),
		Vector2(119, 62), Vector2(113, 43), Vector2(101, 27)])
	head.flip_x()
	_register("rear_gun", head, true)
	manifest.parts.rear_gun["joint_uv"] = [Art.REAR_JOINT_UV.x,Art.REAR_JOINT_UV.y]
	_register("rear_barrel", _rear_barrel())

	# v2 left assembly faces from the outside anchor toward the sliding bracket.
	_register("piston", _cut(Rect2i(233, 609, 181, 40)))

func _armor() -> void:
	var octagon := [Vector2(536,635), Vector2(623,635), Vector2(674,681), Vector2(674,784),
		Vector2(621,823), Vector2(537,823), Vector2(485,782), Vector2(485,682)]
	_register("core_plate", _cut(Rect2i(485,635,190,189), octagon))
	_register("crystal", _cut(Rect2i(544, 695, 72, 69), [Vector2(580,695),
		Vector2(615,730), Vector2(579,763), Vector2(544,730)]))
	var boss := Boss.new()
	var plate: Image = parts.core_plate
	var source_bounds := plate.get_used_rect()
	var scale := 400.0 / source_bounds.size.x
	var housing := plate.duplicate()
	var segments: Array[Image] = []
	var polygons: Array[PackedVector2Array] = []
	for k in 8:
		segments.append(_blank(plate.get_size()))
		polygons.append(boss._seg_poly(k * TAU / 8))
	for y in plate.get_height():
		for x in plate.get_width():
			var position := Vector2(x + 0.5, y + 0.5) - Vector2(96,96)
			var world := position * scale
			if world.length() < 180.0:
				housing.set_pixel(x, y, Color.TRANSPARENT)
			for k in 8:
				if not Geometry2D.is_point_in_polygon(world, polygons[k]):
					continue
				# Sample the master finish inside the live removable armor polygons.
				var direction := world.normalized()
				var angle := direction.angle()
				var angular_offset := wrapf(angle - k * TAU / 8, -PI, PI)
				var finish_direction := Vector2.from_angle(k * TAU / 8 + angular_offset * 0.74)
				var radius := remap(world.length(), 56.0, 150.0, 105.0, 173.0)
				var pixel := Vector2i(Vector2(96,96) + finish_direction * radius / scale)
				var color := plate.get_pixelv(pixel)
				if color.a == 0 or color.r <= color.b:
					color = Color("49352d") if color.get_luminance() < 0.11 else Color("704738")
				segments[k].set_pixel(x, y, color)
	parts["core_housing"] = housing
	for k in 8:
		parts["core_armor_%d" % k] = segments[k]
	boss.free()

func _restore_panel(image: Image, rect: Rect2i, seam: int) -> void:
	image.fill_rect(rect, STEEL)
	image.fill_rect(Rect2i(rect.position.x, seam, rect.size.x, 8), INK)
	image.fill_rect(Rect2i(rect.position.x, seam+8, rect.size.x, 5), Color("48626b"))

func _cut(rect: Rect2i, edge: Array = []) -> Image:
	var part := _blank(rect.size)
	var polygon := PackedVector2Array(edge)
	for y in rect.size.y:
		for x in rect.size.x:
			var point := rect.position + Vector2i(x, y)
			if polygon.is_empty() or Geometry2D.is_point_in_polygon(Vector2(point), polygon):
				part.set_pixel(x, y, _color_at(point))
	return part

func _barrel(base: Vector2, muzzle: Vector2, thickness: int) -> Image:
	var direction := base.direction_to(muzzle)
	var normal := direction.orthogonal()
	var size := Vector2i(ceili(base.distance_to(muzzle)), thickness)
	var part := _blank(size)
	for y in size.y:
		for x in size.x:
			var across := float(y) - size.y * 0.5
			var point := base + direction * x + normal * across
			var edge := absf(across) >= size.y * 0.5 - 2
			part.set_pixel(x, y, INK if edge else _color_at(Vector2i(point)))
	# Square dark end and bright inner rim follow the drawn centerline as the gun turns.
	part.fill_rect(Rect2i(size.x-4, 0, 4, size.y), INK)
	part.fill_rect(Rect2i(size.x-6, 3, 3, size.y-6), Color("b49268"))
	part.fill_rect(Rect2i(size.x-5, size.y / 2-2, 5, 4), Color("142633"))
	return part

func _rear_barrel() -> Image:
	var barrel := _barrel(Vector2(991,168),Vector2(1043,138),35)
	# Use a clean run of both etched rails and a restrained terminal collar.
	# Keep the center channel aligned to the launch axis.
	var width := barrel.get_width()
	var height := barrel.get_height()
	for y in range(2,height-2):
		var sample := barrel.get_pixel(18,y)
		if sample.a == 0 or sample.r > sample.b*1.07:
			sample = Color("19303c")
		barrel.fill_rect(Rect2i(0,y,width,1),sample)
	for x: int in [9,width-9]:
		barrel.fill_rect(Rect2i(x,2,3,height-4),Color("2d4752"))
	for y: int in [5,20]:
		barrel.fill_rect(Rect2i(width-6,y,6,9),Color("8b7758"))
		barrel.fill_rect(Rect2i(width-4,y+2,4,5),INK)
	return barrel

func _register(name: String, patch: Image, uniform := false) -> void:
	var definition: Dictionary = manifest.parts[name]
	var frame: Array = definition.used
	var cell := Vector2i(definition.cell[0], definition.cell[1])
	var extent := Vector2i(frame[2], frame[3])
	var position := Vector2i(frame[0], frame[1])
	var region := patch.get_used_rect()
	var clean := patch.get_region(region)
	if uniform:
		var ratio := minf(float(extent.x)/region.size.x, float(extent.y)/region.size.y)
		var fitted := Vector2i(Vector2(region.size) * ratio)
		position += (extent - fitted) / 2
		extent = fitted
		definition["source_used_size"] = [region.size.x, region.size.y]
		definition["content_size"] = [extent.x, extent.y]
	clean.resize(extent.x, extent.y, Image.INTERPOLATE_NEAREST)
	_clean_clusters(clean)
	var image := _blank(cell)
	image.blit_rect(clean, Rect2i(Vector2i.ZERO, extent), position)
	parts[name] = image

func _clean_clusters(image: Image) -> void:
	var original: Image = image.duplicate()
	for y in range(1, image.get_height()-1):
		for x in range(1, image.get_width()-1):
			var color := original.get_pixel(x,y)
			if color.a == 0:
				continue
			var left := original.get_pixel(x-1,y)
			var right := original.get_pixel(x+1,y)
			var up := original.get_pixel(x,y-1)
			var down := original.get_pixel(x,y+1)
			if left == right and left.a > 0 and (left == up or left == down):
				image.set_pixel(x,y,left)
			elif up == down and up.a > 0 and (up == left or up == right):
				image.set_pixel(x,y,up)

func _step_panel(image: Image, step: Vector2i) -> Image:
	var used := image.get_used_rect()
	for y in range(used.position.y, used.end.y):
		for x in range(used.position.x, used.end.x):
			var color := image.get_pixel(x,y)
			if PANEL_COLORS.has(color):
				image.set_pixel(x,y,PANEL_COLORS[color])
	return Contour.step_faces(image, step, 2, INK)

func _finish_grille(image: Image) -> void:
	# The nine master slats occupy this recess in the registered 128×144 cell.
	# Repeat their bevel so a chip does not read as part of a clean slat.
	image.fill_rect(Rect2i(17,24,93,102), Color("09121d"))
	for y: int in [25,36,48,60,72,84,96,108,119]:
		image.fill_rect(Rect2i(19,y,89,6), Color("704738"))
		image.fill_rect(Rect2i(17,y+1,93,4), Color("8c5945"))
		image.fill_rect(Rect2i(19,y,89,1), Color("95654f"))

func _damage(name: String, turret: bool) -> void:
	var original: Image = parts[name]
	var damaged: Image = original.duplicate()
	var used := damaged.get_used_rect()
	for y in range(used.position.y, used.end.y):
		var center := used.get_center().x + roundi((y - used.get_center().y) * 0.52)
		for x in range(center - 3, center + 3):
			var color := damaged.get_pixel(x, y)
			if color.a > 0:
				damaged.set_pixel(x, y, INK if x < center + 1 else color.darkened(0.32))
	parts[name + "_damaged"] = damaged
	var broken: Image = damaged.duplicate()
	var height := used.size.y / 2 if turret else used.size.y / 4
	var rim := height / 3
	_clear(broken, [Vector2(0,0), Vector2(used.end.x,0), Vector2(used.end.x,used.position.y+height),
		Vector2(used.get_center().x,used.position.y+height+rim), Vector2(0,used.position.y+height)])
	_tint(broken, 0.55)
	parts[name + "_broken"] = broken

func _color_at(point: Vector2i) -> Color:
	var color := sheet.get_pixelv(point)
	if color.a < 0.75:
		return Color.TRANSPARENT
	var key := color.to_rgba32() >> 8
	if colors.has(key):
		return colors[key]
	var closest := INK
	var cost := INF
	for value in PALETTE:
		var candidate := Color(value)
		var score := Vector3(color.r-candidate.r, color.g-candidate.g, color.b-candidate.b).length_squared()
		if score < cost:
			closest = candidate
			cost = score
	colors[key] = closest
	return closest

func _blank(size: Vector2i) -> Image:
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	return image

func _clear(image: Image, edge: Array) -> void:
	var polygon := PackedVector2Array(edge)
	for y in image.get_height():
		for x in image.get_width():
			if Geometry2D.is_point_in_polygon(Vector2(x,y), polygon):
				image.set_pixel(x, y, Color.TRANSPARENT)

func _tint(image: Image, amount: float) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x,y)
			if color.a > 0:
				image.set_pixel(x, y, color.darkened(amount))

func _emit(install: bool) -> void:
	var path := LIVE if install else PREVIEW
	if parts.size() != Art.NAMES.size() or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path)) != OK:
		push_error("Fortress extraction incomplete")
		quit(1)
		return
	for name in Art.NAMES:
		var part: Image = parts[name]
		var used := part.get_used_rect()
		var definition: Dictionary = manifest.parts[name]
		var size := Vector2i(definition.cell[0], definition.cell[1])
		if not used.has_area() or part.get_size() != size:
			push_error("Invalid bounds for " + name)
			quit(1)
			return
	for name in Art.NAMES:
		var part: Image = parts[name]
		var used := part.get_used_rect()
		if part.save_png(path + name + ".png") != OK:
			push_error("Could not write " + name)
			quit(1)
			return
		manifest.parts[name]["used"] = [used.position.x, used.position.y, used.size.x, used.size.y]
		manifest.parts[name]["cell"] = manifest.parts[name].cell.map(func(value: Variant) -> int: return int(value))
	manifest["source_grid"] = [2,4]
	manifest["core_world_extent"] = int(manifest.core_world_extent)
	var registry := FileAccess.open(path + "frames.json", FileAccess.WRITE)
	if registry == null:
		push_error("Could not write Fortress frame registry")
		quit(1)
		return
	registry.store_string(JSON.stringify(manifest, "\t") + "\n")
	registry.close()
	print("FORTRESS MASTER extracted ", parts.size(), " parts to ", path)
	quit()
