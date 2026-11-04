extends SceneTree
## HP 정보·노출 시간 보존과 줌별 표시 폭을 확인한다. 배치 검사는 렌더 캡처에서 한다.
const Gauge := preload("res://scripts/boss_gauge.gd")
const Style := preload("res://scripts/ui_style.gd")
var main
var started := false
var checks := 0
var fails := 0

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func _process(_dt: float) -> bool:
	if started: return false
	started = true
	main.set_physics_process(false)
	main.start_stage(0)
	var boss = main.boss
	boss._step_gauge(0.01)
	check(boss.gauge_vis==0,"undamaged boss does not show permanent HP overlay")
	var original: Vector3 = boss.gauge_values()
	boss.core.damage(10)
	boss._step_gauge(0.01)
	check(boss.gauge_values().x==original.x-10,"HP ring tracks actual damage")
	check(boss.gauge_vis>2.0 and boss.gauge_lag==original.x,"damage exposes ring and recent loss")
	boss._step_gauge(3.0)
	check(boss.gauge_vis==0 and boss.gauge_lag>=boss.gauge_values().x,"ring fades without changing HP")
	for zoom in [0.18,0.459,0.54,0.9,1.7]:
		check(Gauge.screen_width(zoom)>=2.2 and Gauge.screen_width(zoom)<=3.4,"HP stroke stays readable and restrained "+str(zoom))
	var font = Style.UiFont.make()
	var button := Button.new()
	Style.button(button,font,24)
	for state in ["normal","hover","pressed","focus","disabled"]:
		check(button.has_theme_stylebox_override(state),"shared button state "+state)
	button.free()
	print("UI checked ",checks," FAILS ",fails)
	quit(0 if fails==0 else 1)
	return false

func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  ",label)
