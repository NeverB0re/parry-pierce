extends "res://scripts/attacks/attack.gd"
const Projectiles := preload("res://scripts/projectiles.gd")
## 대칭 포격 (강철 새 1페이즈의 여는 박): 두 날개가 거울처럼 함께 쏘아 화면에 무늬를 그린다.
## 첫째·셋째 물결 = 마름모 격자 (날개 바깥에서 안으로 차례로, 두 갈래씩), 둘째 물결 = 두 송이 꽃.
## 잔탄 무늬는 겨누지 않아 언제나 틈이 있고, 그 틈으로 금색 탄(패리)이 플레이어를 겨눠 들어온다.
## 셀이 부서진 날개는 포구 절반이, 부서진 어깨는 그쪽 금색 탄이 꺼진다.
## boss 에 필요한 것: live_guns(side), live_shoulders(), cannon_origin(c), arm(c, left), fired(c, power), pose_want, bolt_mult()

const WIND := 0.65
const STEP := 0.1
const WAVES := 3
const REST := 0.24                   # 두 물결 사이 (전환 공백 단축)
const LEAN := [0.24, 0.72]           # 양갈래 대칭 깃털이 화면 중앙과 외곽을 동시에 수놓는 각도 범위
const FEATHER_DA := [-0.048, 0.0, 0.048]   # 갈래당 3발 V자 강철 깃털 화살촉 각도
const FEATHER_V := [310.0, 355.0, 310.0]   # 가운데가 앞서는 V자 깃털 화살촉 속도
const PETAL_GUN := 3                 # 꽃의 한가운데가 되는 포구
const PETAL_N := 26
const PETAL_SPEED := 300.0
const GOLD_SPEED := 400.0
const LIFT := Vector2(-0.24, 0.14)   # 쏘는 동안 날개가 부드럽게 여닫혀 무늬 중심을 유지한다

var wave := 0
var shot := 0


func _init() -> void:
	kind = "bird_volley"
	phase = "wind"


## 이 물결의 n 번째 차례에 쏘는 포구 (한 날개 안의 번호)
func _gun(w: int, n: int) -> int:
	return n if w % 2 == 0 else 6 - n


## 이 물결의 n 번째 차례에 포구 g 가 쏘는가 (달구는 불빛과 실제 발사가 같은 표를 본다)
func _fires(w: int, n: int, g: int) -> bool:
	var now := _gun(w, n)
	if w % 2 == 0:
		return g == now
	return (g == now and (g == 4 or g == PETAL_GUN)) or (g == PETAL_GUN and now in [6, 0])


## 어깨 포대는 날개의 금색 탄 사이 박에 쏜다
func _shoulder_beat(w: int, n: int) -> bool:
	return _gun(w, n) in [1, 5]


## 앞으로 쏠 포구들을 남은 시간만큼 달군다. lead = 이 물결의 첫 발까지 남은 시간
func _arm(w: int, from: int, lead: float) -> void:
	for s in 2:
		for g in 7:
			if not s * 7 + g in boss.live_guns(s):
				continue
			for n in range(from, 7):
				if _fires(w, n, g):
					boss.arm(s * 7 + g, lead + n * STEP)
					break
	for n in range(from, 7):
		if _shoulder_beat(w, n):
			for c in boss.live_shoulders():
				boss.arm(c, lead + n * STEP, 0.3)
			break


func step(_dt: float, ppos: Vector2) -> void:
	if phase == "wind":
		boss.pose_want = [LIFT.x, LIFT.x]
		boss.fold_want = [0.0, 0.0]
		_arm(0, 0, WIND - t)
		if t >= WIND:
			set_phase("fire")
		return
	var k := smoothstep(0.0, 1.0, minf(1.0, t / (7.0 * STEP)))
	var w := -0.14 if wave % 2 == 1 else lerpf(LIFT.x, LIFT.y, k)
	boss.pose_want = [w, w]
	while shot < 7 and t >= shot * STEP:
		_fire(_gun(wave, shot), ppos)
		shot += 1
	if shot < 7:
		_arm(wave, shot, -t)
	elif wave + 1 < WAVES:
		_arm(wave + 1, 0, 7 * STEP + REST - t)
	var wait_tail := 0.08 if wave + 1 >= WAVES else REST
	if shot >= 7 and t >= 7 * STEP + wait_tail:
		wave += 1
		shot = 0
		t = 0.0
		if wave >= WAVES:
			boss.release()
			boss.finish_attack()


func _fire(g: int, ppos: Vector2) -> void:
	var m: float = boss.bolt_mult()
	for s in 2:
		var c := s * 7 + g
		if not c in boss.live_guns(s):
			continue
		var o: Vector2 = boss.cannon_origin(c)
		var flip := 1.0 if s == 1 else -1.0
		var any := false
		if wave % 2 == 0:
			var u := float(g) / 6.0
			var lean_a := lerpf(LEAN[0], LEAN[1], u if wave == 0 else (1.0 - u))
			for arm in [-1.0, 1.0]:                          # 양갈래 교차 깃털 커튼: 화면 중앙과 외곽을 동시에 풍성하게 채운다
				for j in FEATHER_DA.size():
					var a: float = lean_a * arm + float(FEATHER_DA[j])
					var d := Vector2(sin(a) * flip, cos(a))
					boss.shots.spawn(o, d * float(FEATHER_V[j]) * m, 9.0, 0.0, 0.0, Projectiles.Kind.SMALL)
			if g == 2:
				var dp := Vector2(sin(0.22) * -flip, cos(0.22))
				boss.shots.spawn(o, dp * 330.0 * m, 8.0, 0.0, 0.0, Projectiles.Kind.PURPLE)
			any = true
		elif g == PETAL_GUN:
			_petal(o, flip, m)
			any = true
		if g == 4:
			_gold(o, ppos, m)
			any = true
		if any:
			boss.fired(c, 0.6)
	if wave % 2 == 1 and (g == 6 or g == 0):  # 꽃은 세 겹: 앞뒤 겹은 살아 있는 가운데 포구가 이어 피운다
		for s in 2:
			var c := s * 7 + PETAL_GUN
			if c in boss.live_guns(s):
				_petal(boss.cannon_origin(c), 1.0 if s == 1 else -1.0, m)
				boss.fired(c, 0.6)
	if g in [1, 5]:                          # 어깨 포대: 거울 대칭 잔탄 부채 견제 (부수면 사라진다)
		for c in boss.live_shoulders():
			var o: Vector2 = boss.cannon_origin(c)
			var flip := 1.0 if c % 2 == 1 else -1.0
			for k in 3:
				var a := lerpf(0.28, 0.96, k / 2.0)
				var sv := 355.0 if k == 1 else 315.0
				boss.shots.spawn(o, Vector2(sin(a) * flip, cos(a)) * sv * m, 9.0, 0.0, 0.0, Projectiles.Kind.SMALL)
			boss.fired(c, 0.5)


func _gold(o: Vector2, ppos: Vector2, m: float) -> void:
	boss.shots.spawn(o, (ppos - o).normalized() * GOLD_SPEED * m, 8.0)
	boss.emit(Ev.BOLT, o)


## 꽃잎 네 장의 고리. 왼쪽은 거울상
func _petal(o: Vector2, flip: float, m: float) -> void:
	for i in PETAL_N:
		var a := TAU * (i + 0.5) / PETAL_N
		var v := PETAL_SPEED * (1.0 + 0.3 * cos(4.0 * a + shot * 0.5))
		boss.shots.spawn(o, Vector2(cos(a) * flip, sin(a)) * v * m, 9.0, 0.0, 0.0, Projectiles.Kind.SMALL)
