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
	_shoulders()
	_charge()
	_mirror()
	_cross()
	_aimed()
	_double()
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


## 어깨 포대: 노릴 수 있지만 꼭 부술 필요는 없다. 부서진 쪽에서는 저격도 미사일도 나오지 않는다
func _shoulders() -> void:
	_start()
	var b = main.boss
	_check(b.part_count() == 4 and b.part_targetable(2) and b.part_targetable(3), "both shoulder batteries are targets")
	for i in [2, 3]:
		_check(int(b.strike_hit(b.part_pos(i), 40.0).get("idx", -1)) == i, "a strike on battery %d hits it" % i)
	b.damage_part(2, 999)
	b.damage_part(3, 999)
	for i in 30:
		_tick()
	_check(b.phase == 1 and b.live_shoulders().is_empty(), "batteries alone do not open the chest")
	for i in 40:
		b.last_mid = ""
		_check_quiet(not b._pick_mid(false, i % 2 == 0) in ["snipe", "missile"], "no snipe or missile without batteries")
	_start()
	b = main.boss
	b.damage_part(0, 999)
	b.damage_part(1, 999)
	for i in 200:
		main.player.invuln = 999.0
		_tick()
	_check(b.phase == 3 and b.live_shoulders().size() == 2, "cells open the chest with both batteries alive")
	var hp: float = b.core.armor_hp
	b.damage_part(2, 999)
	for i in 20:
		main.player.invuln = 999.0
		b.next_t = 999.0
		_tick()
	_check(b.phase == 3 and is_equal_approx(b.core.armor_hp, hp) and b.live_shoulders().size() == 1, "breaking a battery later changes nothing else")
	for k in ["snipe", "missile"]:
		b.shots.clear()
		b.force_attack(k, main.player.position)
		var wrong := 0
		for i in 200:
			main.player.invuln = 999.0
			b.next_t = 999.0
			var had: int = b.shots.size()
			_tick()
			for j in range(had, b.shots.size()):
				if b.shots.pos[j].distance_to(b.part_pos(2)) < 90.0:
					wrong += 1
		_check(wrong == 0, "%s never leaves the broken battery (%d)" % [k, wrong])


## 달아오른 불빛은 발사 순간까지 이어진다: 쏘기 직전이 가장 밝고, 쏘지 않은 채 꺼지지 않는다
func _charge() -> void:
	for k in ["volley", "rotary", "gust", "snipe", "missile", "cross", "cut"]:
		_start()
		var b = main.boss
		b.next_t = 999.0
		b.force_attack(k, main.player.position)
		var was: Array = b.glow.duplicate()
		var shots := 0
		var dim := 1.0
		var lost := 0
		for i in 600:
			main.player.invuln = 999.0
			b.next_t = 999.0
			_tick()
			for c in b.glow.size():
				if b.flash[c] > 0.95:
					shots += 1
					dim = minf(dim, was[c])
				elif was[c] - b.glow[c] > 0.25:
					lost += 1
			was = b.glow.duplicate()
			if b.atk == null:
				break
		_check(shots > 0 and dim >= 0.75, "%s: every shot leaves at full charge (%d shots, dimmest %.2f)" % [k, shots, dim])
		_check(lost == 0, "%s: no charge goes out without a shot (%d)" % [k, lost])


## 무늬를 그리는 잔탄은 거울처럼 양쪽에서 나온다
func _mirror() -> void:
	for k in ["volley", "rotary", "missile", "gust"]:
		_start()
		var b = main.boss
		b.next_t = 999.0
		b.force_attack(k, main.player.position)
		var odd := 0
		var total := 0
		for i in 420:
			main.player.invuln = 999.0
			b.next_t = 999.0
			var had: int = b.shots.size()
			b.shots.clear()
			_tick()
			var l: Array[Vector2] = []
			for j in b.shots.size():
				if b.shots.kind[j] == b.Projectiles.Kind.SMALL:
					l.append(b.shots.vel[j])
			total += l.size()
			for v in l:
				var twin := false
				for w in l:
					if absf(v.x + w.x) < 2.0 and absf(v.y - w.y) < 2.0:
						twin = true
						break
				if not twin:
					odd += 1
		_check(total > 20 and odd == 0, "%s: small shots come in mirrored pairs (%d of %d alone)" % [k, odd, total])


