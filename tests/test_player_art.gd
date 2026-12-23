extends SceneTree
## 기체·탄·효과 도트 그림의 누락·어긋남·규격(docs/ART_PIXEL.md)을 점검한다. 게임 진행을 실행하지 않는다.
const Dots := preload("res://scripts/fx_dots.gd")
const DotFx := preload("res://scripts/dot_fx.gd")
const Palette := preload("res://scripts/dot_palette.gd")
var fails := 0
var checked := 0
var sheet: Image


## 분사 자취는 기체가 어느 쪽으로 움직이며 돌든 노즐에서 시작하고, 몸통 옆이나 앞으로 넘어오지 않는다
func _check_exhaust() -> void:
	var Player: GDScript = load("res://scripts/player.gd")
	var p: Node2D = Player.new()
	var longest := 0.0
	for spin: float in [0.0, 3.0, -9.0, 25.0]:
		for way in 8:
			p.exhaust.clear()
			p.exhaust_vel.clear()
			p.position = Vector2.ZERO
			p.vel = Vector2.from_angle(TAU * way / 8.0) * 700.0
			for tick in 90:
				p.facing = wrapf(p.facing + spin / 60.0, -PI, PI)
				p.position += p.vel / 60.0
				p._vent(1.0 / 60.0)
				var back := Vector2.from_angle(p.facing + PI)
				var path: PackedVector2Array = p.exhaust_path()
				var length := 0.0
				for i in range(1, path.size()):
					length += path[i].distance_to(path[i - 1])
				longest = maxf(longest, length)
				if not path[0].is_equal_approx(back * p.NOZZLE_BACK): _check(false, "exhaust starts at the nozzle")
				for at in path:
					if at.dot(back) < p.NOZZLE_BACK * 0.79: _check(false, "exhaust stays behind the tail")
	_check(longest > p.EXHAUST_LEN * 0.9 and longest <= p.EXHAUST_LEN + 0.1, "exhaust length: %.1f" % longest)
	p.free()


