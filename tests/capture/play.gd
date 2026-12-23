extends SceneTree
# 실제 전투 카메라 그대로 찍는 캡처 (창 모드, 자동 종료). 화면 크기는 --resolution 으로 준다
# 인자: -- --notutorial --notitle --out=<dir> --shots=core,hit,sync,clash,parry,combo,lost,dense,wall,aim,drive,volley,jam,boss0..boss5
var main
var n := 0
var out := ""
var shots: Array = ["core", "hit"]
var idx := 0
var local := 0
var at := Vector2.ZERO
# 장면: [스테이지, 기체 자리, 찍을 프레임들]
var plan := {
	"core": [1, Vector2(250, -1050), [46, 56, 66, 76, 90, 104, 118, 126, 132, 140]],
	"hit": [1, Vector2(120, -1200), [21, 23, 27, 33, 41, 53]],
	"sync": [1, Vector2(120, -1200), [21, 23, 27, 33, 41, 53]],
	"clash": [0, Vector2(300, -1500), [21, 23, 27, 33, 41, 53]],
	"parry": [1, Vector2(420, -1000), [21, 23, 27, 33, 41, 53]],
	"combo": [1, Vector2(420, -1000), [24, 40, 150]],
	"lost": [1, Vector2(420, -1000), [24, 36, 48]],
	"dense": [1, Vector2(300, -900), [200, 420, 640]],
	"heart": [0, Vector2(300, -1300), [60, 66, 72, 78]],
	"aim": [0, Vector2(420, -1000), [30]], "drive": [0, Vector2(420, -1000), [30]],
	"volley": [1, Vector2(120, -1000), [70]], "jam": [1, Vector2(120, -1000), [70, 73, 78, 86]],
	"near": [0, Vector2(0, -1000), [105, 108, 110, 112, 114, 116, 118, 120]],   # 가까운 저격: 포구에서 튀어나오는 순간
	"wall": [0, Vector2(1140, -400), [90]],
	"boss0": [0, Vector2(300, -1300), [90]], "boss1": [1, Vector2(300, -1100), [90]],
	"boss2": [2, Vector2(300, -1300), [90]], "boss3": [3, Vector2(300, -1300), [90]],
	"boss4": [4, Vector2(300, -1300), [90]], "boss5": [5, Vector2(300, -1300), [90]],
}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--shots="):
			shots = Array(a.trim_prefix("--shots=").split(","))
	seed(7)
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
		main.debug.god = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if paused:                               # 다른 창을 눌러 포커스를 잃어도 멈추지 않는다
		main.menu.resume()
	if n < 4:
		return false
	if idx >= shots.size():
		quit()
		return false
	var shot: String = shots[idx]
	var p = main.player
	if local == 0:
		main.start_stage(plan[shot][0])
		at = plan[shot][1]
		p.reset(at, false)
		main.cam.position = at + Vector2(0, -80)
		main.cam.zoom = Vector2.ONE * main.CAM_ZOOM
		if shot == "core":
			main.boss.start_side(main.boss.BigGun.new())
	local += 1
	if shot != "dense":
		main.boss.next_t = 999.0
	p.invuln = 999.0
	p.vel = Vector2.ZERO
	p.position = at
	var hit_at: Vector2 = main.boss.target_pos(at) if shot != "parry" else at + Vector2(-60, -60)
	var dir: Vector2 = (hit_at - at).normalized()
	if shot == "heart" and local == 10:
		main.boss.phase = 2
		main.boss.core.broken = true
	if shot == "aim":                        # 다 찬 차지의 사거리 선
		p.aim = dir
		p.charging = true
		p.charge_t = p.charge_need()
	elif shot == "drive":                    # 일반 패리의 조준선
		p.aim = dir
		p.aim_phase = true
		p.aim_perfect = false
		p.aim_left = 0.5
	if local == 20 and shot == "near":
		at = main.boss.cannon_origin(0) + Vector2(140, 330)
		var near = main.boss.Snipe.new(0)
		main.boss.start_attack(near)
		near.start(at)
	if local == 20 and shot in ["volley", "jam"]:
		var b = main.boss
		var s = b.Snipe.new(b.sniper_muzzles()[0], 3)
		b.start_attack(s)
		s.start(at)
	if local == 72 and shot == "jam":
		p.perfect_dash = true
		main.on_strike({"kind": "part", "idx": 0, "n": Vector2.UP}, 1, main.boss.part_pos(0), Vector2.UP, "power")
		p.perfect_dash = false
	if local == 20:
		match shot:
			"hit", "sync":
				main._blow(main.Hit.MAX, hit_at, dir)
				main._perfect_impact(hit_at, dir, shot == "sync")
			"clash":
				main._blow(main.Hit.HEAVY, hit_at, dir)
				if main.has_method("_clash_fx"): main._clash_fx(hit_at, dir)
			"parry":
				main._parry_feedback(at, true, {"pos": hit_at, "id": "bolt"})
			"combo", "lost":
				for k in 29:
					main.combo += 1
				main.score = 50850
				main._combo_up("parry_perfect")
				if shot == "lost":
					main._combo_break("hurt")
	if local in plan[shot][2]:
		root.get_texture().get_image().save_png("%s/%s_%03d.png" % [out, shot, local])
	if local >= plan[shot][2].back():
		idx += 1
		local = 0
	return false