## 교차 베기: 겹치는 자리에서 한 번 회피하면 두 줄기를 다 지난다. 가만히 있으면 맞는다
func _cross() -> void:
	for y in [-520.0, -640.0, -760.0]:
		_check(_cross_run(y, false) > 0, "crossing beams hit a ship that stays (y %.0f)" % y)
		_check(_cross_run(y, true) == 0, "one dash at the crossing clears both beams (y %.0f)" % y)


func _cross_run(y: float, dash: bool) -> int:
	_start()
	var b = main.boss
	var p = main.player
	b.next_t = 999.0
	b.force_attack("cross", p.position)
	var a = b.atk
	var before: int = main.lives
	var gone := false
	for i in 260:
		b.next_t = 999.0
		b.shots.clear()
		if not gone:
			p.vel = Vector2.ZERO
			p.position = Vector2(b.at.x, y)
			main.aim_test = Vector2(300, 0)
			var m: Vector2 = a.meet()
			if dash and m.is_finite() and (m.y - y) * cos(a.th) < 85.0:
				gone = true
				p.press_dash()
				p.release_dash()
		_tick()
		if main.lives < before:
			return before - main.lives
		if b.atk != a:
			break
	if dash:
		_check(gone and a.dodged, "the dash counts as passing both beams (y %.0f)" % y)
	return 0


## 조준 보라 빔: 겨눈 방향이 굳은 뒤에는 따라오지 않아, 비켜서면 맞지 않는다
func _aimed() -> void:
	_start()
	var b = main.boss
	var p = main.player
	b.next_t = 999.0
	b.force_attack("cut", p.position)
	var a = b.atk
	var hurt := 0
	var fired := 0
	var was := ""
	for i in 420:
		b.next_t = 999.0
		p.vel = Vector2.ZERO
		if a.phase == "track":
			p.position = Vector2(300, -700)
		elif a.phase == "lock":
			p.position = Vector2(-260, -700)
		if a.phase == "fire" and was != "fire":
			fired += 1
			_check(a.beam_hit(Vector2(300, -700), 10.0) != Vector2.ZERO, "the beam goes where it was aimed")
		was = a.phase
		p.invuln = 999.0
		if a.phase == "fire" and a.beam_hit(p.position, 24.0) != Vector2.ZERO:
			hurt += 1
		_tick()
		if b.atk != a:
			break
	_check(fired == 3 and hurt == 0, "aimed beam fires three times and misses a ship that moved (%d, %d)" % [fired, hurt])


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


## 추격의 광선 방: 한 방에서 두 번 이어 지나간다. 벽에 붙어 있어도, 어디에 서 있어도 두 번 다 피해야 한다
func _double() -> void:
	for run in [1, 2]:
		for side in [-1.0, 0.0, 1.0]:
			_to_maze(run)
			var b = main.boss
			var p = main.player
			var a = b.atk
			var hits: Array[float] = []
			var dirs: Array[float] = []
			var on := false
			var time := 0.0
			while a.phase == "maze" and time < 30.0:
				time += DT
				p.invuln = 999.0
				p.vel = Vector2.ZERO
				if a.beam_t >= 0.0 and a.beam_i < a.rooms.size():
					var g: Vector2 = a.gap_at(a.rooms[a.beam_i] + a.ROOM_TIME * 0.5)
					p.position.x = g.x + side * (a.ROOM_HALF + a.FORGIVE)
					_check_quiet(a.leg == 0 or a.wall_hit(Vector2(g.x, p.position.y), 24.0) == Vector2.ZERO, "the room stays open for both passes")
				var hit: bool = a.beam_hit(p.position, 20.0) != Vector2.ZERO
				if hit and not on:
					hits.append(time)
					dirs.append(signf(a.beam_to - a.beam_from))
				on = hit
				_tick()
				a.dodged = false
			var want: int = a.rooms.size() * 2
			# 벽에 붙으면 광선이 거기서 돌아서므로 두 번째는 곧바로 이어 닿는다
			_check(hits.size() >= (want if side == 0.0 else a.rooms.size()), "run %d side %d: both passes reach the ship (%d of %d)" % [run, int(side), hits.size(), want])
			if side == 0.0:
				for i in range(1, hits.size(), 2):
					_check(dirs[i] == -dirs[i - 1], "run %d: the second pass comes back" % run)
					_check(hits[i] - hits[i - 1] > p.FLIP_COOLDOWN + 0.3, "run %d: time to flip again (%.2f s)" % [run, hits[i] - hits[i - 1]])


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
			if a.sweeping() and absf(d) < 110.0 and absf(d) > 0.0 and signf(d) != signf(a.beam_to - a.beam_from) and not p.flipping:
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
