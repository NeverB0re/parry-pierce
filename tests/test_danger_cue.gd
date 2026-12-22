extends SceneTree
## 위험 예고음 검사: 보라 광선·파동·근접이 터지기 전에 "삐빅"이 먼저 울렸는지 보스 여섯을 돌려 확인한다.
## 소리를 내는 대신 어떤 소리가 몇 초에 불렸는지 적는 sfx 를 끼운다 (벽시계와 무관).

const DT := 1.0 / 60.0
const SECONDS := 240.0
const LEAD_MIN := 0.25               # 듣고 움직일 최소 시간
const LEAD_MAX := 4.0

class Recorder extends "res://scripts/sfx.gd":
	var now := 0.0
	var log: Array = []                 # [시각, 이름]
	var held: Array = []
	func _play(name: String, _db: float, _pitch: float) -> void:
		log.append([now, name])
	func stop_cue(name: String) -> void:
		held.append([now, name])

var main
var rec: Recorder
var checks := 0
var fails := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.tutorial.enabled = false
	main.profile.persist = false
	main.set_physics_process(false)
	rec = Recorder.new()
	root.add_child(rec)
	main.sfx = rec
	await process_frame
	seed(20261222)
	for stage in main.Stages.LIST.size():
		_stage(stage)
	print("test_danger_cue checks=", checks, " FAILS ", fails)
	quit(1 if fails > 0 else 0)


func _stage(stage: int) -> void:
	var id: String = main.Stages.LIST[stage]["id"]
	rec.now = 0.0
	rec.log.clear()
	main.start_stage(stage)
	var boss = main.boss
	var p = main.player
	p.reset(Vector2(300.0, -1400.0), false)
	rec.log.clear()
	var kinds := {}
	var warned := {}
	var opened := false
	while rec.now < SECONDS and not boss.dead:
		rec.now += DT
		p.invuln = 99.0
		main.lives = 3
		p.on_platform = false
		p.vel = Vector2.ZERO
		p.position = Vector2(300.0 + 260.0 * sin(rec.now * 0.9), -1450.0 + 230.0 * cos(rec.now * 1.3))
		if not opened and rec.now > SECONDS * 0.5:   # 뒤 절반은 부위가 부서진 뒤의 패턴
			opened = true
			for i in boss.part_count():
				boss.damage_part(i, 99)
		for a in boss.active_attacks():
			kinds[a.kind] = true
		main._physics_process(DT)
		for a in boss.active_attacks():
			var one := {}
			main.DangerCue._add(a, one)
			if not one.is_empty():
				warned[a.kind] = true
	var last := -99.0
	var count := {}
	var least := 99.0
	for e in rec.log:
		if e[1] == "danger" or e[1] in rec.HELD_CUES:
			count[e[1]] = int(count.get(e[1], 0)) + 1
	var alarms: Array = rec.log.filter(func(e): return e[1] == "danger").map(func(e): return e[0])
	for e in rec.log:
		var name: String = e[1]
		var kind := name.trim_prefix(id + "_")
		if not (name in ["beam", "dash_big"] or (name != kind and kind in ["beam", "swing", "press", "ring"])):
			continue
		if id == "satellite" and kind == "ring":   # 결계가 다시 닫히는 소리 (공격이 아니다)
			continue
		count[name] = int(count.get(name, 0)) + 1
		last = -99.0
		for at in alarms:
			if at <= e[0] - LEAD_MIN:
				last = at
		var lead: float = e[0] - last
		least = minf(least, lead) if lead < 90.0 else least
		_check(lead <= LEAD_MAX, "%s: %s at %.2f warned (lead %.2f)" % [id, name, e[0], lead])
	_check(int(count.get("danger", 0)) > 0, "%s: danger cue is used" % id)
	if id in ["fortress", "carrier"]:
		_check(int(count.get(id + "_charge", 0)) > 0, "%s: main gun charge is used" % id)
	print("  %s kinds=%s warned=%s count=%s min lead=%.2f end=%.0f" % [id, kinds.keys(), warned.keys(), count, least, rec.now])


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  ", what)
