extends SceneTree
## Extract the articulated layers from one assembled image and register to the live cells.
const Art := preload("res://scripts/kraken_art.gd")
const Contour := preload("res://tools/art/sprite_contour.gd")
const SOURCE := "res://art/source/kraken/master-v1.png"
const LIVE := "res://art/original/kraken/"
const PREVIEW := "res://logs/kraken-master/parts/"
const INK := Color("101e2c")
const EYE := Vector2(767,453)
const PALETTE := ["101e2c","172b3a","233b49","2c4754","36525e","48646e","597680","6b8588",
	"8a928a","9c896e","b59c77","d5b58b","e7cba7","502933","7d3432","a84537","be5942",
	"d47552","df9665","e7b87e","f7dbab"]
const FACE_STEPS := {
	"mantle":Vector2i(2,2), "fin":Vector2i(2,2), "collar":Vector2i(1,2),
	"root_socket":Vector2i(3,3), "clamp":Vector2i(4,4), "hunter_tip":Vector2i(3,3),
	"shield_plate":Vector2i(3,3),
}
var sheet: Image
var parts: Dictionary = {}
var palette_cache: Dictionary = {}
var manifest: Dictionary

func _initialize() -> void:
	sheet = Image.load_from_file(SOURCE)
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIVE + "frames.json"))
	if sheet == null or sheet.get_size() != Vector2i(1536,1024) or not data is Dictionary:
		push_error("Kraken master or registration is unavailable")
		quit(1)
		return
	manifest = data
	_body()
	_limbs()
	_optics()
	_emit(OS.get_cmdline_user_args().has("--install"))

func _body() -> void:
	var contour := PackedVector2Array([Vector2(652,7), Vector2(688,17), Vector2(729,56),
		Vector2(767,111), Vector2(801,170), Vector2(835,224), Vector2(875,298),
		Vector2(906,365), Vector2(936,442), Vector2(963,525), Vector2(962,550),
		Vector2(870,575), Vector2(785,584), Vector2(703,584), Vector2(628,571),
		Vector2(576,559), Vector2(557,539), Vector2(550,466), Vector2(555,408), Vector2(573,314),
		Vector2(590,218), Vector2(612,117), Vector2(628,41)])
	var patch := _blank(Vector2i(500,640))
	# The runtime leans the whole torso around the eye. Remove the lean painted into the master.
	var origin := Vector2(529,-23)
	for y in patch.get_height():
		for x in patch.get_width():
			var p := EYE + (origin + Vector2(x,y) - EYE).rotated(-0.17)
			if not Geometry2D.is_point_in_polygon(p,contour):
				continue
			var color := _sample(p)
			# Restore the broad face behind the moving plates, cables and sockets.
			if p.y >= 306:
				var central := 786.0 + (p.y-306)*0.145
				if absf(p.x-central)<3.8:
					color = Color("233b49")
				elif p.x < central:
					color = Color("36525e")
				else:
					color = Color("2c4754")
			patch.set_pixel(x,y,color)
	_register("mantle",_mantle_edge(patch))

	_register("fin",_polygon(Rect2i(472,76,166,202), [
		Vector2(630,76),Vector2(604,171),Vector2(590,229),Vector2(525,275),Vector2(472,175),
		Vector2(477,161),Vector2(552,110)]),0.12)
	# The continuous collar is behind the six socket domes. Extend its visible strip along the mounting seam.
	var collar := _blank(Vector2i(386,78))
	for x in collar.get_width():
		var sway := roundi(17.0 * (1.0 - absf(2.0*x/385.0-1.0)))
		for y in range(sway, sway+54):
			var local_y := y - sway
			var color := _sample(Vector2(768, 549 + local_y*0.18))
			if local_y < 4 or local_y >= 47:
				color = INK
			elif local_y > 33:
				color = color.darkened(0.24)
			collar.set_pixel(x,y,color)
	_register("collar",collar)
	_register("siphon",_disc(Vector2(768,602),29,0),0.22)
	var siphon: Image = parts.siphon
	for y in siphon.get_height():
		for x in siphon.get_width():
			var color := siphon.get_pixel(x,y)
			if color.a > 0 and color.r > color.b * 1.20:
				siphon.set_pixel(x,y,Color("2c4754") if color.get_luminance() > 0.43 else Color("172b3a"))

