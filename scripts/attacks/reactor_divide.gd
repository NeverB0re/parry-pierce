extends "res://scripts/attacks/attack.gd"
## 양분 (마지막 보스): 중앙 탑이 열려 **아주 굵은 보라 광선**이 용암까지 내리꽂혀 경기장을 둘로 가른다 (패리 불가).
## 너무 굵어 돌진 한 번의 무적으로 건널 수 없고, 퍼펙트 회피(완전 동조)도 안 된다. 빛은 탑 속에도 차 있어 위로도 못 넘는다
## 갈라진 동안 광선에 자극된 용암에서 유도탄이 솟고(reactor_geyser.gd), 좁아진 반쪽으로 탄막과 저격이 번갈아 온다 (순서는 PLAN, 쏘는 일은 boss.divide_cue 가 맡는다)
## 단계: warn → on → fade. 달아오른 방열판이 부서지면 cut() 으로 일찍 꺼진다
## 발악에서는 탑이 아니라 멎은 드릴의 끝에서 나온다 (boss.beam_top·beam_column)
## boss 에 필요한 것: body_y, mouth_y(), beam_top(), beam_column(), FLOOR_Y, divide_cue(name, ppos)

const WARN := 1.2
const ON := 7.4
const FADE := 0.4
const HALF := 170.0                  # 판정 반폭 (폭 340: 돌진 한 번의 무적 거리보다 굵다)
const COLUMN := 120.0                # 탑 속 빛기둥의 반폭
const PLAN := [[0.2, "lava"], [2.2, "rows"], [3.0, "snipe"], [4.3, "lava"], [6.0, "snipe2"]]
const C_UNPARRY_CORE := Color("dba9f6")   # VIOLET[5]

var cue := 0
var top_y := INF                     # 줄기가 시작하는 높이 (꺼지는 동안은 마지막 자리 그대로)


func _init() -> void:
	kind = "divide"
	phase = "warn"


func step(_dt: float, ppos: Vector2) -> void:
	if phase != "fade" or top_y == INF:
		top_y = boss.beam_top()
	match phase:
		"warn":
			if t >= WARN:
				set_phase("on")
				boss.emit(Ev.BEAM, Vector2(0, boss.mouth_y()))
		"on":
			while cue < PLAN.size() and t >= PLAN[cue][0]:
				boss.divide_cue(PLAN[cue][1], ppos)
				cue += 1
			if t >= ON:
				set_phase("fade")
		"fade":
			if t >= FADE:
				boss.finish_attack()


## 방열판이 부서져 광선이 끊긴다
func cut() -> void:
	if phase != "fade":
		set_phase("fade")


func strand_width() -> float:
	return HALF * 2.0


func beam_hit(p: Vector2, r: float) -> Vector2:
	if phase != "on":
		return Vector2.ZERO
	var column: float = boss.beam_column()
	var half := HALF if p.y >= boss.mouth_y() else (column if column > 0.0 else COLUMN)
	if absf(p.x) >= half + r:
		return Vector2.ZERO
	return Vector2(1.0 if p.x >= 0.0 else -1.0, 0.0)


func unparry_point(ppos: Vector2) -> Vector2:
	if phase == "fade":
		return Vector2.INF
	return Vector2(0.0, clampf(ppos.y, boss.body_y, boss.FLOOR_Y))


func draw() -> void:
	var c: CanvasItem = boss.ink
	var top: float = boss.mouth_y()
	var bot: float = boss.FLOOR_Y + 60.0
	var bt: float = boss.t
	match phase:
		"warn":                                          # 광선 자리: 양쪽 테두리 점선이 점점 짙어진다
			var k := clampf(t / WARN, 0.0, 1.0)
			var blink := 0.6 + 0.4 * sin(bt * 18.0)
			var mid := CombatArt.DotFx.snap(Vector2.ZERO).x                # 줄기의 가운데 칸: 양쪽 점선이 줄기에서 똑같이 떨어진다
			var half := roundf(HALF / CombatArt.U) * CombatArt.U
			c.draw_rect(Rect2(mid - half, top, half * 2.0, bot - top), Color(CombatArt.P.VIOLET[3], 0.12 + 0.12 * k))
			var y := bot
			while y > top:
				for x in [mid - half, mid + half]:
					CombatArt.DotFx.line(c, Vector2(x, y - 40.0), Vector2(x, y), CombatArt.DotFx.fade(C_UNPARRY_CORE, (0.3 + 0.5 * k) * blink), 1.0, 0.0)
				y -= 80.0
		"on", "fade":
			var a := 1.0 if phase == "on" else 1.0 - clampf(t / FADE, 0.0, 1.0)
			_draw_beam(c, top_y if top_y != INF else boss.beam_top(), bot, a)


## 굵은 줄기: 안쪽은 하얗고 가장자리는 층마다 다르게 일렁인다. 주둥이와 용암에 닿는 곳은 납작한 타원으로 번진다.
## 가장 바깥 층의 가장 넓은 자리가 판정 폭(HALF)이다.
const LAYERS := [[1.0, 2, 0.05], [0.92, 3, 0.05], [0.78, 4, 0.04], [0.66, 5, 0.03], [0.52, 6, 0.03]]      # [폭, 보라 단계, 일렁임]
const SLICE := 6                              # 한 켜의 높이 (도트)

func _draw_beam(c: CanvasItem, top: float, bot: float, a: float) -> void:
	const U := CombatArt.U
	var o := CombatArt.DotFx.snap(Vector2(0.0, top))
	var n := ceili((bot - o.y) / (U * SLICE))
	var run := int(boss.t * 30.0)             # 켜가 아래로 흐른다
	for l in LAYERS:
		for k in n:
			var wob := 0.5 + 0.5 * sin((k - run) * 0.9 + l[1] * 1.7) * cos((k - run) * 0.37 + l[1])
			var w := roundf(HALF * a * (l[0] - l[2] * wob) / U)
			if w >= 1.0:
				c.draw_rect(Rect2(o.x - w * U, o.y + k * SLICE * U, w * 2.0 * U, SLICE * U), CombatArt.P.VIOLET[l[1]])
	for q in 14:                                  # 줄기를 타고 떨어지는 빛 알갱이
		var at := CombatArt.DotFx.snap(Vector2(HALF * 0.46 * sin(q * 2.4), top + fposmod(boss.t * (900.0 + q * 60.0) + q * 173.0, bot - top)))
		c.draw_rect(Rect2(at, Vector2(U, U * 4.0) * 1.0), CombatArt.P.VIOLET[4])
	for e in [[o.y, CombatArt.P.VIOLET], [CombatArt.DotFx.snap(Vector2(0.0, boss.FLOOR_Y)).y, CombatArt.P.AMBER]]:
		_oval(c, Vector2(o.x, e[0]), 1.2 * a, 7, e[1][4])
		_oval(c, Vector2(o.x, e[0]), 0.75 * a, 4, e[1][6])


## 도트 줄로 쌓은 납작한 타원 (폭 = HALF 배수, 높이 = 위아래 도트 수)
func _oval(c: CanvasItem, at: Vector2, wide: float, tall: int, col: Color) -> void:
	const U := CombatArt.U
	for j in range(-tall, tall):
		var w := roundf(HALF * wide * sqrt(1.0 - pow((j + 0.5) / tall, 2.0)) / U)
		if w >= 1.0:
			c.draw_rect(Rect2(at.x - w * U, at.y + j * U, w * 2.0 * U, U), col)
