extends SceneTree
## Isolate the master plates and reconstruct surfaces obscured by the rotating gimbals.
const Contour := preload("res://tools/art/sprite_contour.gd")
const SOURCE := "res://art/source/satellite/master-v1.png"
const PREVIEW := "res://logs/satellite-master/parts/"
const LIVE := "res://art/original/satellite/"
const DARK := Color("141724")
const CENTER := Vector2(842,493)
const PALETTE := ["10121f","141724","202330","292c3c","333747","414557","505568",
	"5c6177","696f88","787f96","26324b","2b3955","35446a","485477","6a5066",
	"846982","a18e7f","b6a697","caba9f","325963","508b91","7cbdc4","a9e1df","e9f9f1"]
const FACE_STEPS := {
	"shell": Vector2i(3,3), "hub": Vector2i(2,2), "mast": Vector2i(2,3),
	"node": Vector2i(4,4), "clamp": Vector2i(2,4), "wing_collar": Vector2i(2,2),
}
var sheet: Image
var colors: Dictionary = {}
var images: Dictionary = {}

func _initialize() -> void:
	sheet = Image.load_from_file(SOURCE)
	if sheet == null or sheet.get_size() != Vector2i(1672,941):
		push_error("Satellite master is unavailable")
		quit(1)
		return
	_part("solar_panel",Rect2i(1451,390,94,207),Vector2i(96,192),0.11)
	_finish_solar_panel(images.solar_panel)
	_part("wing_collar",Rect2i(1106,449,44,100),Vector2i(48,96),0.16)
	_part("wing_connector",Rect2i(1233,475,25,35),Vector2i(32,40),0.22)
	_mast()
	_shell()
	_hub()
	_orbit()
	_part("node",Rect2i(1061,582,43,44),Vector2i(72,72),0.06,
		[Vector2(1072,582),Vector2(1093,582),Vector2(1103,595),Vector2(1103,613),
		Vector2(1092,625),Vector2(1073,625),Vector2(1061,613),Vector2(1061,596)])
	_emit(OS.get_cmdline_user_args().has("--install"))

func _finish_solar_panel(image: Image) -> void:
	# The same four-by-six cells occupy the inner face of each mounted plate.
	image.fill_rect(Rect2i(5,7,86,177),Color("2b3955"))
	for row in 6:
		for col in 4:
			var x := 5+22*col
			var y := 7+30*row
			var width := 20 if col == 3 else 21
			var height := 27 if row == 5 else 29
			var face := Color("1e293f") if col < 2 else Color("1c2639")
			image.fill_rect(Rect2i(x,y,width,height),face)
			image.fill_rect(Rect2i(x,y,2,height),Color("233049"))
	# A low-key center contact under the existing blinking panel indicator.
	image.fill_rect(Rect2i(44,93,8,8),Color("414557"))
	image.fill_rect(Rect2i(44,93,6,2),Color("696f88"))

func _mast() -> void:
	var mast := _cut(Rect2i(821,22,71,288),[Vector2(849,22),Vector2(864,22),
		Vector2(866,63),Vector2(891,63),Vector2(891,79),Vector2(868,80),Vector2(868,298),
		Vector2(879,298),Vector2(879,309),Vector2(839,309),Vector2(839,297),Vector2(847,296),
		Vector2(847,82),Vector2(821,80),Vector2(821,63),Vector2(847,63)])
	# Replace the crossing ring and node with a continuation of the visible mast.
	var strip := mast.get_region(Rect2i(25,158,21,12))
	for y in range(83,167,12):
		mast.fill_rect(Rect2i(0,y,mast.get_width(),12),Color.TRANSPARENT)
		mast.blit_rect(strip,Rect2i(0,0,21,12),Vector2i(25,y))
	for y in range(76,277):
		if y < 272:
			mast.fill_rect(Rect2i(47,y,23,1),Color.TRANSPARENT)
	_register("mast",mast,Vector2i(80,304),0.04)

func _shell() -> void:
	var frame := _blank(Vector2i(388,388))
	var outer_face := _sample(Vector2(811,324))
	var inner_face := _sample(Vector2(811,352))
	var bevel := _sample(Vector2(812,319))
	for y in frame.get_height():
		for x in frame.get_width():
			var pos := Vector2(x+0.5,y+0.5)-Vector2(194,194)
			var angle := pos.angle()
			var sector := wrapf(angle+PI*0.5,-PI/8,PI/8)
			var radial := pos.length()*cos(sector)
			if radial < 132 or radial > 182:
				continue
			# The top plate is unobstructed. Its chamfers and joining seams repeat
			# around the ring, replacing sections occluded by the fixed master pose.
			var color := outer_face if radial > 153.0 else inner_face
			if radial > 174.0:
				color = bevel
			if radial < 136 or radial > 177:
				color = DARK
			elif absf(sector)>PI/8-0.021:
				color = DARK
			var face_angle := snappedf(angle,PI/4)
			var light := 0.12 + 0.09*cos(face_angle+PI*0.63)
			frame.set_pixel(x,y,color.darkened(0.27-light))
	_register("shell",frame,Vector2i(336,336))
	_part("fin",Rect2i(753,285,38,41),Vector2i(32,48),0.15,
		[Vector2(754,296),Vector2(763,286),Vector2(778,287),Vector2(790,313),Vector2(789,325),Vector2(763,325)])

