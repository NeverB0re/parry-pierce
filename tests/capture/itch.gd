extends SceneTree
# itch.io 페이지용 스크린샷 캡처 (창 모드, 자동 종료, 1280x720). 표지(itch/cover.png)는 따로 그린 그림을 쓴다 (v0.105).
# 인자: -- --notutorial --out=<dir>.  영어 화면. 진행·언어 저장은 끈다.
# v0.101: 보스 네 마리의 리메이크된 모습(실제 공격 그대로) + 도트 글꼴로 바뀐 항로도·동력 코어 장착 화면.
const Loc := preload("res://scripts/loc.gd")
var main
var n := 0
var out := ""
var idx := 0
var f := 0                           # 장면 안의 프레임
var ppos := Vector2.ZERO             # 플레이어를 고정할 자리
var warn_seen := -1
# [파일 이름, 장면, 찍을 프레임, 플레이어 자리, 카메라 위치, 줌]
var plan := [
	["01_title", "title", 35, Vector2.ZERO, Vector2.ZERO, 1.0],
	["02_observer_greatsword", "obs_sword", 130, Vector2(380, -1450), Vector2(0, -1780), 0.45],
	["03_fortress_heavy_shell", "fort_gun", 150, Vector2(320, -1250), Vector2(0, -1950), 0.44],
	["04_kraken_purple_snipe", "kraken_snipe", 62, Vector2(260, -1100), Vector2(0, -1620), 0.44],
	["05_satellite_barrier_open", "sat_open", 85, Vector2(300, -1100), Vector2(0, -1550), 0.46],
	["06_carrier_squadrons", "carrier", 150, Vector2(0, -1000), Vector2(0, -1450), 0.45],
	["07_reactor_core_driller", "reactor", 110, Vector2(420, -900), Vector2(0, -1250), 0.45],
	["08_steel_bird", "bird", 95, Vector2(280, -680), Vector2(0, -1120), 0.46],
	["09_route_map", "map", 40, Vector2.ZERO, Vector2.ZERO, 1.0],
	["10_power_cores", "cores", 40, Vector2.ZERO, Vector2.ZERO, 1.0],
]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)


func _setup(scene: String, pl: Array) -> void:
	var p = main.player
	main.title.close()
	main.world.close()
	main.hud.visible = true
	main.debug.god = true                              # 맞아서 장면이 흐트러지지 않게
	ppos = pl[3]
	match scene:
		"title":
			main.start_stage(0)
			main.title.open()
			return
		"obs_sword":
			main.start_stage(0)
			var b = main.boss
			b.awake = true                             # 깨어난 모습 (깨어나는 연출 없이)
			b.wake_k = 1.0
			b.next_t = 999.0
			var sw = b.Greatsword.new()
			b.start_attack(sw)
			sw.aim_at(ppos)
		"fort_gun":
			main.start_stage(1)
			var b = main.boss
			b.next_t = 999.0
			b._pick("big_gun", b.BigGun.new())
		"kraken_snipe":
			main.start_stage(2)
			var b = main.boss
			b.hold_attacks = false
			b.phase = 3
			b.next_t = 999.0
			var none: Array[int] = []
			b._start("purple_snipe", none, ppos, true)
		"sat_open":
			main.start_stage(3)
			var b = main.boss
			b.next_t = 999.0
			b._open()
		"carrier":
			main.start_stage(4)
			var b = main.boss
			b.hold_attacks = false
			b.deployed = true
			b.door_t = 9.0
			b.enter_t = 9.0
			b.set_front(0)
		"reactor":
			main.start_stage(5)
			var b = main.boss
			b.hold_attacks = false
			b.body_y = -1550.0
			b.view_b = -1550.0
			b.next_t = 999.0
			b.start_attack(b.Divide.new())
		"bird":
			main.start_stage(6)
			var b = main.boss
			b.hold_attacks = false
			b.next_t = 999.0
			b.force_attack("feathers", ppos)
		"map", "cores":
			var pr = main.profile
			pr.reset()
			for st_i in main.Stages.LIST.size():
				pr.record_clear(st_i, 64.0 + st_i * 7.5, 130000 + st_i * 4000)
			pr.select_stage(6)
			main.open_world()
			if scene == "cores":
				main.world.open_cores()
			return
	p.reset(ppos, false)


func _process(_d: float) -> bool:
	n += 1
	if n == 2:
		main.tele.enabled = false
		var pr = main.Profile.new()
		pr.persist = false
		main.profile = pr
		main.world.profile = pr
		main.title.profile = pr
		Loc.persist = false
		Loc.lang = "en"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if n < 4:
		return false
	if idx >= plan.size():
		quit()
		return false
	var pl: Array = plan[idx]
	var scene: String = pl[1]
	if f == 0:
		_setup(scene, pl)
	f += 1
	if scene != "title" and scene != "map" and scene != "cores":
		main.player.position = ppos
		main.player.vel = Vector2.ZERO
		main.player.invuln = 999.0
		main.cam.position = pl[4]
		main.cam.zoom = Vector2(pl[5], pl[5])
		main.hud.clear_banner()
	var shoot := f == int(pl[2])
	if scene == "obs_sword":                                # 대검은 물리 틱으로 진행하므로 프레임 대신 경고 자세를 기다린다
		var a = main.boss.atk
		if a != null and a.phase == "warn" and a.t > 0.45 and warn_seen < 0:
			warn_seen = f
		shoot = (warn_seen >= 0 and f == warn_seen) or f >= 400
	if shoot:
		print(pl[0], " bolts=", main.boss.shots.size())
		root.get_texture().get_image().save_png("%s/%s.png" % [out, pl[0]])
		idx += 1
		f = 0
		warn_seen = -1
	return false

