extends "res://tests/capture/fortress_runtime.gd"
## v0.152의 실제 셔터/회전 포대 상태. 자동 종료하는 고정 장면 검수다.
const MOTIONS := ["door-closed","door-half","door-open","aim-left","aim-right","aim-down","rear-fan","battery-fan","spire-fan","spiral","broken"]
func _process(_dt: float) -> bool:
	tick+=1
	if tick==2:
		main.set_physics_process(false)
		main.tele.enabled=false
		main.tutorial.enabled=false
		if main.tutorial.visible: main.tutorial._close()
		main.title.close()
		main.profile.persist=false
		main.AudioSettings.persist=false
	if tick>=4 and (tick-4)%16==0:
		index+=1
		if index>=MOTIONS.size():
			quit(1 if failed else 0)
			return false
		_setup(MOTIONS[index])
	if index>=0 and (tick-4)%16==10: _capture(MOTIONS[index])
	return false
func _setup(which: String) -> void:
	super._setup("charge")
	var b=main.boss
	main.cam.zoom=Vector2.ONE*0.54
	main.cam.position=Vector2(0,-1850)
	main.player.invuln=1
	b.gun_heat=0.1
	if which.begins_with("door-"):
		b.gun_open=0 if which=="door-closed" else (0.5 if which=="door-half" else 1)
		main.cam.zoom=Vector2.ONE*0.85
		main.cam.position=Vector2(0,-1660)
	if which.begins_with("aim-") or which.ends_with("fan") or which=="spiral":
		main.cam.position=Vector2(0,-2300)
		main.player.position=Vector2(-1050,-2180) if which=="aim-left" else (Vector2(1050,-2180) if which=="aim-right" else Vector2(250,-1900))
		b.look_at=main.player.position
		for frame in 40: b._step_phase(1.0/60)
	if which.ends_with("fan"):
		var cannon: int = -5 if which=="rear-fan" else (0 if which=="battery-fan" else -1)
		var fan=b.Fan.new(cannon,b.cannon_origin(cannon),main.player.position)
		b.start_attack(fan)
		fan.t=fan.wind
		fan.step(1.0/60,main.player.position)
		b.shots.step(0.16,main.player.position,Vector2.ZERO)
	if which=="spiral":
		var attack=b.Spiral.new(-6,b.cannon_origin(-6),main.player.position)
		b.start_attack(attack)
		for frame in 68:
			attack.t+=1.0/60
			attack.step(1.0/60,main.player.position)
			b.shots.step(1.0/60,main.player.position,Vector2.ZERO)
	if which=="broken":
		b.part_hp[b.BIG]=0
		b.core.armor_hp=0
		b.phase=3
	b.queue_redraw()
	main.player.queue_redraw()
func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/fortress-v0152-%s.png"%which)
	if err!=OK: failed=true
	print("FORTRESS MECHANICS ",which," ",err)
