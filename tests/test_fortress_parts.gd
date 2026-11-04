extends SceneTree
## 셀·알파·상태 정합과 실제 장갑 다각형의 8분할을 검사한다. 게임 진행은 실행하지 않는다.
const Art := preload("res://scripts/fortress_art.gd")
const Boss := preload("res://scripts/colossi/fortress.gd")
var checks := 0
var fails := 0
func _initialize() -> void:
	Art.warm()
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/original/fortress/frames.json"))["parts"]
	check(meta.size()==35 and Art.cache.size()==35,"all 35 registered parts load")
	for name in Art.NAMES:
		var image := Art.tex(name).get_image()
		check(image.get_size()==Vector2i(meta[name].cell[0],meta[name].cell[1]),"cell "+name)
		var used := image.get_used_rect()
		check(used.has_area() and used.position.x>0 and used.position.y>0 and used.end.x<image.get_width() and used.end.y<image.get_height(),"margin and content "+name)
		var binary := true
		for y in image.get_height():
			for x in image.get_width():
				var a := image.get_pixel(x,y).a
				if a!=0 and a!=1: binary = false
		check(binary,"binary alpha "+name)
	# 원본을 고정 셀에 억지로 늘인 문제의 재발을 막는다.
	for name in ["rear_tower","rear_gun"]:
		var source: Array = meta[name].source_used_size
		var content: Array = meta[name].content_size
		check(absf(float(source[0])/source[1]-float(content[0])/content[1])<0.025,"rear source aspect preserved "+name)
	var extent := Art.rear_head_extent()
	var head_used: Vector2 = Art.bounds["rear_gun"].size
	check(is_equal_approx(extent.x/head_used.x,extent.y/head_used.y),"rear head uses uniform world scale")
	var anchored := true
	var muzzle := Vector2(meta.rear_gun.joint_uv[0],meta.rear_gun.joint_uv[1])
	for side in [-1,1]:
		var offset := (muzzle-Vector2.ONE*0.5)*extent
		offset.x*=side
		if (Art.rear_head_center(side)+offset).distance_to(Art.Layout.REAR_PIVOTS[0 if side<0 else 1])>0.001: anchored=false
	check(anchored,"mirrored rear housings retain both rotation pivots")
	for name in ["turret","pod"]:
		var normal := Art.tex(name).get_image()
		var damaged := Art.tex(name+"_damaged").get_image()
		var aligned := true
		var changed := 0
		for y in normal.get_height():
			for x in normal.get_width():
				if normal.get_pixel(x,y).a!=damaged.get_pixel(x,y).a: aligned = false
				if normal.get_pixel(x,y)!=damaged.get_pixel(x,y): changed+=1
		check(aligned and changed>30,"damage visible without silhouette shift "+name)
		check(brightest(Art.tex(name+"_broken").get_image())<brightest(normal)-0.2,"destroyed part is visually quiet "+name)
	var boss := Boss.new()
	var scale: float = 400.0/Art.bounds["core_plate"].size.x
	var geometry_ok := true
	var no_overlap := true
	var segments: Array[Image] = []
	for k in 8: segments.append(Art.tex("core_armor_%d"%k).get_image())
	for y in 192:
		for x in 192:
			var point: Vector2 = (Vector2(x+0.5,y+0.5)-Vector2(96,96))*scale
			var count := 0
			for k in 8:
				var actual := segments[k].get_pixel(x,y).a>0
				if actual: count+=1
				if actual!=Geometry2D.is_point_in_polygon(point,boss._seg_poly(k*TAU/8)): geometry_ok = false
			if count>1: no_overlap = false
	check(geometry_ok,"8 masks exactly follow real fortress armor polygons")
	check(no_overlap,"removable armor cells never overlap")
	check(Art.registration_reference("core_armor_3")=="core_plate" and Art.registration_reference("turret_broken")=="turret","partial parts keep whole-part registration")
	boss.free()
	print("FORTRESS PARTS checked ",checks," FAILS ",fails)
	quit(0 if fails==0 else 1)
func brightest(image: Image) -> float:
	var value := 0.0
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x,y)
			if color.a>0: value=maxf(value,color.get_luminance())
	return value
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		fails+=1
		print("FAIL  ",label)
