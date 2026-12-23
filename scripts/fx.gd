extends Node2D
## 불꽃/파편/충격파 링. 월드 좌표.

const DotFx := preload("res://scripts/dot_fx.gd")
const P := DotFx.P

var rng := RandomNumberGenerator.new()   # 불티·조각만 쓰는 난수: 효과를 더하고 빼도 보스 패턴의 난수가 달라지지 않는다
var parts: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var rays: Array[Dictionary] = []
var sprites: Array[Dictionary] = []
var streaks: Array[Dictionary] = []    # 잔상 궤적 {a, b, color, life, max}
var absorbs: Array[Dictionary] = []    # 흡수 빛알 {from, delay, life, max} — 빨아들인 보라 줄기가 기체로 빨려 든다
var marks: Array[Dictionary] = []      # 짧은 도트 섬광·튕김·회수 (판정 없음)
var ghosts: Array[Dictionary] = []     # 회피 잔상 {pos, turn, life} — 지나간 자리에 남아 가라앉는다
var absorb_target: Node2D              # 빨려 들 곳 (main 이 플레이어를 넣는다)
var chunks: Array[Dictionary] = []     # 맞은 자리에서 튄 껍질 조각 {pos, vel, turn, spin, size, skin, life, max}
const GHOST_LIFE := 0.2
const CHUNK_R := [3, 5, 8]             # 조각 크기 단계 (도트 반지름)
const MAX_CHUNKS := 60
const ABSORB_FLY := 0.16               # 빛알이 기체까지 날아가는 시간 (짧게: 회피 직후 버프와 함께 끝나 있게, v0.126)
const ABSORB_UNZIP := 9000.0           # 닿은 곳에서 멀어질수록 아주 조금 늦게 풀린다 (px/초)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST      # 도트가 번지지 않게


func clear() -> void:
	parts.clear()
	rings.clear()
	rays.clear()
	sprites.clear()
	streaks.clear()
	absorbs.clear()
	marks.clear()
	ghosts.clear()
	chunks.clear()


## 회피 잔상 하나: 그 자리에 남은 기체 실루엣. rot = 기체 그림의 각도
func ghost(at: Vector2, rot: float) -> void:
	ghosts.append({"pos": at, "turn": DotFx.turn(rot), "life": GHOST_LIFE})


func mark(name: String, at: Vector2, size: float, life := 0.2, tint := Color.WHITE, angle := 0.0) -> void:
	marks.append({"name": name, "pos": at, "size": size, "life": life, "max": life, "color": tint, "angle": angle})


## 도트 폭발 애니메이션. kind 1(불꽃 폭발: 부서질 때, tint 가 청록이면 청록)/2(뼈색 링)/3(청록 링)/4(날 선 흰 파열: 때렸을 때, tint 가 청록이면 청록), size = 화면에서 보이는 지름(px).
## reverse = 거꾸로 재생(안으로 모이는 연출, 퍼펙트 회피). 퍼펙트 패리·회피 등 큰 이벤트에 쓴다.
func sprite(pos: Vector2, kind: int, size: float, life := 0.45, reverse := false, tint := Color.WHITE, delay := 0.0) -> void:
	sprites.append({"pos": pos, "kind": kind, "size": size, "life": life, "max": life, "reverse": reverse, "tint": tint, "delay": delay})


## 잔상 궤적: a → b 직선에 굵은 빛줄기 + 일정 간격 잔상 원이 남았다가 끝(b) 쪽부터 사라진다 (PERFECT 리버스 드라이브)
func streak(a: Vector2, b: Vector2, color: Color, life := 0.4) -> void:
	streaks.append({"a": a, "b": b, "color": color, "life": life, "max": life})


## 흡수: 퍼펙트 회피로 빨아들인 보라 줄기의 점들이 빛알이 되어 기체로 곧장 빨려 든다 (닿은 곳 쪽이 아주 조금 먼저)
func absorb(points: PackedVector2Array, at: Vector2) -> void:
	for q in points:
		absorbs.append({"from": q, "delay": minf(0.06, q.distance_to(at) / ABSORB_UNZIP), "life": ABSORB_FLY, "max": ABSORB_FLY})


