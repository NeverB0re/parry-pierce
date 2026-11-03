extends SceneTree
## 실제 _draw 안의 명령 생성 CPU만 비교한다. GPU·웹 성능 측정이 아니다.
## --baseline 입력은 5612774의 scripts/fx.gd·projectiles.gd를 logs/*_v0133.gd로 저장한다.
var ticks := 0
var sample: Node2D
var fx: Node2D
var scripts: Array[GDScript] = []
var use_baseline := false
var baseline_version := "v0133"

func _initialize() -> void:
	Engine.max_fps = 0
	use_baseline = OS.get_cmdline_user_args().has("--baseline") or OS.get_cmdline_user_args().has("--baseline-v0134") or OS.get_cmdline_user_args().has("--baseline-v0135")
	if OS.get_cmdline_user_args().has("--baseline-v0134"): baseline_version = "v0134"
	if OS.get_cmdline_user_args().has("--baseline-v0135"): baseline_version = "v0135"
	var path := "res://logs/projectiles_" + baseline_version + ".gd" if use_baseline else "res://scripts/projectiles.gd"
	var shots = load(path).new()
	for i in 2500:
		shots.spawn(Vector2((i % 50) * 44, (i / 50) * 44), Vector2.DOWN * 300, 8, 0.3, 0.0, 2 if i % 40 != 0 else 0)
	var script := GDScript.new()
	script.source_code = 'extends Node2D\nvar shots\nvar samples: Array[int] = []\nfunc _draw() -> void:\n\tvar start := Time.get_ticks_usec()\n\tshots.draw(self)\n\tsamples.append(Time.get_ticks_usec() - start)\n'
	assert(script.reload() == OK)
	scripts.append(script)
	sample = script.new()
	sample.shots = shots
	root.add_child(sample)
	path = "res://logs/fx_" + baseline_version + ".gd" if use_baseline else "res://scripts/fx.gd"
	script = GDScript.new()
	script.source_code = 'extends "%s"\nvar samples: Array[int] = []\nfunc _draw() -> void:\n\tvar start := Time.get_ticks_usec()\n\tsuper._draw()\n\tsamples.append(Time.get_ticks_usec() - start)\n' % path
	assert(script.reload() == OK)
	scripts.append(script)
	fx = script.new()
	root.add_child(fx)
	seed(4126)
	fx.burst(Vector2.ZERO, 900, Color(1, 0.8, 0.5), 800, 0.7, 4, 900)
	for i in 12: fx.sprite(Vector2(i * 40, 0), (i % 3) + 1, 180, 0.4)

func _process(_dt: float) -> bool:
	ticks += 1
	sample.queue_redraw()
	fx.queue_redraw()
	if ticks == 10:
		sample.samples.clear()
		fx.samples.clear()
	if ticks == 90:
		for item in [sample, fx]: item.samples.sort()
		print("COMBAT CPU ", baseline_version if use_baseline else ProjectSettings.get_setting("application/config/version"), " shots2500 median_us=", sample.samples[40], " p95_us=", sample.samples[76], " parts900_sprites12 median_us=", fx.samples[40], " p95_us=", fx.samples[76])
		quit()
	return false
