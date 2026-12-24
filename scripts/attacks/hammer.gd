extends "res://scripts/attacks/tentacle.gd"
## 몸통 내려치기 (근접, 회피 불가): 촉수가 플레이어 위에서 몸통을 가로로 길게(약 1040px) 눕혀 들었다가, 도끼질하듯 통째로 내려친다.
## 화면이 가로로 넓으므로 옆으로 막대 끝 밖까지 빠지거나, 막대가 멈추는 선 아래로 내려가야 한다. 막대가 들려 멈춘 동안(set·warn)·내려오는 동안 몸통 어디든 차지 강습으로 요격.
## 단계: prep(들어 올리며 플레이어를 따라감) → set → warn → strike(내려침, 판정) → lie(무해) → 끝. fast: 코어 페이즈 소용돌이용
## 척추: 0~3 = 뿌리에서 막대 한쪽 끝으로 둥글게 돌아 들어오는 연결부, 4~11 = 가로 막대 (판정). 막대는 도끼 자루처럼 조금 휘어 들렸다가 내려치며 펴진다

const PREP := 0.45                   # 준비 동작은 빠르게 (경고 없음, v0.124)
const PREP_TRACK := 0.7
const SET := 0.3
const WARN := 0.8                    # 멈춘 뒤 경고를 충분히 (요격 대비)
const STRIKE := 0.3
const LIE := 0.4
const HALF_LEN := 520.0              # 막대 반길이
const ABOVE := 520.0                 # 들어 올리는 높이 = 플레이어보다 이만큼 위
const BELOW := 380.0                 # 내려치고 멈추는 선 = 플레이어보다 이만큼 아래
const TOP_MIN := -2950.0
const STOP_MAX := -150.0
const BOW := 44.0                     # 들고 있는 동안 막대가 휜 정도: 뿌리 쪽은 이만큼 처지고 끝은 이만큼 들린다 (판정 반폭 안쪽)
const WHIP := 150.0                   # 내려치는 동안 끝이 뒤처지는 거리. 멈추는 순간에는 곧게 펴진다
const HALF := 46.0                   # 막대 판정 반폭

var cx := 0.0
var y_top := -1600.0
var y_stop := -800.0
var y_bar := -1600.0
var _from := PackedVector2Array()
var pin_x := NAN                      # 정해진 x 에 내려친다. NAN = 플레이어를 따라감
var follow = null                     # 연속 내려치기의 뒤 타: 첫 타(follow)가 겨눈 자리에 떨어진다
var stack := 0                        # 그때 첫 타 위로 겹겹이 들려 있는 순번 (막대가 겹쳐 보이지 않게)
const STACK_UP := 170.0


func _init(tent: int, fast := false, wait := 0.0, at_x := NAN) -> void:
	kind = "hammer"
	_grab([tent], "prep")
	hit_from = 4
	fixed_half = HALF
	delay = wait
	pin_x = at_x
	if fast:
		pace = 0.65


func _aim(ppos: Vector2) -> void:
	if follow != null:
		cx = follow.cx
		y_top = maxf(TOP_MIN, follow.y_top - STACK_UP * stack)
		y_stop = follow.y_stop
		y_bar = y_top
		return
	cx = clampf(ppos.x if is_nan(pin_x) else pin_x, -900.0, 900.0)
	y_top = clampf(ppos.y - ABOVE, TOP_MIN, -900.0)
	y_stop = minf(ppos.y + BELOW, STOP_MAX)
	y_bar = y_top