## 중심에서 사방으로 뻗는 빛줄기
func rays_burst(pos: Vector2, n: int, color: Color, length: float, life := 0.4, width := 6.0) -> void:
	var off := rng.randf() * TAU
	for i in n:
		var a := off + TAU * i / n + rng.randf_range(-0.12, 0.12)
		rays.append({"pos": pos, "dir": Vector2.from_angle(a), "len": length * rng.randf_range(0.7, 1.2), "life": life, "max": life, "color": color, "width": width})


## 적중·파괴 전용: 빛줄기 대신 중력으로 떨어지는 금속 조각.
## 기존 rays_burst와 난수 소비 순서를 같게 유지해 보스 패턴 난수에 영향을 주지 않는다.
func shards_burst(pos: Vector2, n: int, color: Color, length: float, life := 0.4, width := 6.0) -> void:
	var off := rng.randf()*TAU
	var steel := color.lerp(Color("adc6c0"),0.65)
	for i in n:
		var a := off+TAU*i/n+rng.randf_range(-0.12,0.12)
		var speed := length*rng.randf_range(0.7,1.2)*2.0
		parts.append({"pos":pos,"vel":Vector2.from_angle(a)*speed,"life":life,"max":life,"color":steel,"size":width*0.8,"grav":900.0,"debris":true})


## 충격 반대쪽(dir)으로 튀는 껍질 조각 n 개: 큰 것(크기 단계 big)은 적고 묵직하게, 작은 것은 많고 빠르게. 돌면서 떨어진다
func debris(pos: Vector2, dir: Vector2, n: int, big: int) -> void:
	for i in n:
		var size: int = big if i % 4 == 0 else maxi(big - 1 - i % 2, 0)
		var v := dir.normalized().rotated(rng.randf_range(-0.85, 0.85)) * rng.randf_range(900.0, 2700.0) * (1.0 - 0.2 * size)
		var life := rng.randf_range(0.5, 0.9)
		chunks.append({"pos": pos + v * 0.02, "vel": v + Vector2(0, -260), "turn": rng.randf() * 8.0, "spin": rng.randf_range(8.0, 22.0) * (1.0 if rng.randf() < 0.5 else -1.0),
			"size": size, "skin": "bone" if i % 3 == 1 else "steel", "life": life, "max": life})
	if chunks.size() > MAX_CHUNKS:
		chunks = chunks.slice(chunks.size() - MAX_CHUNKS)


func burst(pos: Vector2, n: int, color: Color, speed: float, life := 0.45, size := 3.0, grav := 0.0, dir := Vector2.ZERO, spread := PI) -> void:
	for i in n:
		var a := rng.randf_range(-spread, spread) + (dir.angle() if dir != Vector2.ZERO else 0.0)
		var v := Vector2.from_angle(a) * speed * rng.randf_range(0.35, 1.0)
		var l := life * rng.randf_range(0.6, 1.0)
		parts.append({"pos": pos, "vel": v, "life": l, "max": l, "color": color, "size": size * rng.randf_range(0.6, 1.2), "grav": grav})


func ring(pos: Vector2, color: Color, max_r: float, life := 0.35, width := 4.0, inward := false) -> void:
	rings.append({"pos": pos, "color": color, "max_r": max_r, "life": life, "max": life, "width": width, "inward": inward})


## 호 하나 (ang 방향을 가운데로 span 만큼). 막아 낸 방패 모양 (근접공격 패리: 피해 없이 튕겨냄)
func arc(pos: Vector2, color: Color, r: float, ang: float, span: float, life := 0.3, width := 6.0) -> void:
	rings.append({"pos": pos, "color": color, "max_r": r, "life": life, "max": life, "width": width, "ang": ang, "span": span})


const MAX_PARTS := 900                 # 입자 상한: 큰 연출이 겹쳐도 프레임이 무너지지 않게 (넘치면 오래된 것부터 버린다)


