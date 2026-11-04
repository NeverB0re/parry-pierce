extends SceneTree
## 생성 시트의 셀 간 크기·원점을 보존하며 팔레트·알파만 정리한다. 오프라인 전용.
const SOURCE := "res://art/source/effects/"
const OUT := "res://art/original/effects/"
const PALETTE := ["101e2c","172b3a","344f60","63858a","adc6c0","f1deba","fff8d8","ffffff","a7491e","ed7625","ffad24","ffda52","19607a","24bed4","83f0ed","d6ffff"]

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_sheet("impact",4,["hit","parry","intercept","deflect"])
	_sheet("blast",6,["fire","shock","sync"])
	_sheet("utility",4,["charge","pickup","smoke"])
	_round_rings()
	print("EFFECTS EXPORTED 52 PNG")
	quit()

## 원형 도트의 오프라인 기하 정합. 생성 시트의 비대칭·중심 흔들림을 런타임에 넘기지 않는다.
## 프레임마다 완성 원주를 먼저 고정하고 같은 원주에서 조각을 걷는다.
func _round_rings() -> void:
	var radii := [6.5,12.5,21.5,26.5,26.5,26.5]
	var widths := [2.5,4.5,6.5,5.0,3.0,2.0]
	for family in ["shock","sync"]:
		var main := Color("ffad24") if family == "shock" else Color("24bed4")
		var hot := Color("fff8d8") if family == "shock" else Color("d6ffff")
		for frame in 6:
			var image := Image.create(64,64,false,Image.FORMAT_RGBA8)
			var radius: float = radii[frame]
			var inner: float = radius-widths[frame]
			for y in 64:
				for x in 64:
					var delta := Vector2(x-31.5,y-31.5)
					var r := delta.length()
					if r > radius or r < inner: continue
					var angle := delta.angle()
					if frame in [3,4]:
						var cardinal := absf(wrapf(angle+PI/4.0,-PI/4.0,PI/4.0))
						if cardinal < (0.12 if frame==3 else 0.3): continue
					if frame==5 and absf(wrapf(angle,-PI/2.0,PI/2.0)) > 0.28: continue
					var color := main
					if r > radius-0.85: color = Color("101e2c")
					elif r < inner+0.85 and frame < 4: color = hot
					image.set_pixel(x,y,color)
			assert(image.save_png(OUT+"%s_%d.png"%[family,frame])==OK)

func _sheet(source: String, columns: int, names: Array) -> void:
	var src := Image.load_from_file(SOURCE+source+"-source.png")
	var rows := names.size()
	for row in rows:
		for frame in columns:
			var x0 := roundi(frame*src.get_width()/float(columns))
			var x1 := roundi((frame+1)*src.get_width()/float(columns))
			var y0 := roundi(row*src.get_height()/float(rows))
			var y1 := roundi((row+1)*src.get_height()/float(rows))
			var cell := src.get_region(Rect2i(x0,y0,x1-x0,y1-y0))
			# 빛무리의 반투명 픽셀을 버린 뒤 고정 64셀로 축소한다.
			for y in cell.get_height():
				for x in cell.get_width():
					var c := cell.get_pixel(x,y)
					if c.a < 0.95:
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
					if names[row] == "charge":
						# 충전은 적 공격 색을 곱할 수 있게 중성 명도로 저장한다.
						var value := maxf(best.r,maxf(best.g,best.b))
						best = Color(value,value,value)
					cell.set_pixel(x,y,best)
			cell.resize(64,64,Image.INTERPOLATE_NEAREST)
			# 생성 시트의 작은 위치 오차만 보정. 프레임별 크기 정규화는 하지 않는다.
			if source == "impact":
				var registered := Image.create(64,64,false,Image.FORMAT_RGBA8)
				var offsets := [Vector2i(-4,-8),Vector2i(-2,-2),Vector2i(0,0),Vector2i(1,0)]
				registered.blit_rect(cell,Rect2i(0,0,64,64),offsets[row])
				cell = registered
			assert(cell.get_used_rect().has_area(),"empty "+names[row]+str(frame))
			assert(cell.save_png(OUT+"%s_%d.png"%[names[row],frame])==OK)
			if names[row] == "fire":
				# 주황 폭발에 청록을 곱하면 녹색이 된다. 동조 폭발은 별도 팔레트다.
				var cyan: Image = cell.duplicate()
				var remap := {"a7491e":"19607a","ed7625":"24bed4","ffad24":"83f0ed","ffda52":"83f0ed","f1deba":"d6ffff","fff8d8":"d6ffff","ffffff":"ffffff"}
				for y in 64:
					for x in 64:
						var c := cyan.get_pixel(x,y)
						if c.a > 0 and remap.has(c.to_html(false)):
							cyan.set_pixel(x,y,Color(remap[c.to_html(false)]))
				assert(cyan.save_png(OUT+"fire_cyan_%d.png"%frame)==OK)
