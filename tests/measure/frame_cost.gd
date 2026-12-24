extends SceneTree
# 보스마다 전투 한 프레임의 실제 비용(중앙값 / 95% / 최대, ms). 화면이 필요하니 숨은 창으로 돌린다:
#   python tools/run_hidden.py <Godot> --path . --resolution 1920x1104 --fixed-fps 60 -s tests/measure/frame_cost.gd -- --notutorial --stages=0,1,2 --frames=600
# 60Hz 한 프레임은 16.7ms 다. --real 은 --fixed-fps 없이 수직동기를 켠 실제 재생에서 프레임이 밀리는지 볼 때 쓴다.
# 동시에 여러 개를 돌리면 서로 느려지니 하나씩 돌린다. 첫 60프레임은 버리므로 처음 쓰는 효과의 끊김은 안 잡힌다.
var main
var n := 0
var stage := 0
var last := 0
var rows: Array = []
var stages := [0, 1, 2, 3, 4]
var frames := 500
var si := 0
var real := false
var ticks: Array = []
var pt := 0
var pv := Vector2.INF
var vp: RID
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stages="): stages = Array(a.trim_prefix("--stages=").split(",")).map(func(x): return int(x))
		if a.begins_with("--frames="): frames = int(a.trim_prefix("--frames="))
		if a == "--real": real = true
	seed(7)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	if not real: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	AudioServer.set_bus_mute(0, true)
func stat(a: Array, i: int) -> String:
	var v := a.map(func(r): return r[i])
	v.sort()
	if v.is_empty(): return "-"
	return "%.1f/%.1f/%.1f" % [v[v.size() / 2], v[int(v.size() * 0.95)], v[-1]]
func _process(_d: float) -> bool:
	var now := Time.get_ticks_usec()
	if main.menu != null and main.menu.visible:
		main.menu.visible = false
		paused = false
	if n == 2:
		main.tele.enabled = false
		main.profile.persist = false
		main.profile.open_all = true
		main.tutorial.enabled = false
		main.debug.god = true
		main.start_stage(stages[si])
	if n >= 3:
		var ph := n * TAU / 260.0
		var hp := Vector2(sin(ph) * 650.0, -900.0 + cos(ph * 1.7) * 200.0)
		if n == 3: main.player.reset(hp, false)
		main.player.position = hp
	var tk := Engine.get_physics_frames()
	if n > 60: ticks.append(tk - pt)
	pt = tk
	if n > 60:
		rows.append([(now - last) / 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_gpu(vp), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), 1.0 if main.boss.melee_warning() else 0.0])
	last = now
	n += 1
	if n >= 60 + frames:
		var m := rows.filter(func(r): return r[6] > 0.0)
		var over := rows.filter(func(r): return r[0] > 16.7).size()
		print("STAGE %d win %s frame(med/p95/max) %s | phys %s | rcpu %s | gpu %s | calls %s | prim %s | >16.7ms %d%% | melee n=%d frame %s gpu %s" % [stages[si], root.size, stat(rows, 0), stat(rows, 1), stat(rows, 2), stat(rows, 3), stat(rows, 4), stat(rows, 5), over * 100 / rows.size(), m.size(), stat(m, 0), stat(m, 3)])
		var hist := {}
		for k in ticks: hist[k] = hist.get(k, 0) + 1
		print("  ticks/frame ", hist)
		ticks.clear()
		rows.clear()
		si += 1
		n = 3
		if si >= stages.size():
			quit()
			return true
		main.start_stage(stages[si])
	return false
