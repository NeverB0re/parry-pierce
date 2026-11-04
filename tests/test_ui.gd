extends SceneTree
## HP 정보·노출 시간 보존과 줌별 표시 폭을 확인한다. 배치 검사는 렌더 캡처에서 한다.
const Gauge := preload("res://scripts/boss_gauge.gd")
const Style := preload("res://scripts/ui_style.gd")
const Hud := preload("res://scripts/hud.gd")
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
	var menu_button := Style.TextMenuButton.new()
	Style.menu_button(menu_button,font,24)
	for state in ["normal","hover","pressed","focus","disabled"]:
		check(menu_button.get_theme_stylebox(state) is StyleBoxEmpty,"text navigation has no panel "+state)
	menu_button.free()
	check(Hud.status_width(3,90)==120,"three-cell HUD uses actual icon row width")
	check(Hud.status_width(5,90)==200,"more shield cells keep full information")
	check(Hud.status_width(3,165)==165,"long translated caption expands content width")
	var logo: Texture2D = load("res://art/original/ui/logo.png")
	var image := logo.get_image()
	check(image.get_size()==Vector2i(1152,208),"registered logo dimensions")
	check(image.detect_alpha()!=Image.ALPHA_NONE and image.get_pixel(0,0).a==0,"logo has real transparent margins")
	check(image.get_used_rect().size.x>1000,"logo fills its display cell")
	if OS.get_cmdline_user_args().has("--packaged"):
		check(not FileAccess.file_exists("res://design/BRIEF.md"),"design brief excluded from package")
		check(not FileAccess.file_exists("res://art/source/ui/logo-source.png"),"logo source excluded from package")
	print("UI checked ",checks," FAILS ",fails)
	quit(0 if fails==0 else 1)
	return false

func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  ",label)
