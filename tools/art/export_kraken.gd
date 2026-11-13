extends SceneTree
## 생성 원본을 고정 셀·제한 팔레트·이진 알파로 등록한다. 오프라인 전용.
const Contour := preload("res://tools/art/sprite_contour.gd")
const OUT="res://art/original/kraken/"
const PALETTE=["101e2c","172b3a","233b49","385965","4b6b75","63858a","8b9994","a89c83","c4b99f","f1deb6","551f2b","7e2832","a53737","ce503d","e9794c","f2b269","fff0cf"]
const CONTOUR_RADII := {"mantle": 5, "fin": 3, "collar": 3, "root_socket": 2, "joint": 2,
	"segment_wide": 3, "segment_mid": 3, "segment_tip": 2, "segment_damaged": 3,
	"clamp": 2, "hunter_tip": 2, "eye_shell": 3, "eye_bezel": 2, "shield_plate": 2, "shield_damaged": 2}
var meta:={}
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var body:=Image.load_from_file("res://art/source/kraken/body-source.png")
	var arms:=Image.load_from_file("res://art/source/kraken/arms-source.png")
	var eye:=Image.load_from_file("res://art/source/kraken/eye-source.png")
	var names=["mantle","fin","collar","siphon","root_socket","root_cut"]
	var sizes=[Vector2i(384,640),Vector2i(192,192),Vector2i(256,64),Vector2i(64,64),Vector2i(64,64),Vector2i(64,80)]
	for i in 6:
		if i==0: _part(Image.load_from_file("res://art/source/kraken/mantle-clean-source.png"),1,0,names[i],sizes[i],true)
		else: _part(body,3,i,names[i],sizes[i])
	names=["segment_wide","segment_mid","segment_tip","joint","clamp","hunter_segment","hunter_tip","segment_damaged"]
	sizes=[Vector2i(80,160),Vector2i(64,144),Vector2i(48,128),Vector2i(64,64),Vector2i(96,112),Vector2i(32,144),Vector2i(64,160),Vector2i(80,160)]
	for i in 8: _part(arms,4,i,names[i],sizes[i])
	names=["eye_bezel","iris","pupil","shield_plate","shield_damaged","eye_shell"]
	sizes=[Vector2i(192,192),Vector2i(128,128),Vector2i(32,32),Vector2i(96,192),Vector2i(96,192),Vector2i(192,192)]
	for i in 6: _part(eye,3,i,names[i],sizes[i])
	var file:=FileAccess.open(OUT+"frames.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"source":"image_gen","alpha":"binary","parts":meta},"\t")+"\n")
	print("KRAKEN EXPORTED ",meta.size()," PNG")
	quit()
func _part(sheet: Image,columns: int,index: int,name: String,size_: Vector2i,single:=false) -> void:
	var x0:=roundi((index%columns)*sheet.get_width()/float(columns))
	var x1:=roundi((index%columns+1)*sheet.get_width()/float(columns))
	var y0:=roundi((index/columns)*sheet.get_height()/2.0)
	var y1:=sheet.get_height() if single else roundi((index/columns+1)*sheet.get_height()/2.0)
	var image:=sheet.get_region(Rect2i(x0,y0,x1-x0,y1-y0))
	for y in image.get_height():
		for x in image.get_width():
			var c:=image.get_pixel(x,y)
			image.set_pixel(x,y,Color(c,1) if c.a>=0.5 else Color.TRANSPARENT)
	assert(image.get_used_rect().has_area(),name)
	image=image.get_region(image.get_used_rect())
	# 원본의 장식 띠를 척추마다 반복하면 너무 촘촘해진다. 하단 단일 판/커프를 등록한다.
	if name.begins_with("segment_"):
		var top:=roundi(image.get_height()*0.62)
		image=image.get_region(Rect2i(0,top,image.get_width(),image.get_height()-top))
	image.resize(size_.x-8,size_.y-8,Image.INTERPOLATE_NEAREST)
	if name=="mantle": image=_mantle_contour(image)
	var result:=Image.create(size_.x,size_.y,false,Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var c:=image.get_pixel(x,y)
			if c.a==0: continue
			var best:=Color(PALETTE[0])
			var distance:=INF
			for hex in PALETTE:
				var p:=Color(hex)
				var d:=Vector3(c.r-p.r,c.g-p.g,c.b-p.b).length_squared()
				if d<distance:
					distance=d
					best=p
			if name=="mantle" and best.to_html(false) in ["233b49","385965","4b6b75","63858a","8b9994"]:
				best=Color("4b6b75") if x<image.get_width()/2 else Color("385965")
			result.set_pixel(x+4,y+4,best)
	# 넓은 금속면의 양자화 얼룩을 정리하되 알파 실루엣은 보존한다.
	var radius:=1 if name in ["mantle","iris","pupil","segment_damaged","shield_damaged","root_cut"] else 2
	for pass_ in 2:
		var source: Image=result.duplicate()
		for y in range(1,size_.y-1):
			for x in range(1,size_.x-1):
				if source.get_pixel(x,y).a==0: continue
				var counts:={}
				var best:=source.get_pixel(x,y)
				var most:=0
				for oy in range(-radius,radius+1):
					for ox in range(-radius,radius+1):
						var c:=source.get_pixel(clampi(x+ox,0,size_.x-1),clampi(y+oy,0,size_.y-1))
						if c.a==0: continue
						var key:=c.to_rgba32()
						counts[key]=counts.get(key,0)+1
						if counts[key]>most:
							most=counts[key]
							best=c
				result.set_pixel(x,y,best)
	if CONTOUR_RADII.has(name):
		var contour_radius: int = CONTOUR_RADII[name]
		result = Contour.smooth(Contour.smooth(result, contour_radius), contour_radius)
	if name=="mantle": result=_mantle_planes(result)
	if name=="fin":
		for y in size_.y:
			for x in size_.x:
				var c:=result.get_pixel(x,y)
				if c.a>0 and c.r>c.b*1.1: result.set_pixel(x,y,Color("4b6b75"))
	if name=="eye_bezel":
		for y in size_.y:
			for x in size_.x:
				var c:=result.get_pixel(x,y)
				if c.a>0 and c.r>c.b*1.1 and c.get_luminance()>0.35: result.set_pixel(x,y,Color("63858a"))
	# 외곽의 불규칙한 반투명을 제거하고 같은 남청 윤곽으로 연결한다.
	var solid:=result.duplicate()
	for y in range(1,size_.y-1):
		for x in range(1,size_.x-1):
			if solid.get_pixel(x,y).a>0: continue
			if solid.get_pixel(x-1,y).a>0 or solid.get_pixel(x+1,y).a>0 or solid.get_pixel(x,y-1).a>0 or solid.get_pixel(x,y+1).a>0:
				result.set_pixel(x,y,Color("101e2c"))
	if name in ["segment_damaged","shield_damaged"]:
		var normal:=Image.load_from_file(ProjectSettings.globalize_path(OUT+("segment_wide" if name=="segment_damaged" else "shield_plate")+".png"))
		for y in size_.y:
			for x in size_.x:
				if normal.get_pixel(x,y).a==0: result.set_pixel(x,y,Color.TRANSPARENT)
				elif result.get_pixel(x,y).a==0: result.set_pixel(x,y,Color("233b49"))
	assert(result.save_png(OUT+name+".png")==OK)
	meta[name]={"cell":[size_.x,size_.y],"used":str(result.get_used_rect())}

## 큰 몸통의 거친 알파 계단만 행별 윤곽으로 정돈한다. 내부 판선·실루엣 크기는 유지한다.
func _mantle_contour(image: Image) -> Image:
	var edges: Array[Vector2i]=[]
	for y in image.get_height():
		var left:=image.get_width()
		var right:=-1
		for x in image.get_width():
			if image.get_pixel(x,y).a>0:
				left=mini(left,x)
				right=maxi(right,x)
		edges.append(Vector2i(left,right))
	var result:=Image.create(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8)
	for y in image.get_height():
		if edges[y].y<edges[y].x: continue
		var sum:=Vector2.ZERO
		var total_weight := 0
		# 중간과 하부의 완만한 곡률을 잇고, 팁과 끝단은 기존 급한 형상을 살린다.
		var span := mini(42, mini(y, image.get_height() - 1 - y))
		for q in range(y - span, y + span + 1):
			if edges[q].y<edges[q].x: continue
			var weight := span + 1 - absi(y - q)
			sum += Vector2(edges[q]) * weight
			total_weight += weight
		var left := roundi(sum.x / total_weight)
		var right := roundi(sum.y / total_weight)
		for x in range(left,right+1):
			result.set_pixel(x,y,image.get_pixel(clampi(x,edges[y].x,edges[y].y),y))
	return result

## 원본의 세 판선을 직선으로 등록하고 큰 면의 색 얼룩/벗겨짐을 제거한다.
func _mantle_planes(image: Image) -> Image:
	var rect:=image.get_used_rect()
	for y in range(rect.position.y,rect.end.y):
		var left:=image.get_width()
		var right:=-1
		for x in image.get_width():
			if image.get_pixel(x,y).a>0:
				left=mini(left,x)
				right=maxi(right,x)
		var h:=float(y-rect.position.y)/rect.size.y
		for x in range(left,right+1):
			var u:=float(x-rect.position.x)/rect.size.x
			var color:=Color("4b6b75") if u<0.5 else Color("385965")
			var border := mini(x - left, right - x) < 5
			if border: color=Color("172b3a")
			elif x-left<9 and h>0.77 and h<0.9: color=Color("c4b99f")
			else:
				for seam in [0.24,0.47,0.70]:
					if absf(h-(seam+absf(u-0.5)*0.24))<0.003: color=Color("172b3a")
			image.set_pixel(x,y,color)
	return image
