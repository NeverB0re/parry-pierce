extends SceneTree
## 부품 누락·상태별 외곽·장갑 분할·재질 대비를 실제 PNG로 확인한다.
const Art := preload("res://scripts/observer_art.gd")
const Machine := preload("res://scripts/observer_machine_art.gd")
const StageArt := preload("res://scripts/observer_stage_art.gd")
var checks := 0
var fails := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	Art.warm()
	check(Art.cache.size() == 39,"39 active textures cached")
	for name in Art.cache:
		var image: Image = Art.tex(name).get_image()
		check(image.get_used_rect().has_area(),name+" nonempty")
		if name in ["sword", "shield"]:
			# The weapon cutouts keep the master's edge alpha.
			continue
		if name in ["hand_grip", "hand_control"]:
			# The master cutouts retain their original alpha and registration margins.
			var expected := Rect2i(1,12,235,193) if name == "hand_grip" else Rect2i(1,2,222,154)
			var cell := Vector2i(240,216) if name == "hand_grip" else Vector2i(240,156)
			check(image.get_size() == cell and image.get_used_rect() == expected,
				name+" master cutout keeps its fixed cell and registration margins")
			continue
		var binary := true
		for y in image.get_height():
			for x in image.get_width():
				var a := image.get_pixel(x,y).a
				if a != 0 and a != 1: binary = false
		check(binary,name+" binary alpha")
	_check_plate_edges()
	_check_machine_layers()
	var normal := Art.tex("cannon_housing").get_image()
	var damaged := Art.tex("cannon_housing_damaged").get_image()
	var same_alpha := true
	var difference := 0
	for y in normal.get_height():
		for x in normal.get_width():
			if normal.get_pixel(x,y).a != damaged.get_pixel(x,y).a: same_alpha = false
			if normal.get_pixel(x,y) != damaged.get_pixel(x,y): difference += 1
	check(same_alpha and difference > 10,"damage changes material but preserves housing outline")
	check(_brightest(normal) > _brightest(Art.tex("pauldron").get_image())+0.12,"destructible turret has brighter faces than pauldron")
	check(_brightest(Art.tex("cannon_broken").get_image()) < _brightest(normal)-0.2,"destroyed turret is dim")
	var whole := Art.tex("heart").get_image()
	var inner := Art.tex("heart_inner").get_image()
	var facets: Array[Image] = []
	for k in 12: facets.append(Art.tex("heart_facet_%02d"%k).get_image())
	var partitions := true
	for y in 96:
		for x in 96:
			var count := 1 if inner.get_pixel(x,y).a > 0 else 0
			for facet in facets:
				if facet.get_pixel(x,y).a > 0: count += 1
			if count != (1 if whole.get_pixel(x,y).a > 0 else 0): partitions = false
	check(partitions,"inner plus 12 removable facets exactly partition heart")
	var hem := Art.tex("cloak_edge").get_image()
	var cloak := Art.tex("cloak").get_image()
	var follows_cloth := true
	for y in hem.get_height():
		for x in hem.get_width():
			if hem.get_pixel(x,y).a > 0 and cloak.get_pixel(x,y).a == 0: follows_cloth = false
	check(follows_cloth,"animated hem stays on cloth silhouette")
	StageArt.warm()
	check(StageArt.cache.size() == 6,"six stage textures cached")
	for name in StageArt.NAMES:
		var image := StageArt.tex(name).get_image()
		check(image.get_used_rect().has_area(),"stage "+name+" nonempty")
		var binary := true
		for y in image.get_height():
			for x in image.get_width():
				var a := image.get_pixel(x,y).a
				if a != 0 and a != 1: binary = false
		check(binary,"stage "+name+" binary alpha")
		if name != "platform": check(_brightest(image) < 0.32,"background material stays restrained "+name)
	check(_brightest(StageArt.tex("platform").get_image()) > _brightest(StageArt.tex("wall").get_image())+0.1,"starting platform edge separates from wall")
	var bg = load("res://scripts/background.gd").new()
	root.add_child(bg)
	var spires: Array = bg.spires.duplicate()
	var chains: Array = bg.chains.duplicate()
	bg.set_observer(true)
	check(bg.observer and not bg.orbit,"observer background enabled")
	bg.set_orbit(true)
	bg.set_observer(false)
	check(not bg.observer and bg.orbit,"orbit theme retains its own background")
	bg.set_orbit(false)
	bg.set_observer(true)
	check(bg.spires == spires and bg.chains == chains and bg.motes.size() == 36,"theme switching preserves parallax objects and dust")
	bg.free()
	var ground = load("res://scripts/ground.gd").new()
	root.add_child(ground)
	var platform: Vector2 = ground.plat_center
	ground.set_observer(true)
	ground.set_orbit(true)
	ground.set_observer(false)
	check(ground.orbit and not ground.observer and ground.plat_center == platform,"ground theme does not move platform")
	ground.free()
	var boss = load("res://scripts/colossi/observer.gd").new()
	root.add_child(boss)
	for side in 2:
		var hip: Vector2 = boss.HIPS[side]
		var ankle: Vector2 = boss.leg_ankle(side)
		var knee: Vector2 = boss.knee_of(side)
		check(knee.distance_to(Geometry2D.get_closest_point_to_segment(knee,hip,ankle)) < 1.0,"neutral knee stays on upright leg axis")
		check(boss.foot_rect(side).position.y > 0,"visual lower legs extend beneath lava")
	check(is_equal_approx(boss.sword_rest_ang(),PI*0.5),"dormant sword rests vertically")
	var dormant_emitter: Vector2 = boss.shield_center()
	var dormant_palm := Machine.palm(boss.wrist_angle)
	boss.awake = true
	boss.wake_k = 1.0
	for x in [-1100.0,1100.0]:
		boss.look_at = Vector2(x,-1700)
		check(absf(boss.sword_rest_ang()-PI*0.5) > 0.08 and absf(boss.sword_rest_ang()-PI*0.5) < 0.2,"awake sword uses restrained guard angle")
	check(boss.knee_of(0).distance_to(Geometry2D.get_closest_point_to_segment(boss.knee_of(0),boss.HIPS[0],boss.leg_ankle(0))) < 25.0,"awake stance has shallow knee bend")
	check(boss.shield_center().is_equal_approx(Machine.world(Machine.SHIELD_PIXEL)),"shield effect and round origin share the master emitter")
	for grip in [false,true]:
		var hand := Art.tex("hand_grip" if grip else "hand_control").get_image()
		var pivot := Vector2i(Art.hand_pivot(grip)*Vector2(hand.get_size()))
		check(hand.get_pixelv(pivot).a >= 0.98,"registered wrist lies inside cuff")
		check(Art.hand_size(grip).x >= 400,"hand silhouette remains readable")
	var sword = boss.Greatsword.new()
	boss.start_attack(sword)
	for phase in ["rise","set","warn","swing","hold","fling","stuck","return"]:
		sword.phase = phase
		for k in 30:
			var before := Machine.palm(boss.wrist_angle)
			boss._step_phase(1.0/60.0)
			var after := Machine.palm(boss.wrist_angle)
			check(after.distance_to(dormant_palm) < 38,"the wrist cue remains small")
			check(after.distance_to(before) < 8,"no sudden hand jump across sword phases")
		if phase == "warn":
			check(Machine.palm(boss.wrist_angle).y < dormant_palm.y-16,"hand rises during sword warning")
	boss.sword_ang = PI*0.5
	boss.sword_piv = boss.HEART_POS-Vector2.DOWN*(boss.HILT_GAP+boss.BLADE_L*0.85)
	sword.phase = "stuck"
	check(boss.sword_embedded(),"stuck blade is occluded by heart")
	sword.phase = "swing"
	check(not boss.sword_embedded(),"live swing is never occluded")
	sword.phase = "return"
	boss.sword_piv.x += 400
	check(not boss.sword_embedded(),"withdrawn blade leaves heart occlusion")
	check(boss.shield_center() == dormant_emitter,"visual guard pose preserves ring emitter")
	boss.atk = null
	check(boss.eye_color() == Color.WHITE,"quiet eyes are white")
	for side in 2:
		var shoulder: Vector2 = boss.SHOULDERS[side]
		var cap: Vector2 = boss.pauldron_center(side)
		check(cap.y < shoulder.y and cap.y+boss.PAULDRON_SIZE.y*0.5 > shoulder.y,"pauldron encloses shoulder from above")
		check(boss.cannon_base(side).is_equal_approx(Machine.world(Machine.GUN_SEATS[side])),"turret pivot stays at the illustrated seat")
		check(Geometry2D.is_point_in_polygon(boss.part_pos(side), Machine.gun_outline(side)),"target stays inside the illustrated turret")
	boss.look_at = Vector2(-1200,-2900)
	var left_up: Vector2 = boss.eyes_offset()
	boss.look_at = Vector2(1200,-1700)
	var right_down: Vector2 = boss.eyes_offset()
	check(left_up.x < -20 and right_down.x > 20,"both eyes clearly follow left and right")
	check(left_up.y < 0 and right_down.y > 0,"eyes follow above and below in tilted head coordinates")
	check(absf(left_up.x) <= 26 and absf(right_down.y) <= 15,"gaze remains bounded inside visor")
	for kind in ["homing","halo","rings","sword"]:
		var attack
		if kind == "homing": attack = boss.Homing.new()
		elif kind == "halo": attack = boss.HaloShot.new()
		elif kind == "rings": attack = boss.Rings.new(boss.shield_center())
		else: attack = boss.Greatsword.new()
		boss.start_attack(attack)
		var expected: Color = boss.EYE_GOLD if kind in ["homing","halo"] else (boss.EYE_PURPLE if kind == "rings" else boss.MeleeWarn.C)
		check(boss.eye_color() == expected,"eye color identifies "+kind)
		if kind == "sword":
			attack.phase = "stuck"
			check(boss.eye_color() == Color.WHITE,"intercepted sword stops advertising a melee threat")
	boss.atk = null
	var ring = boss.Rings.new(boss.shield_center())
	ring.boss = boss
	ring.t = ring.wind+0.1
	boss.lingering.assign([ring])
	check(boss.eye_color() == boss.EYE_PURPLE,"lingering ring keeps purple eyes")
	ring.dodged_rings.append(0)
	check(boss.eye_color() == Color.WHITE,"absorbed ring releases eye warning")
	boss.lingering.clear()
	boss.shots.spawn(Vector2(0,-1500),Vector2.DOWN,5)
	check(boss.eye_color() == boss.EYE_GOLD,"remaining enemy projectile keeps gold eyes")
	boss.shots.mine[0] = 1
	check(boss.eye_color() == Color.WHITE,"returned projectile is not an enemy warning")
	boss.free()
	if OS.get_cmdline_user_args().has("--packaged"):
		check(not FileAccess.file_exists("res://art/source/observer/upper-source.png"),"source excluded")
		check(not FileAccess.file_exists("res://tools/art/export_observer.gd"),"export tool excluded")
		check(not FileAccess.file_exists("res://art/source/observer/environment-source.png"),"environment source excluded")
		check(not FileAccess.file_exists("res://art/source/observer/hands-source.png"),"new hand source excluded")
		check(not FileAccess.file_exists("res://art/source/observer/body-sharp-source.png"),"new body source excluded")
	print("OBSERVER ART checked ",checks," FAILS ",fails)
	quit(0 if fails == 0 else 1)

