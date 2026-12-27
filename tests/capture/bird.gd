extends SceneTree
# 강철 새 캡처 (창 모드, 자동 종료): 떠 있는 자세 → 패턴 → 추격 → 금탄 → 관통
# 인자: -- --notutorial --out=<dir> [--en] [--only=이름,이름]. 진행 저장·플레이 기록은 끈다
var main
var n := 0
var out := ""
var only := ""
# [이름, 장면, 장면이 시작된 뒤 찍을 물리 프레임, 플레이어 자리]. 추격 장면은 자동 조종이 길을 따라간다
var plan := [
	["idle", "", 60, Vector2(420, -620)],
	["charge", "volley", 49, Vector2(-420, -620)],
	["volley", "volley", 110, Vector2(-420, -620)],
	["petal", "volley", 185, Vector2(-420, -620)],
	["gust", "gust", 110, Vector2(300, -700)],
	["rotary", "rotary", 130, Vector2(420, -620)],
	["rotary2", "rotary", 260, Vector2(420, -620)],
	["snipe", "snipe", 60, Vector2(-520, -520)],
	["missile", "missile", 100, Vector2(-300, -620)],
	["missile2", "missile", 165, Vector2(-300, -620)],
	["cross_warn", "cross", 60, Vector2(420, -620)],
	["cross", "cross", 135, Vector2(420, -620)],
	["cross_mid", "cross", 165, Vector2(420, -620)],
	["cut_warn", "cut", 55, Vector2(420, -620)],
	["cut", "cut", 70, Vector2(420, -620)],
	["shoulder", "shoulder", 40, Vector2(420, -620)],
	["dive_warn", "dive", 95, Vector2(300, -700)],
	["dive", "dive", 150, Vector2(300, -700)],
	["dive_hold", "dive", 175, Vector2(620, -700)],
	["cell_down", "cell", 40, Vector2(420, -620)],
	["core_open", "open", 170, Vector2(300, -700)],
	["flee", "chase:flee", 80, Vector2.ZERO],
	["enter", "chase:enter", 60, Vector2.ZERO],
	["maze", "chase:maze", 260, Vector2.ZERO],
	["beam_warn", "chase:beam", 25, Vector2.ZERO],
	["beam", "chase:beam", 95, Vector2.ZERO],
	["beam_back_warn", "chase:beam", 165, Vector2.ZERO],
	["beam_back", "chase:beam", 222, Vector2.ZERO],
	["gather", "chase:gather", 60, Vector2.ZERO],
	["shell", "chase:shell", 38, Vector2.ZERO],
	["stagger", "chase:stagger", 14, Vector2.ZERO],
	["bare", "chase:stagger", 60, Vector2.ZERO],
	["maze2", "chase2:maze", 300, Vector2.ZERO],
	["shell2", "chase2:shell", 60, Vector2.ZERO],
	["win", "win", 420, Vector2.ZERO],
]
var idx := 0
var fresh := true
var mark := -1                # 찍을 장면이 시작된 물리 프레임


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	if only != "":
		plan = plan.filter(func(x): return x[0] in only.split(","))
	seed(5)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)


func _index() -> int:
	for i in main.Stages.LIST.size():
		if main.Stages.LIST[i]["id"] == "bird":
			return i
	return -1


func _process(_d: float) -> bool:
	n += 1
	if n == 2:
		main.tele.enabled = false
		var pr = main.Profile.new()
		pr.persist = false
		main.profile = pr
		main.world.profile = pr
		main.title.close()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if OS.get_cmdline_user_args().has("--en"):
			var Loc = load("res://scripts/loc.gd")
			Loc.persist = false
			Loc.lang = "en"
	if n < 4:
		return false
	if idx >= plan.size():
		quit()
		return false
	var pl: Array = plan[idx]
	var sc: String = pl[1]
	var riding := sc.begins_with("chase") or sc == "win"
	if fresh:
		_begin(sc, pl[3])
	var b = main.boss
	var p = main.player
	b.next_t = 999.0
	p.invuln = 999.0
	if riding:
		if b.atk != null and b.atk.kind == "bird_chase":
			main.aim_test = Vector2(clampf(b.atk.path_x(p.position) - p.position.x, -300, 300), -300)
			if sc == "chase:beam" and b.atk.beam_t >= 0.0 and mark < 0:
				mark = Engine.get_physics_frames()
			elif mark < 0 and b.atk.phase == sc.get_slice(":", 1):
				mark = Engine.get_physics_frames()
	else:
		p.vel = Vector2.ZERO
		p.position = pl[3]
		main.hud.clear_banner()
	if mark >= 0 and Engine.get_physics_frames() - mark >= int(pl[2]):
		root.get_texture().get_image().save_png("%s/bird_%s.png" % [out, pl[0]])
		idx += 1
		fresh = true
	return false


func _begin(sc: String, at: Vector2) -> void:
	fresh = false
	mark = -1
	main.start_stage(_index())
	var b = main.boss
	main.debug.god = true
	main.player.reset(at if at != Vector2.ZERO else Vector2(200, -700), false)
	main.player.on_platform = false
	b.hold_attacks = false
	if sc.begins_with("chase") or sc == "win":
		for i in 2:
			b.damage_part(i, 999)
		b.force_attack("chase", main.player.position)
		if sc.begins_with("chase2") or sc == "win":
			b.run = 2
		if sc in ["chase:gather", "chase:shell", "chase2:shell", "chase:stagger", "win"]:   # 미로는 건너뛴다
			b.chase_k = 1.0
			b.back_view = true
			b.at = Vector2(0, b.view_top() + 150.0)
			b.atk.from = b.at
			b.atk.set_phase("gather")
		if sc == "chase:stagger":
			b.atk.struck()
		if sc == "win":
			b.atk.exposed = true
			main.on_strike({"kind": "core", "n": Vector2.DOWN}, 3, b.core.center + Vector2(0, 100), Vector2.UP, "power")
			mark = Engine.get_physics_frames()
		return
	mark = Engine.get_physics_frames()
	match sc:
		"":
			pass
		"cell":
			b.damage_part(0, 999)
		"shoulder":
			b.damage_part(3, 999)
		"open":
			for i in 2:
				b.damage_part(i, 999)
		_:
			b.force_attack(sc, at)
