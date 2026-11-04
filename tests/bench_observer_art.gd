extends SceneTree
## 같은 장치의 그리기 명령 생성 CPU만 확인한다. GPU·웹·실제 플레이 성능 측정은 아니다.
var boss
var wrapper: GDScript
var tick := 0
var baseline := false

func _initialize() -> void:
	Engine.max_fps = 0
	baseline = OS.get_cmdline_user_args().has("--baseline")
	var source := "res://logs/observer_v0137.gd" if baseline else "res://scripts/colossi/observer.gd"
	wrapper = GDScript.new()
	wrapper.source_code = 'extends "%s"\nvar samples: Array[int] = []\nfunc _draw() -> void:\n\tvar started := Time.get_ticks_usec()\n\tsuper._draw()\n\tsamples.append(Time.get_ticks_usec()-started)\n' % source
	assert(wrapper.reload() == OK)
	boss = wrapper.new()
	root.add_child(boss)

func _process(_dt: float) -> bool:
	tick += 1
	if tick == 1:
		boss.awake = true
		boss.wake_k = 1.0
		boss.t = 1.3
		boss.look_at = Vector2(350,-1700)
	boss.queue_redraw()
	if tick == 10: boss.samples.clear()
	if tick == 90:
		boss.samples.sort()
		print("OBSERVER DRAW CPU ","v0.137" if baseline else "v0.138"," median_us=",boss.samples[40]," p95_us=",boss.samples[76])
		quit()
	return false
