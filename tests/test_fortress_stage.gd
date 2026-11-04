extends SceneTree
## 실제 자산의 대비·알파, 무대 전환 격리와 압착판의 렌더/판정 경계를 확인한다.
const Art := preload("res://scripts/fortress_stage_art.gd")
const Press := preload("res://scripts/attacks/press.gd")
const Loc := preload("res://scripts/loc.gd")
var checks := 0
var fails := 0
func _initialize() -> void:
	Loc.persist=false
	call_deferred("_run")
func _run() -> void:
	Art.warm()
	check(Art.cache.size()==8,"eight stage assets cached")
	for name in Art.NAMES:
		var image := Art.tex(name).get_image()
		var used := image.get_used_rect()
		check(used.has_area() and used.position.x>0 and used.position.y>0 and used.end.x<image.get_width() and used.end.y<image.get_height(),"complete silhouette and margin "+name)
		var binary := true
		var brightest := 0.0
		for y in image.get_height():
			for x in image.get_width():
				var color := image.get_pixel(x,y)
				if color.a!=0 and color.a!=1: binary=false
				if color.a>0: brightest=maxf(brightest,color.get_luminance())
		check(binary,"binary pixel alpha "+name)
		check(brightest<0.62 if name=="platform" else (brightest<0.43 if name.begins_with("press_") else brightest<0.28),"role bounded brightness "+name)
	for bottom in [Press.START,-2950.0,-2400.0,-1850.0,Press.STOP_Y]:
		var tiles := Art.press_tiles(Press.TOP,bottom,Press.HALF_W)
		var area := Rect2(-Press.HALF_W,Press.TOP-200,Press.HALF_W*2,bottom-Press.TOP+100)
		var contained := true
		var total := 0.0
		var overlap := false
		for i in tiles.size():
			if not area.encloses(tiles[i]): contained=false
			total+=tiles[i].get_area()
			for j in range(i+1,tiles.size()):
				if tiles[i].intersection(tiles[j]).has_area(): overlap=true
		check(contained and not overlap and is_equal_approx(total,area.get_area()),"press panels exactly cover moving plate above impact beam")
	var press := Press.new()
	press.bottom=-1450
	for phase in ["warn","drop","hold","rise","jam"]:
		press.phase=phase
		var hits: Array[Dictionary] = []
		press.hitboxes(Vector2(100,-1400),hits)
		check(hits.is_empty() if phase=="warn" else hits[0].rect==Rect2(-1260,-3100,2520,1650),"unchanged press hitbox "+phase)
		check(not press.clash_box(Vector2.ZERO).is_empty() if phase in ["warn","drop","hold"] else press.clash_box(Vector2.ZERO).is_empty(),"unchanged intercept window "+phase)
	var main=load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	main.tele.enabled=false
	main.profile.persist=false
	main.tutorial.enabled=false
	var counts := [main.bg.spires.size(),main.bg.arches.size(),main.bg.chains.size(),main.bg.motes.size()]
	main.start_stage(1)
	check(main.bg.fortress and main.lava.fortress and main.lava_front.fortress,"fortress theme connected to background and both ground layers")
	check(counts==[main.bg.spires.size(),main.bg.arches.size(),main.bg.chains.size(),main.bg.motes.size()],"parallax object counts retained")
	main.start_stage(0)
	check(not main.bg.fortress and not main.lava.fortress and main.bg.observer,"observer theme restored after fortress")
	main.start_stage(3)
	check(main.bg.orbit and not main.bg.fortress and not main.lava.fortress,"orbit theme isolated from fortress")
	main.free()
	if OS.get_cmdline_user_args().has("--packaged"):
		check(not FileAccess.file_exists("res://art/source/fortress_stage/environment-source.png"),"stage source excluded")
		check(not FileAccess.file_exists("res://tools/art/export_fortress_stage.gd"),"stage exporter excluded")
	print("FORTRESS STAGE checked ",checks," FAILS ",fails)
	quit(0 if fails==0 else 1)
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		fails+=1
		print("FAIL  ",label)