func _check_machine_layers() -> void:
	Machine.warm()
	check(Machine.textures.size() == 21,"all machine giant layers cached")
	for texture in Machine.textures.values():
		check(texture != null and texture.get_image().get_used_rect().has_area(),"machine layer is nonempty")
	var sword := Machine.tex("sword").get_image()
	var symmetrical := sword.get_size() == Vector2i(192,544)
	for y in sword.get_height():
		for x in sword.get_width()/2:
			symmetrical = symmetrical and sword.get_pixel(x,y) == sword.get_pixel(191-x,y)
	check(symmetrical and sword.get_used_rect().end.y == 521,"machine sword is mirrored and fits the existing blade tip")
	for side in ["left","right"]:
		var intact := Machine.tex("gun_"+side).get_image()
		var damaged := Machine.tex("gun_"+side+"_damaged").get_image()
		check(intact.get_used_rect() == damaged.get_used_rect() and intact.get_data() != damaged.get_data(),"damaged gun keeps its silhouette")
	var body := Machine.tex("body").get_image()
	check(body.get_size() == Vector2i(Machine.SIZE),"body uses the registered world canvas")
	for side in 2:
		var muzzle := Vector2i(Machine.MUZZLE_PIXELS[side])
		var name := "gun_left" if side == 0 else "gun_right"
		var gun := Machine.tex(name).get_image()
		var local := muzzle-Vector2i(Machine.GUN_BOXES[side].position)
		check(gun.get_pixelv(local).a > 0.9 and gun.get_pixelv(local).get_luminance() < 0.18,"fixed projectile origin is inside the dark drawn bore")
		check(body.get_pixelv(muzzle).a == 0.0,"destroyable muzzle does not remain in the body")
	check(body.get_pixelv(Vector2i(Machine.CORE_PIXEL)).r < 0.35,"body receiver does not retain a lit core")
	for eye in Machine.EYE_PIXELS:
		check(body.get_pixelv(Vector2i(eye)).r < 0.25,"eyes are independent from the head art")


