extends SceneTree
# 메인 화면 움직임 캡처 (창 모드, 자동 종료): 첫 돌진 앞뒤를 일정 간격으로 찍어 4열 시트 한 장으로 저장한다
# 인자: -- --notutorial --out=<dir>
const COLS := 4
const CELL := Vector2i(720, 450)
const SHOTS := [0.0, 1.0, 2.0, 2.8, 3.24, 3.3, 3.36, 3.42, 3.5, 3.6, 3.75, 3.9, 4.1, 4.4, 5.0, 6.0]      # 연 뒤 지난 시간(초)
var main
var out := ""
var sheet: Image
var n := -3
var at := 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	sheet = Image.create_empty(CELL.x * COLS, CELL.y * ceili(SHOTS.size() / float(COLS)), false, Image.FORMAT_RGB8)


func _process(_d: float) -> bool:
	n += 1
	if n == -1:
		main.tele.enabled = false
		var pr = main.Profile.new()
		pr.persist = false
		main.profile = pr
		main.world.profile = pr
		main.title.profile = pr
		main.title.open()
		main.title.set_process(false)                      # 시간은 여기서 직접 보낸다
	if n < 2: return false
	if n % 3 == 2:                                        # 넘기고 두 프레임 뒤에 찍는다
		var i := n / 3
		if i >= SHOTS.size():
			sheet.save_png(out + "/title_motion.png")
			quit()
			return false
		while at < SHOTS[i]:
			main.title._process(1.0 / 60)
			at += 1.0 / 60
	elif n % 3 == 1:
		var i := n / 3 - 1
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.resize(CELL.x, CELL.y, Image.INTERPOLATE_NEAREST)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(i % COLS, i / COLS) * CELL)
	return false
