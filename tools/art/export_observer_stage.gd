extends "res://tools/art/export_observer.gd"
## 1스테이지 배경 부품을 조용한 팔레트로 정리한다. 보스 부품과 같은 오프라인 색면 정리를 쓴다.
const ENV_OUT := "res://art/original/observer_stage/"
const ENV_PALETTE := ["0d1c27","152b37","1e3744","294652","35515c"]
const PLATFORM_PALETTE := ["152b37","294652","344b55","52666b","7d8983"]

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ENV_OUT))
	var source := Image.load_from_file("res://art/source/observer/environment-source.png")
	var names := ["spire","arch","chain","wall","ceiling","platform"]
	var cells := [Vector2i(128,256),Vector2i(192,320),Vector2i(32,256),Vector2i(128,256),Vector2i(256,64),Vector2i(128,48)]
	for k in 6:
		# 실제 원본의 첫 행은 y=566까지이며 두 번째 행은 그 아래에 있다.
		var x0 := roundi((k%3)*source.get_width()/3.0)
		var x1 := roundi((k%3+1)*source.get_width()/3.0)
		var y0 := 0 if k < 3 else 566
		var y1 := 566 if k < 3 else source.get_height()
		var image := source.get_region(Rect2i(x0,y0,x1-x0,y1-y0))
		var palette: Array = PLATFORM_PALETTE if k == 5 else ENV_PALETTE
		for y in image.get_height():
			for x in image.get_width():
				var c := image.get_pixel(x,y)
				if c.a < 0.98:
					image.set_pixel(x,y,Color.TRANSPARENT)
					continue
				var distance := INF
				var best := Color(palette[0])
				for hex in palette:
					var p := Color(hex)
					var d := Vector3(c.r-p.r,c.g-p.g,c.b-p.b).length_squared()
					if d < distance:
						distance = d
						best = p
				image.set_pixel(x,y,best)
		assert(image.get_used_rect().has_area(),names[k]+" nonempty")
		image = image.get_region(image.get_used_rect())
		var cell: Vector2i = cells[k]
		image.resize(cell.x-8,cell.y-8,Image.INTERPOLATE_NEAREST)
		image = _simplify(_simplify(image))
		var result := Image.create(cell.x,cell.y,false,Image.FORMAT_RGBA8)
		result.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),Vector2i(4,4))
		assert(result.save_png(ENV_OUT+names[k]+".png") == OK)
	print("OBSERVER STAGE EXPORTED 6 PNG / restrained background palette")
	quit()
