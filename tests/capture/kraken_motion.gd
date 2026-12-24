extends SceneTree
# 크라켄 움직임 검수 (창 모드, 자동 종료): 공격마다 일정 간격으로 찍은 장면을 한 장에 이어 붙인다.
# 인자: -- --notutorial --out=<dir> [--only=이름]. 진행 저장·플레이 기록은 끈다
# [이름, 첫 프레임, 간격, 장 수, 플레이어, 카메라, 줌]
const PLAN := [
	["idle", 10, 24, 12, Vector2(500, -700), Vector2(0, -1700), 0.24],
	["hammer", 122, 5, 20, Vector2(300, -1000), Vector2(300, -900), 0.24],
	["lash", 42, 9, 16, Vector2(700, -900), Vector2(700, -1050), 0.2],
	["chase", 62, 8, 20, Vector2(300, -900), Vector2(300, -1100), 0.32],
	["constrict", 2, 11, 16, Vector2(0, -900), Vector2(0, -1200), 0.36],
	["recoil", 0, 6, 12, Vector2(300, -1000), Vector2(300, -1250), 0.24],
]
const CELL := Vector2i(480, 450)
const COLS := 4
var main
var n := 0
var out := ""
var only := ""
var idx := 0
var local := 0
var sheet: Image


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)


func _begin(pl: Array) -> void:
	main.start_stage(2)
	var b = main.boss
	b.next_t = 999.0
	main.player.reset(pl[4], false)
	var a = null
	match pl[0]:
		"hammer", "recoil": a = b.Hammer.new(1)
		"lash": a = b.Lash.new(5)
		"chase": a = b.Chase.new(3)
		"constrict": a = b.Constrict.new(0, 1)
	if a != null:
		b.start_attack(a)
		a.claim()
	if pl[0] == "recoil":
		for k in 100: b.step(1.0 / 60.0, pl[4])
		var hb = b.clash_box(pl[4])
		hb["dir"] = Vector2(0.3, -1).normalized()
		b.on_parried(hb)
	sheet = Image.create(CELL.x * COLS, CELL.y * ceili(float(pl[3]) / COLS), false, Image.FORMAT_RGBA8)


func _process(_d: float) -> bool:
	if main != null and main.menu != null and main.menu.visible:   # 화면 밖 창이 초점을 잃으면 열리는 일시정지를 바로 닫는다
		main.menu.visible = false
		paused = false
	n += 1
	if n == 2:
		main.tele.enabled = false
		var pr = main.Profile.new()
		pr.persist = false
		main.profile = pr
		main.world.profile = pr
	if n < 4: return false
	while idx < PLAN.size() and only != "" and PLAN[idx][0] != only: idx += 1
	if idx >= PLAN.size():
		quit()
		return false
	var pl: Array = PLAN[idx]
	if local == 0: _begin(pl)
	local += 1
	main.player.invuln = 999.0
	main.player.vel = Vector2.ZERO
	main.player.position = pl[4]
	main.cam.position = pl[5]
	main.cam.zoom = Vector2(pl[6], pl[6])
	main.hud.clear_banner()
	var shot: int = local - 2 - pl[1]
	if shot < 0 or shot % int(pl[2]) != 0: return false
	var k: int = shot / int(pl[2])
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	sheet.blit_rect(img, Rect2i((img.get_size() - CELL) / 2, CELL), Vector2i(k % COLS, k / COLS) * CELL)
	if k == int(pl[3]) - 1:
		sheet.save_png("%s/motion_%s.png" % [out, pl[0]])
		idx += 1
		local = 0
	return false
