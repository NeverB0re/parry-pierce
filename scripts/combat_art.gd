extends RefCounted
## 공용 전투 도트. 경로·판정은 호출자가 소유하고 이 클래스는 그림만 만든다.
const DotFx := preload("res://scripts/dot_fx.gd")
const P := DotFx.P
const U := DotFx.U
const BEAM := [[1.0, 0], [0.84, 2], [0.6, 3], [0.36, 5], [0.14, 6]]      # 보라 줄기의 띠: [굵기 비율, 보라 단계]


## 못 막는 보라 줄기: 어두운 테두리 안에 납작한 띠 네 단. 사라질 때(opacity < 1)는 흐려지지 않고 가늘어진다
static func beam(ci: CanvasItem, a: Vector2, b: Vector2, width: float, opacity := 1.0) -> void:
	if width * opacity < U * 0.7: return
	var bands := _bands(width * opacity)
	DotFx.beam(ci, a, b, bands[0], bands[1])


## 같은 줄기를 고리로
static func arc(ci: CanvasItem, at: Vector2, radius: float, a0: float, a1: float, count: int, width: float, opacity := 1.0) -> void:
	if width * opacity < U * 0.7: return
	var bands := _bands(width * opacity)
	for i in bands[0].size(): DotFx.arc(ci, at, radius, bands[1][i], bands[0][i], a0, a1, 0.0)


## 굵기 width 인 줄기의 띠들: [[굵기(홀수 도트)…], [색…]], 바깥 것부터. 가늘어 다섯 단이 다 안 들어가면 어두운 안쪽 단부터 뺀다 (선명한 보라는 남긴다)
static func _bands(width: float) -> Array:
	var full := DotFx.odd(width / U)
	var count := mini((full + 1) / 2, BEAM.size())
	var out := [[], []]
	for i in count:
		var band: Array = BEAM[ceili(i * (BEAM.size() - 1.0) / maxi(count - 1, 1))]
		out[0].append(full if i == 0 else mini(DotFx.odd(full * band[0]), out[0][-1] - 2))
		out[1].append(P.VIOLET[band[1] if count > 1 else 5])
	return out


## 줄기가 닿는 끝·엇갈리는 곳의 둥근 불빛. r = 반지름
static func node(ci: CanvasItem, at: Vector2, r: float) -> void:
	glow(ci, at, r / U, P.VIOLET)


## 납작한 불빛: 어두운 테두리 + 세 단. r = 도트 수
static func glow(ci: CanvasItem, at: Vector2, r: float, ramp: Array) -> void:
	var top := ramp.size() - 1
	for band in [[1.0, 0], [0.8, 3], [0.55, top - 1], [0.3, top]]:
		var n := roundf(r * band[0])
		if n >= 1.0: DotFx.disc(ci, at, int(n), ramp[band[1]])


## 사격 예고 (선 모양 궤도 예고는 저격 전용): 발사구가 점점 크게 달아오르고, 불티가 모여들고, 쏘기 직전에 번쩍인다. k = 달아오른 정도(0~1), clock = 불티 움직임
static func muzzle_warn(ci: CanvasItem, at: Vector2, k: float, clock: float, ramp: Array = P.AMBER) -> void:
	if k <= 0.01:
		return
	at = DotFx.snap(at)
	for j in 8:
		var f := fmod(clock * 2.4 + j * 0.37, 1.0)
		var d := Vector2.from_angle(j * TAU / 8.0 + clock * 1.3)
		var far := lerpf(34.0, 8.0, f) * U
		DotFx.line(ci, at + d * far, at + d * (far + (3.0 + 5.0 * k) * U), ramp[3 if f < 0.5 else 4], 1.0, 0.0)
	if k > 0.82:
		var s := clampf((k - 0.82) / 0.18, 0.0, 1.0)
		for j in 4:
			var d := Vector2.from_angle(j * PI * 0.5 + PI * 0.25)
			DotFx.taper(ci, at, at + d * (50.0 + 60.0 * s), 5.0 * U, 0.0, ramp[-1])
		DotFx.arc(ci, at, 36.0 + 40.0 * s, ramp[-2], 1.0)
	glow(ci, at, 3.0 + 7.0 * k, ramp)


## 작은 발사구가 달아오르는 불빛 (strength 0~1)
static func charge(ci: CanvasItem, at: Vector2, strength: float, ramp: Array) -> void:
	if strength > 0.01: glow(ci, at, 2.0 + 7.0 * strength, ramp)
