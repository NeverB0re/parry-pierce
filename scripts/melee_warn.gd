extends RefCounted
## 근접공격 예고 표시. 모든 근접공격(팔 휘두르기·프레스 …)이 같은 모양을 쓴다:
##   진홍색 빗금 위험구간 + 점멸하는 테두리 + ⚠ 표지. 글자는 쓰지 않는다 (설명은 튜토리얼). 화면 위 ⚠ 는 hud.gd 가 boss.melee_warning() 으로 따로 그린다.
## 색 규칙: 금 = 패리 가능, 검붉은 보라 = 패리 불가, 진홍 빗금 = 근접(돌진 무적으로 못 피함).
## 은은하게 (0.216 플레이 의견): 빗금은 성기고 가늘게, 테두리는 늘 한 칸. 뒤의 기체·탄이 먼저 보여야 한다
## 단계(level): 0 준비 중(윤곽만) → 1 위치 고정(빗금, 일정) → 2 곧 닿음(빗금·테두리가 빠르게 점멸)

const C := Color(1.0, 0.16, 0.12)         # 근접 = 진홍
const C_HOT := Color(1.0, 0.82, 0.7)      # 테두리 안쪽 밝은 선
const CombatArt := preload("res://scripts/combat_art.gd")
const DotFx := CombatArt.DotFx
const R := CombatArt.P.BLOOD

## 위험구간 poly (월드 좌표) 를 ci 에 그린다. 반드시 ci 의 _draw 안에서 부른다
static func zone(ci: CanvasItem, poly: PackedVector2Array, level: int, now: float) -> void:
	if poly.size() < 3:
		return
	var blink := 0.5 + 0.5 * sin(now * 26.0)
	var outline := poly.duplicate()
	outline.append(poly[0])
	if level >= 1:
		_hatch(ci, poly, R[2] if level == 1 or blink < 0.5 else R[3], now, 0.0 if level == 1 else 1.0)
	DotFx.path(ci, outline, R[2 if level == 0 else (3 if level == 1 or blink < 0.5 else 4)], 1.0)


## ⚠ 표지 (pos = 삼각형 중심). 글자 없음. order >= 0 (연타 순번)이면 아래에 점을 order + 1 개 찍는다
static func tag(ci: CanvasItem, pos: Vector2, level: int, now: float, order := -1) -> void:
	var a := 1.0 if level < 2 else 0.75 + 0.25 * sin(now * 24.0)
	var s := 44.0 if level >= 1 else 30.0
	CombatArt.DotFx.put(ci, CombatArt.DotFx.Dots.ONE["warning"], CombatArt.DotFx.snap(pos), Color(1, 1, 1, a))
	for k in order + 1:
		var q := pos + Vector2((k - order * 0.5) * 26.0, s * 0.62 + 24.0)
		q = CombatArt.DotFx.snap(q)
		CombatArt.DotFx.pip(ci, q, 3, R[0])
		CombatArt.DotFx.pip(ci, q, 2, R[7])


## 휘두르는 방향: 점선이 시작점(작은 네모)에서 끝까지 TRACE_TIME 동안 한 번 그어지고, 다 그어지면 끝에 화살촉이 선다 (prog = 0~1).
## 화면 밖으로 일부가 잘려도 시작점과 그어지는 방향으로 읽힌다.
## 점은 한 바퀴를 60의 배수로 나눈 자리에만 찍는다: 같은 간격으로 벌어진 줄기 여럿이 서로의 길을 지나가도 점이 겹쳐 떨어진다
const TRACE_TIME := 0.6

static func arc_trace(ci: CanvasItem, center: Vector2, r: float, a0: float, a1: float, prog: float) -> void:
	const U := CombatArt.U
	var col: Color = CombatArt.P.BONE[5]
	var step := TAU / (60.0 * maxf(1.0, roundf(TAU * r / (11.0 * U) / 60.0))) * signf(a1 - a0)
	var last := maxi(1, ceili((a1 - a0) / step - 0.01) - 1)            # 화살촉이 서는 점. 끝에서 이어지는 다음 줄기의 시작점과 겹치지 않게 한 칸 앞
	var pr := clampf(prog, 0.0, 1.0)
	var at := func(a: float) -> Vector2: return center + Vector2.from_angle(a) * r
	for q in range(1, last):
		if q * step / (a1 - a0) >= pr - 0.02:
			break
		_square(ci, at.call(a0 + q * step), 2.0, col)
	_square(ci, at.call(a0), 6.0, col)
	if pr < 1.0:
		_square(ci, at.call(lerpf(a0, a1, pr)), 4.0, col)
	else:
		var a := a0 + last * step
		var turn := a + signf(step) * PI * 0.5
		DotFx.tip(ci, at.call(a) - Vector2.from_angle(turn) * 2.0 * U, turn, col, 6)      # 밑에 깔린 점을 덮는다


## 도트 칸에 맞춘 정사각형 (size = 도트 수, 짝수)
static func _square(ci: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	size *= CombatArt.U
	ci.draw_rect(Rect2((at / CombatArt.U).round() * CombatArt.U - Vector2.ONE * size * 0.5, Vector2.ONE * size), color)


## 공격하는 촉수·팔 강조: 척추를 따라 진홍 테두리 (어느 몸통이 치는지 보인다)
static func limb(ci: CanvasItem, spine: PackedVector2Array, level: int, now: float) -> void:
	var blink := 1.0 if level < 2 else 0.6 + 0.4 * sin(now * 24.0)
	DotFx.path(ci, spine, R[4 if blink > 0.6 else 3], 1.0, 1.0, CombatArt.U, R[0])


## 위험 줄무늬: 45도 빗금이 다각형 안쪽만 천천히 흘러간다 (speed: 0 보통, 1 빠르게)
static func _hatch(ci: CanvasItem, poly: PackedVector2Array, color: Color, now: float, speed: float) -> void:
	var lo := poly[0]
	var hi := poly[0]
	for p in poly:
		lo = lo.min(p)
		hi = hi.max(p)
	var h := hi.y - lo.y
	var step := 16.0 * CombatArt.U                      # 도트로 딱 떨어지는 간격: 빗금마다 굵기와 계단이 똑같다
	var x := lo.x - h - fposmod(now * 36.0 * (1.0 + speed), step)
	while x < hi.x:
		var seg := PackedVector2Array([Vector2(x, hi.y), Vector2(x + h, lo.y)])
		for part in Geometry2D.intersect_polyline_with_polygon(seg, poly):
			var a := DotFx.on_grid(ci, part[0]) + Vector2(0.5 * CombatArt.U, 0.0)
			var n := roundf((part[-1].x - part[0].x) / CombatArt.U) * CombatArt.U
			ci.draw_line(a, a + Vector2(n, -n), color, 2.0 / sqrt(2.0) * CombatArt.U)      # 칸 경계를 지나는 45도 줄: 어느 줄에서나 가로 두 칸
		x += step
