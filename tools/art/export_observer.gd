extends SceneTree
## 생성 시트를 제한 팔레트·이진 알파·고정 피벗의 런타임 부품으로 정리한다.
const Contour := preload("res://tools/art/sprite_contour.gd")
const OUT := "res://art/original/observer/"
const PALETTE := ["101e2c", "172b3a", "233b49", "344350", "385965", "4b6b75", "63858a", "8b9994", "8b806d", "a89c83", "c4b99f", "f1deb6", "fff0cd", "9b652e", "ce842e", "551f2b", "7e2832", "a53737", "ce503d", "e9794c", "f2b269", "fff0cf"]
const HEART := [Vector2(0,-0.55), Vector2(0.38,-0.95), Vector2(0.78,-0.88), Vector2(1,-0.5), Vector2(0.95,-0.05), Vector2(0.5,0.5), Vector2(0,1), Vector2(-0.5,0.5), Vector2(-0.95,-0.05), Vector2(-1,-0.5), Vector2(-0.78,-0.88), Vector2(-0.38,-0.95)]
const CONTOUR_RADII := {"head": 8, "torso": 7, "pauldron": 5, "shield": 7, "cloak": 8,
	"upper_arm": 4, "forearm": 4, "thigh": 4, "shin": 4, "boot": 4,
	"hand_grip": 3, "hand_control": 3, "hand_open": 3, "hand_closed": 3}