func _mantle_edge(image: Image) -> Image:
	var result := Contour.smooth(image,3)
	var box := result.get_used_rect()
	for y in range(box.position.y,box.end.y):
		var left := box.position.x
		var right := box.end.x-1
		while left < right and result.get_pixel(left,y).a == 0:
			left += 1
		while right > left and result.get_pixel(right,y).a == 0:
			right -= 1
		if result.get_pixel(left,y).a == 0:
			continue
		var inner := result.get_pixel(clampi(left+22,left,right),y)
		var outer := result.get_pixel(clampi(right-22,left,right),y)
		for x in range(left,right+1):
			var offset := mini(x-left,right-x)
			var facing_light := x < (left+right)/2
			if offset <= 3:
				result.set_pixel(x,y,INK)
			elif offset <= 10:
				result.set_pixel(x,y,Color("48646e") if facing_light else Color("233b49"))
			elif offset <= 19:
				# Cover the outline left in the master when the rotating body is extracted.
				var color := inner if facing_light else outer
				if color.get_luminance() < 0.18 or color.a == 0:
					color = Color("36525e") if facing_light else Color("2c4754")
				result.set_pixel(x,y,color)
	return result

func _limbs() -> void:
	_register("root_socket",_disc(Vector2(567,554),27,0),0.10)
	var socket: Image = parts.root_socket
	var cut := _blank(Vector2i(64,80))
	# Retain the bolted cap and expose the socket beneath it.
	cut.blit_rect(socket,Rect2i(0,0,64,62),Vector2i(0,5))
	for y in range(15,60):
		for x in range(6,59):
			var d := Vector2(x-32,(y-36)*1.1)
			if d.length() <= 24:
				cut.set_pixel(x,y,INK if d.length() < 20 else Color("7d3432"))
	cut.fill_rect(Rect2i(19,58,8,12),Color("233b49"))
	cut.fill_rect(Rect2i(35,58,9,16),Color("233b49"))
	parts["root_cut"] = cut
	_register("joint",_axis(Vector2(537,656),Vector2(528,680),32,29),0.16)

	_register("segment_wide",_armor_axis(Vector2(563,580),Vector2(538,651),44))
	_register("segment_mid",_armor_axis(Vector2(281,640),Vector2(305,699),38))
	_register("segment_tip",_armor_axis(Vector2(293,537),Vector2(281,558),22),0.04)
	# Tail under the dark paddle is narrow and lacks cream armor collars.
	_register("hunter_segment",_armor_axis(Vector2(196,523),Vector2(201,653),22),0.14)
	_register("hunter_tip",_polygon(Rect2i(163,346,64,160),[
		Vector2(193,346),Vector2(205,352),Vector2(225,388),Vector2(225,445),
		Vector2(209,489),Vector2(208,505),Vector2(181,505),Vector2(180,481),
		Vector2(164,446),Vector2(163,397),Vector2(179,357)]))
	var claw := _polygon(Rect2i(291,478,90,68),[Vector2(294,522),Vector2(303,502),
		Vector2(320,486),Vector2(363,478),Vector2(367,487),Vector2(342,507),
		Vector2(374,503),Vector2(380,513),Vector2(364,527),Vector2(335,539),
		Vector2(320,545),Vector2(302,543)])
	_register("clamp",_rotate_crop(claw,PI*0.35))
	_damage("segment_wide","segment_damaged")

func _optics() -> void:
	var shell := _disc(EYE,56,0)
	# The orange iris must only be painted on the tracking layer.
	for y in shell.get_height():
		for x in shell.get_width():
			var d := Vector2(x-56,y-56).length()
			if d < 40.5:
				shell.set_pixel(x,y,Color("172b3a") if d < 35.0 else Color("233b49"))
	_register("eye_shell",shell)
	_register("eye_bezel",_disc(EYE,56,39),0.05)
	_finish_lens_rim(parts.eye_shell)
	_finish_lens_rim(parts.eye_bezel)
	_register("iris",_disc(EYE,38,18))
	_register("pupil",_disc(EYE,13,0),0.06)
	var shield := _polygon(Rect2i(817,413,53,80),[
		Vector2(817,428),Vector2(846,415),Vector2(855,413),Vector2(863,419),
		Vector2(869,447),Vector2(869,467),Vector2(860,489),Vector2(850,492),
		Vector2(817,478),Vector2(820,451)])
	for y in shield.get_height():
		for x in range(41,shield.get_width()):
			var color := shield.get_pixel(x,y)
			if color.a > 0 and color.r > color.b*1.25:
				shield.set_pixel(x,y,Color("b59c77") if x < 48 else INK)
	_register("shield_plate",shield)
	_damage("shield_plate","shield_damaged")

