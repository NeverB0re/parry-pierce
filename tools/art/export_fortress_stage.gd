extends SceneTree
## 실제 행 간격을 사용해 환경 시트를 분리하고 역할별 명도/팔레트를 고정한다.
const OUT := "res://art/original/fortress_stage/"
const ENV := ["0b1824","10232d","172f3a","213b46","294652"]
const PRESS := ["0b1824","172b3a","233b49","304954","385965","4b6b75"]
const PLATFORM := ["0b1824","233b49","385965","52666b","87958f"]
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var source := Image.load_from_file("res://art/source/fortress_stage/environment-source.png")
	var names := ["factory","gantry","pipe","wall","ceiling","platform","press_panel","press_edge"]
	var cells := [Vector2i(384,192),Vector2i(384,256),Vector2i(80,320),Vector2i(160,384),Vector2i(384,96),Vector2i(192,72),Vector2i(192,160),Vector2i(320,96)]
	var rows := [0.0,0.28,0.57,0.735,1.0]
	var meta := {}
	for k in 8:
		var row: int = k/2
		var start := Vector2i(roundi((k%2)*source.get_width()*0.5),roundi(rows[row]*source.get_height()))
		var end := Vector2i(roundi((k%2+1)*source.get_width()*0.5),roundi(rows[row+1]*source.get_height()))
		var image := source.get_region(Rect2i(start,end-start))
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x,y).a<0.9: image.set_pixel(x,y,Color.TRANSPARENT)
		assert(image.get_used_rect().has_area(),names[k])
		image=image.get_region(image.get_used_rect())
		var cell: Vector2i = cells[k]
		var ratio := minf(float(cell.x-8)/image.get_width(),float(cell.y-8)/image.get_height())
		image.resize(maxi(1,int(image.get_width()*ratio)),maxi(1,int(image.get_height()*ratio)),Image.INTERPOLATE_NEAREST)
		var palette: Array = PLATFORM if k==5 else (PRESS if k>=6 else ENV)
		var memo := {}
		for y in image.get_height():
			for x in image.get_width():
				var color := image.get_pixel(x,y)
				if color.a<0.9:
					image.set_pixel(x,y,Color.TRANSPARENT)
					continue
				var key := color.to_rgba32()
				if not memo.has(key):
					var best := Color(palette[0])
					var distance := INF
					for hex in palette:
						var candidate := Color(hex)
						var d := Vector3(color.r-candidate.r,color.g-candidate.g,color.b-candidate.b).length_squared()
						if d<distance:
							distance=d
							best=candidate
					memo[key]=best
				image.set_pixel(x,y,memo[key])
		# 색면 내부의 고립 픽셀만 정리하고 알파/외곽 모양은 유지한다.
		for pass_index in 2:
			var before: Image = image.duplicate()
			for y in range(1,image.get_height()-1):
				for x in range(1,image.get_width()-1):
					if before.get_pixel(x,y).a==0: continue
					var neighbors := [before.get_pixel(x-1,y),before.get_pixel(x+1,y),before.get_pixel(x,y-1),before.get_pixel(x,y+1)]
					for candidate in neighbors:
						if candidate.a==1 and neighbors.count(candidate)>=3:
							image.set_pixel(x,y,candidate)
							break
		var output := Image.create(cell.x,cell.y,false,Image.FORMAT_RGBA8)
		output.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),(cell-image.get_size())/2)
		assert(output.save_png(OUT+names[k]+".png")==OK)
		var used := output.get_used_rect()
		meta[names[k]]={"cell":[cell.x,cell.y],"used":[used.position.x,used.position.y,used.size.x,used.size.y]}
	FileAccess.open(OUT+"frames.json",FileAccess.WRITE).store_string(JSON.stringify(meta,"\t")+"\n")
	print("FORTRESS STAGE EXPORTED 8 PNG / subdued environment / press and platform hierarchy")
	quit()