func _hub() -> void:
	var iris := _cut(Rect2i(815,465,56,56),[Vector2(830,466),Vector2(853,466),
		Vector2(868,482),Vector2(868,503),Vector2(852,519),Vector2(830,519),
		Vector2(816,505),Vector2(816,483)])
	var hub := _cut(Rect2i(775,428,137,129),[Vector2(815,428),Vector2(873,428),
		Vector2(911,468),Vector2(911,522),Vector2(873,548),Vector2(812,548),
		Vector2(775,520),Vector2(775,466)])
	for y in range(35,95):
		for x in range(38,96):
			var r := Vector2(x-67,y-65).length()
			if r < 33.0:
				hub.set_pixel(x,y,Color("202330") if r > 25.0 else DARK)
	# Keep the mounting bolts readable without matching the lit launch nodes.
	for y in hub.get_height():
		for x in hub.get_width():
			var color := hub.get_pixel(x,y)
			if color.a > 0 and color.get_luminance() > 0.54:
				hub.set_pixel(x,y,Color("696f88"))
	_register("hub",hub,Vector2i(128,128),0.10)
	_register("core",iris,Vector2i(64,64))
	_part("spar",Rect2i(720,482,46,26),Vector2i(80,30),0.15)

func _orbit() -> void:
	# The master rail's rim, bevel and recessed rail face form broad, low-glare bands.
	var profile := _blank(Vector2i(16,32))
	profile.fill(Color("10121f"))
	profile.fill_rect(Rect2i(0,3,16,26),Color("292c3c"))
	profile.fill_rect(Rect2i(0,4,16,5),Color("505568"))
	profile.fill_rect(Rect2i(0,9,16,13),Color("414557"))
	profile.fill_rect(Rect2i(0,22,16,4),Color("333747"))
	images["orbit"] = profile
	_part("clamp",Rect2i(752,547,18,38),Vector2i(32,48),0.28)
	_part("bearing",Rect2i(832,323,20,21),Vector2i(24,24),0.31,
		[Vector2(837,325),Vector2(847,325),Vector2(850,331),Vector2(846,340),Vector2(837,340),Vector2(833,332)])

func _part(name: String, rect: Rect2i, size: Vector2i, shade := 0.0, edge: Array = []) -> void:
	_register(name,_cut(rect,edge),size,shade)

func _cut(rect: Rect2i, edge: Array = []) -> Image:
	var image := _blank(rect.size)
	var polygon := PackedVector2Array(edge)
	for y in rect.size.y:
		for x in rect.size.x:
			var point := Vector2(rect.position + Vector2i(x,y))
			if polygon.is_empty() or Geometry2D.is_point_in_polygon(point,polygon):
				image.set_pixel(x,y,_sample(point))
	return image

func _register(name: String, crop: Image, size: Vector2i, shade := 0.0) -> void:
	var image := _blank(size)
	var used := crop.get_used_rect()
	if used.has_area():
		var patch := crop.get_region(used)
		patch.resize(size.x-4,size.y-4,Image.INTERPOLATE_NEAREST)
		if name not in ["solar_panel","mast"]:
			patch = Contour.clean_faces(patch,2)
		for y in patch.get_height():
			for x in patch.get_width():
				var color := patch.get_pixel(x,y)
				if color.a > 0:
					image.set_pixel(x+2,y+2,color.darkened(shade))
	images[name] = Contour.step_faces(image,FACE_STEPS[name],2,DARK) if FACE_STEPS.has(name) else image

func _sample(point: Vector2) -> Color:
	var color := sheet.get_pixelv(Vector2i(point.round()))
	if color.a < 0.75:
		return Color.TRANSPARENT
	var key := color.to_rgba32() >> 8
	if colors.has(key):
		return colors[key]
	var best := DARK
	var cost := INF
	for hex in PALETTE:
		var option := Color(hex)
		var distance := Vector3(color.r-option.r,color.g-option.g,color.b-option.b).length_squared()
		if distance < cost:
			best = option
			cost = distance
	colors[key] = best
	return best

func _blank(size: Vector2i) -> Image:
	var image := Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	return image

func _emit(install: bool) -> void:
	var output := LIVE if install else PREVIEW
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output)) != OK:
		quit(1)
		return
	for name: String in images:
		var image: Image = images[name]
		if not image.get_used_rect().has_area() or image.save_png(output+name+".png") != OK:
			push_error("Could not save Satellite part " + name)
			quit(1)
			return
	print("SATELLITE MASTER extracted ",images.size()," parts to ",output)
	quit()