func _initialize() -> void:
	# 전투 도트 판은 화면 버퍼의 투명도를 8비트로 써야 한다. 끄면 2비트가 되어 옅은 예고 구역이 사라진다 (dot_layer.gd)
	_check(ProjectSettings.get_setting("rendering/viewport/transparent_background", false) == true, "8-bit alpha buffer")
	sheet = Dots.SHEET.get_image()
	if sheet.is_compressed(): sheet.decompress()
	var allowed := {}
	for ramp: Array in (Palette as Script).get_script_constant_map().values().filter(func(v: Variant) -> bool: return v is Array):
		for c: Color in ramp: allowed[c.to_rgba32()] = true
	allowed[Color.WHITE.to_rgba32()] = true                                    # 실루엣(MASK)은 흰색에 색을 입혀 쓴다
	var off_palette := 0
	var soft := 0
	for y in sheet.get_height():
		for x in sheet.get_width():
			var c := sheet.get_pixel(x, y)
			if c.a == 0.0: continue
			if c.a < 1.0: soft += 1
			elif not allowed.has(c.to_rgba32()): off_palette += 1
	_check(soft == 0, "no half-transparent dots: %d" % soft)
	_check(off_palette == 0, "shared palette only: %d" % off_palette)
	for set: Array in [Dots.SHIP, Dots.MASK, Dots.EDGE]: _check(set.size() == Dots.TURNS, "one frame per turn")
	for i in Dots.TURNS:
		var ship := _cells(Dots.SHIP[i])
		_check(ship.size() > 150, "ship not empty %d" % i)
		_check(_same(ship, _cells(Dots.MASK[i])), "mask matches ship %d" % i)
		for c: Vector2i in _cells(Dots.EDGE[i]):
			if ship.has(c): _check(false, "outline stays outside %d" % i)
		for severe in 2:
			var crack := _cells(Dots.CRACK[severe][i])
			_check(not crack.is_empty(), "crack not empty")
			for c: Vector2i in crack:
				if not ship.has(c): _check(false, "crack clips to hull %d" % i)
	# 가운데가 어긋나지 않는다: 위를 볼 때 좌우 대칭이고, 네 방향 그림은 서로 90도 돌린 자리에 온다
	var up := _cells(Dots.SHIP[0])
	_check(up.keys().all(func(c: Vector2i) -> bool: return up.has(Vector2i(-c.x, c.y))), "ship symmetric about its center")
	for q in range(1, 4):
		var turned := _cells(Dots.SHIP[q * Dots.TURNS / 4])
		var box := _bounds(turned)
		var want := _bounds(up)
		for k in q: want = [Vector2i(-want[1].y, want[0].x), Vector2i(-want[0].y, want[1].x)]
		_check(Vector2(box[0] - want[0]).length() <= 1.5 and Vector2(box[1] - want[1]).length() <= 1.5, "quarter turn %d keeps center" % q)
	for step in Dots.FLAME.size():
		_check(Dots.FLAME[step].size() == Dots.TURNS and (step == 0 or Dots.FLAME_LEN[step] > Dots.FLAME_LEN[step - 1]), "thrust tiers")
	# 불꽃은 어느 각도에서든 꽁무니(가운데에서 11도트 뒤)에서 시작해 뒤로만 뻗는다
	for tier: Array in Dots.FLAME + Dots.RETRO:
		_check(tier.size() == Dots.TURNS, "one flame per turn")
		for i in Dots.TURNS:
			var back := Vector2.DOWN.rotated(TAU * i / Dots.TURNS)
			var near := INF
			var side := 0.0
			var cells := _cells(tier[i])
			for c: Vector2i in cells:
				near = minf(near, Vector2(c).dot(back))
				side += Vector2(c).dot(back.orthogonal())
			_check(near > 9.0 and near < 12.5, "flame starts at the tail %d: %.1f" % [i, near])
			_check(absf(side / maxf(1.0, cells.size())) < 1.2, "flame centered on the tail %d" % i)
	_check_exhaust()
	# 탄은 가운데가 원점에 오고, 되돌린 탄은 색만 다르고 모양이 같다
	for name: String in Dots.ONE:
		if name.begins_with("warning"): continue
		var cells := _cells(Dots.ONE[name])
		_check(cells.keys().all(func(c: Vector2i) -> bool: return cells.has(Vector2i(-c.x, c.y)) and cells.has(Vector2i(c.x, -c.y))), name + " symmetric about its center")
		var mine := name.trim_suffix("_core") + "_mine" + ("_core" if name.ends_with("_core") else "")
		if Dots.ONE.has(mine): _check(_same(cells, _cells(Dots.ONE[mine])), name + " keeps its shape when reflected")
	var sizes := ["small", "bolt", "shell"].map(func(n: String) -> int: return Dots.ONE[n][2])
	_check(sizes[1] > sizes[0] and sizes[2] > sizes[1], "visible size hierarchy")
	for name: String in Dots.SEQ:
		for f: Array in Dots.SEQ[name]: _check(not _cells(f).is_empty(), name + " frame not empty")
	if OS.get_cmdline_user_args().has("--packaged"):
		_check(ProjectSettings.get_setting("application/config/name", "") == "Parry Pierce (prototype)", "package save name")
		var scene: PackedScene = load("res://main.tscn")
		var game := scene.instantiate()
		_check(game != null, "package main scene compiles")
		game.free()
		_check(not FileAccess.file_exists("res://tools/art/pixel/fx.js"), "tool excluded")
		_check(not FileAccess.file_exists("res://docs/RULES.md"), "docs excluded")
	print("PLAYER ART checked ", checked, " FAILS ", fails)
	quit(0 if fails == 0 else 1)


## 그림의 찍힌 칸들 (원점 기준)
func _cells(f: Array) -> Dictionary:
	var out := {}
	for y in f[3]:
		for x in f[2]:
			if sheet.get_pixel(f[0] + x, f[1] + y).a > 0.0: out[Vector2i(f[4] + x, f[5] + y)] = true
	return out


func _same(a: Dictionary, b: Dictionary) -> bool:
	return a.size() == b.size() and a.keys().all(func(c: Vector2i) -> bool: return b.has(c))


func _bounds(cells: Dictionary) -> Array:
	var lo := Vector2i(999, 999)
	var hi := -lo
	for c: Vector2i in cells:
		lo = lo.min(c)
		hi = hi.max(c)
	return [lo, hi]


func _check(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		fails += 1
		if fails < 8:
			print("FAIL ", label)
