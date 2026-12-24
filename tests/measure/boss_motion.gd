extends SceneTree
## 보스 그림이 초당 몇 번 바뀌는가 (끊겨 보이는지). 카메라를 세우고 보스만 남겨, 96px 칸마다 앞 프레임과 달라진 횟수를 센다.
## 성능과 상관없는 값이다: 60fps 로 돌아도 느린 움직임이 도트 한 칸씩 넘어가면 그림은 초당 20~30번만 바뀐다.
## 창이 필요하다(헤드리스에는 그림이 없다). 보이지 않는 데스크톱에 플레이 창 크기로 띄우고 스스로 끝난다 (창 크기가 다르면 값도 다르다):
##   python tools/run_hidden.py Godot --path . --resolution 1920x1104 -s tests/measure/boss_motion.gd -- --notutorial --plan=0:idle,0:fight
## 상태: idle = 패턴 없이 대기, fight = 스스로 패턴을 쓴다(탄은 숨긴다), 그 밖에는 active_attacks 의 kind 가 나올 때까지 기다린다
const TILE := 96
const FRAMES := 90
const SPOT := Vector2(300, -900)
var plan: Array = [[0, "idle"], [1, "idle"], [2, "idle"], [3, "idle"], [4, "idle"]]
var main
var i := -1
var n := 0
var got := 0
var prev: Image
var hits := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--plan="):
			plan = Array(a.trim_prefix("--plan=").split(",")).map(func(p): return [int(p.get_slice(":", 0)), p.get_slice(":", 1)])
	seed(7)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	AudioServer.set_bus_mute(0, true)


func _next() -> bool:
	i += 1
	n = 0
	got = 0
	prev = null
	hits.clear()
	if i >= plan.size():
		quit()
		return true
	main.start_stage(plan[i][0])
	main.debug.god = true
	main.player.reset(SPOT, false)
	return false


func _process(_d: float) -> bool:
	if main.menu != null and main.menu.visible:
		main.menu.visible = false
		paused = false
	n += 1
	if i < 0:
		if n < 3:
			return false
		main.tele.enabled = false
		main.profile.persist = false
		main.profile.open_all = true
		main.tutorial.enabled = false
		main.set_physics_process(false)
		return _next()
	var b = main.boss
	var want: String = plan[i][1]
	if want == "idle":
		b.next_t = 999.0
	b.step(1.0 / 60.0, SPOT)
	for c in main.get_children():
		if (c is CanvasItem and c != b) or c is CanvasLayer:
			c.visible = false
	if b.shots is CanvasItem:
		b.shots.visible = false
	main.cam.position = Vector2(0, -1300)
	main.cam.zoom = Vector2(0.54, 0.54)
	var on: bool = want in ["idle", "fight"] or b.active_attacks().any(func(a): return a.kind == want)
	if n > 100 and on:
		var img := root.get_texture().get_image()
		if prev != null:
			got += 1
			for y in img.get_height() / TILE:
				for x in img.get_width() / TILE:
					var r := Rect2i(x * TILE, y * TILE, TILE, TILE)
					if img.get_region(r).get_data() != prev.get_region(r).get_data():
						hits[r.position] = hits.get(r.position, 0) + 1
		prev = img
	else:
		prev = null
	if got < FRAMES and n < 2400:
		return false
	var v: Array = hits.values()
	v.sort()
	if v.is_empty():
		v = [0]
	var hz := func(q: float) -> float: return v[int((v.size() - 1) * q)] * 60.0 / maxi(got, 1)
	print("MOTION stage %d %s frames %d tiles %d changes/s p25 %.0f med %.0f p75 %.0f max %.0f" % [plan[i][0], want, got, hits.size(), hz.call(0.25), hz.call(0.5), hz.call(0.75), hz.call(1.0)])
	return _next()
