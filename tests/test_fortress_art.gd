extends SceneTree
## 실제 요새의 상태/부착점·패키지 연결. 선택 baseline 인수로 아트 교체 전후 시뮬레이션도 비교한다.
const Boss := preload("res://scripts/colossi/fortress.gd")
const Art := preload("res://scripts/fortress_art.gd")
var checks := 0
var fails := 0
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var boss := Boss.new()
	root.add_child(boss)
	check(Art.cache.size()==35,"boss ready warms 35 registered textures")
	for name in Art.NAMES: check(ResourceLoader.exists(Art.BASE+name+".png"),"runtime texture "+name)
	for angle in [-PI,-PI*0.5,0.0,PI*0.5,PI]:
		boss.battery_aim[0]=angle
		check(boss.battery_tip(0).distance_to(boss.BATTERIES[0]+Vector2.from_angle(angle)*156)<0.001,"rotating barrel follows real muzzle")
	boss.reset()
	boss.damage_part(boss.BIG,16)
	check(boss.part_hp[boss.BIG]==248,"closed damage multiplier retained")
	boss.reset()
	boss.gun_exposed=true
	boss.damage_part(boss.BIG,100)
	check(boss.part_hp[boss.BIG]==200 and boss.segs_left()==7,"open damage and armor count retained")
	check(boss.shards.size()==1 and boss.shards[0].has("art"),"falling armor keeps registered material")
	boss.damage_part(boss.BIG,9999)
	check(not boss.part_alive(boss.BIG) and boss.core.broken and boss.parts_left()==4,"main weapon opens bare core without requiring optional parts")
	boss.reset()
	boss.damage_part(0,99)
	boss.damage_part(2,99)
	check(boss.debris.size()==2 and boss.debris[0].w==26 and boss.debris[1].w==24,"barrel and hatch debris retain distinct registration")
	boss.free()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--baseline="):
			var baseline: Script = load(arg.trim_prefix("--baseline="))
			var before := trace_boss(baseline)
			var after := trace_boss(Boss)
			check(before==after,"2000 fortress frames match previous simulation including RNG")
			print("FORTRESS A/B ",before.sha256_text()," / ",after.sha256_text())
	if OS.get_cmdline_user_args().has("--packaged"):
		check(ProjectSettings.get_setting("application/config/version")=="0.157","package version")
		for path in ["art/source/fortress/rear-gun-source-v2.png","art/source/fortress/body-source.png","art/source/fortress/rear-articulation-source.png","tools/art/export_fortress.gd","design/FORTRESS_ART.md"]:
			check(not FileAccess.file_exists("res://"+path),"development source excluded "+path)
	print("FORTRESS ART checked ",checks," FAILS ",fails)
	quit(0 if fails==0 else 1)

func trace_boss(script: Script) -> String:
	var boss = script.new()
	root.add_child(boss)
	seed(151)
	boss.next_t=0.1
	var rows := PackedStringArray()
	for frame in 2000:
		if frame==500: boss.damage_part(0,99)
		if frame==700: boss.damage_part(2,99)
		if frame==1050: boss._hit_core_armor(90)
		if frame==1650: boss._hit_core_armor(999)
		var player := Vector2(sin(frame*0.021)*950,-1200-cos(frame*0.017)*1050)
		boss.step(1.0/60,player)
		var row := "%d/%s/%d/%.7f/%.7f/%s/%s/%s/%.7f/%s/%s"%[frame,str(boss.part_hp),boss.phase,boss.gun_open,boss.gun_aim,str(boss.battery_aim),str(boss.glow),str(boss.core.armor_hp),boss.next_t,str(boss.debris),str(boss.position)]
		if boss.atk!=null: row+="/"+boss.atk.kind+"/"+boss.atk.phase+"/"+str(boss.atk.t)
		for i in boss.shots.size(): row+="/"+str(boss.shots.pos[i])+":"+str(boss.shots.vel[i])
		for shard in boss.shards: row+="/"+str(shard.pos)+":"+str(shard.vel)+":"+str(shard.rot)
		rows.append(row)
	rows.append(str(randf()))
	boss.free()
	return "\n".join(rows)
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		fails+=1
		print("FAIL  ",label)
