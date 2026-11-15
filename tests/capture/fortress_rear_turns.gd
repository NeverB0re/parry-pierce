extends "res://tests/capture/fortress_assembly.gd"
## Inspect both rotating barrels at the same player camera through four poses.
const POSES := ["outward", "inward", "down", "fire"]
const ANGLES := [Vector2(-2.45,-0.69), Vector2(0.30,2.84), Vector2(1.48,1.66), Vector2(0.52,2.62)]

func _process(delta: float) -> bool:
	if index == POSES.size()-1 and (tick-4)%16==15:
		quit(1 if failed else 0)
		return false
	return super._process(delta)

func _setup(_which: String) -> void:
	super._setup("closed")
	var boss = main.boss
	var at := Vector2(0,-2290)
	main.player.position = at
	boss.look_at = at
	for i in 2:
		boss.aim_cannon(-5-i,ANGLES[index][i])
	if POSES[index] == "fire":
		for i in 2:
			var cannon := -5-i
			var fan = boss.Fan.new(cannon,boss.cannon_origin(cannon),at)
			boss.start_attack(fan)
			fan.t = fan.wind
			fan.step(1.0/60.0,at)
	for frame in 120:
		main._update_camera(1.0/60.0)
	main.cam.force_update_scroll()
	main.player.queue_redraw()
	boss.queue_redraw()

func _capture(_which: String) -> void:
	await super._capture("rear-"+POSES[index])
