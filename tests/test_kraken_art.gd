extends SceneTree
const Art=preload("res://scripts/kraken_art.gd")
var checks:=0
var fails:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		fails+=1
		print("FAIL  ",label)
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	Art.warm()
	check(Art.cache.size()==20,"all twenty parts cached")
	for name in Art.NAMES:
		var image: Image=Art.cache[name].get_image()
		check(image.get_used_rect().has_area(),name+" nonempty")
		var binary:=true
		for y in image.get_height():
			for x in image.get_width():
				var a:=image.get_pixel(x,y).a
				if a!=0 and a!=1: binary=false
		check(binary,name+" binary alpha")
		check(image.get_pixel(0,0).a==0,name+" transparent gutter")
	for pair in [["segment_wide","segment_damaged"],["shield_plate","shield_damaged"]]:
		var a: Image=Art.cache[pair[0]].get_image()
		var b: Image=Art.cache[pair[1]].get_image()
		var same:=a.get_size()==b.get_size()
		var differences:=0
		for y in a.get_height():
			for x in a.get_width():
				if a.get_pixel(x,y).a!=b.get_pixel(x,y).a: same=false
				if a.get_pixel(x,y)!=b.get_pixel(x,y): differences+=1
		check(same,pair[0]+" damage preserves silhouette")
		check(differences>20,pair[0]+" damage remains visible")
	check(Art.cache["iris"].get_image().get_pixel(64,64).a==0,"iris central hole")
	check(Art.cache["pupil"].get_image().get_pixel(16,16).a==1,"pupil center filled")
	var baseline:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--baseline="): baseline=arg.trim_prefix("--baseline=")
	if baseline!="":
		var before:=trace_boss(load(baseline))
		var after:=trace_boss(load("res://scripts/colossi/kraken.gd"))
		check(before==after,"2000 frame gameplay and RNG unchanged")
	if OS.get_cmdline_user_args().has("--packaged"):
		check(not FileAccess.file_exists("res://art/source/kraken/mantle-clean-source.png"),"clean mantle source excluded")
		check(not FileAccess.file_exists("res://art/source/kraken/body-source.png"),"raw body excluded")
		check(not FileAccess.file_exists("res://art/source/kraken/arms-source.png"),"raw arms excluded")
		check(not FileAccess.file_exists("res://art/source/kraken/eye-source.png"),"raw eye excluded")
		check(not FileAccess.file_exists("res://tools/art/export_kraken.gd"),"export tool excluded")
	print("KRAKEN ART checked ",checks," FAILS ",fails)
	quit(1 if fails else 0)
func trace_boss(script: Script) -> String:
	var boss=script.new()
	root.add_child(boss)
	seed(158)
	boss.next_t=0.1
	var rows:=PackedStringArray()
	for frame in 2000:
		if frame==450: boss.damage_part(0,8)
		if frame==600: boss.damage_part(0,8)
		if frame==800: boss.damage_part(3,99)
		if frame==1400: boss.core.damage(380)
		var player:=Vector2(sin(frame*0.021)*950,-1200-cos(frame*0.017)*800)
		boss.step(1.0/60,player)
		var row:=str([boss.part_hp,boss.part_stage,boss.grown,boss.panel_gone,boss.core.armor_hp,boss.phase,boss.open_t,boss.next_t,boss.spines,boss.debris,boss.shards,boss.events])
		for attack in boss.active_attacks(): row+=str([attack.kind,attack.phase,attack.t])
		for i in boss.shots.size(): row+=str([boss.shots.pos[i],boss.shots.vel[i],boss.shots.mine[i]])
		rows.append(row)
	rows.append(str(randf()))
	boss.free()
	return "\n".join(rows)