func _finish_lens_rim(image: Image) -> void:
	var used := image.get_used_rect()
	var center := Vector2(used.position) + Vector2.ONE * (used.size.x-1) * 0.5
	var radius := used.size.x * 0.5
	# The master housing and moving iris stay separate. Refinish only the metal rings.
	for y in range(used.position.y,used.end.y):
		for x in range(used.position.x,used.end.x):
			if image.get_pixel(x,y).a == 0.0:
				continue
			var offset := (Vector2(x,y)-center).snapped(Vector2(3,3))
			var r := offset.length() / radius
			var color := INK
			if r < 0.72:
				color = Color("172b3a")
			elif r < 0.80:
				color = Color("233b49")
			elif r < 0.91:
				color = Color("36525e")
			elif r < 0.97:
				color = Color("48646e") if offset.x+offset.y < 0 else Color("2c4754")
			image.set_pixel(x,y,color)

func _damage(normal: String, name: String) -> void:
	var image: Image = parts[normal].duplicate()
	var box := image.get_used_rect()
	for y in range(box.position.y + 4,box.end.y-4):
		var u := float(y-box.position.y)/box.size.y
		var x := box.position.x + roundi(box.size.x * (0.32 + 0.29*u + 0.10*sin(u*12)))
		for j in range(-3,4):
			var color := image.get_pixel(x+j,y)
			if color.a > 0:
				image.set_pixel(x+j,y,INK if j <= 0 else color.lerp(Color("a84537"),0.45))
	parts[name] = image

func _disc(center: Vector2, radius: int, hole: int) -> Image:
	var size := Vector2i.ONE * (2*radius+1)
	var image := _blank(size)
	for y in size.y:
		for x in size.x:
			var d := Vector2(x-radius,y-radius)
			if d.length_squared() <= radius*radius and d.length_squared() >= hole*hole:
				image.set_pixel(x,y,_sample(center+d))
	return image

func _polygon(rect: Rect2i, points: Array) -> Image:
	var image := _blank(rect.size)
	var poly := PackedVector2Array(points)
	for y in rect.size.y:
		for x in rect.size.x:
			var point := Vector2(rect.position + Vector2i(x,y))
			if Geometry2D.is_point_in_polygon(point,poly):
				image.set_pixel(x,y,_sample(point))
	return image

func _axis(upper: Vector2, lower: Vector2, width: int, lower_width: int) -> Image:
	var length := ceili(upper.distance_to(lower))
	var across := upper.direction_to(lower).orthogonal()
	var size := Vector2i(maxi(width,lower_width),length)
	var image := _blank(size)
	for y in size.y:
		var u := float(y)/maxi(1,size.y-1)
		var center := upper.lerp(lower,u)
		var half_width := lerpf(width,lower_width,u)*0.5
		for x in size.x:
			var offset := x - size.x*0.5
			if absf(offset) < half_width:
				image.set_pixel(x,y,_sample(center-across*offset))
	return image

func _armor_axis(upper: Vector2, lower: Vector2, width: int) -> Image:
	var image := _axis(upper,lower,width,width)
	# Use samples inside each face and a shared silhouette. The variable-width
	# spine meshes handle bending and taper, and the joint is a separate layer.
	for y in image.get_height():
		var primary := image.get_pixel(width/2,y)
		var shade := image.get_pixel(width*2/3,y)
		if primary.a == 0:
			primary = Color("36525e")
		if shade.a == 0 or (shade.r > shade.b*1.22 and primary.r <= primary.b*1.22):
			shade = primary.darkened(0.22)
		if primary.get_luminance() > 0.6:
			primary = Color("b59c77")
		if shade.get_luminance() > 0.6:
			shade = Color("9c896e")
		var bevel := primary.lerp(shade,0.5)
		if primary.r <= primary.b * 1.22:
			bevel = primary.lightened(0.09)
		for x in width:
			var from_end := mini(y,image.get_height()-1-y)
			var chamfer := 0
			if from_end < 4:
				chamfer = mini(width/3,(4-from_end)*2)
			var side := mini(x,width-1-x)
			if side < chamfer:
				image.set_pixel(x,y,Color.TRANSPARENT)
			elif side <= chamfer+1:
				image.set_pixel(x,y,INK)
			elif x < chamfer+width/6:
				image.set_pixel(x,y,bevel)
			else:
				image.set_pixel(x,y,primary if x < width*3/5 else shade)
	return image