func step(dt: float) -> void:
	# 배열을 복사하지 않고 뒤에서부터 돌며, 지울 때는 맨 끝 요소와 바꿔 지운다 (순서는 그리기에 영향 없음)
	var i := parts.size() - 1
	while i >= 0:
		var p: Dictionary = parts[i]
		var l := float(p["life"]) - dt
		if l <= 0.0:
			parts[i] = parts[parts.size() - 1]
			parts.pop_back()
		else:
			p["life"] = l
			var v: Vector2 = p["vel"]
			v.y += float(p["grav"]) * dt
			v *= 1.0 - 2.5 * dt
			p["vel"] = v
			p["pos"] = (p["pos"] as Vector2) + v * dt
		i -= 1
	if parts.size() > MAX_PARTS:
		parts = parts.slice(parts.size() - MAX_PARTS)
	for c in chunks:
		var v: Vector2 = c["vel"] * (1.0 - 1.6 * dt) + Vector2(0, 2600.0 * dt)
		c["vel"] = v
		c["pos"] += v * dt
		c["turn"] += float(c["spin"]) * dt
	_tick(chunks, dt)
	for g in ghosts: g["life"] = float(g["life"]) - dt
	while not ghosts.is_empty() and float(ghosts[0]["life"]) <= 0.0: ghosts.pop_front()   # 겹치는 순서가 보여 앞(오래된 것)에서만 뺀다
	_tick(rings, dt)
	_tick(rays, dt)
	_tick(streaks, dt)
	_tick(marks, dt)
	i = absorbs.size() - 1
	while i >= 0:
		var ab: Dictionary = absorbs[i]
		if float(ab["delay"]) > 0.0:
			ab["delay"] = float(ab["delay"]) - dt
		else:
			ab["life"] = float(ab["life"]) - dt
			if float(ab["life"]) <= 0.0:
				absorbs[i] = absorbs[absorbs.size() - 1]
				absorbs.pop_back()
		i -= 1
	i = sprites.size() - 1
	while i >= 0:
		var sp: Dictionary = sprites[i]
		if float(sp["delay"]) > 0.0:
			sp["delay"] = float(sp["delay"]) - dt
		else:
			sp["life"] = float(sp["life"]) - dt
			if float(sp["life"]) <= 0.0:
				sprites.remove_at(i)              # 스프라이트는 순서(겹침)가 보이므로 순서를 유지한다 (개수가 적다)
		i -= 1
	queue_redraw()


static func _tick(arr: Array[Dictionary], dt: float) -> void:
	var i := arr.size() - 1
	while i >= 0:
		var l := float(arr[i]["life"]) - dt
		if l <= 0.0:
			arr[i] = arr[arr.size() - 1]
			arr.pop_back()
		else:
			arr[i]["life"] = l
		i -= 1


