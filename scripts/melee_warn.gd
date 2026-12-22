extends RefCounted
## 근접공격 예고 표시. 모든 근접공격(팔 휘두르기·프레스 …)이 같은 모양을 쓴다:
##   진홍색 빗금 위험구간 + 점멸하는 테두리 + ⚠ 표지. 글자는 쓰지 않는다 (설명은 튜토리얼). 화면 위 ⚠ 는 hud.gd 가 boss.melee_warning() 으로 따로 그린다.
## 색 규칙: 금 = 패리 가능, 검붉은 보라 = 패리 불가, 진홍 빗금 = 근접(돌진 무적으로 못 피함).
## 단계(level): 0 준비 중(윤곽만) → 1 위치 고정(빗금, 일정) → 2 곧 닿음(빗금·테두리가 빠르게 점멸)

const C := Color(1.0, 0.16, 0.12)         # 근접 = 진홍
const C_HOT := Color(1.0, 0.82, 0.7)      # 테두리 안쪽 밝은 선
const CombatArt := preload("res://scripts/combat_art.gd")
const R := CombatArt.P.BLOOD

## 위험구간 poly (월드 좌표) 를 ci 에 그린다. 반드시 ci 의 _draw 안에서 부른다
static func zone(ci: CanvasItem, poly: PackedVector2Array, level: int, now: float) -> void:
	if poly.size() < 3:
		return
	var blink := 0.5 + 0.5 * sin(now * 26.0)
	var outline := poly.duplicate()
	outline.append(poly[0])
	if level >= 1:
		_hatch(ci, poly, R[2] if level == 1 else R[3 if blink < 0.5 else 4], now, 0.0 if level == 1 else 1.0)
	ci.draw_polyline(outline, CombatArt.P.STEEL[0], 3.0 * CombatArt.U)
	ci.draw_polyline(outline, R[3] if level == 0 else R[5 if level == 1 or blink < 0.5 else 7], (1.0 if level < 2 else 2.0) * CombatArt.U)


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


## 휘두르는 방향: 흐릿한 점선이 시작점(속이 빈 작은 원)에서 끝까지 TRACE_TIME 동안 한 번 그어진다 (prog = 0~1).
## 다 그어지면 끝에 작은 꺾쇠. 화면 밖으로 일부가 잘려도 시작점과 그어지는 방향으로 읽힌다
const TRACE_TIME := 0.6

static func arc_trace(ci: CanvasItem, center: Vector2, r: float, a0: float, a1: float, prog: float) -> void:
	const DotFx := CombatArt.DotFx
	const U := CombatArt.U
	var bone: Array = CombatArt.P.BONE
	var n := maxi(3, int(absf(a1 - a0) * r / (9.0 * U)))
	var pr := clampf(prog, 0.0, 1.0)
	var at := func(f: float) -> Vector2: return center + Vector2.from_angle(lerpf(a0, a1, f)) * r
	for q in range(1, n):
		if q / float(n) >= pr - 0.02:
			break
		_square(ci, at.call(q / float(n)), 2.0, bone[5])
	_square(ci, at.call(0.0), 6.0, bone[4])
	_square(ci, at.call(0.0), 2.0, bone[1])
	if pr < 1.0:
		_square(ci, at.call(pr), 4.0, bone[5])
	else:
		var e: Vector2 = at.call(1.0)
		var d: Vector2 = (e - at.call(0.96)).normalized()
		var sd := d.orthogonal()
		ci.draw_polyline(PackedVector2Array([e - d * 26.0 + sd * 22.0, e, e - d * 26.0 - sd * 22.0]), bone[4], 2.0 * U)


## 도트 칸에 맞춘 정사각형 (size = 도트 수, 짝수)
static func _square(ci: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	size *= CombatArt.U
	ci.draw_rect(Rect2((at / CombatArt.U).round() * CombatArt.U - Vector2.ONE * size * 0.5, Vector2.ONE * size), color)


## 공격하는 촉수·팔 강조: 척추를 따라 진홍 테두리 (어느 몸통이 치는지 보인다)
static func limb(ci: CanvasItem, spine: PackedVector2Array, level: int, now: float) -> void:
	var blink := 1.0 if level < 2 else 0.6 + 0.4 * sin(now * 24.0)
	ci.draw_polyline(spine, CombatArt.DotFx.fade(C, 0.55 * blink), 14.0)
	ci.draw_polyline(spine, CombatArt.DotFx.fade(C_HOT, 0.5 * blink), 4.0)


## 위험 줄무늬: 45도 빗금이 다각형 안쪽만 천천히 흘러간다 (speed: 0 보통, 1 빠르게)
static func _hatch(ci: CanvasItem, poly: PackedVector2Array, color: Color, now: float, speed: float) -> void:
	var lo := poly[0]
	var hi := poly[0]
	for p in poly:
		lo = lo.min(p)
		hi = hi.max(p)
	var h := hi.y - lo.y
	var step := 44.0
	var x := lo.x - h - fposmod(now * 36.0 * (1.0 + speed), step)
	while x < hi.x:
		var seg := PackedVector2Array([Vector2(x, hi.y), Vector2(x + h, lo.y)])
		for part in Geometry2D.intersect_polyline_with_polygon(seg, poly):
			ci.draw_polyline(part, color, 2.0 * CombatArt.U)
		x += step