var meta := {}

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var upper := Image.load_from_file("res://art/source/observer/upper-source.png")
	var body := Image.load_from_file("res://art/source/observer/body-sharp-source.png")
	var detail := Image.load_from_file("res://art/source/observer/detail-source.png")
	_part(upper, 4, 0, "head", Vector2i(320,224), Vector2i(260,180), Vector2i(30,36))
	_part(upper, 4, 1, "torso", Vector2i(320,384), Vector2i(250,332), Vector2i(35,27))
	_part(upper, 4, 2, "pauldron", Vector2i(128,64), Vector2i(110,48), Vector2i(9,8))
	_part(upper, 4, 3, "pedestal", Vector2i(48,16), Vector2i(40,8), Vector2i(4,4))
	var cannon := _part(upper, 4, 4, "cannon", Vector2i(80,48), Vector2i(56,32), Vector2i(8,8))
	var damaged := _part(upper, 4, 5, "cannon_damaged", Vector2i(80,48), Vector2i(56,32), Vector2i(8,8))
	# 상태를 바꿔도 외곽·포구의 위치는 바뀌지 않는다.
	for y in 48:
		for x in 80:
			if cannon.get_pixel(x,y).a == 0: damaged.set_pixel(x,y,Color.TRANSPARENT)
			elif damaged.get_pixel(x,y).a == 0: damaged.set_pixel(x,y,Color("233b49"))
	_save(damaged, "cannon_damaged")
	_cannon_layers(cannon,damaged)
	_part(upper, 4, 6, "cannon_broken", Vector2i(80,48), Vector2i(28,22), Vector2i(8,14))
	_part(upper, 4, 7, "bezel", Vector2i(128,128), Vector2i(116,116), Vector2i(6,6))
	_part(body, 4, 0, "upper_arm", Vector2i(96,192), Vector2i(76,160), Vector2i(10,16))
	_part(body, 4, 1, "forearm", Vector2i(80,192), Vector2i(60,164), Vector2i(10,14))
	_part(body, 4, 2, "thigh", Vector2i(112,160), Vector2i(88,128), Vector2i(12,16))
	_part(body, 4, 3, "shin", Vector2i(96,192), Vector2i(72,164), Vector2i(12,14))
	_part(body, 4, 4, "hand_open", Vector2i(96,96), Vector2i(80,80), Vector2i(8,8))
	_part(body, 4, 5, "boot", Vector2i(112,80), Vector2i(96,64), Vector2i(8,8))
	_part(body, 4, 6, "shield", Vector2i(160,320), Vector2i(140,300), Vector2i(10,10))
	_sword(_source(body,4,7,"sword"))
	var cloak := _part(detail, 3, 0, "cloak", Vector2i(384,416), Vector2i(350,380), Vector2i(17,18))
	var hem := Image.create(cloak.get_width(),cloak.get_height(),false,Image.FORMAT_RGBA8)
	for x in cloak.get_width():
		for y in range(cloak.get_height()-1,-1,-1):
			if cloak.get_pixel(x,y).a > 0:
				hem.set_pixel(x,y,Color.WHITE)
				break
	_save(hem,"cloak_edge")
	_part(detail, 3, 1, "joint", Vector2i(64,64), Vector2i(48,48), Vector2i(8,8))
	_part(detail, 3, 2, "halo_segment", Vector2i(128,24), Vector2i(120,16), Vector2i(4,4))
	_part(detail, 3, 3, "hand_closed", Vector2i(96,96), Vector2i(80,80), Vector2i(8,8))
	_hands()
	_part(detail, 3, 4, "lens", Vector2i(32,32), Vector2i(24,24), Vector2i(4,4))
	_heart(_source(detail,3,5,"heart"))
	var file := FileAccess.open(OUT + "frames.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"body_world_units_per_pixel":2,"parts":meta}, "\t") + "\n")
	print("OBSERVER EXPORTED ", meta.size(), " PNG / registered cells / binary alpha")
	quit()

func _source(sheet: Image, columns: int, index: int, name: String) -> Image:
	var x0 := roundi((index % columns) * sheet.get_width() / float(columns))
	var x1 := roundi((index % columns + 1) * sheet.get_width() / float(columns))
	var y0 := (index / columns) * (sheet.get_height() / 2)
	var cell := sheet.get_region(Rect2i(x0,y0,x1-x0,sheet.get_height()/2))
	for y in cell.get_height():
		for x in cell.get_width():
			var c := cell.get_pixel(x,y)
			# 흉갑의 주황 생성 잔여물이 외곽 경계에 포함되어 몸체가 사각형으로 늘어나는 것을 막는다.
			if c.a < 0.98 or (name == "torso" and c.r > c.g*1.2):
				cell.set_pixel(x,y,Color.TRANSPARENT)
				continue
			var best := Color(PALETTE[0])
			var distance := INF
			for hex in PALETTE:
				var p := Color(hex)
				var d := Vector3(c.r-p.r,c.g-p.g,c.b-p.b).length_squared()
				if d < distance:
					distance = d
					best = p
			# 생성 원본의 바깥 색 번짐은 팔레트에서 멀면 버린다.
			if distance > 0.08: best = Color.TRANSPARENT
			# 넓은 방패 면은 서로 가까운 청록색 사이의 양자화 얼룩을 만들지 않는다.
			if name == "shield" and best.a > 0 and c.b > c.r*1.1:
				var value := c.get_luminance()
				best = Color("172b3a") if value < 0.15 else (Color("233b49") if value < 0.26 else Color("385965"))
			elif name == "cloak" and best.a > 0:
				var value := best.get_luminance()
				best = Color("101e2c") if value < 0.10 else (Color("233b49") if value < 0.20 else Color("344350"))
			elif name in ["pauldron","shield","head","boot","upper_arm","forearm","thigh","shin"] and best.get_luminance() > Color("c4b99f").get_luminance():
				best = Color("c4b99f")
			cell.set_pixel(x,y,best)
	cell = _main_component(cell)
	assert(cell.get_used_rect().has_area(), name + " has no opaque pixels")
	return cell.get_region(cell.get_used_rect())

## 본체와 떨어진 생성 찌꺼기가 사용 영역·피벗을 바꾸지 않게 한다. 오프라인에서만 수행한다.
func _main_component(image: Image) -> Image:
	var width := image.get_width()
	var height := image.get_height()
	var visited := PackedByteArray()
	visited.resize(width*height)
	var largest := PackedInt32Array()
	for y in height:
		for x in width:
			var index := y*width+x
			if visited[index] or image.get_pixel(x,y).a == 0: continue
			var queue := PackedInt32Array([index])
			visited[index] = 1
			var head := 0
			while head < queue.size():
				var point := queue[head]
				head += 1
				var px := point%width
				var py := point/width
				for oy in range(-1,2):
					for ox in range(-1,2):
						var nx := px+ox
						var ny := py+oy
						if nx < 0 or nx >= width or ny < 0 or ny >= height: continue
						var next := ny*width+nx
						if visited[next] or image.get_pixel(nx,ny).a == 0: continue
						visited[next] = 1
						queue.append(next)
			if queue.size() > largest.size(): largest = queue
	var clean := Image.create(width,height,false,Image.FORMAT_RGBA8)
	for index in largest: clean.set_pixel(index%width,index/width,image.get_pixel(index%width,index/width))
	return clean

func _part(sheet: Image, columns: int, index: int, name: String, cell: Vector2i, extent: Vector2i, at: Vector2i) -> Image:
	# 큰 몸체는 축마다 두 배 셀에 원본을 다시 샘플링한다. 기존 저해상도 PNG의 확대가 아니다.
	var detailed := name in ["head","torso","pauldron","bezel","upper_arm","forearm","thigh","shin","hand_open","hand_closed","boot","shield","cloak","joint","halo_segment"]
	if detailed:
		cell *= 2
		extent *= 2
		at *= 2
	var shape := _source(sheet,columns,index,name)
	shape.resize(extent.x,extent.y,Image.INTERPOLATE_NEAREST)
	# 원본의 미세 잡음을 큰 도트 색면으로 정리한다. 작은 렌즈 등은 형태를 보존한다.
	if extent.x >= 48 and extent.y >= 32:
		if not detailed: shape = _simplify(shape)
		shape = _simplify(shape)
	var image := Image.create(cell.x,cell.y,false,Image.FORMAT_RGBA8)
	image.blit_rect(shape,Rect2i(Vector2i.ZERO,extent),at)
	if name == "torso":
		var outline := PackedVector2Array([Vector2(-470,-2350),Vector2(470,-2350),Vector2(500,-2250),Vector2(400,-1700),Vector2(310,-1300),Vector2(-310,-1300),Vector2(-400,-1700),Vector2(-500,-2250)])
		for y in cell.y:
			for x in cell.x:
				var world := Vector2(-640,-2462)+Vector2(x+0.5,y+0.5)*2.0
				if not Geometry2D.is_point_in_polygon(world,outline) and not Rect2(-380,-1300,760,280).has_point(world): image.set_pixel(x,y,Color.TRANSPARENT)
				elif image.get_pixel(x,y).a > 0 and absf(world.x) > 200 and image.get_pixel(x,y).get_luminance() > 0.45: image.set_pixel(x,y,Color("385965"))
	if CONTOUR_RADII.has(name):
		var radius: int = CONTOUR_RADII[name]
		image = Contour.smooth(Contour.smooth(image, radius), radius)
	_save(image,name)
	return image

func _hands() -> void:
	var source := Image.load_from_file("res://art/source/observer/hands-source.png")
	for k in 2:
		var shape := source.get_region(Rect2i(k*source.get_width()/2,0,source.get_width()/2,source.get_height()))
		for y in shape.get_height():
			for x in shape.get_width():
				var c := shape.get_pixel(x,y)
				shape.set_pixel(x,y,Color.TRANSPARENT if c.a < 0.98 else Color(c,1.0))
		shape = shape.get_region(shape.get_used_rect())
		shape.resize(240,216 if k == 0 else 156,Image.INTERPOLATE_NEAREST)
		var name := "hand_grip" if k == 0 else "hand_control"
		var radius: int = CONTOUR_RADII[name]
		_save(Contour.smooth(Contour.smooth(shape, radius), radius), name)

func _simplify(image: Image) -> Image:
	var result: Image = image.duplicate()
	for y in image.get_height():
		for x in image.get_width():
			var counts := {}
			var best := image.get_pixel(x,y)
			var most := 0
			for oy in range(-1,2):
				for ox in range(-1,2):
					var c := image.get_pixel(clampi(x+ox,0,image.get_width()-1),clampi(y+oy,0,image.get_height()-1))
					var key := c.to_rgba32()
					counts[key] = counts.get(key,0)+1
					if counts[key] > most:
						most = counts[key]
						best = c
			result.set_pixel(x,y,best)
	return result

func _cannon_layers(normal: Image, damaged: Image) -> void:
	for state in 2:
		var body := Image.create(48,40,false,Image.FORMAT_RGBA8)
		body.blit_rect(normal if state == 0 else damaged,Rect2i(8,8,32,32),Vector2i(8,4))
		_save(body,"cannon_housing" if state == 0 else "cannon_housing_damaged")
	var barrel := Image.create(32,24,false,Image.FORMAT_RGBA8)
	barrel.blit_rect(normal,Rect2i(40,16,24,16),Vector2i(4,4))
	_save(barrel,"barrel")

func _sword(shape: Image) -> void:
	shape = _simplify(shape)
	var guard := 0
	var widest := 0
	for y in shape.get_height()/2:
		var width := 0
		for x in shape.get_width():
			if shape.get_pixel(x,y).a > 0: width += 1
		if width > widest:
			widest = width
			guard = y
	var image := Image.create(192,544,false,Image.FORMAT_RGBA8)
	for y in range(16,508):
		var sy := roundi((y-16)/80.0*guard) if y <= 96 else roundi(guard + (y-96)/410.0*(shape.get_height()-1-guard))
		for x in 160:
			var sx := mini(shape.get_width()-1,roundi(x/159.0*(shape.get_width()-1)))
			image.set_pixel(x+16,y,shape.get_pixel(sx,clampi(sy,0,shape.get_height()-1)))
	_save(image,"sword")

func _heart(shape: Image) -> void:
	shape.resize(84,84,Image.INTERPOLATE_NEAREST)
	shape = _simplify(_simplify(shape))
	var image := Image.create(96,96,false,Image.FORMAT_RGBA8)
	image.blit_rect(shape,Rect2i(0,0,84,84),Vector2i(6,6))
	var outer := PackedVector2Array(HEART)
	var inner := PackedVector2Array()
	for p in HEART: inner.append(p*0.58)
	var core := Image.create(96,96,false,Image.FORMAT_RGBA8)
	var facets: Array[Image] = []
	for k in 12: facets.append(Image.create(96,96,false,Image.FORMAT_RGBA8))
	for y in 96:
		for x in 96:
			var p := Vector2(x+0.5-48,y+0.5-48)/41.25
			if not Geometry2D.is_point_in_polygon(p,outer):
				image.set_pixel(x,y,Color.TRANSPARENT)
				continue
			var c := image.get_pixel(x,y)
			if c.a == 0: c = Color("a53737")
			image.set_pixel(x,y,c)
			if Geometry2D.is_point_in_polygon(p,inner): core.set_pixel(x,y,c)
			else:
				for k in 12:
					var j := (k+1)%12
					if Geometry2D.is_point_in_polygon(p,PackedVector2Array([outer[k],outer[j],inner[j],inner[k]])):
						facets[k].set_pixel(x,y,c)
						break
	_save(image,"heart")
	_save(core,"heart_inner")
	for k in 12: _save(facets[k],"heart_facet_%02d" % k)

func _save(image: Image, name: String) -> void:
	# 손과 같은 짙은 남청 윤곽을 모든 외장에 맞춘다. 안쪽만 칠해 알파·피벗·크기는 보존한다.
	var widths := {"head":4,"torso":4,"pauldron":5,"pedestal":2,"cannon":2,"cannon_damaged":2,"cannon_housing":2,"cannon_housing_damaged":2,"barrel":2,"cannon_broken":2,"bezel":4,"upper_arm":4,"forearm":4,"thigh":5,"shin":4,"boot":4,"shield":3,"sword":4,"cloak":4,"joint":4,"halo_segment":4,"lens":3,"hand_open":4,"hand_closed":4,"hand_grip":5,"hand_control":4}
	if widths.has(name): image = _inner_outline(image,widths[name])
	assert(image.save_png(OUT+name+".png") == OK)
	var rect := image.get_used_rect()
	meta[name] = {"cell":[image.get_width(),image.get_height()],"used":[rect.position.x,rect.position.y,rect.size.x,rect.size.y]}

func _inner_outline(image: Image, thickness: int) -> Image:
	var width := image.get_width()
	var height := image.get_height()
	var distance := PackedByteArray()
	distance.resize(width*height)
	var queue := PackedInt32Array()
	for y in height:
		for x in width:
			if image.get_pixel(x,y).a == 0: continue
			var edge := x == 0 or y == 0 or x == width-1 or y == height-1
			if not edge:
				for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					if image.get_pixelv(Vector2i(x,y)+offset).a == 0: edge = true
			if edge:
				var index := y*width+x
				distance[index] = 1
				queue.append(index)
	var result: Image = image.duplicate()
	var head := 0
	while head < queue.size():
		var index := queue[head]
		head += 1
		var x := index%width
		var y := index/width
		result.set_pixel(x,y,Color("101e2c"))
		if distance[index] >= thickness: continue
		for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var p: Vector2i = Vector2i(x,y)+offset
			if p.x < 0 or p.y < 0 or p.x >= width or p.y >= height: continue
			var next := p.y*width+p.x
			if distance[next] or image.get_pixelv(p).a == 0: continue
			distance[next] = distance[index]+1
			queue.append(next)
	return result
