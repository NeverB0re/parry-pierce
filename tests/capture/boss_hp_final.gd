extends "res://tests/capture/observer_audit.gd"
func _initialize() -> void:
	super._initialize()
	cases=["idle","weak","strong","rise","late","aim","exposed","offscreen","fortress","fortress-opening","fortress-exposed","death","carrier","reactor","kraken","satellite","sleep","win"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--states="): cases=Array(arg.trim_prefix("--states=").split(","))
	if OS.get_cmdline_user_args().has("--en"): Loc.set_lang("en")
func _setup(which: String) -> void:
	super._setup("normal-chest")
	Loc.set_lang("en" if OS.get_cmdline_user_args().has("--en") else "ko")
	var bar=main.hud.boss_bar
	bar.owner_id=0
	bar.step(0,main.boss.get_instance_id(),main.boss.gauge_values())
	if which in ["weak","strong","rise","late","aim"]:
		main.boss.core.armor_hp=228 if which=="weak" else 120
		bar.step(0,main.boss.get_instance_id(),main.boss.gauge_values())
		var dt:=0.15 if which=="rise" else (0.7 if which=="late" else 0.025)
		bar.step(dt,main.boss.get_instance_id(),main.boss.gauge_values())
	if which=="aim":
		main.player.aim_phase=true
		main.player.aim_left=0.7
	if which=="exposed":
		main.boss.core.armor_hp=0
		main.boss.core.broken=true
		bar.step(0,main.boss.get_instance_id(),main.boss.gauge_values())
		bar.step(0.7,main.boss.get_instance_id(),main.boss.gauge_values())
	if which=="offscreen": main.cam.position=Vector2(0,-1100)
	var stage_case := "fortress" if which.begins_with("fortress-") else which
	if stage_case in ["fortress","carrier","reactor","kraken","satellite"]:
		main.start_stage({"fortress":1,"kraken":2,"satellite":3,"carrier":4,"reactor":5}[stage_case])
		main.world.close()
		main.hud.clear_banner()
		main.cam.zoom=Vector2.ONE*0.54
		main.cam.position=Vector2(0,-1850)
		if which=="fortress": main.boss.part_hp[main.boss.BIG]=125
		if which in ["fortress-opening","fortress-exposed"]:
			var boss=main.boss
			bar.step(0,boss.get_instance_id(),boss.gauge_values())
			boss.gun_exposed=true
			boss.damage_part(boss.BIG,boss.BIG_HP*10)
			bar.step(0,boss.get_instance_id(),boss.gauge_values())
			var elapsed: float=boss.open_time+0.01 if which=="fortress-exposed" else 0.15
			boss.step(elapsed,main.player.position)
			bar.step(elapsed,boss.get_instance_id(),boss.gauge_values())
	if which=="sleep": main.boss.awake=false
	if which=="win":
		main.state=main.State.WON
		main.hud.banner(Loc.t("코어 에너지 확보"),"","win")
	if which=="death":
		main.lives=0
		main._die()
	main.hud.queue_redraw()
	main.boss.queue_redraw()
func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var small:=OS.get_cmdline_user_args().has("--compact")
	var tag:="en" if OS.get_cmdline_user_args().has("--en") else "ko"
	var err:=root.get_texture().get_image().save_png("res://docs/art/hp-v%s-%s-%s%s.png"%[str(ProjectSettings.get_setting("application/config/version")).replace(".",""),which,tag,"-small" if small else ""])
	if err!=OK: audit_failed=true
	print("HP FINAL ",which," ",tag," ",err)
