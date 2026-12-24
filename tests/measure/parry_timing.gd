extends "res://tests/test_rules.gd"
# 저격 발사음('빵!')이 나는 틱을 0으로 두고, 앞뒤 16틱(60틱 = 1초)에 패리를 누른 결과를 한 줄로 찍는다.
# P = PERFECT, n = 일반 패리, . = 맞음, ? = 아무 일 없음. 스피커 지연은 재지 못한다.
#   <Godot> --headless --path . -s tests/measure/parry_timing.gd -- --stages=0,1,2
func _process(_d: float) -> bool:
	if started:
		return false
	started = true
	main.debug.god = false
	var stages := [0, 1, 2]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stages="): stages = Array(a.trim_prefix("--stages=").split(",")).map(func(x): return int(x))
	for st in stages:
		for dist in [500.0, 1200.0, 2000.0]:
			if _open(st, dist)[2].y > -100.0:      # 용암 아래: 설 수 없는 자리
				print("SWEEP stage%d dist%d 건너뜀 (설 수 없는 자리)" % [st + 1, dist])
				continue
			var bang := _bang(st, dist)
			var line := ""
			for f in range(-16, 17):
				line += _one(st, dist, bang + f)
			print("SWEEP stage%d dist%d bang %.3fs  -16f %s +16f" % [st + 1, dist, bang * DT, line])
	quit()
	return true

func _open(st: int, dist: float) -> Array:
	if main.stage_idx != st or main.boss == null: main.start_stage(st)
	main.debug.god = false
	_air(Vector2(0, -900))
	main.hitstop = 0.0
	var spot := Vector2(0, -900)
	var s
	for pass_i in 2:                       # 첫 번째로 포구 위치를 알고, 두 번째에 그 거리에서 시작한다
		var b = main.boss
		if st == 2: s = _kraken_snipe_start(b, spot)
		elif st == 1: s = _volley_start(b, 3, spot)
		else: s = _snipe_start(b, 0, spot)
		_snipe_to_beat(b, s, spot)
		if pass_i == 0:
			var o: Vector2 = s.origin
			spot = o + (Vector2(-signf(o.x) * 0.35, 1.0).normalized() if st != 2 else o.direction_to(Vector2(0, -900))) * dist
			_air(spot)
			main.hitstop = 0.0
	return [main.boss, s, spot]

func _bang(st: int, dist: float) -> int:
	var a := _open(st, dist)
	for f in range(1, 90):
		a[0].step(DT, a[2])
		if a[1].fired: return f
	return -1

func _one(st: int, dist: float, press: int) -> String:
	var a := _open(st, dist)
	var p = main.player
	for f in range(1, 90):
		if f == press: p.parry_press()
		p.position = a[2]
		p.step(DT)
		p.position = a[2]
		a[0].step(DT, a[2])
		main._check_attacks()
		if p.aim_phase: return "P" if p.aim_perfect else "n"
		if p.stun > 0.0: return "."
	return "?"