func _rotate_crop(image: Image, angle: float) -> Image:
	var size := Vector2i.ONE * ceili(Vector2(image.get_size()).length())
	var result := _blank(size)
	var pivot := Vector2(image.get_size())*0.5
	for y in size.y:
		for x in size.x:
			var sample := Vector2i((Vector2(x,y)-Vector2(size)*0.5).rotated(angle)+pivot)
			if Rect2i(Vector2i.ZERO,image.get_size()).has_point(sample):
				result.set_pixel(x,y,image.get_pixelv(sample))
	return result

func _sample(point: Vector2) -> Color:
	var color := sheet.get_pixelv(Vector2i(point.round()))
	if color.a < 0.74:
		return Color.TRANSPARENT
	var key := color.to_rgba32() >> 8
	if palette_cache.has(key):
		return palette_cache[key]
	var best := INK
	var cost := INF
	for hex in PALETTE:
		var candidate := Color(hex)
		var score := Vector3(color.r-candidate.r,color.g-candidate.g,color.b-candidate.b).length_squared()
		if score < cost:
			best = candidate
			cost = score
	palette_cache[key] = best
	return best

func _register(name: String, source: Image, shade := 0.0) -> void:
	var cell: Array = manifest.parts[name].cell
	var size := Vector2i(cell[0],cell[1])
	var used := source.get_used_rect()
	var patch := source.get_region(used)
	patch.resize(size.x-8,size.y-8,Image.INTERPOLATE_NEAREST)
	if name in ["mantle","fin","shield_plate","clamp","eye_bezel"]:
		patch = Contour.smooth(patch,2)
	patch = Contour.clean_faces(patch,4 if name == "mantle" else 2)
	var image := _blank(size)
	for y in patch.get_height():
		for x in patch.get_width():
			var color := patch.get_pixel(x,y)
			if color.a == 0:
				continue
			var p := Vector2i(x+4,y+4)
			image.set_pixelv(p,color.darkened(shade))
			for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var q: Vector2i = Vector2i(x,y) + offset
				if not Rect2i(Vector2i.ZERO,patch.get_size()).has_point(q) or patch.get_pixelv(q).a == 0:
					image.set_pixelv(p+offset,INK)
	parts[name] = Contour.step_faces(image,FACE_STEPS[name],2,INK,true) if FACE_STEPS.has(name) else image

func _blank(size: Vector2i) -> Image:
	var image := Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	return image

func _emit(install: bool) -> void:
	var output := LIVE if install else PREVIEW
	if parts.size() != Art.NAMES.size() or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output)) != OK:
		push_error("Kraken extraction incomplete")
		quit(1)
		return
	for name in Art.NAMES:
		var part: Image = parts[name]
		var cell: Array = manifest.parts[name].cell
		if not part.get_used_rect().has_area() or part.get_size() != Vector2i(cell[0],cell[1]):
			push_error("Invalid registration for " + name)
			quit(1)
			return
	for name in Art.NAMES:
		var part: Image = parts[name]
		if part.save_png(output+name+".png") != OK:
			push_error("Could not save " + name)
			quit(1)
			return
		manifest.parts[name].used = str(part.get_used_rect())
		manifest.parts[name].cell = manifest.parts[name].cell.map(func(value: Variant) -> int: return int(value))
	var file := FileAccess.open(output + "frames.json",FileAccess.WRITE)
	if file == null:
		push_error("Could not save Kraken registration")
		quit(1)
		return
	manifest["source"] = "art/source/kraken/master-v1.png"
	file.store_string(JSON.stringify(manifest,"\t")+"\n")
	file.close()
	print("KRAKEN MASTER extracted ",parts.size()," parts to ",output)
	quit()
