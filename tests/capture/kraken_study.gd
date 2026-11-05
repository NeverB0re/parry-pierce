extends "res://tests/capture/observer_audit.gd"
## 크라켄 아트 제작 전 실제 구조·모션·파괴 상태를 조사한다.
func _initialize() -> void:
	super._initialize()
	cases=["wide","damaged","core","combo","close","barrage"]
func _setup(which: String) -> void:
	seed(157)
	main.start_stage(2)
	main.world.close()
	main.hud.clear_banner()
	main.hud.flash_a=0
	main.player.reset(Vector2(300,-1000),false)
	main.cam.position=Vector2(0,-1650)
	main.cam.zoom=Vector2.ONE*0.19
	var boss=main.boss
	boss.next_t=999
	boss.t=1.3
	if which=="damaged":
		boss.damage_part(0,99)
		boss.damage_part(3,8)
		boss.core.armor_hp=240
	if which=="core":
		boss.phase=3
		boss.core.armor_hp=80
		for i in 6: boss.panel_gone[i]=true
	if which=="combo":
		var ready: Array[int]=[0,1,2,3,4,5]
		boss.start_attack(boss._pound(ready,main.player.position))
	if which=="barrage": boss.start_attack(boss.Barrage.new("tips",boss.emitters(),main.player.position))
	for frame in (80 if which=="combo" else (120 if which=="barrage" else 30)):
		boss.step(1.0/60,main.player.position)
	if which=="close":
		main.cam.position=boss.CORE_POS
		main.cam.zoom=Vector2.ONE*0.54
	main.hud.queue_redraw()
	main.player.queue_redraw()
	boss.queue_redraw()
func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var err:=root.get_texture().get_image().save_png("res://docs/art/kraken-study-%s.png"%which)
	if err!=OK: audit_failed=true
	print("KRAKEN STUDY ",which," ",err)
