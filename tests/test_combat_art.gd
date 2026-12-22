extends SceneTree
## 탄 궤적 기록과 이펙트 수명 검증. 그림 자체는 test_player_art.gd 가 본다.
const Fx := preload("res://scripts/fx.gd")
const Shots := preload("res://scripts/projectiles.gd")
const DotFx := preload("res://scripts/dot_fx.gd")
var fails := 0
var checks := 0

func _initialize() -> void:
	var shots := Shots.new()
	shots.spawn(Vector2(100, -500), Vector2.RIGHT * 200, 0.01)
	shots.spawn(Vector2(0, -500), Vector2.RIGHT * 200, 4, 0.5, 0, Shots.Kind.HOMING)
	shots.step(0.02, Vector2(0, -1000), Vector2(0, -900))
	check(shots.size() == 1 and shots.wake.size() == 1, "wake compaction after earlier shot expires")
	check(shots.wake[0][0] == Vector2(0, -500), "wake keeps actual spawn position")
	var visited := PackedVector2Array([Vector2(0, -500), shots.pos[0]])
	for frame in 120:
		shots.step(1.0 / 60.0, Vector2(150, -1000), Vector2(0, -900))
		visited.append(shots.pos[0])
	var follows_path := true
	for p in shots.wake[0]:
		if not visited.has(p): follows_path = false
	check(follows_path and shots.wake[0].size() > 2 and shots.wake[0].size() <= Shots.WAKE_POINTS, "bounded wake contains only visited positions")
	shots.spawn(Vector2(500, -500), Vector2.LEFT * 200, 4, 0.5, 0, Shots.Kind.HOMING)
	shots.step(0.05, Vector2(0, -1000), Vector2(0, -900))
	var second_history := shots.wake[1].duplicate()
	shots.reflect_one(0, Vector2(-100, -500))
	check(shots.wake[0] == PackedVector2Array([shots.pos[0]]), "reflection wake resets at current position")
	check(shots.wake[1] == second_history, "reflection preserves other shot history")
	shots.step(0.02, Vector2(0, -1000), Vector2(-100, -500))
	check(shots.wake[0].size() == 2, "reflected shot records new path")
	var kept_history := shots.wake[1].duplicate()
	shots.remove(0)
	check(shots.wake.size() == 1 and shots.wake[0] == kept_history, "wake removal preserves next shot")
	shots.remove(0)
	check(shots.wake.is_empty(), "wake removal")
	shots.spawn(Vector2(0, -500), Vector2.RIGHT * 200, 4, 0.4, 0, Shots.Kind.HOMING)
	shots.reflect_one(0, Vector2(1000, -1000))
	for frame in 30: shots.step(1.0 / 60.0, Vector2.ZERO, Vector2(1000, -1000))
	var wake_length := 0.0
	for j in range(1, shots.wake[0].size()): wake_length += shots.wake[0][j - 1].distance_to(shots.wake[0][j])
	check(wake_length <= Shots.WAKE_LENGTH and shots.wake[0].size() > 1, "fast reflected trail stays short")
	shots.clear()
	shots.spawn(Vector2.ZERO, Vector2.RIGHT, 4)
	check(shots.wake[0].is_empty(), "ordinary shots do not store positions")
	shots.clear()
	check(shots.wake.is_empty(), "wake clear")
	var fx := Fx.new()
	seed(145)
	fx.rays_burst(Vector2.ZERO,18,Color.WHITE,400)
	var next_after_rays := randf()
	seed(145)
	fx.shards_burst(Vector2.ZERO,18,Color.WHITE,400)
	check(randf()==next_after_rays,"shards replacement preserves gameplay RNG stream")
	check(fx.parts.size()==18 and fx.parts[0].get("debris",false) and fx.parts[0]["grav"]>0,"destruction uses falling metal shards")
	fx.clear()
	fx.sprite(Vector2.ZERO, 3, 100, 0.3, true, Color.WHITE, 0.1)
	fx.mark("impact", Vector2.ZERO, 50, 0.2)
	fx.absorb(PackedVector2Array([Vector2(100, 0)]), Vector2.ZERO)
	fx.step(0.05)
	check(float(fx.sprites[0]["life"]) == 0.3, "delayed animation does not tick")
	for i in 20: fx.step(0.05)
	check(fx.sprites.is_empty() and fx.marks.is_empty() and fx.absorbs.is_empty(), "all effects expire")
	fx.free()
	dot_rings()
	if OS.get_cmdline_user_args().has("--packaged"):
		check(not ResourceLoader.exists("res://art/SpaceRage/SpaceRage/Explosions/explosion_1_01.png"), "legacy pack excluded")
		check(not FileAccess.file_exists("res://art/source/combat/combat-source.png"), "source excluded")
		check(not FileAccess.file_exists("res://art/source/combat/homing-round-source.png"), "round source excluded")
		check(not FileAccess.file_exists("res://art/source/effects/impact-source.png"), "effect source excluded")
	print("COMBAT ART checked ", checks, " FAILS ", fails)
	quit(0 if fails == 0 else 1)

## 도트 고리가 고른가: 참 원에서 벗어난 정도, 여덟 방향 대칭, 겹치거나 삐져나온 칸, 계단 폭의 오락가락
func dot_rings() -> void:
	var worst := 0.0
	var uneven := PackedInt32Array()
	for r in range(3, DotFx.BIG + 1):
		var ys := DotFx.curve(r)
		for x in ys.size(): worst = maxf(worst, absf(Vector2(x, ys[x]).length() - r))
		if r > 42: continue                              # 더 큰 원은 대각선 근처에서 1·2칸이 번갈아 나오는 것이 정상이다
		var steps := DotFx.runs(ys)
		var back := 0                                    # 1/8 바퀴에서 대각선으로 가다 계단이 도로 넓어지는 곳
		for i in range(1, steps.size()):
			if steps[i] > steps[i - 1]: back += 1
		if back > (0 if r <= 20 else 1): uneven.append(r)
	check(worst <= 0.56, "ring cells stay on the true circle (worst %.2f)" % worst)
	check(uneven.is_empty(), "ring steps only get narrower toward the diagonal %s" % [uneven])
	var twice := []
	var crooked := []
	var loose := []
	for r in range(3, 81):
		for w in range(1, 6):
			var cells := {}
			var points: PackedVector2Array = DotFx.band(r, w)["fill"]
			for i in range(0, points.size(), 4):
				var a := points[i].min(points[i + 2])
				var b := points[i].max(points[i + 2])
				for y in range(roundi(a.y + 0.5), roundi(b.y + 0.5)):
					for x in range(roundi(a.x + 0.5), roundi(b.x + 0.5)):
						if cells.has(Vector2i(x, y)): twice.append([r, w])
						cells[Vector2i(x, y)] = true
			for c: Vector2i in cells:
				if not (cells.has(Vector2i(-c.x, c.y)) and cells.has(Vector2i(c.y, c.x))): crooked.append([r, w])
				var near := 0
				for y in range(-1, 2):
					for x in range(-1, 2):
						if cells.has(c + Vector2i(x, y)): near += 1
				if near < 3: loose.append([r, w])            # 자기까지 셋: 양옆이 다 이어진 칸
	check(twice.is_empty(), "ring cells are painted once %s" % [twice.slice(0, 5)])
	check(crooked.is_empty(), "rings are the same in all eight directions %s" % [crooked.slice(0, 5)])
	check(loose.is_empty(), "rings have no loose or missing cell %s" % [loose.slice(0, 5)])

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  ", label)
