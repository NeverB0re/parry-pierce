extends SceneTree
## 실제 관측자 부품의 휴면·각성·손상·공격을 배치해 캡처한다. 저장·텔레메트리는 끈다.
const Loc := preload("res://scripts/loc.gd")
const STATES := ["sleep","awake","look-left","look-right","combat","homing-pair","halo-pair","rings-pair","damaged","broken","sword","swing","fling","stuck","stuck-close","rings","halo","focus","death","platform"]
var main
var tick := 0
var state := -1

func _initialize() -> void:
	Loc.persist = false
	Loc.lang = "ko"
	root.size = Vector2i(1280,720)
	root.title = "Observer art / auto-close"
	main = load("res://main.tscn").instantiate()
	main.set_physics_process(false)
	root.add_child(main)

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
		if state == STATES.size():
			quit()
			return false
		_setup(STATES[state])
	if state >= 0 and (tick-4)%15 == 8: _capture(STATES[state])
	return false

func _setup(which: String) -> void:
	main.start_stage(0)
	main.world.close()
	main.hud.clear_banner()
	var b = main.boss
	b.next_t = 999
	b.t = 1.3
	b.awake = which != "sleep"
	b.wake_k = 0.0 if which == "sleep" else 1.0
	b.fists[1] = b.FIST_IDLE[1].lerp(b.HAND_GUARD,b.wake_k)
	b.sword_ang = b.sword_rest_ang()
	main.player.reset(Vector2(350,-1700),false)
	main.player.invuln = 1.0
	main.player.aim = Vector2.UP
	b.look_at = main.player.position
	main.cam.position = Vector2(0,-1580)
	main.cam.zoom = Vector2.ONE*0.18
	if which in ["look-left","look-right"]:
		b.look_at = Vector2(-1100 if which == "look-left" else 1100,-2200)
		main.cam.zoom = Vector2.ONE*0.75
		main.cam.position = Vector2(0,-2530)
	elif which == "combat":
		main.cam.zoom = Vector2.ONE*0.54
		main.cam.position = Vector2(0,-2190)
		for k in 12:
			b.shots.spawn(Vector2(-750+k*140,-2100+(k%3)*180),Vector2.DOWN*120,4,0.4,0,[b.shots.Kind.SMALL,b.shots.Kind.BOLT,b.shots.Kind.HOMING][k%3])
	elif which in ["homing-pair","halo-pair","rings-pair"]:
		var kind := which.trim_suffix("-pair")
		b.intro.assign([kind])
		b._choose(main.player.position)
		var frames := 86 if kind == "homing" else (228 if kind == "halo" else 105)
		for k in frames: b.step(1.0/60.0,main.player.position)
	elif which == "damaged":
		b.part_hp[0] = 12
		b.core.armor_hp = 120
	elif which == "broken":
		b.part_hp[0] = 0
		b.part_hp[1] = 0
		b.core.armor_hp = 0
		b.core.broken = true
	elif which in ["sword","swing","fling","stuck","stuck-close"]:
		var attack = b.Greatsword.new()
		b.start_attack(attack)
		attack.aim_at(main.player.position)
		for k in (120 if which == "swing" else 90): b.step(1.0/60.0,main.player.position)
		if which in ["fling","stuck","stuck-close"]:
			attack.on_parried({"id":"arm","dmg":8})
			for k in (80 if which in ["stuck","stuck-close"] else 22): b.step(1.0/60.0,main.player.position)
		if which == "stuck-close":
			main.cam.zoom = Vector2.ONE*0.54
			main.cam.position = Vector2(0,-2100)
	elif which == "rings":
		b.start_attack(b.Rings.new(b.shield_center()))
		for k in 50: b.step(1.0/60.0,main.player.position)
	elif which == "halo":
		var attack = b.HaloShot.new()
		b.start_attack(attack)
		attack.pick(main.player.position)
		for k in 42: b.step(1.0/60.0,main.player.position)
	elif which == "focus":
		b.focus_glow = 1.0
		b.focus_from = main.player.position
		b.focus_reach = 2500
	elif which == "death":
		b.dead = true
		b.death_t = 0.35
	elif which == "platform":
		main._raise_platform(true)
		main._update_platform(0.0)
		main.player.reset(main.spawn,true)
		main.cam.position = main.spawn+Vector2(0,-80)
		main.cam.zoom = Vector2.ONE*0.54
	b.queue_redraw()
	main.player.queue_redraw()

func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/observer-v0142-%s.png"%which)
	print("OBSERVER CAPTURE ",which," ",err)