func _check_plate_edges() -> void:
	var sword := Art.tex("sword").get_image()
	var shield := Art.tex("shield").get_image()
	var torso := Art.tex("torso").get_image()
	var pauldron := Art.tex("pauldron").get_image()
	check(sword.get_size() == Vector2i(192,544) and sword.get_used_rect() == Rect2i(9,8,170,513),
		"master sword fits the registered canvas")
	check(shield.get_size() == Vector2i(320,640) and shield.get_used_rect().end.y == 620,
		"master shield keeps its registered canvas and floor contact")
	var crown_ink := Color8(22,36,49)
	var crown_continuous := true
	for y in range(22,94):
		var left := 35
		var right := 284
		while left < 160 and shield.get_pixel(left,y).a == 0.0:
			left += 1
		while right > 160 and shield.get_pixel(right,y).a == 0.0:
			right -= 1
		crown_continuous = crown_continuous and shield.get_pixel(left,y) == crown_ink and shield.get_pixel(right,y) == crown_ink
	check(crown_continuous and shield.get_pixel(160,31).r > 0.65,
		"shield crown has an unbroken outline and a clean brass inset")
	check(torso.get_size() == Vector2i(640,768) and torso.get_used_rect() == Rect2i(88,56,462,662),
		"cuirass keeps its registered canvas and extents")
	check(pauldron.get_size() == Vector2i(256,128) and pauldron.get_used_rect() == Rect2i(18,16,220,95),
		"master pauldron keeps its registered width and cannon seat")
	check(pauldron.get_pixel(128,16) == Color("101e2c") and pauldron.get_pixel(18,74) == Color("101e2c")
		and pauldron.get_pixel(237,74) == Color("101e2c"), "pauldron crown and sides keep their dark rim")
	var torso_rim := Color("101e2c")
	var torso_edges := true
	for y in [160, 240, 310, 380, 460]:
		var left := 88
		var right := 549
		while left < 320 and torso.get_pixel(left,y).a == 0.0:
			left += 1
		while right > 320 and torso.get_pixel(right,y).a == 0.0:
			right -= 1
		torso_edges = torso_edges and torso.get_pixel(left,y) == torso_rim and torso.get_pixel(right,y) == torso_rim
	check(torso_edges and torso.get_pixel(320,336) == torso_rim,
		"master cuirass keeps its exposed rim and an empty frame behind the core")
	var jewel := shield.get_pixel(160,320)
	check(jewel.a >= 0.98 and jewel.r > jewel.g * 1.4,
		"master jewel stays centered on the shield firing point")
	var guard_row := roundi(Art.SWORD_GUARD_OFFSET * 0.5)
	check(sword.get_pixel(96,guard_row).a >= 0.98 and sword.get_pixel(96,guard_row + 409).a >= 0.4,
		"master guard and tip stay on the registered centerline")

func _brightest(image: Image) -> float:
	var value := 0.0
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x,y)
			if c.a > 0: value = maxf(value,c.get_luminance())
	return value

func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  ",label)
