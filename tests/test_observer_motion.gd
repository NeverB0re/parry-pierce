extends SceneTree
var checks := 0
var fails := 0
func _initialize() -> void: call_deferred("_run")
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		fails+=1
		print("FAIL  ",label)
func _run() -> void:
	var boss=load("res://scripts/colossi/observer.gd").new()
	root.add_child(boss)
	boss.reset()
	for i in 2: check(boss.cannon_origin(i).distance_to(boss.MUZZLES[i])<0.01,"rest muzzle")
	var target:=Vector2(350,-1700)
	var attack=boss.Homing.new()
	attack.bursts=2
	attack.steer=2.6
	attack.speed=boss.Homing.SPEED*1.15
	boss.start_attack(attack)
	for k in 90:
		var before: int=boss.shots.size()
		boss.step(1.0/60,target)
		if boss.shots.size()>before:
			check(absf(attack.t-(0.9 if before==0 else 1.25))<0.02,"original two volley timing")
			for i in 2:
				var n:=before+i
				check(boss.shots.pos[n].distance_to(boss.MUZZLES[i])<6,"shot starts at fixed muzzle")
				check(boss.shots.vel[n].normalized().dot(boss.homing_launch_dir(i))>0.999,"aim and shot direction agree")
				check(boss.cannon_origin(i)==boss.MUZZLES[i],"tracking does not move muzzle")
				check(absf(boss.shots.vel[n].length()-attack.speed)<0.1,"launch speed preserved")
			target=Vector2(-500,-1900)
	check(boss.shots.size()==4,"two paired volleys")
	var sniper = boss.Snipe.new(1)
	boss.start_attack(sniper)
	sniper.start(target)
	var warning_direction: Vector2 = sniper.direction
	sniper._track(target+Vector2(600,-100))
	check(sniper.origin==boss.MUZZLES[1] and not sniper.direction.is_equal_approx(warning_direction),"fixed muzzle still tracks with warning")
	boss.part_hp[0]=0
	check(boss.homing_origins().size()==1 and boss.homing_origins()[0][0]==1,"destroyed cannon excluded")
	boss.part_hp[1]=0
	check(boss.homing_origins()[0][0]==-1 and boss.homing_origins()[0][1]==boss.shield_center(),"shield fallback preserved")
	boss.free()
	print("OBSERVER MOTION checked ",checks," FAILS ",fails)
	quit(1 if fails else 0)
