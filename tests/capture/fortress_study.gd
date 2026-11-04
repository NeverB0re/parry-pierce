extends SceneTree
## 기존 요새의 실제 배치·개방·손상·코어를 고정 렌더한다. 자연 플레이 기록이 아니다.
const Loc := preload("res://scripts/loc.gd")
const CASES := ["closed","open","damaged","core","combat"]
var main
var tick := 0
var index := -1
var failed := false
func _initialize() -> void:
	Loc.persist = false
	root.title = "Fortress study / auto-close"
	root.size = Vector2i(1280,720)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func _process(_dt: float) -> bool:
	tick+=1
	if tick==2:
		main.set_physics_process(false)
		main.tele.enabled = false
		main.tutorial.enabled = false
		if main.tutorial.visible: main.tutorial._close()
		main.title.close()
		main.profile.persist = false
		main.AudioSettings.persist = false
		Loc.persist = false
		Loc.set_lang("ko")
	if tick>=4 and (tick-4)%16==0:
		index+=1
		if index>=CASES.size():
			quit(1 if failed else 0)
			return false
		_setup(CASES[index])
	if index>=0 and (tick-4)%16==10: _capture(CASES[index])
	return false
func _setup(which: String) -> void:
	paused = false
	main.start_stage(1)
	main.world.close()
	main.hud.clear_banner()
	main.hud.flash_a = 0
	main.player.reset(Vector2(430,-1550),false)
	main.player.invuln = 1
	main.cam.position = Vector2(0,-1580)
	main.cam.zoom = Vector2.ONE*0.18
	var b = main.boss
	b.t = 1.3
	b.next_t = 999
	if which in ["open","damaged","combat"]:
		b.gun_open = 1
		b.gun_exposed = true
		b.gun_heat = 0.55
	if which=="damaged":
		b.part_hp[0] = 0
		b.part_hp[2] = 12
		b.part_hp[b.BIG] = 100
		b.core.armor_hp = 100
	if which=="core":
		b.part_hp[b.BIG] = 0
		b.core.armor_hp = 0
		b.phase = 3
	if which=="combat":
		main.cam.zoom = Vector2.ONE*0.54
		main.cam.position = Vector2(0,-1850)
		for k in 18:
			b.shots.spawn(Vector2(-850+k*100,-2180+(k%4)*150),Vector2.DOWN*120,4,0.4,0,[b.shots.Kind.SMALL,b.shots.Kind.BOLT,b.shots.Kind.HOMING][k%3])
	b.queue_redraw()
	main.player.queue_redraw()
	main.hud.queue_redraw()
func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/fortress-baseline-%s.png"%which)
	if err!=OK: failed = true
	print("FORTRESS STUDY ",which," ",err)
