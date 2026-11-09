extends "res://tests/capture/observer_audit.gd"
## 크라켄 아트 제작 전 실제 구조·모션·파괴 상태를 조사한다.
func _initialize() -> void:
	super._initialize()
	cases=["wide","damaged","core","combo","close","barrage","damage-close","shatter","eye-wind","eye-fire","sweep","constrict","exposed","dense","combat"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--states="): cases=Array(arg.trim_prefix("--states=").split(","))
func _setup(which: String) -> void:
	seed(157)
	main.start_stage(2)
	Loc.set_lang("en" if OS.get_cmdline_user_args().has("--en") else "ko")
	main.world.close()
	main.hud.clear_banner()
	main.hud.flash_a=0
	main.player.reset(Vector2(300,-1000),false)
	main.cam.position=Vector2(0,-1650)
	main.cam.zoom=Vector2.ONE*0.19
	var boss=main.boss
	boss.next_t=999
	boss.t=1.3
	if which == "journey-reward":
		var profile = main.Profile.new()
		profile.persist = false
		profile.record_clear(0, 82.0)
		profile.record_clear(1, 91.0)
		main.profile = profile
		main.world.profile = profile
		main.title.profile = profile
		main.run_time = 104.0
		main._core_destroyed(boss.CORE_POS)
		if not profile.cores.has("assault"):
			audit_failed = true
		main.fx.clear()
		main.hud.flash_a = 0.0
		main.hud.queue_redraw()
		boss.queue_redraw()
		return
	if which.begins_with("constrict-target-"):
		_capture_constrict_target(which)
		return
	if which in ["damaged","damage-close"]:
		boss.damage_part(0,99)
		boss.damage_part(3,8)
		boss.core.armor_hp=240
	if which in ["core","exposed"]:
		boss.phase=3
		boss.core.armor_hp=80
		for i in 6: boss.panel_gone[i]=true
	if which=="exposed":
		boss.core.armor_hp=0
		boss.core.broken=true
	if which=="shatter":
		for i in 6: boss.damage_part(i,99)
	if which in ["eye-wind","eye-fire"]: boss.start_attack(boss.EyeSweep.new(boss.CORE_POS))
	if which=="sweep": boss.start_attack(boss.Lash.new(7))
	if which=="constrict": boss.start_attack(boss.Constrict.new(0,1))
	if which=="combo":
		var ready: Array[int]=[0,1,2,3,4,5]
		boss.start_attack(boss._pound(ready,main.player.position))
	if which=="barrage": boss.start_attack(boss.Barrage.new("tips",boss.emitters(),main.player.position))
	for frame in (80 if which in ["combo","sweep","constrict"] else (120 if which=="barrage" else (200 if which=="eye-fire" else (50 if which=="eye-wind" else (8 if which=="shatter" else 30))))):
		boss.step(1.0/60,main.player.position)
	if which in ["close","damage-close"]:
		main.cam.position=boss.CORE_POS
		main.cam.zoom=Vector2.ONE*0.54
	if which in ["combat","dense"]:
		main.cam.position=Vector2(0,-1300)
		main.cam.zoom=Vector2.ONE*0.54
	if which == "shaft-platform":
		main.player.reset(main.SPAWN, true)
		main.lava.plat_center = main.Player.PLAT_CENTER
		main.lava.plat_half = main.Player.PLAT_HALF
		main.lava.plat_sink = 0.0
		main.lava.plat_crack = 0.0
		main.lava.queue_redraw()
		main.cam.position = Vector2(480, -510)
		main.cam.zoom = Vector2.ONE * 0.54
	if which=="dense":
		for i in 72: boss.shots.spawn(Vector2(-900+(i%12)*170,-1800+(i/12)*160),Vector2.DOWN*140,5,0,0,boss.shots.Kind.BOLT if i%7==0 else boss.shots.Kind.SMALL)
	main.bg.cam = main.cam.position
	main.hud.queue_redraw()
	main.player.queue_redraw()
	boss.queue_redraw()

func _capture_constrict_target(which: String) -> void:
	var boss=main.boss
	var at:=Vector2(0,-1300)
	main.player.reset(at,false)
	main.cam.position=at
	main.cam.zoom=Vector2.ONE*0.54
	var con=boss.Constrict.new(0,1)
	boss.start_attack(con)
	con.claim()
	var target_phase := "warn" if which.ends_with("warn") or which.ends_with("released") else "set"
	for frame in 120:
		boss.step(1.0/60,at)
		if which.ends_with("prep") and frame==12:
			break
		if con.phase==target_phase:
			if which.ends_with("released"):
				var point: Vector2=boss.spines[0][con.hit_from+1]
				con.on_parried(con.clash_box(point))
				boss.step(1.0/60,at)
			break
	main.hud.queue_redraw()
	main.player.queue_redraw()
	boss.queue_redraw()

func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var prefix:="kraken-study" if audit_tag=="pc" else "kraken-v"+audit_tag
	var err:=root.get_texture().get_image().save_png("res://docs/art/%s-%s.png"%[prefix,which])
	if err!=OK: audit_failed=true
	print("KRAKEN STUDY ",which," ",err)
