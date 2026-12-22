extends SceneTree
## 탄 궤적 기록과 이펙트 수명 검증. 그림 자체는 test_player_art.gd 가 본다.
const Fx := preload("res://scripts/fx.gd")
const Shots := preload("res://scripts/projectiles.gd")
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
	if OS.get_cmdline_user_args().has("--packaged"):
		check(not ResourceLoader.exists("res://art/SpaceRage/SpaceRage/Explosions/explosion_1_01.png"), "legacy pack excluded")
		check(not FileAccess.file_exists("res://art/source/combat/combat-source.png"), "source excluded")
		check(not FileAccess.file_exists("res://art/source/combat/homing-round-source.png"), "round source excluded")
		check(not FileAccess.file_exists("res://art/source/effects/impact-source.png"), "effect source excluded")
	print("COMBAT ART checked ", checks, " FAILS ", fails)
	quit(0 if fails == 0 else 1)

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  ", label)
