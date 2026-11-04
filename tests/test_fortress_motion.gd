extends SceneTree
## 문과 유압의 축/부착점, 실제 발사 시 포신 각도와 탄의 출발점 일치를 확인한다.
const Boss := preload("res://scripts/colossi/fortress.gd")
const Art := preload("res://scripts/fortress_art.gd")
var checks := 0
var fails := 0
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var boss := Boss.new()
	root.add_child(boss)
	for side in [-1,1]:
		var anchor := Art.hydraulic_fixed(side)
		for opening in [0.0,0.25,0.5,0.75,1.0]:
			var moving := Art.hydraulic_door(side,opening)
			check(absf(anchor.y-moving.y)<0.001,"hydraulic force stays on sliding door axis")
			check(moving.x==side*(128+230*opening),"rod end follows door bracket through full stroke")
			var exposed := anchor.distance_to(moving)-Art.HYDRAULIC_CYLINDER
			check(exposed>=16 and exposed<Art.HYDRAULIC_CYLINDER-40,"rod remains engaged inside cylinder throughout stroke")
	for cannon in [0,1,-1,-5,-6,-7]:
		for target in [Vector2(-1100,-1900),Vector2(1000,-2800),Vector2(200,-1200)]:
			boss.reset()
			var aim: float = (target-boss.cannon_pivot(cannon)).angle()
			var origin := boss.aim_cannon(cannon,aim)
			check((origin-boss.cannon_pivot(cannon)).normalized().distance_to(Vector2.from_angle(aim))<0.001,"moving muzzle shares barrel heading")
			check(absf(origin.distance_to(boss.cannon_pivot(cannon))-boss.cannon_length(cannon))<0.001,"barrel keeps constant length while rotating")
		boss.reset()
		var target := Vector2(400,-1700)
		var fan := boss.Fan.new(cannon,boss.cannon_origin(cannon),target)
		fan.count=11
		fan.wave_n=2
		boss.start_attack(fan)
		fan.t=fan.wind
		fan.step(1.0/60,target)
		var all_at_muzzle := true
		for p in boss.shots.pos:
			if p.distance_to(boss.cannon_origin(cannon))>0.001: all_at_muzzle=false
		check(boss.shots.size()==11 and all_at_muzzle,"fan volley keeps count and originates at visible muzzle")
		check(boss.shots.vel[5].normalized().distance_to((target-boss.cannon_pivot(cannon)).normalized())<0.001,"fan main shot and barrel aim at player")
		fan.t=fan.wind+fan.interval
		fan.step(1.0/60,target)
		check(boss.shots.size()==22,"second fan volley keeps timing and amount")
	for hard in [false,true]:
		boss.reset()
		var spiral := boss.Spiral.new(-6,boss.cannon_origin(-6),Vector2(0,-1500),hard)
		boss.start_attack(spiral)
		spiral.t=spiral.WIND
		spiral.step(1.0/60,Vector2(0,-1500))
		var matched := true
		for i in boss.shots.size():
			var radial: Vector2 = boss.shots.pos[i]-boss.cannon_pivot(-6)
			if radial.normalized().distance_to(boss.shots.vel[i].normalized())>0.001: matched=false
		check(matched and boss.shots.size()==spiral.arms+1,"spiral streams retain count and start along their emitted barrel poses")
	boss.reset()
	boss.damage_part(2,99)
	boss.damage_part(3,99)
	var homing := boss.Homing.new()
	boss.start_attack(homing)
	homing.t=homing.WIND
	homing.step(1.0/60,Vector2(200,-1600))
	var rear_match := boss.shots.size()==2
	for i in boss.shots.size():
		var cannon := -5-i
		if boss.shots.pos[i].distance_to(boss.cannon_origin(cannon))>0.001: rear_match=false
	check(rear_match,"fallback homing launches from rotated rear muzzles")
	boss.free()
	print("FORTRESS MOTION checked ",checks," FAILS ",fails)
	quit(0 if fails==0 else 1)
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		fails+=1
		print("FAIL  ",label)
