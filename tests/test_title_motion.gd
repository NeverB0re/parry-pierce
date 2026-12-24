extends SceneTree
# 메인 화면 배경이 실제로 움직이는지: 메뉴가 시간을 넘겨 주고, 거인이 숨쉬고, 돌진이 거인을 밀어냈다가 제자리로 돌아온다
var fails := 0
func _initialize() -> void: call_deferred("_run")
func check(ok: bool, label: String) -> void:
	if not ok:
		fails += 1
		print("FAIL  ", label)
func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.tele.enabled = false
	var title = main.title
	title.open()
	var scene = title.scene
	check(scene.visible, "title backdrop shows")
	var low := INF
	var high := -INF
	var pushed := 0.0
	var hits := 0
	var last: float = scene.hit_t
	for k in 60 * 20:
		title._process(1.0 / 60)
		if scene.hit_t < last: hits += 1
		last = scene.hit_t
		var off: Vector2 = scene.sway()
		if scene.hit_t > scene.SHOVE_T:
			low = minf(low, off.y)
			high = maxf(high, off.y)
			check(off.x == 0.0, "giant returns to its place")
		else: pushed = maxf(pushed, absf(off.x))
	check(high - low >= 3.0, "giant breathes up and down")
	check(hits >= 2, "fighter dashes through the giant")
	check(pushed >= 4.0, "giant is shoved by the hit")
	title.close()
	var still: float = scene.t
	title._process(1.0 / 60)
	check(scene.t == still, "backdrop rests while the menu is closed")
	print("title motion FAILS ", fails)
	quit(1 if fails else 0)
