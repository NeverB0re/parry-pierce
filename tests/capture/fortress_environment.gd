extends SceneTree
## 연결된 실제 게임 상태를 고정 렌더한다. 자연 플레이 기록이나 사용자 체감 검증은 아니다.
const Loc := preload("res://scripts/loc.gd")
const CASES := ["closed","open","damaged","core","combat","charge","fired","shards","turrets","pods","press-warn","press-drop","press-jam","rings","death","platform","boundary"]
var main
var tick := 0
var index := -1
var failed := false
func _initialize() -> void:
	Loc.persist = false
	root.title = "Fortress v0.153 environment / auto-close"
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
	if which in ["open","damaged","combat","charge","fired","shards"]:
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
	if which in ["charge","fired","shards","turrets","pods"]:
		main.cam.zoom=Vector2.ONE*0.54
		main.cam.position=Vector2(0,-1850)
		b.look_at=main.player.position
		for i in 2: b.battery_aim[i]=(main.player.position-b.BATTERIES[i]).angle()
	if which=="charge": b.gun_heat=1
	if which=="fired":
		b.gun_aim=-0.7
		var gun=b.BigGun.new()
		b.start_attack(gun)
		gun._fire()
		b.gun_heat=0.3
	if which=="shards":
		b._hit_core_armor(100)
		b._step_shards(0.16)
		b.part_flash[b.BIG]=0
		b.core.flash=0
	if which=="turrets":
		b.damage_part(0,99)
		b.part_hp[1]=12
		b._step_effects(0.2)
		main.cam.position=Vector2(0,-2350)
	if which=="pods":
		b.damage_part(2,99)
		b.part_hp[3]=12
		b.glow[3]=1
		b._step_effects(0.2)
		main.cam.position=Vector2(0,-1450)
	if which.begins_with("press-"):
		var press=b.Press.new()
		b.start_attack(press)
		press.phase="warn" if which=="press-warn" else ("drop" if which=="press-drop" else "jam")
		press.t=0.5
		press.bottom=-1700 if which=="press-warn" else -1100
		press.jam_from=press.bottom
		main.cam.zoom=Vector2.ONE*0.24
		main.cam.position=Vector2(0,-1600)
		main.player.position=Vector2(430,-650)
	if which=="rings":
		var rings=b.Rings.new(b.REACTOR_POS)
		b.start_attack(rings)
		for i in 110:
			rings.t+=1.0/60
			rings.step(1.0/60,main.player.position)
	if which=="death":
		b.part_hp[b.BIG]=0
		b.core.armor_hp=0
		b.phase=3
		b.dead=true
		b.death_t=0.6
	if which=="combat":
		main.cam.zoom = Vector2.ONE*0.54
		main.cam.position = Vector2(0,-1850)
		for k in 18:
			b.shots.spawn(Vector2(-850+k*100,-2180+(k%4)*150),Vector2.DOWN*120,4,0.4,0,[b.shots.Kind.SMALL,b.shots.Kind.BOLT,b.shots.Kind.HOMING][k%3])
	if which=="platform":
		main.cam.zoom=Vector2.ONE*0.7
		main.cam.position=Vector2(650,-250)
		main.player.position=Vector2(650,-95)
		main.lava.plat_sink=0
		main.lava.plat_crack=0.5
		main.lava.queue_redraw()
	if which=="boundary":
		main.cam.zoom=Vector2.ONE*0.54
		main.cam.position=Vector2(-850,-2700)
	b.queue_redraw()
	main.player.queue_redraw()
	main.hud.queue_redraw()
func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/fortress-v0153-%s.png"%which)
	if err!=OK: failed = true
	print("FORTRESS RUNTIME ",which," ",err)
