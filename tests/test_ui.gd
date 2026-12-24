extends SceneTree
## HP 정보·노출 시간 보존과 줌별 표시 폭을 확인한다. 배치 검사는 렌더 캡처에서 한다.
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
	var original: Vector3 = boss.gauge_values()
	boss._watch_hp()
	boss.dry_t = 5.0
	boss._watch_hp()
	check(boss.dry_t==5.0,"unhurt boss keeps its dry time")
	boss.core.damage(10)
	boss._watch_hp()
	check(boss.gauge_values().x==original.x-10 and boss.dry_t==0.0,"damage lowers the bar and resets the dry time")
	var base := Vector2(ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height"))
	check(base==Vector2(1440,900) and base.y/main.CAM_ZOOM>=1650.0,"default window 1440x900 shows at least 1650 units of height")
	check(main.fit_window_size(Vector2i(1440,900),Vector2i(1900,1100))==Vector2i(1440,900) and main.fit_window_size(Vector2i(1440,900),Vector2i(1350,690))==Vector2i(1104,690),"window shrinks to the work area and keeps its shape")
	check(main.CAM_HALF*2.0>=base.x/main.CAM_ZOOM and main.lava_front.X1>=main.CAM_HALF/minf(main.AIM_ZOOM,main.CHARGE_ZOOM),"walls and lava reach past the widest view")
	if OS.get_cmdline_user_args().has("--packaged"):
		check(not FileAccess.file_exists("res://design/pixel/ui-1-title.png"),"design studies excluded from package")
	print("UI checked ",checks," FAILS ",fails)
	quit(0 if fails==0 else 1)
	return false

func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  ",label)
