extends "res://tests/capture/observer_art.gd"
## 실제 게임 이벤트 경로로 배치한 검수 장면. 자연 플레이 기록은 아니다.
const FX_STATES := ["parry","intercept","strike","break","dash","absorb","dense","late","cruise","drive","perfect-drive","light-hit","charge-hit"]

func _process(_dt: float) -> bool:
	tick += 1
	if tick == 2:
		main.set_physics_process(false)
		main.tele.enabled = false
		main.tutorial.enabled = false
		main.title.close()
		var profile = main.Profile.new()
		profile.persist = false
		main.profile = profile
		main.world.profile = profile
		main.title.profile = profile
	if tick >= 4 and (tick-4)%15 == 0:
		state += 1
		if state == FX_STATES.size():
			quit()
			return false
		_effect_setup(FX_STATES[state])
	if state >= 0 and (tick-4)%15 == 8: _capture(FX_STATES[state])
	return false

func _effect_setup(which: String) -> void:
	super._setup("combat")
	seed(143)
	main.fx.clear()
	main.hud.flash_a = 0.0
	main.cam.position = Vector2(0,-2000)
	var at := Vector2(350,-1780)
	main.player.reset(at,false)
	main.player.invuln = 1.0
	main.player.aim = Vector2.UP
	if which in ["parry","dense","late"]:
		main._parry_feedback(at,true,{"pos":at+Vector2(40,-20)})
	elif which == "intercept":
		var attack = main.boss.Greatsword.new()
		main.boss.start_attack(attack)
		attack.aim_at(at)
		for frame in 90: main.boss.step(1.0/60,at)
		main.player.vel = Vector2.UP*1200
		main._clash({"id":"arm","pos":at+Vector2(0,-60),"fling":true},at)
	elif which == "strike":
		main._perfect_impact(Vector2(0,-1790),Vector2.UP)
	elif which == "break":
		main.boss.damage_part(1,999)
		main._drain_boss_events()
		main.cam.position = Vector2(200,-2300)
	elif which == "dash":
		main.on_dash(at,Vector2(1,-0.5).normalized())
		main.fx.streak(at-Vector2(500,-250),at,Color("83f0ed"))
	elif which == "absorb":
		var points := PackedVector2Array()
		for i in 13: points.append(at+Vector2(-700+i*90,-280))
		main.fx.absorb(points,at)
		main.fx.mark("energy",at,68,0.2)
	elif which in ["cruise","drive","perfect-drive"]:
		main.player.facing = 0.0
		main.player.aim = Vector2.RIGHT
		main.player.vel = Vector2.RIGHT*500
		if which != "cruise":
			main.player.dash_kind = "power"
			main.player.dash_t = 0.15
			main.player.perfect_dash = which=="perfect-drive"
		for i in 16: main.player.trail.append(at-Vector2(i*32,sin(i*0.16)*55))
	elif which in ["light-hit","charge-hit"]:
		main.on_strike({"kind":"core"},1,Vector2(0,-1790),Vector2.UP,"dash" if which=="light-hit" else "charge")
	if which == "dense":
		for i in 90:
			main.boss.shots.spawn(Vector2(-950+(i%18)*110,-2350+(i/18)*170),Vector2.DOWN*120,4,0.4,0,main.boss.shots.Kind.BOLT if i%11==0 else main.boss.shots.Kind.SMALL)
		main._perfect_impact(Vector2(-300,-1850),Vector2.UP,true)
		main.fx.sprite(Vector2(-550,-2150),1,420,0.55)
		main.fx.mark("smoke",Vector2(-550,-2150),120,0.7)
	var elapsed := 0.065
	if which == "late": elapsed = 0.36
	if which == "dash": elapsed = 0.035
	if which == "absorb": elapsed = 0.1
	if which in ["break","strike","dense","light-hit","charge-hit"]: elapsed = 0.2
	for i in roundi(elapsed*600):
		main.fx.step(1.0/600)
		main.hud.step(1.0/600)
	main.boss.queue_redraw()
	main.player.queue_redraw()
	main.fx.queue_redraw()

func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/effects-v0145-%s.png"%which)
	print("EFFECT STAGE ",which," ",err)
