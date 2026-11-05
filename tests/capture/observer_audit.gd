extends "res://tests/capture/observer_art.gd"
## 새 하네스 기준의 1스테이지 재검수. 고정 상태와 진행시킨 공격을 구분하며 진행 정보는 저장하지 않는다.
const AUDIT := ["sleep","awake","look-left","look-right","combat","homing-pair","halo-pair","rings-pair","damaged","broken","sword","swing","fling","stuck","stuck-close","rings","halo","focus","death","platform","normal-chest","normal-cream","invuln","shield-one","shield-two","shield-break","parry","perfect-parry","drive","impact","dense","dense-plain","gauge"]
const MOBILE := ["combat","normal-chest","invuln","shield-one","shield-two","dense","dense-plain"]
var cases: Array = AUDIT.duplicate()
var audit_tag := "pc"
var audit_failed := false
func _initialize() -> void:
	super._initialize()
	if OS.get_cmdline_user_args().has("--compact"):
		root.size=Vector2i(960,540)
		root.content_scale_size=Vector2i(960,540)
		audit_tag="compact"
	if OS.get_cmdline_user_args().has("--touch"):
		cases=MOBILE.duplicate()
		audit_tag="touch-compact" if audit_tag=="compact" else "touch"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--states="): cases=Array(arg.trim_prefix("--states=").split(","))
	root.title="Observer harness audit / auto-close"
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
	if tick>=4 and (tick-4)%15==0:
		state+=1
		if state>=cases.size():
			quit(1 if audit_failed else 0)
			return false
		_setup(cases[state])
	if state>=0 and (tick-4)%15==8: _capture(cases[state])
	return false
func _setup(which: String) -> void:
	seed(154)
	super._setup(which)
	main.fx.clear()
	main.hud.flash_a=0
	main.player.invuln=0
	main.heat=0
	main.boss.gauge_vis=0
	# 물리 갱신을 멈췄으므로 main이 매 프레임 정하는 조준 강조도 명시적으로 동기화한다.
	main.boss.focus_glow=1.0 if which=="focus" else 0.0
	if not which in ["normal-chest","normal-cream","invuln","shield-one","shield-two","shield-break","parry","perfect-parry","drive","impact","dense","dense-plain","gauge"]:
		main.player.queue_redraw()
		return
	var player=main.player
	var boss=main.boss
	main.cam.zoom=Vector2.ONE*0.54
	main.cam.position=Vector2(0,-2200)
	player.position=Vector2(350,-1900)
	if which=="normal-cream": player.position=Vector2(450,-2350)
	if which=="invuln": player.invuln=1
	if which in ["shield-one","shield-two"]:
		main.heat=1 if which=="shield-one" else 2
		main.heat_t=main._heat_cool_time()
		player.on_small_hit()
		player._step_heat_ring(1.0/60)
	if which=="shield-break":
		main.heat=2
		main.debug.god=false
		main._graze({"id":"audit"})
		player._step_heat_ring(1.0/60)
	if which in ["parry","perfect-parry","dense"]:
		main._parry_feedback(player.position,which!="parry",{"pos":player.position+Vector2(40,-20)})
		player.parry_flash=0.4
		player.aim_phase=true
		player.aim_perfect=which!="parry"
		player.aim=Vector2.UP
		boss.focus_glow=1.0
		boss.focus_from=player.position
		boss.focus_reach=player.parry_dash_reach()
	if which=="drive":
		player.dash_kind="power"
		player.dash_t=0.15
		player.aim=Vector2.RIGHT
		player.facing=0
		player.vel=Vector2.RIGHT*1600
		for k in 16: player.trail.append(player.position-Vector2(k*32,sin(k*0.15)*40))
	if which=="impact": main.on_strike({"kind":"core"},1,boss.HEART_POS,Vector2.UP,"charge")
	if which in ["dense","dense-plain"]:
		for k in 72:
			boss.shots.spawn(Vector2(-950+(k%12)*170,-2550+(k/12)*165),Vector2.DOWN*140,5,0,0,boss.shots.Kind.BOLT if k%7==0 else boss.shots.Kind.SMALL)
	if which=="gauge":
		boss.gauge_vis=2.2
		boss.core.armor_hp=100
		boss.gauge_hit=0.6
		boss.gauge_lag=180.0
	for frame in 30: main.fx.step(1.0/600)
	boss.queue_redraw()
	player.queue_redraw()
	main.fx.queue_redraw()
	main.hud.queue_redraw()
func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/observer-audit-%s-%s.png"%[audit_tag,which])
	if err!=OK: audit_failed=true
	print("OBSERVER AUDIT ",audit_tag," ",which," ",err)
