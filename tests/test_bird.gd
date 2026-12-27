extends SceneTree
## 강철 새: 단계 전환, 바람, 추격의 조작(좌우 이동·플립·돌진 없음), 미로를 끝까지 빠져나갈 수 있는지, 금탄을 놓쳤을 때, 두 번의 드라이브.
## 추격은 자동 조종이 길 한가운데를 따라가며 실제 입력(마우스·플립·패리)만으로 달린다.

const DT := 1.0 / 60.0
const SEEDS := 8                       # 길은 무작위라 여러 길을 달려 본다

var main
var checks := 0
var fails := 0
var hits: Array[String] = []
var hurts := 0
var paths := {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.tutorial.enabled = false
	main.profile.persist = false
	main.set_physics_process(false)
	await process_frame
	seed(20261227)
	_phases()
	_gust()
	_alive()
	_walls()
	_controls()
	_missed()
	for i in SEEDS:
		_ride(i)
	_check(paths.size() == SEEDS, "every ride flies a different path")
	_clear()
	print("test_bird checks=", checks, " FAILS ", fails)
	quit(1 if fails > 0 else 0)


func _index() -> int:
	for i in main.Stages.LIST.size():
		if main.Stages.LIST[i]["id"] == "bird":
			return i
	return -1


func _start() -> void:
	main.start_stage(_index())
	main.player.reset(Vector2(300, -700), false)
	main.player.on_platform = false
	main.aim_test = Vector2.ZERO


func _tick() -> void:
	main._physics_process(DT)


func _phases() -> void:
	_start()
	var b = main.boss
	main.player.invuln = 999.0
	_check(b.phase == 1 and b.strike_hit(b.core.center, 30.0).is_empty(), "chest cannot be hit in phase 1")
	b.damage_part(0, 999)
	_check(b.phase == 1 and not b.damage_core(50) and b.core.armor_hp == b.core.armor_max, "one cell is not enough")
	b.damage_part(1, 999)
	for i in 200:
		_tick()
	_check(b.phase == 3 and not b.core_sealed(), "both cells open the chest core (phase %d)" % b.phase)
	var hp: float = b.core.armor_hp
	b.damage_core(30)
	_check(not b.dead and b.core.armor_hp < hp and b.run == 0, "chest core takes accumulated damage")
	b.damage_core(999)
	_check(b.run == 1 and b.atk != null and b.atk.kind == "bird_chase" and not b.dead, "a spent chest core starts the chase")
	_check(b.core_sealed(), "back target is closed while fleeing")
	for i in 300:
		_tick()
	_check(b.back_view and b.atk.phase == "maze", "chase reaches the maze (%s)" % b.atk.phase)
	_check(absf(main.player.position.y - b.chase_y()) < 20.0, "ship runs on the rail (%.0f)" % main.player.position.y)


func _gust() -> void:
	_start()
	var b = main.boss
	var p = main.player
	b.next_t = 999.0
	b.force_attack("gust", p.position)
	var most := 0.0
	for i in 420:
		p.invuln = 999.0
		b.next_t = 999.0
		_tick()
		most = maxf(most, b.wind.length())
		_check_quiet(b.wind.y <= 0.0, "wind never pushes toward the lava")
	_check(most > 20.0, "gust pushes the ship (%.0f)" % most)
	_check(b.wind == Vector2.ZERO, "wind stops after the gust")
	print("  gust strongest %.0f px/s" % most)


func _controls() -> void:
	_to_maze()
	var b = main.boss
	var p = main.player
	p.invuln = 999.0
	main.aim_test = Vector2(400, -300)
	for i in 20:
		p.invuln = 999.0
		_tick()
	_check(p.vel.x > 500.0 and absf(p.vel.y) < 60.0, "mouse moves the ship sideways only (%s)" % p.vel)
	p.invuln = 0.0
	p.press_dash()
	_tick()
	_check(p.flipping and p.dash_kind == "dash" and p.vel.x > 0.0 and absf(p.vel.y) < 1.0, "dash button flips toward the mouse")
	_check(p.is_immune(), "flip is invulnerable")
	for i in 60:
		p.invuln = 999.0
		_tick()
	_check(not p.flipping, "flip ends")
	for i in 60:                                  # 누르고 있어도 차지 돌진은 없다
		p.invuln = 999.0
		_tick()
	p.release_dash()
	_tick()
	_check(p.dash_kind != "charge" and p.dash_t <= 0.0, "no charged dash in the chase")
	_check(b.run == 1, "still the first run")


func _to_maze(run := 1) -> void:
	_start()
	var b = main.boss
	for i in 2:
		b.damage_part(i, 999)
	b.force_attack("chase", main.player.position)
	b.run = run
	for i in 600:
		main.player.invuln = 999.0
		_tick()
		if b.atk.phase == "maze":
			break
	main.player.invuln = 0.0
	main.lives = 3


## 금탄을 그냥 피하면: 벌 없이 같은 구간을 다시 달린다
func _missed() -> void:
	_to_maze()
	var b = main.boss
	var again := false
	for i in 60 * 40:
		main.player.invuln = 999.0
		main.player.position.x = 1000.0
		_tick()
		if b.atk.again and b.atk.phase == "maze":
			again = true
			break
	_check(again and b.run == 1 and main.lives == 3, "a missed gold shell repeats the run without a penalty")


## 자동 조종으로 두 구간을 달린다: 맞지 않고 끝까지 가고, 금탄을 패리해 드라이브로 등을 친다
func _ride(n: int) -> void:
	seed(9001 + n)                          # 실패한 길을 그대로 다시 달릴 수 있게
	_to_maze()
	paths[str(main.boss.atk.knots)] = n
	hurts = 0
	var b = main.boss
	var p = main.player
	var lives: int = main.lives
	var time := 0.0
	var run2 := 0.0
	var where := ""
	var aimed := 0
	var held := false
	while time < 70.0 and not b.dead:
		time += DT
		_pilot(b, p)
		if p.aim_phase:
			aimed += 1
			if aimed > 6:
				main._parry_input(false)
				held = false
		else:
			aimed = 0
			if b.atk != null and b.atk.kind == "bird_chase" and b.atk.phase == "shell":
				var s: int = b.atk._shell()
				if s >= 0:
					_check_quiet(b.shots.size() == 1 and b.shots.radius(s) >= 70.0, "one giant shell with no escort (%d shots)" % b.shots.size())
				if s >= 0 and b.shots.pos[s].distance_to(p.position) < 150.0 and not held:
					main._parry_input(true)
					held = true
			elif held:
				main._parry_input(false)
				held = false
		_tick()
		if main.lives < lives:
			where += " %s/%d@%.1f" % [b.atk.phase if b.atk != null else "-", b.run, time]
			lives = main.lives
			main.lives = 3
			lives = 3
			hurts += 1
		if b.run == 2 and run2 == 0.0:
			run2 = time
	print("  ride %d: run2 at %.1f, end %.1f, hits%s" % [n, run2, time, where if where != "" else " none"])
	_check(run2 > 0.0, "ride %d: first drive breaks the last cell" % n)
	_check(b.dead, "ride %d: second drive pierces the core" % n)
	_check(hurts == 0, "ride %d: the path can be flown clean (%d hits)" % [n, hurts])


func _pilot(b, p) -> void:
	var to := Vector2(0, -300)
	if p.aim_phase:
		to = b.core.center - p.position
	elif b.atk != null and b.atk.kind == "bird_chase":
		var a = b.atk
		var x: float = a.path_x(p.position)
		if a.phase == "maze" and a.beam_t >= 0.0:
			var d: float = a.beam_x - p.position.x
			if a.beam_t >= a.BEAM_WARN and absf(d) < 110.0 and absf(d) > 0.0 and signf(d) != signf(a.beam_to - a.beam_from) and not p.flipping:
				to = Vector2(signf(d) * 300.0, -100)
				main.aim_test = to
				p.press_dash()
				p.release_dash()
				return
		if a.phase in ["gather", "shell"] and a.clock > a.length + a.travel() + 0.2:
			x = 0.0
		to = Vector2(clampf(x - p.position.x, -300, 300), -300)
	main.aim_test = to


## 이긴 뒤: 코어 보상이 없는 보스도 결과 화면까지 간다
func _clear() -> void:
	var b = main.boss
	_check(b.dead, "boss is dead before the clear check")
	for i in 60 * 12:
		_tick()
	_check(main.profile.is_cleared(_index()), "clear is recorded")


## 보스는 멈춘 그림이 아니다: 몸이 돌아다니고 기울며 날개가 여러 자세를 오간다
func _alive() -> void:
	_start()
	var b = main.boss
	var box := Rect2(b.at, Vector2.ZERO)
	var poses := {}
	var tilts := {}
	for i in 600:
		main.player.invuln = 999.0
		main.player.position = Vector2(500.0 if i < 300 else -500.0, -600.0)
		b.next_t = 999.0
		_tick()
		box = box.expand(b.at)
		poses[b.pose_frame(1)] = true
		tilts[b.tilt_i] = true
	_check(box.size.x > 150.0 and box.size.y > 60.0, "body roams (%s)" % box.size)
	_check(poses.size() >= 8, "wings flap through many poses (%d)" % poses.size())
	print("  alive: roam %s, poses %d, tilts %d" % [box.size, poses.size(), tilts.size()])


## 불타는 항적: 길을 벗어나면 패리 중이어도 실드를 잃고 길 쪽으로 밀린다. 탄이 아니라 지형이다
func _walls() -> void:
	for guard in [false, true]:
		_to_maze()
		var b = main.boss
		var p = main.player
		for i in 600:
			p.invuln = 999.0
			main.aim_test = Vector2(clampf(b.atk.path_x(p.position) - p.position.x, -300, 300), -300)
			_tick()
			if b.atk.clock > b.atk.travel() + 1.0:
				break
		_check(b.shots.size() == 0, "maze walls are not bullets (%d)" % b.shots.size())
		var mid: float = b.atk.path_x(p.position)
		p.position.x = mid + 420.0
		p.invuln = 0.0
		main.lives = 3
		if guard:
			main._parry_input(true)
		_tick()
		_check(main.lives == 2, "leaving the path costs a shield (parrying %s, lives %d)" % [guard, main.lives])
		_check(p.vel.x < 0.0, "the wall throws the ship back toward the path (%.0f)" % p.vel.x)
		if guard:
			main._parry_input(false)


var quiet := {}
func _check_quiet(ok: bool, what: String) -> void:
	if not ok and not quiet.has(what):
		quiet[what] = true
		_check(false, what)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  ", what)
