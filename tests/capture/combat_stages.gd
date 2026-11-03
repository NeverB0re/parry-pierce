extends "res://tests/capture/player_in_game.gd"
## 실제 보스·탄·FX 렌더. 비교를 위해 정지한 연출이며 자연 플레이 기록은 아니다.
func _setup(scene: String) -> void:
	if scene != "combat":
		quit()
		return
	var stage := 5 if OS.get_cmdline_user_args().has("--reactor") else 4
	main.start_stage(stage)
	main.world.close()
	main.player.reset(Vector2(320, -1450), false)
	main.player.aim = Vector2.UP
	main.player.invuln = 1.0
	main.cam.position = Vector2(0, -1600)
	main.cam.zoom = Vector2.ONE * 0.54
	main.boss.next_t = 999.0
	for i in 80:
		var at := Vector2(-1000 + (i % 20) * 105, -1900 + (i / 20) * 135)
		main.boss.shots.spawn(at, Vector2.DOWN * 100, 4.0, 0.0, 0.0, main.boss.shots.Kind.BOLT if i % 17 == 0 else main.boss.shots.Kind.SMALL)
	for at in [Vector2(-300, -1660), Vector2(150, -1770)]:
		var demo = main.boss.shots.get_script().new()
		var start := Vector2(0, -500)
		demo.spawn(start, Vector2.DOWN * 200, 4, 0.4, 0, demo.Kind.HOMING)
		for frame in 36: demo.step(1.0 / 60.0, start + Vector2(400, 0), start + Vector2(400, 0))
		var shift: Vector2 = at - demo.pos[0]
		var history: PackedVector2Array = demo.wake[0].duplicate()
		for j in history.size(): history[j] += shift
		main.boss.shots.spawn(at, demo.vel[0], 4, 0.4, 0, demo.Kind.HOMING)
		main.boss.shots.wake[-1] = history
	main.fx.sprite(Vector2(-400, -1300), 1, 150, 0.4)
	main.fx.sprites[0]["life"] = 0.25
	main.fx.mark("deflect", Vector2(320, -1450), 80, 0.3)
	main.player.queue_redraw()
	main.boss.queue_redraw()
	main.fx.queue_redraw()