func _draw() -> void:
	for g in ghosts:                                    # 밝은 청록에서 시작해 어두워지고, 끝에는 도트가 성기게 빠진다
		var k := float(g["life"]) / GHOST_LIFE
		if k > 0.35:
			DotFx.put(self, DotFx.Dots.MASK[g["turn"]], g["pos"], P.CYAN[1 if k > 0.6 else 0])
			DotFx.put(self, DotFx.Dots.RIM[g["turn"]], g["pos"], P.CYAN[2 if k > 0.6 else 1])
		else:
			DotFx.put(self, DotFx.Dots.THIN[g["turn"]], g["pos"], P.CYAN[1 if k > 0.15 else 0])
	_draw_absorbs()
	for m in marks: _draw_mark(m)
	for s in streaks:
		var k := float(s["life"]) / float(s["max"])     # 1 → 0
		var a: Vector2 = s["a"]
		var b: Vector2 = s["b"]
		var ramp := _ramp(s["color"])
		var tail := a.lerp(b, 1.0 - k)                  # 출발점 쪽부터 걷힌다
		DotFx.ribbon(self, PackedVector2Array([b, tail]), 44.0 * k + 6.0, ramp)
		var n := int(a.distance_to(b) / 120.0)
		var ghost: Array = DotFx.Dots.MASK[DotFx.turn((b - a).angle() + PI * 0.5)]
		for q in n:
			var p := a.lerp(b, (q + 0.5) / maxf(1.0, n))
			if (p - a).length() >= (tail - a).length():
				DotFx.put(self, ghost, p, ramp[1 + int(2.99 * k * (q + 1.0) / n)])
	for sp in sprites:
		if float(sp["delay"]) > 0.0:
			continue
		var k := 1.0 - float(sp["life"]) / float(sp["max"])
		if sp["reverse"]:
			k = 1.0 - k
		var kind: int = sp["kind"]
		if kind == 1 or kind == 4:
			var tint: Color = sp["tint"]
			var cool := tint.g > tint.r + 0.1 and tint.b > tint.r + 0.1
			var skin: String = ("slam_mine" if cool else "slam") if kind == 4 else "blue" if cool else "fire"
			DotFx.put(self, DotFx.boom(skin, sp["size"], k), sp["pos"])
		else:
			_draw_shock(sp["pos"], float(sp["size"]) * 0.5, k, P.CYAN if kind == 3 else P.BONE)
	for p in parts:                                     # 불티·조각: 나는 쪽으로 늘어난 네모
		var k := float(p["life"]) / float(p["max"])
		var v: Vector2 = p["vel"]
		var w := maxf(float(p["size"]) * (1.0 + k), DotFx.U)
		DotFx.dash(self, p["pos"], v * 0.035, maxi(roundi(w / DotFx.U), 1), DotFx.fade(p["color"], k))
	for c in chunks:                                   # 껍질 조각: 끝날 무렵 한 단계씩 잘게 부서진다
		var left := float(c["life"]) / float(c["max"])
		var r: int = CHUNK_R[maxi(int(c["size"]) - (0 if left > 0.4 else 1 if left > 0.18 else 2), 0)]
		DotFx.put(self, DotFx.Dots.SEQ["chunk_%s_%d" % [c["skin"], r]][posmod(int(c["turn"]), 8)], c["pos"])
	for r in rays:
		var k := 1.0 - float(r["life"]) / float(r["max"])
		var d: Vector2 = r["dir"]
		var p0: Vector2 = r["pos"]
		var l := float(r["len"])
		# 광선 불꽃은 진행 방향 앞이 굵고 뒤가 가늘다. 추가 노드·난수 없음.
		DotFx.taper(self, p0 + d * l * (0.3 + 0.7 * k), p0 + d * l * (0.1 + 0.5 * k), maxf(float(r["width"]) * (1.0 - k) + 1.0, 1.2 * DotFx.U), 0.0, DotFx.fade(r["color"], 1.0 - k))
	for r in rings:
		var k := 1.0 - float(r["life"]) / float(r["max"])
		var at := DotFx.snap(r["pos"])
		var inward: bool = r.get("inward", false)       # 안으로 모이는 링 (퍼펙트 회피)
		var w := maxf(1.0, roundf((float(r["width"]) * (0.4 + 0.6 * k if inward else 1.0 - k) + 1.0) / DotFx.U))
		var c := DotFx.fade(r["color"], 0.5 + 0.5 * k if inward else 1.0 - k)
		if inward:
			DotFx.arc(self, at, lerpf(float(r["max_r"]), 8.0, ease(k, 0.6)), c, w, 0.0, TAU, 0.0)
		elif r.has("span"):
			var half := float(r["span"]) * 0.5
			DotFx.arc(self, at, float(r["max_r"]) * (0.75 + 0.25 * ease(k, 0.35)), c, w, float(r["ang"]) - half, float(r["ang"]) + half)
		else:
			DotFx.arc(self, at, float(r["max_r"]) * ease(k, 0.35), c, w, 0.0, TAU, 0.0)


static func _ramp(c: Color) -> Array:
	if maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b)) < 0.16:
		return P.BONE
	return P.CYAN if c.b > c.r else P.AMBER


## 충격파: 퍼지면서 가늘고 어두워지다가 여덟 토막으로 끊긴다
func _draw_shock(at: Vector2, r: float, k: float, ramp: Array) -> void:
	at = DotFx.snap(at)
	r *= ease(k, 0.35)
	if k < 0.6:
		if k < 0.3: DotFx.arc(self, at, r * 0.72, ramp[2], 2.0, 0.0, TAU, 0.0)
		DotFx.arc(self, at, r, ramp[4 if k < 0.3 else 3], 4.0 if k < 0.3 else 3.0, 0.0, TAU, 0.0)
	else:
		DotFx.dashes(self, at, r, ramp[3 if k < 0.8 else 2], 8, 0.7 - 0.5 * (k - 0.6) / 0.4, PI / 8.0, 2.0 if k < 0.8 else 1.0, 0.0)


