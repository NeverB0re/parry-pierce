extends SceneTree
# 마지막 보스(용암 흡열 발전소) 캡처 (창 모드, 자동 종료): 높은 자리 → 달아오른 방열판 → 보조탄 → 부채 → 저격 → 양분 → 흡입 굴착 → 용암에 꽂힘 → 노심.
# 인자: -- --notutorial --out=<dir> [--en] [--only=이름]. 진행 저장·플레이 기록은 끈다
var main
var n := 0
var out := ""
var only := ""
# [이름, 장면, 찍을 물리 프레임, 플레이어 자리 (몸 아랫면에서 본 높이면 y > 0)]
var plan := [
	["idle", "", 60, Vector2(500, 700)],
	["hot", "hot", 130, Vector2(-420, 420)],
	["break", "break", 14, Vector2(-520, 420)],
	["rows", "rows", 150, Vector2(400, 800)],
	["fan", "fan", 95, Vector2(620, 800)],
	["snipe", "snipe", 60, Vector2(-620, 800)],
	["divide_warn", "divide", 55, Vector2(600, 800)],
	["divide", "divide", 210, Vector2(600, 800)],
	["divide_lava", "divide", 128, Vector2(500, 900)],
	["divide_lava_low", "divide", 128, Vector2(500, 1500)],
	["divide_shots", "divide", 195, Vector2(500, 1200)],
	["low_mid", "low_mid", 120, Vector2(500, 500)],
	["low", "low", 120, Vector2(500, 500)],
	["low_deep", "low_deep", 120, Vector2(700, 300)],
	["bore_pull", "bore", 80, Vector2(700, 800)],
	["bore_warn", "bore", 165, Vector2(520, 800)],
	["bore_stab", "bore", 189, Vector2(620, 800)],
	["jam", "jam", 12, Vector2(420, 500)],
	["stab", "stab", 100, Vector2(620, -500)],
	["seize", "seize", 60, Vector2(420, 700)],
	["shell", "seize", 190, Vector2(420, 700)],
	["shell_hit", "crack", 178, Vector2(300, 420)],
	["shell_break", "core", 190, Vector2(300, 420)],
	["core", "core", 290, Vector2(420, 700)],
	["fury_divide", "fury_divide", 330, Vector2(420, 420)],
	["fury_lava", "fury_lava", 235, Vector2(520, 900)],
]
var idx := 0
var local := -1
var from := 0                 # 장면을 시작한 물리 프레임 (화면이 느려도 같은 순간을 찍는다)
var fed := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	if only != "":
		plan = plan.filter(func(x): return x[0] in only.split(","))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)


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
	var b = main.boss
	var p = main.player
	var sc: String = pl[1]
	if local < 0:
		from = Engine.get_physics_frames()
		fed = false
		main.start_stage(5)
		b = main.boss
		main.debug.god = true
		p.reset(Vector2(500, -900), false)
		p.on_platform = false
		b.hold_attacks = false
		b.body_y = -1700.0
		b.hot_t.assign([0.0, 0.0])
		match sc:
			"rows":
				b.start_side(b.Rows.new(7))
			"fan":
				b.start_attack(b.Fan.new(b.PORT_R, b.cannon_origin(b.PORT_R), Vector2(620, -900), false))
			"snipe":
				var s = b.Snipe.new(b.PORT_L, 1)
				b.start_attack(s)
				s.start(Vector2(-620, -900))
			"divide":
				b.start_attack(b.Divide.new())
			"bore", "jam":
				b.body_y = -1100.0
				b.start_attack(b.Bore.new())
				for q in 24:
					b.shots.spawn(Vector2(-1000 + q * 87, -200 - 90 * (q % 5)), Vector2(0, -40), 9.0)
				if sc == "jam":
					b.atk.set_phase("warn")
					b.atk.on_parried({})
			"low_mid":
				b.body_y = -1200.0
			"low":
				b.body_y = -800.0
			"low_deep":
				b.body_y = -520.0
			"stab":
				b.body_y = b.LOW - 5.0
			"seize", "crack", "core", "fury_divide", "fury_lava":
				b.body_y = -900.0
				for i in 4:
					b.damage_part(i, 999)
			"break":
				b.heat.fill(1.0)
				b.damage_part(0, 999)
	local = Engine.get_physics_frames() - from
	if sc in ["crack", "core", "fury_divide", "fury_lava"] and local >= 170 and b.phase == 3 and not fed:
		fed = true
		b.damage_core(999 if sc == "core" else int(b.ARMOR_HP * 0.65))
		if sc == "fury_divide":
			b.start_attack(b.Divide.new())
		elif sc == "fury_lava":
			b.start_side(b.Geyser.new())
	b.next_t = 999.0
	p.invuln = 999.0
	main.residue = 3
	if sc == "bore" and local > 1:              # 흡입은 기체를 실제로 끌고 간다
		p.invuln = 0.0
		if local == 25:
			main.debug.god = true
	else:
		p.vel = Vector2.ZERO
		p.position = pl[3] + (Vector2(0, b.body_y) if pl[3].y > 0.0 else Vector2.ZERO)
	main.hud.clear_banner()
	if local >= int(pl[2]):
		root.get_texture().get_image().save_png("%s/reactor_%s.png" % [out, pl[0]])
		idx += 1
		local = -1
	return false
