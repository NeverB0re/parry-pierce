extends SceneTree
# 모함 캡처 (창 모드, 자동 종료): 앞에 나온 편대 셋 → 편대 패턴 아홉(편대마다 셋) → 대형 포탄 → 주포 →
# 두 갈래 결판(충돌·달아남) → 모함이 기우는 단계 → 편대장 셋의 결승 → 최후의 발악.
# 인자: --fixed-fps 60 ... -- --notutorial --out=<dir> [--en] [--only=이름,이름]. 진행 저장·플레이 기록은 끈다
# --fixed-fps 60 을 꼭 준다: 숨은 창은 실제 프레임 간격이 들쭉날쭉해 같은 프레임 수라도 다른 순간이 찍힌다
var main
var n := 0
var out := ""
# [이름, 장면, 찍을 프레임]
var plan := [
	["front_gun", "idle", 60],
	["front_rush", "front:1", 60],
	["front_veil", "front:2", 60],
	["gun_fan", "gun:fan", 70],
	["gun_stream", "gun:stream", 90],
	["gun_snipe", "gun:snipe", 110],
	["rush_line", "rush:line", 55],
	["rush_chain", "rush:chain", 75],
	["rush_lance", "rush:lance", 55],
	["veil_net_form", "veil:net", 55],
	["veil_net", "veil:net", 160],
	["veil_cross", "veil:cross", 75],
	["veil_pulse", "veil:pulse", 110],
	["shell", "shell", 100],
	["cannon_aim", "cannon", 80],
	["cannon_fire", "cannon", 150],
	["crash_1", "crash", 14],
	["crash_2", "crash", 32],
	["crash_3", "crash", 75],
	["flee_1", "flee", 12],
	["flee_2", "flee", 90],
	["tilt_2", "tilt2", 200],
	["finale_in", "finale", 150],
	["finale_snipe", "finale", 215],
	["finale_rush", "finale", 370],
	["finale_pulse", "finale", 560],
	["split_crack", "final", 50],
	["split_open", "final", 120],
	["final", "final", 280],
]
var idx := 0
var local := 0
const PPOS := Vector2(150, -1450)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--only="):                     # 이 장면만 (쉼표로 나눈 이름). 여럿을 나눠 함께 돌릴 때
			var only := a.trim_prefix("--only=").split(",")
			plan = plan.filter(func(q): return only.has(q[0]))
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
		if OS.get_cmdline_user_args().has("--en"):          # itch 데브로그용 영어 화면 (언어 저장은 끈다)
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
	if local == 0:
		main.start_stage(4)
		b = main.boss
		main.debug.god = true
		b.next_t = 999.0
		p.reset(PPOS, false)
		for k in 120:                                  # 첫 편대가 격납고에서 나와 앞자리를 잡을 시간
			b.hold_attacks = false
			b.next_t = 999.0
			b.step(1.0 / 60.0, PPOS)
		b.shots.clear()
		var sc: String = pl[1]
		if sc.contains(":"):
			var kd: String = sc.get_slice(":", 0)
			var md: String = sc.get_slice(":", 1)
			b.set_front({"gun": 0, "rush": 1, "veil": 2}.get(kd, int(md)))
			for k in 90:
				b.next_t = 999.0
				b.step(1.0 / 60.0, PPOS)
			match kd:
				"gun":
					b.start_attack(b.SquadGun.new(0, md))
				"rush":
					b.start_attack(b.SquadRush.new(1, md))
				"veil":
					b.start_attack(b.SquadVeil.new(2, md))
		match sc:
			"shell":
				b.start_attack(b.CarrierShell.new())
			"cannon":
				b.start_attack(b.CarrierCannon.new())
			"crash":
				b.damage_part(0, 999)
			"flee":
				b.damage_part(1, 999)
				b.damage_part(2, 999)
			"tilt2":
				_win(b, 2)
			"finale", "final":
				_win(b, 3)
				if sc == "final":
					for i in 3:
						b.damage_part(i * 3, 999)
	local += 1
	p.invuln = 999.0
	p.vel = Vector2.ZERO
	p.position = PPOS
	if not (pl[1] in ["final", "finale"]) and b.atk == null:
		b.next_t = 999.0
	main.hud.clear_banner()
	if local == int(pl[2]):
		root.get_texture().get_image().save_png("%s/carrier_%s.png" % [out, pl[0]])
		idx += 1
		local = 0
	return false


# 편대 n 개를 결판낸다 (충돌 → 달아남 → 충돌)
func _win(b, cnt: int) -> void:
	for c in cnt:
		var f: int = b.front
		b.damage_part(f * 3, 999) if c != 1 else [b.damage_part(f * 3 + 1, 999), b.damage_part(f * 3 + 2, 999)]
		for k in 200:
			b.next_t = 999.0
			b.step(1.0 / 60.0, PPOS)
	b.next_t = 0.1 if cnt == 3 else 999.0
