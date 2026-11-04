extends SceneTree
## 승인된 탄 그림의 색·형태를 유지하고 투명 여백 안에 짙은 분리선을 미리 굽는다.
const BASE := "res://art/original/combat/"

func _initialize() -> void:
	for name in ["bolt","small","homing_round"]:
		for prefix in ["","return_"]:
			var source := Image.load_from_file(BASE+prefix+name+".png")
			var result: Image = source.duplicate()
			for y in source.get_height():
				for x in source.get_width():
					if source.get_pixel(x,y).a > 0: continue
					for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
						var p: Vector2i = Vector2i(x,y)+offset
						if p.x < 0 or p.y < 0 or p.x >= source.get_width() or p.y >= source.get_height(): continue
						if source.get_pixelv(p).a > 0:
							result.set_pixel(x,y,Color("0a1520"))
							break
			assert(result.save_png(BASE+prefix+name+"_contrast.png") == OK)
	print("PROJECTILE CONTRAST EXPORTED 6 PNG / original colors intact / one dark outer pixel")
	quit()
