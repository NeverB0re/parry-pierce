extends SceneTree
## --headless --fixed-fps 60: four circuits through stages 1–5 with animated FTL and restarts.
## Windowed: one FTL into Carrier, a fixed combat path, and an optional --capture=<png>.
## --warm-stage holds the Carrier script and its dependencies before the windowed FTL.

const ROUTE := [1, 2, 3, 4, 0]
const COMBAT_STEPS := 600
const DT := 1.0 / 60.0

var main
var headless := false
var capture_path := ""
var warm_stage := false
var warm_script: Resource
var route_step := 0
var target := 0
var phase := "initializing"
var steps := 0
var started_at := 0
var previous_frame := 0
var peak_shots := 0
var swap_ms := 0.0
var frame_times: Array[float] = []
var combat_times: Array[float] = []


func _initialize() -> void:
	headless = DisplayServer.get_name() == "headless"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture="):
			capture_path = argument.trim_prefix("--capture=")
		elif argument == "--warm-stage":
			warm_stage = true
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	call_deferred("_configure")


func _configure() -> void:
	main.profile.persist = false
	main.profile.open_all = true
	main.tutorial.enabled = false
	main.tele.enabled = false
	main.set_physics_process(false)
	AudioServer.set_bus_mute(0, true)
	if not headless:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		if warm_stage:
			var before := Time.get_ticks_usec()
			warm_script = load(main.Stages.LIST[4]["script"])
			print("STAGE_PRELOAD_MS %.2f" % (float(Time.get_ticks_usec() - before) / 1000.0))
	started_at = Time.get_ticks_msec()
	phase = "setup"


func _process(_delta: float) -> bool:
	if phase == "initializing":
		return false
	if Time.get_ticks_msec() - started_at > (90000 if headless else 12000):
		return _fail("benchmark timed out in " + phase)
	var now := Time.get_ticks_usec()
	var frame_ms := float(now - previous_frame) / 1000.0
	previous_frame = now
	match phase:
		"setup":
			target = ROUTE[route_step % ROUTE.size()] if headless else 4
			main.open_world()
			if not main.world.select(target):
				return _fail("could not select stage")
			main.world.jump()
			if not main.ftl.is_playing() or not paused:
				return _fail("FTL did not start")
			var swap: Callable = main.ftl.on_swap
			main.ftl.on_swap = func() -> void:
				var before := Time.get_ticks_usec()
				swap.call()
				swap_ms = float(Time.get_ticks_usec() - before) / 1000.0
			frame_times.clear()
			phase = "ftl"
		"ftl":
			frame_times.append(frame_ms)
			if main.ftl.is_playing():
				return false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			if paused or main.stage_idx != target or not main.ftl.swapped:
				return _fail("FTL did not arrive at the requested stage")
			if not headless:
				_report("ftl", frame_times)
				print("STAGE_SWAP_MS %.2f" % swap_ms)
			frame_times.clear()
			combat_times.clear()
			steps = 0
			peak_shots = 0
			seed(173 + target)
			main.player.reset(Vector2(200, -1450), false)
			if main.boss.has_method("wake"):
				main.boss.wake()
			phase = "combat"
		"combat":
			if steps > 0:
				frame_times.append(frame_ms)
			if steps == COMBAT_STEPS:
				if not headless:
					_report("combat", frame_times)
					_report("combat_step", combat_times)
					print("PEAK_SHOTS ", peak_shots)
					if not capture_path.is_empty():
						if root.get_texture().get_image().save_png(capture_path) != OK:
							return _fail("could not write capture")
				var restart := InputEventKey.new()
				restart.keycode = KEY_R
				restart.pressed = true
				main._unhandled_input(restart)
				phase = "settle"
				return false
			steps += 1
			var time := steps * DT
			main.player.position = Vector2(200 + 350 * sin(time * 0.7), -1450 + 220 * cos(time * 0.5))
			main.player.vel = Vector2.ZERO
			main.player.invuln = 99.0
			var physics_start := Time.get_ticks_usec()
			main._physics_process(DT)
			combat_times.append(float(Time.get_ticks_usec() - physics_start) / 1000.0)
			peak_shots = maxi(peak_shots, main.boss.shots.pos.size())
		"settle":
			if main.run_time != 0.0 or main.boss.shots.pos.size() != 0:
				return _fail("restart did not clear the encounter")
			route_step += 1
			if not headless or route_step % ROUTE.size() == 0:
				print("CHECKPOINT transitions=", route_step, " nodes=", get_node_count(),
					" resources=", int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
					" objects=", int(Performance.get_monitor(Performance.OBJECT_COUNT)),
					" static_bytes=", int(Performance.get_monitor(Performance.MEMORY_STATIC)))
			if not headless or route_step == ROUTE.size() * 4:
				print("TRANSITION BENCHMARK OK")
				quit()
			else:
				phase = "setup"
	return false


func _report(label: String, samples: Array[float]) -> void:
	var ordered := samples.duplicate()
	ordered.sort()
	var p50 := ceili(ordered.size() * 0.50) - 1
	var p95 := ceili(ordered.size() * 0.95) - 1
	var p99 := ceili(ordered.size() * 0.99) - 1
	print("%s n=%d p50/p95/p99=%.2f/%.2f/%.2f ms max=%.2f ms" % [
		label, ordered.size(), ordered[p50], ordered[p95], ordered[p99], ordered.back()])


func _fail(reason: String) -> bool:
	printerr("TRANSITION BENCHMARK FAILED: " + reason)
	quit(1)
	return false