func _act(_dt: float, ppos: Vector2) -> void:
	var tm: float = _tempo()
	if _from.is_empty():
		_from = boss.spines[tents[0]].duplicate()
		_aim(ppos)
	match phase:
		"prep":
			var k := minf(1.0, t / (PREP * tm))
			if k < PREP_TRACK:
				_aim(ppos)
			boss.spines[tents[0]] = blend_wave(_from, _pose(BOW), k)
			if k >= 1.0:
				set_phase("set")
		"set":
			boss.spines[tents[0]] = _pose(BOW)
			if t >= SET * tm:
				set_phase("warn")
		"warn":
			boss.spines[tents[0]] = _pose(BOW)
			if t >= WARN * tm:
				set_phase("strike")
				boss.emit(Ev.SWING, Vector2(cx, y_top))
		"strike":
			var k := minf(1.0, t / STRIKE)
			y_bar = lerpf(y_top, y_stop, k * k)
			boss.spines[tents[0]] = _pose(BOW * (1.0 - k), WHIP * whip(k))
			if k >= 1.0:
				set_phase("lie")
				boss.emit(Ev.STOMP, Vector2(cx, y_stop))
		"lie":                                          # 부딪힌 반동으로 끝이 짧게 튀었다 눕는다 (무해)
			boss.spines[tents[0]] = _pose(0.0, 46.0 * exp(-9.0 * t) * absf(sin(t * 20.0)))
			if t >= LIE * maxf(tm, 0.7):
				boss.finish_attack()


## bow = 막대가 휜 정도, late = 끝이 위로 뒤처진 거리
func _pose(bow := 0.0, late := 0.0) -> PackedVector2Array:
	var root: Vector2 = boss.ROOTS[tents[0]]
	var s := -1.0 if root.x < cx else 1.0              # 뿌리 쪽 끝 = 막대의 시작
	var e := Vector2(cx + s * HALF_LEN, y_bar)
	var f := Vector2(cx - s * HALF_LEN, y_bar)
	var c1 := root + Vector2((e.x - root.x) * 0.5 + s * 160.0, clampf((y_bar - root.y) * 0.25, -260.0, 260.0))
	var c2 := e + Vector2(s * clampf(root.distance_to(e) * 0.5, 260.0, 520.0), 0.0)   # 막대와 같은 방향으로 들어와야 이음매가 꺾이지 않는다
	e.y += bow
	c2.y += bow * 2.0
	var sp := PackedVector2Array()
	for q in 4:
		sp.append(root.bezier_interpolate(c1, c2, e, q / 4.0))
	for j in 8:
		var u := j / 7.0
		sp.append(Vector2(lerpf(e.x, f.x, u), y_bar + bow * (1.0 - 2.0 * pow(u, 1.4)) - late * pow(u, 1.6)))
	return sp


func _track(ppos: Vector2) -> void:
	if is_nan(pin_x) and follow == null:
		_aim(ppos)
	elif follow != null and follow.phase != "strike" and follow.phase != "lie":   # 첫 타가 내려치기 전까지는 함께 움직인다
		_aim(ppos)


func _harmful() -> bool:
	return phase == "strike"


func _clashable() -> bool:
	return phase == "set" or phase == "warn" or phase == "strike"


func _push(_i: int, ppos: Vector2) -> Vector2:
	return Vector2(signf(ppos.x - cx) * 0.4, 1.0).normalized()


func melee_warning() -> bool:
	return delay <= 0.0 and (phase == "set" or phase == "warn")


## 예고: 막대가 내려치며 쓸고 갈 직사각형 (막대 위치 ~ 멈추는 선)
func draw() -> void:
	if delay > 0.0 or queued() or not (phase == "set" or phase == "warn"):   # 연타 대기 중인 타는 예고를 그리지 않는다 (다음 타만). 준비 동작(prep) 중엔 경고 없음
		return
	var c: CanvasItem = boss.ink
	var level := _warn_level(1 if phase == "set" else 2)
	var x0 := cx - HALF_LEN - HALF
	var x1 := cx + HALF_LEN + HALF
	var area := PackedVector2Array([Vector2(x0, y_top - HALF), Vector2(x1, y_top - HALF), Vector2(x1, y_stop + HALF), Vector2(x0, y_stop + HALF)])
	MeleeWarn.zone(c, area, level, boss.t)
	for sx in [-0.6, 0.6]:
		MeleeWarn.tag(c, Vector2(cx + sx * HALF_LEN, y_top + 120.0), level, boss.t, order)
