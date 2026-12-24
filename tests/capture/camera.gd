extends SceneTree
# 카메라 규칙 비교 (창 모드, 자동 종료): 보스마다 플레이어를 바닥·가운데·천장에 두고 옛 규칙(old)과 지금 규칙(new)을 찍는다
# 인자: -- --notutorial --out=<dir> --stages=0,1,...  진행 저장·플레이 기록은 끈다
const SPOTS := {"floor": Vector2(700, -160), "mid": Vector2(500, -1000), "top": Vector2(-600, -2900)}
const SETTLE := 90
var main
var n := 0
var out := ""
var plan := []
var idx := 0
var from := -1


func _initialize() -> void:
	var stages := "0,1,2,3,4,5"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--stages="):
			stages = a.trim_prefix("--stages=")
	for s in stages.split(","):
		for k in SPOTS:
			for rule in ["old", "new"]:
				plan.append([int(s), k, rule])
	main = load("res://main.tscn").instantiate()
	root.add_child(main)


func _process(_d: float) -> bool:
	n += 1
	if n == 2:
		main.tele.enabled = false
		var pr = main.Profile.new()
		pr.persist = false
		main.profile = pr
		main.world.profile = pr
		main.title.close()
	if n < 4:
		return false
	if idx >= plan.size():
		quit()
		return false
	var pl: Array = plan[idx]
	var p = main.player
	if from < 0:
		from = Engine.get_physics_frames()
		main.set_physics_process(true)
		main.start_stage(pl[0])
		main.debug.god = true
		p.reset(SPOTS[pl[1]], false)
		p.on_platform = false
	main.boss.next_t = 999.0
	main.hud.clear_banner()
	p.vel = Vector2.ZERO
	p.position = SPOTS[pl[1]]
	var local := Engine.get_physics_frames() - from
	if local >= SETTLE and pl[2] == "old":       # 옛 규칙: 플레이어 80 위를 그대로 따라간다
		main.set_physics_process(false)
		main.cam.limit_bottom = 90
		main.cam.position = p.position + Vector2(0, -80)
	if local >= SETTLE + 4:
		root.get_texture().get_image().save_png("%s/cam_%s_%s_%s.png" % [out, main.Stages.LIST[pl[0]]["id"], pl[1], pl[2]])
		idx += 1
		from = -1
	return false
