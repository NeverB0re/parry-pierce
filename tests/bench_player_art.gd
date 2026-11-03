extends SceneTree
## 실제 _draw 가상 함수 안에서 명령 생성 CPU 비용을 잰다. GPU·웹 성능 측정이 아니다.
## --baseline은 비교할 옛 player.gd와 hex_shield.gd를 logs/에 준비한 경우만 사용한다.
var frames := 0
var players: Array[Node2D] = []
var script_refs: Array[GDScript] = []
var contexts: Array[Node] = []
var configs := ["idle", "effects"]

class Context extends Node:
	const HEAT_MAX := 3
	var heat := 0.0
	var wingman_t := 0.0
	var player: Node2D
	func heat_level() -> float: return heat
	func wingman_pos() -> Vector2: return player.position + Vector2(40, 0)


func _initialize() -> void:
	Engine.max_fps = 0
	var paths := ["res://scripts/player.gd"]
	if OS.get_cmdline_user_args().has("--baseline"):
		paths.push_front("res://logs/player_baseline.gd")
	for path in paths:
		for config in configs:
			var script := GDScript.new()
			script.source_code = 'extends "%s"\nvar cpu_total := 0\nvar cpu_max := 0\nvar draws := 0\nfunc _draw() -> void:\n\tvar start := Time.get_ticks_usec()\n\tsuper._draw()\n\tvar elapsed := Time.get_ticks_usec() - start\n\tcpu_total += elapsed\n\tcpu_max = maxi(cpu_max, elapsed)\n\tdraws += 1\n' % path
			if script.reload() != OK:
				quit(1)
				return
			script_refs.append(script)
			var context := Context.new()
			root.add_child(context)
			contexts.append(context)
			var p: Node2D = script.new()
			p.main = context
			context.player = p
			context.add_child(p)
			p.reset(Vector2.ZERO, false)
			if config == "effects":
				context.heat = 0.95
				context.wingman_t = 3.0
				p.buffed = true
				p.buff_strong = true
				p.buff_t = 3.0
				p.chain = 3
				p.chain_t = 3.0
				p.quick_t = 2.0
				p.dash_t = 0.2
				p.dash_kind = "power"
				p.perfect_dash = true
				p.stats.reflect = true
				for i in 14:
					p.trail.append(Vector2(-i * 12, 0))
			players.append(p)


func _process(_dt: float) -> bool:
	frames += 1
	for p in players:
		p.queue_redraw()
		if frames == 30:
			p.cpu_total = 0
			p.cpu_max = 0
			p.draws = 0
	if frames == 180:
		for i in players.size():
			var p := players[i]
			print("DRAW CPU ", "baseline" if players.size() == 4 and i < 2 else "current", " ", configs[i % 2], " n=", p.draws, " mean_us=", float(p.cpu_total) / maxi(1, p.draws), " max_us=", p.cpu_max)
		quit()
	return false
