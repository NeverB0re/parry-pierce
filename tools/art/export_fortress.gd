extends SceneTree
## 생성 시트의 실제 알파를 정리하고 고정 셀·회전축·8장 장갑으로 등록한다.
const Contour := preload("res://tools/art/sprite_contour.gd")
const Boss := preload("res://scripts/colossi/fortress.gd")
const BASE := "res://art/source/fortress/"
const OUT := "res://art/original/fortress/"
const PALETTE := ["0b1824","172b3a","233b49","304954","385965","4b6b75","63858a","8b9994","71624f","a89c83","c4b99f","f1deb6","fff0cd","50382f","795038","a46a43","c5824f","d95d2c","f19342","ffd08a","fff0cf"]
const CONTOUR_RADII := {"tier_lower": 5, "tier_middle": 5, "tier_upper": 5, "bridge": 4,
	"track_frame": 4, "rear_tower": 3, "turret": 2, "turret_damaged": 2, "pod": 2, "pod_damaged": 2,
	"frame": 3, "shutter": 2, "core_plate": 3}
const ARMOR_FACES := ["tier_lower", "tier_middle", "tier_upper", "shutter"]
const PAINT_SHADOW := Color("304954")
const PAINT_LIGHT := Color("385965")
const PAINT := Color("334f5b")
var parts := {}
var images := {}
var colors := {}

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var body := Image.load_from_file(BASE+"body-source.png")
	var mech := Image.load_from_file(BASE+"mechanisms-source.png")
	var weapon := Image.load_from_file(BASE+"weapon-source.png")
	var rear := Image.load_from_file(BASE+"rear-gun-source-v2.png")
	var articulated := Image.load_from_file(BASE+"rear-articulation-source.png")
	for source in [body,mech,weapon,rear]: assert(source!=null and source.detect_alpha()!=Image.ALPHA_NONE)
	var names := ["tier_lower","tier_middle","tier_upper","bridge","track_frame","wheel","stack"]
	var cells := [Vector2i(512,192),Vector2i(448,208),Vector2i(384,208),Vector2i(256,112),Vector2i(320,128),Vector2i(80,80),Vector2i(48,192)]
	for i in 7: _part(body,i,names[i],cells[i],cells[i]-Vector2i(16,16))
	# 긴 기둥을 늘여도 포신이 가늘어지지 않도록 별도 셀과 비율을 등록한다.
	_part(rear,0,"rear_tower",Vector2i(96,256),Vector2i(80,240),Vector2i(-1,-1),false,"",Vector2i(2,1),true)
	_part(articulated,0,"rear_gun",Vector2i(160,128),Vector2i(144,112),Vector2i(-1,-1),false,"",Vector2i(2,1),true)
	_part(articulated,1,"rear_barrel",Vector2i(144,80),Vector2i(128,64),Vector2i(-1,-1),false,"",Vector2i(2,1),true)
	parts["rear_gun"]["joint_uv"] = [0.74,0.49]
	_part(mech,0,"turret",Vector2i(96,96),Vector2i(80,80))
	_part(mech,1,"barrel",Vector2i(144,64),Vector2i(128,48))
	_part(mech,2,"turret_damaged",Vector2i(96,96),Vector2i(80,80))
	_lock_alpha("turret","turret_damaged")
	_part(mech,3,"turret_broken",Vector2i(96,96),Vector2i(64,40),Vector2i(16,40),true,"turret")
	_part(mech,4,"pod",Vector2i(96,112),Vector2i(72,88))
	_part(mech,5,"pod_damaged",Vector2i(96,112),Vector2i(72,88))
	_lock_alpha("pod","pod_damaged")
	_part(mech,6,"pod_broken",Vector2i(96,112),Vector2i(72,84),Vector2i(12,16),true,"pod")
	_part(mech,7,"hatch",Vector2i(80,32),Vector2i(64,16))
	_part(weapon,0,"frame",Vector2i(176,144),Vector2i(160,128))
	_part(weapon,1,"shutter",Vector2i(80,128),Vector2i(64,112))
	_part(weapon,2,"shutter_broken",Vector2i(80,128),Vector2i(64,112),Vector2i(-1,-1),false,"shutter")
	_part(weapon,3,"core_plate",Vector2i(192,192),Vector2i(176,176))
	_part(weapon,4,"crystal",Vector2i(96,96),Vector2i(80,80))
	_part(weapon,5,"grille",Vector2i(128,144),Vector2i(112,128))
	_part(weapon,6,"conduit",Vector2i(32,192),Vector2i(16,176))
	_part(weapon,7,"piston",Vector2i(128,48),Vector2i(112,32))
	_armor()
	var file := FileAccess.open(OUT+"frames.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"source_grid":[2,4],"alpha":"binary","core_world_extent":400,"parts":parts},"\t")+"\n")
	print("FORTRESS EXPORTED ",parts.size()," PNG / fixed cells / 8 registered armor masks")
	quit()

func _part(sheet: Image, index: int, name: String, cell: Vector2i, extent: Vector2i, at := Vector2i(-1,-1), dim := false, reference := "", grid := Vector2i(2,4), preserve_aspect := false) -> void:
	var size := Vector2i(sheet.get_width()/grid.x,sheet.get_height()/grid.y)
	var crop := sheet.get_region(Rect2i(Vector2i(index%grid.x,index/grid.x)*size,size))
	if name=="crystal": crop = _main_component(crop)
	# 거의 투명한 생성 찌꺼기는 크롭 경계에 포함하지 않는다.
	var low := size
	var high := Vector2i(-1,-1)
	for y in size.y:
		for x in size.x:
			if crop.get_pixel(x,y).a<0.5: continue
			low = low.min(Vector2i(x,y))
			high = high.max(Vector2i(x,y))
	assert(high.x>=low.x,name+" empty source")
	crop = crop.get_region(Rect2i(low,high-low+Vector2i.ONE))
	var source_size := crop.get_size()
	if preserve_aspect:
		var ratio := minf(float(extent.x)/source_size.x,float(extent.y)/source_size.y)
		extent = Vector2i(Vector2(source_size)*ratio)
	crop.resize(extent.x,extent.y,Image.INTERPOLATE_NEAREST)
	var image := Image.create(cell.x,cell.y,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	if at.x<0: at = (cell-extent)/2
	for y in extent.y:
		for x in extent.x:
			var color := crop.get_pixel(x,y)
			if color.a<0.5: continue
			var key := color.to_rgba32()
			if not colors.has(key):
				var best := Color(PALETTE[0])
				var distance := INF
				for html in PALETTE:
					var candidate := Color(html)
					var d := Vector3(color.r-candidate.r,color.g-candidate.g,color.b-candidate.b).length_squared()
					if d<distance:
						distance = d
						best = candidate
				colors[key] = best
			var selected: Color = colors[key]
			# 생성 시트에서 같은 판 안에 섞인 두 중간색을 하나의 도장면으로 묶는다.
			# 짙은 판 이음새, 밝은 모서리, 주황 경고 띠는 원래 색을 유지한다.
			if name in ARMOR_FACES and (selected == PAINT_SHADOW or selected == PAINT_LIGHT):
				selected = PAINT
			if dim: selected = selected.darkened(0.45)
			image.set_pixelv(at+Vector2i(x,y),selected)
	if CONTOUR_RADII.has(name):
		var radius: int = CONTOUR_RADII[name]
		image = Contour.smooth(Contour.smooth(image, radius), radius)
	# 알파 바깥 한 픽셀의 남청 분리선. 회전/확대 때 외장이 배경에 섞이지 않게 한다.
	var before: Image = image.duplicate()
	for y in cell.y:
		for x in cell.x:
			if before.get_pixel(x,y).a>0: continue
			for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var p: Vector2i = Vector2i(x,y)+offset
				if p.x<0 or p.y<0 or p.x>=cell.x or p.y>=cell.y: continue
				if before.get_pixelv(p).a>0:
					image.set_pixel(x,y,Color(PALETTE[0]))
					break
	_save(image,name,reference)
	if preserve_aspect:
		parts[name]["source_used_size"] = [source_size.x,source_size.y]
		parts[name]["content_size"] = [extent.x,extent.y]

## 결정 아래에 생성된 분리 점은 실루엣에 속하지 않아 가장 큰 연결 영역만 쓴다.
func _main_component(source: Image) -> Image:
	var seen := {}
	var largest: Array[Vector2i] = []
	for y in source.get_height():
		for x in source.get_width():
			var start := Vector2i(x,y)
			if seen.has(start) or source.get_pixelv(start).a<0.5: continue
			var group: Array[Vector2i] = [start]
			seen[start] = true
			var cursor := 0
			while cursor<group.size():
				var p := group[cursor]
				cursor+=1
				for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					var q: Vector2i = p+step
					if q.x<0 or q.y<0 or q.x>=source.get_width() or q.y>=source.get_height() or seen.has(q): continue
					if source.get_pixelv(q).a<0.5: continue
					seen[q]=true
					group.append(q)
			if group.size()>largest.size(): largest=group
	var result := Image.create(source.get_width(),source.get_height(),false,Image.FORMAT_RGBA8)
	for p in largest: result.set_pixelv(p,source.get_pixelv(p))
	return result

func _save(image: Image, name: String, reference := "") -> void:
	assert(image.get_used_rect().has_area(),name+" empty")
	assert(image.save_png(OUT+name+".png")==OK)
	var used := image.get_used_rect()
	parts[name] = {"cell":[image.get_width(),image.get_height()],"used":[used.position.x,used.position.y,used.size.x,used.size.y],"pivot":[image.get_width()/2.0,image.get_height()/2.0],"registration_reference":reference}
	images[name] = image

func _lock_alpha(normal: String, damaged: String) -> void:
	var a: Image = images[normal]
	var b: Image = images[damaged]
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x,y).a==0: b.set_pixel(x,y,Color.TRANSPARENT)
			elif b.get_pixel(x,y).a==0: b.set_pixel(x,y,Color("233b49"))
	_save(b,damaged,normal)

func _armor() -> void:
	var source: Image = images["core_plate"]
	var boss := Boss.new()
	var scale := 400.0/source.get_used_rect().size.x
	var housing := Image.create(192,192,false,Image.FORMAT_RGBA8)
	var segments: Array[Image] = []
	for k in 8: segments.append(Image.create(192,192,false,Image.FORMAT_RGBA8))
	for y in 192:
		for x in 192:
			var point := (Vector2(x+0.5,y+0.5)-Vector2(96,96))*scale
			if point.length()>180: housing.set_pixel(x,y,source.get_pixel(x,y))
			for k in 8:
				if not Geometry2D.is_point_in_polygon(point,boss._seg_poly(k*TAU/8)): continue
				# 원본 조각의 재질을 기존56..150world 장갑 폭에 등록한다.
				var radius := lerpf(82,172,clampf((point.length()-56)/94.0,0,1))
				var sample := Vector2(96,96)+point.normalized()*radius/scale
				var color := source.get_pixelv(Vector2i(sample).clamp(Vector2i.ZERO,Vector2i(191,191)))
				if color.a==0: color = Color("795038")
				segments[k].set_pixel(x,y,color)
	_save(housing,"core_housing","core_plate")
	for k in 8: _save(segments[k],"core_armor_%d"%k,"core_plate")
	boss.free()
