extends "res://scripts/attacks/attack.gd"
const Projectiles := preload("res://scripts/projectiles.gd")
## 역분사 돌풍 (강철 새 1페이즈의 맺는 박): 날개를 치켜들었다가 추진구를 앞으로 뿜는다. 피해는 없고 기체와 떠 있던 잔탄이 바깥으로 밀린다.
## 이동으로 이길 수 있는 세기이고 돌진하면 벗어난다. 용암 쪽으로는 밀지 않는다. 셀을 부순 쪽은 바람이 약해 숨을 곳이 된다.
## 바람 속으로 두 어깨 포대의 금색 탄이 박자를 맞춰 오고(바람에 밀리지 않는다), 날개가 흘린 잔탄 줄기가 바람을 타고 휘어 쏟아진다.

const WIND := 0.8
const BLOW := 3.0
const COOL := 0.25
const FORCE := 260.0                 # 초당 밀리는 거리
const WEAK := 0.45                   # 셀이 부서진 쪽
const GOLD_FROM := 0.45
const GOLD_GAP := 1.05               # 살아 있는 어깨가 한쪽씩 번갈아 쏘는 간격
const GOLD_SPEED := 390.0
const SHED_GAP := 0.34               # 잔탄 줄기 사이
const SHED_SPEED := 330.0
const C_AIR := Color("bfefff")

var golds := 0
var sheds := 0
var power := 0.0


func _init() -> void:
	kind = "bird_gust"
	phase = "wind"


func _push(p: Vector2) -> float:
	var x := clampf((p.x - boss.at.x) / 160.0, -1.0, 1.0)
	return x * FORCE * power * (WEAK if boss.cell_dead(0 if x < 0.0 else 1) else 1.0)


func step(dt: float, ppos: Vector2) -> void:
	match phase:
		"wind":
			boss.settle()
			boss.pose_want = [-0.62, -0.62]      # 한껏 치켜든다
			boss.fold_want = [0.0, 0.0]
			if t >= WIND:
				set_phase("blow")
				boss.emit(Ev.SUCTION, boss.at)
		"blow":
			power = move_toward(power, 1.0, dt * 3.0)
			var w := 0.16 - 0.3 * cos(t * 8.0)       # 몰아치는 날갯짓
			boss.pose_want = [w, w]
			if t >= 0.2 + sheds * SHED_GAP and t < BLOW - 0.3:
				for g in range(sheds % 2, 7, 2):
					for s in 2:
						if s * 7 + g in boss.live_guns(s):
							boss.shots.spawn(boss.cannon_origin(s * 7 + g), Vector2((-1.0 if s == 1 else 1.0) * (0.26 + 0.24 * sin(sheds * PI * 0.5)), 1.0) * SHED_SPEED * boss.bolt_mult(), 9.0, 0.0, 0.0, Projectiles.Kind.SMALL)
				if sheds % 2 == 0:               # 살아 있는 어깨 포대: 바람을 타는 잔탄 추가 견제 (부수면 사라진다)
					for c in boss.live_shoulders():
						var flip := 1.0 if c % 2 == 1 else -1.0
						var o: Vector2 = boss.cannon_origin(c)
						for a in [0.35, 0.78]:
							boss.shots.spawn(o, Vector2(sin(a) * flip, cos(a)) * (SHED_SPEED * 1.05) * boss.bolt_mult(), 9.0, 0.0, 0.0, Projectiles.Kind.SMALL)
				sheds += 1
			var guns: Array[int] = boss.live_shoulders()
			if guns.is_empty():
				guns = [5 + 7 * (golds % 2)]             # 어깨가 다 부서졌으면 날개 포구 하나가 대신한다
			var due := GOLD_FROM + golds * GOLD_GAP
			if due < BLOW - 0.2:
				var c: int = guns[golds % guns.size()]
				boss.arm(c, due - t)
				if t >= due:
					var o: Vector2 = boss.cannon_origin(c)
					boss.shots.spawn(o, (ppos - o).normalized() * GOLD_SPEED * boss.bolt_mult(), 8.0)
					boss.emit(Ev.BOLT, o)
					boss.fired(c, 0.6)
					golds += 1
			if t >= BLOW:
				set_phase("cool")
				boss.release()
		"cool":
			power = move_toward(power, 0.0, dt * 4.0)
			if t >= COOL:
				boss.wind = Vector2.ZERO
				boss.finish_attack()
				return
	boss.wind = Vector2(_push(ppos), 0.0)
	if power > 0.0:
		var shots: Projectiles = boss.shots
		for i in shots.size():
			if shots.kind[i] == Projectiles.Kind.SMALL and shots.mine[i] == 0:
				shots.pos[i] += Vector2(_push(shots.pos[i]) * dt, 0.0)


func draw() -> void:
	var c: CanvasItem = boss.ink
	if phase == "wind":                      # 바람이 불어 나갈 쪽을 옅은 줄로 먼저 보여 준다
		var k := t / WIND
		for s in [-1.0, 1.0]:
			for i in 5:
				var a := Vector2(boss.at.x + s * 160.0, -300.0 - i * 330.0)
				CombatArt.DotFx.line(c, a, a + Vector2(s * 560.0 * k, 0), Color(C_AIR, 0.28), 1.0, 0.0)
				CombatArt.DotFx.head(c, a + Vector2(s * 560.0 * k, 0), Vector2(s, 0), 7, 6.0, Color(C_AIR, 0.4))
		return
	for i in 34:
		var s := -1.0 if i % 2 == 0 else 1.0
		var y := -90.0 - fposmod(i * 197.0, 2300.0)
		var x := fposmod(i * 311.0 + boss.t * (900.0 + (i % 5) * 130.0), 1250.0)
		var weak: float = WEAK if boss.cell_dead(0 if s < 0.0 else 1) else 1.0
		var at := Vector2(boss.at.x + s * x, y)
		CombatArt.DotFx.line(c, at, at + Vector2(s * (90.0 + 70.0 * (i % 3)) * weak, 0), Color(C_AIR, 0.34 * power * weak), 1.0, 0.0)