func _draw_mark(m: Dictionary) -> void:
	var k := 1.0 - float(m["life"]) / float(m["max"])   # 0 → 1
	var at: Vector2 = m["pos"]
	var size: float = m["size"]
	var ramp := _ramp(m["color"])
	match m["name"]:
		"impact":
			_draw_wedges(at, m["angle"], size, k, ramp)
			DotFx.put(self, DotFx.seq("hit_mine" if ramp == P.CYAN else "hit", k), at)
		"deflect": _draw_wedges(at, m["angle"], size, k, P.CYAN)
		"parry": DotFx.put(self, DotFx.seq("parry_big" if size >= 100.0 else "parry", k), at)
		"intercept": DotFx.put(self, DotFx.seq("intercept", k), at)
		"energy": DotFx.put(self, DotFx.seq("twinkle", k), at)
		"smoke":
			if size >= 200.0:
				for o in [Vector2(-16, 4), Vector2(15, 6), Vector2(0, -12)]: DotFx.put(self, DotFx.seq("smoke_24", k), at + o * DotFx.U)
			else: DotFx.put(self, DotFx.seq("smoke_24", k), at)
		"crack_low", "crack_high": _draw_crack(at, size * 0.5, k, 7 if m["name"] == "crack_high" else 5)


## 튕긴 쪽으로 뻗는 납작한 빛 세 줄기
func _draw_wedges(at: Vector2, angle: float, size: float, k: float, ramp: Array) -> void:
	for i in 3:
		var d := Vector2.from_angle(angle + (i - 1) * 0.55)
		var length := size * (0.8 if i == 1 else 0.6)
		DotFx.taper(self, at + d * length * (0.25 + 0.6 * k), at + d * length * (0.5 + 0.5 * ease(k, 0.4)), maxf(5.0 * (1.0 - k), 1.2) * DotFx.U, 0.0, ramp[clampi(5 - int(k * 4.0), 1, 5)])


## 갈라진 금: 가운데서 뻗은 꺾은선. 어두운 테두리 안에 달아오른 심
func _draw_crack(at: Vector2, r: float, k: float, count: int) -> void:
	var grow := ease(minf(1.0, k * 3.0), 0.5)
	var heat: Color = P.EMBER[clampi(7 - int(k * 5.0), 3, 7)]
	for layer in 2:
		for i in count:
			var a := i * TAU / count + 0.4 * sin(i * 2.7)
			var path := PackedVector2Array([at])
			for j in 3:
				a += [0.0, 0.55, -0.7][j] * (1.0 if i % 2 else -1.0)
				path.append(path[-1] + Vector2.from_angle(a) * r * grow * [0.45, 0.33, 0.25][j] * (0.8 + 0.2 * sin(i * 4.1)))
			DotFx.path(self, path, P.IRON[0] if layer == 0 else heat, 1.0, 0.0, DotFx.U, heat, 1.0 - layer)


## 흡수 빛알: 줄기 자리에서 곧바로 기체로 빨려 들며 청록으로 바뀌고 작아진다 (0.2초 남짓에 끝난다)
func _draw_absorbs() -> void:
	if absorbs.is_empty():
		return
	var tgt := Vector2.ZERO
	if absorb_target != null:
		tgt = to_local(absorb_target.global_position)
	for ab in absorbs:
		var from: Vector2 = ab["from"]
		if float(ab["delay"]) > 0.0:
			DotFx.spark(self, from, 3.0, P.VIOLET[4])
			continue
		var u := 1.0 - float(ab["life"]) / float(ab["max"])
		var e := u * u * (3.0 - 2.0 * u)
		var p := from.lerp(tgt, e)
		var ramp: Array = P.VIOLET if u < 0.5 else P.CYAN
		DotFx.taper(self, p, from.lerp(tgt, maxf(0.0, e - 0.25)), 2.0 * DotFx.U, 0.0, ramp[2])
		DotFx.spark(self, p, lerpf(3.0, 1.5, u), ramp[4])
