extends "res://scripts/colossus_base.gd"
## 콜로서스 ④ 결계 위성 (회피 중심형, 패리 불가 다수). 기획: docs/BOSS_satellite.md
## 궤도에 떠 있는 거대한 위성: 서로 다른 축으로 도는 고리 3겹(바깥 고리의 노드가 발사점) + 한가운데 코어를 감싼 보라 결계.
## 핵심: 피해서 열고, 패리해서 부순다.
##   닫힘 — 코어는 결계에 싸여 돌진·차지·리버스 드라이브가 모두 튕긴다. 위성은 보라(패리 불가) 공격 + 잔탄을 던진다.
##          보라 공격을 퍼펙트 회피해 얻은 완전 동조(4배) 차지 강습, 또는 PERFECT 리버스 드라이브가 결계에 닿으면 결계에 금이 간다.
##          CRACKS_TO_OPEN 번 금이 가면 열린다 (마지막 일격의 피해는 코어에). 닫힌 동안 금색 주탄은 드물게 한 발씩만 (일부러 찾아가 패리해야 한다)
##          보라 공격은 겉보기엔 화면을 가득 채우지만(넓은 빛무리) 실제 판정은 가는 심줄뿐. 보라 공격과 잔탄 탄막(노드 부채·외피 고리)이 번갈아 나온다.
##          보라 공격을 퍼펙트 회피하면 그 줄기의 에너지를 빨아들여 사라진다 (일반 무적 회피로는 통과만)
##   열림 — 위성이 자기 보호 탄막(금색 주탄 나선 + 잔탄)을 쏟아낸다. 연속 패리 → 리버스 드라이브로 코어를 두드린다. OPEN_TIME 뒤 다시 닫히고,
##          닫힌 직후 SEAL_GUARD 동안은 결계가 단단해 무엇으로도 금이 가지 않는다 (남은 금색 탄으로 곧바로 다시 여는 것 방지)
## 표적은 코어 하나 (페이즈는 처음부터 3: 게이지는 코어 체력). 외부 시스템 없음.
## 바닥 y=0 (궤도 무대에서는 대기권 경계), 위쪽이 음수.

const ArmoredCore := preload("res://scripts/armored_core.gd")
const OrbitBeam := preload("res://scripts/attacks/orbit_beam.gd")
const RadialBurst := preload("res://scripts/attacks/radial_burst.gd")
const Lattice := preload("res://scripts/attacks/lattice.gd")
const BarrierWall := preload("res://scripts/attacks/barrier_wall.gd")
const NodeSpray := preload("res://scripts/attacks/node_spray.gd")
const OpenBarrage := preload("res://scripts/attacks/open_barrage.gd")
const PurpleSnipe := preload("res://scripts/attacks/purple_snipe.gd")
const PurpleVolley := preload("res://scripts/attacks/purple_volley.gd")
const Dot := preload("res://scripts/dot_art.gd")
const DotFx := preload("res://scripts/dot_fx.gd")
const Pal := preload("res://scripts/dot_palette.gd")
const Dots := preload("res://scripts/satellite_dots.gd")                  # 부위 도트 (tools/art/pixel/export_satellite.js)
const BandShader := preload("res://scripts/satellite_band.gdshader")      # 도는 궤도 띠

# ── 구조 ───────────────────────────────────────────────
const CORE_POS := Vector2(0, -1950)
const CORE_R := 58.0
const BARRIER_R := 235.0                     # 결계 구체 반지름 (닫힌 동안의 표적 = 튕김)
const RING_R := [726.0, 874.0, 1060.0]        # 고리 3겹 반지름 (바깥 고리의 노드가 발사점, 안쪽 둘은 그림)
const RING_FLAT := [[0.5, 0.1, 0.31, 0.0], [0.4, 0.09, 0.27, 2.0], [0.3, 0.22, 0.45, 2.6]]    # 납작함: 가운데, 폭, 빠르기, 어긋남
const RING_ROT := [[0.3, 0.12, 0.17, 1.0], [-0.42, 0.12, 0.19, 0.0], [1.0, 0.3, 0.13, 2.0]]   # 화면에서 돌아간 각
const RING_SPIN := [0.35, -0.22, 0.14]       # 고리 회전 속도 (rad/s, 그림)
const NODES := 10                             # 바깥 고리의 발사 노드 수
const ARMOR_HP := 500                        # 코어 체력 (v0.96: 클리어 2:15 목표, 열림 한 번에 100쯤 → 다섯 번)

# ── 결계 ───────────────────────────────────────────────
const OPEN_TIME := 7.0                       # 열려 있는 시간
const CLOSE_WARN := 1.0                      # 닫히기 전 깜빡이는 시간
const CLOSE_REST := 0.5                      # 닫힌 직후 첫 공격까지
const CRACKS_TO_OPEN := 3                    # 완전 동조 차지·PERFECT 드라이브를 이만큼 꽂아야 열린다
const SEAL_GUARD := 2.5                      # 닫힌 직후 이 시간 동안은 금이 가지 않는다

# ── 공격 고르기 ────────────────────────────────────────
const GAP := Vector2(0.12, 0.3)              # 보라 공격을 자주 (완전 동조 기회)
const BURST_BEAMS := 8                      # 결계 폭풍 줄기 수 (줄기 사이를 넓게)
const SEED_EVERY := 2                        # 닫힌 동안 금색 주탄(한 발)은 공격 이만큼마다
const SEED_SPEED := 170.0
const SEED_LIFE := 9.0
const SEED_TO := [Vector2(-700, -900), Vector2(700, -900), Vector2(-350, -500), Vector2(350, -500), Vector2(0, -1100)]   # 천천히 흘러갈 곳 (겨누지 않는다)

var barrier_open := false
var open_left := 0.0
var barrier_flash := 0.0                     # 결계에 무언가 부딪힘 (번쩍)
var barrier_hit_n := Vector2.UP
var open_k := 0.0                            # 결계가 열린 정도 (그림, 0 = 닫힘 1 = 열림)
var pending_open := false                    # 이번 적중이 결계를 여는 일격인가 (blocks_strike → damage)
var since_seed := 0
var last := ""
var last_fire := ""
var fire_turn := true                        # 다음이 탄막 차례인가 (보라와 번갈아)
var node_glow: Array[float] = []
var opens := 0                               # 연 횟수 (텔레메트리)
var p2_debut := false                        # 2페이즈 첫 보라 턴: 2연발 3박자 저격 보라 광선 보장
var p2_bag: Array[String] = []               # 2페이즈 보라 셔플 백 (신규 2종 + 기존 4종)
var cracks := 0                              # 결계에 간 금 (CRACKS_TO_OPEN 이면 열린다)
var guard_t := 0.0                           # 닫힌 직후 단단한 결계가 남은 시간
var layers: Array[Node2D] = []               # 뒤에서 앞으로: 날개 · 뒤쪽 띠 · 몸통 · 앞쪽 띠 (그 앞의 등과 게이지는 이 노드가 그린다)
var _drawn := Vector2.INF                    # 층을 마지막으로 그린 때


func _init() -> void:
	open_time = 0.0
	attack_gap = GAP
	core_assist_r = 160.0
	bolt_speedup_core = 0.0
	flinch_on_hit = false                        # 열린 동안 코어를 때려도 열림 탄막(패리할 탄)은 느려지지 않게 — 금이 갈 때만 움찔


func _ready() -> void:
	var outline := []
	for k in 20:
		outline.append(Vector2.from_angle(k * TAU / 20.0) * CORE_R * 1.6)
	core = ArmoredCore.new(self, CORE_POS, outline, ARMOR_HP, Rect2(), 0, 41)
	_make_layers()
	reset()


func reset() -> void:
	super()
	phase = 3                                # 외부 시스템 없음: 처음부터 코어 단계 (게이지 = 코어 체력)
	barrier_open = false
	open_left = 0.0
	barrier_flash = 0.0
	open_k = 0.0
	pending_open = false
	since_seed = 0
	last = ""
	last_fire = ""
	fire_turn = true
	opens = 0
	p2_debut = false
	p2_bag.clear()
	cracks = 0
	guard_t = 0.0
	node_glow.clear()
	for k in NODES:
		node_glow.append(0.0)


# ── 고리 · 노드 (그림과 발사점) ────────────────────────
## 고리 k 의 기울기 (타원의 세로 납작함, 시간에 따라 천천히 돈다)
func ring_flat(k: int) -> float:
	var q: Array = RING_FLAT[k]
	return q[0] + q[1] * sin(t * q[2] + q[3])


func ring_rot(k: int) -> float:
	var q: Array = RING_ROT[k]
	return q[0] + q[1] * sin(t * q[2] + q[3])


## 고리 k 위 각도 a 의 점
func ring_point(k: int, a: float) -> Vector2:
	var r: float = RING_R[k]
	var q := Vector2(cos(a) * r, sin(a) * r * ring_flat(k))
	return CORE_POS + q.rotated(ring_rot(k))


## 바깥 고리 노드 i 의 위치
func node_pos(i: int) -> Vector2:
	return ring_point(2, t * RING_SPIN[2] + i * TAU / NODES)


## 각도 a 쪽(코어에서 본 방향)에 가장 가까운 노드
func node_toward(a: float) -> int:
	var best := 0
	var bd := INF
	for i in NODES:
		var d: float = absf(angle_difference((node_pos(i) - CORE_POS).angle(), a))
		if d < bd:
			bd = d
			best = i
	return best


func set_glow(i: int, v: float) -> void:
	if i >= 0 and i < NODES:
		node_glow[i] = maxf(node_glow[i], v)


func glow_of(i: int) -> float:
	return node_glow[i] if i >= 0 and i < NODES else 0.0


# ── 표적 ───────────────────────────────────────────────
## 닫힘 = 결계 구체({kind:"shield"}), 열림 = 코어
func strike_hit(p: Vector2, r: float) -> Dictionary:
	if dead:
		return {}
	if not barrier_open:
		var d := p - CORE_POS
		if d.length() < r + BARRIER_R:
			return {"kind": "shield", "n": d.normalized() if d.length() > 0.1 else Vector2.DOWN}
		return {}
	return core.hit(p, r)


## 결계: 완전 동조(4배) 차지 강습과 PERFECT 리버스 드라이브만 통과해 결계를 연다. 나머지는 튕긴다 (main.gd)
func blocks_strike(hit: Dictionary, kind: String, perfect: bool, strong: bool) -> bool:
	if hit.get("kind", "") != "shield":
		return false
	var opens_it := ((kind == "power" and perfect) or (kind == "charge" and strong)) and guard_t <= 0.0
	pending_open = opens_it
	if not opens_it:
		barrier_flash = 1.0
		barrier_hit_n = hit["n"]
	return not opens_it


func damage(hit: Dictionary, dmg: int) -> bool:
	if hit["kind"] == "shield":
		barrier_flash = 1.0
		barrier_hit_n = hit["n"]
		if not pending_open:                     # 반사탄 등은 결계에 막힌다
			return false
		pending_open = false
		cracks += 1
		if cracks < CRACKS_TO_OPEN:              # 금만 간다 (크게 흔들리고 파편이 튄다). 위성이 움찔해 진행 중인 공격이 잠깐 느려진다 (끊기지는 않는다, v1.00)
			emit(Ev.CORE_STAGE, CORE_POS + Vector2(hit["n"]) * BARRIER_R, {"stage": cracks, "fell": 0})
			flinch(true)
			return false
		_open()
		return damage_core(dmg)
	return super(hit, dmg)


func assist_targets(from := Vector2.ZERO) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if dead:
		return out
	out.append({"pos": CORE_POS, "r": BARRIER_R if not barrier_open else core_assist_r})
	for a in active_attacks():
		a.assist_targets(from, out)
	return out


func target_pos(_from: Vector2) -> Vector2:
	return CORE_POS


## 체력 게이지: 코어 체력만 (보호 몫 없음 — 결계가 닫혀 있으면 아예 안 깎인다)
func gauge_values() -> Vector3:
	return Vector3(core.armor_hp, ARMOR_HP, 0)


## 딜 가능: 결계가 열려 있을 때
func core_damageable() -> bool:
	return barrier_open

# ── 결계 열림 · 닫힘 ───────────────────────────────────
func _open() -> void:
	barrier_open = true
	open_left = OPEN_TIME
	opens += 1
	atk = null                                   # 보라 공격은 그친다 (열린 동안은 패리에 집중)
	lingering.clear()
	start_attack(OpenBarrage.new(CORE_POS, phase_hard()))
	emit(Ev.CORE_OPEN, CORE_POS)


func _close() -> void:
	barrier_open = false
	open_left = 0.0
	cracks = 0
	guard_t = SEAL_GUARD
	atk = null
	lingering.clear()
	next_t = CLOSE_REST
	barrier_flash = 1.0
	emit(Ev.RING, CORE_POS)


## 코어 체력이 절반 아래 (열림 탄막 강화)
func phase_hard() -> bool:
	return core.frac() > 0.5


## 2페이즈 진입 조건: 결계를 한 번 이상 열었거나 코어 체력이 60% 이하 (손상률 >= 0.4)
func is_phase2() -> bool:
	return opens >= 1 or (core != null and core.frac() >= 0.4)


func bolt_mult() -> float:
	return (1.0 + 0.2 * core.frac()) * (1.0 + LEVEL_SPEEDUP * level)


## 패턴 속도: 코어가 상할수록 빨라진다 (v0.124: 모든 보스가 진행할수록 패턴·탄 둘 다 빨라지게)
func pattern_scale() -> float:
	return super() * (1.0 + 0.15 * core.frac())


# ── 진행 ───────────────────────────────────────────────
func _step_effects(dt: float) -> void:
	barrier_flash = maxf(0.0, barrier_flash - dt * 3.0)
	guard_t = maxf(0.0, guard_t - dt)
	open_k = move_toward(open_k, 1.0 if barrier_open and not dead else 0.0, dt * (4.0 if barrier_open else 2.5))
	for i in NODES:
		node_glow[i] = move_toward(node_glow[i], 0.0, dt * 2.5)


func _step_phase(dt: float) -> void:
	if barrier_open:
		open_left -= dt
		if open_left <= 0.0:
			_close()


func _on_attack_finished() -> void:
	attack_gap = GAP


func _choose(ppos: Vector2) -> void:
	if barrier_open:                             # 열린 동안은 열림 탄막뿐 (끝나면 다시 시작)
		start_attack(OpenBarrage.new(CORE_POS, phase_hard()))
		return
	fire_turn = not fire_turn                     # 보라 공격 → 탄막(잔탄) → 보라 … 번갈아 (지루하지 않게)
	if fire_turn:
		var fk := weighted_pick({"fan": 1.0, "ring": 0.9}, last_fire)
		last_fire = fk
		start_attack(NodeSpray.new(fk))
		since_seed += 1
		if since_seed >= SEED_EVERY:             # 드물게: 금색 주탄 한 발이 천천히 흘러간다 (찾아가 PERFECT 패리 → 결계에 금)
			since_seed = 0
			_seed()
		return
	var kind := ""
	if is_phase2():
		if not p2_debut:
			p2_debut = true
			kind = "purple_snipe"
		else:
			kind = _draw_p2_purple()
	else:
		kind = pick_move({                       # 1페이즈: 기존 4종 보라 패턴
			"burst": {"zone": {"near": 0.8, "far": 1.2}, "sit": {"hurt": 1.3}},
			"orbit": {"w": 0.8, "zone": {"corner": 1.3}, "sit": {"camp": 1.5}},
			"lattice": {"w": 0.8, "zone": {"corner": 1.2}, "sit": {"camp": 1.3, "hurt": 0.7}},
			"wall": {"w": 0.7, "zone": {"corner": 0.7}, "sit": {"dry": 1.5, "sync": 0.7, "hurt": 0.6}},   # 정석 완전 동조 기회: 딜이 막혔으면 자주, 이미 차 있으면 덜
		}, ppos, last)
	last = kind
	match kind:
		"purple_snipe":                          # 2페이즈 시그니처: 코어 2연발 3박자 저격 보라 광선
			start_attack(PurpleSnipe.new(func(_i: int) -> Vector2: return CORE_POS, 2))
		"purple_orbit":                          # 2페이즈 외곽 고리 5노드 원형 보라 유도탄 산개 (2파)
			start_attack(PurpleVolley.new(_orbit_purple_origins, 2, 340.0, 1, 0.4, true, func(v: float) -> void:
				for i in NODES:
					set_glow(i, v * 0.7)))
		"burst":                                 # 결계 폭풍: 사방으로 도는 광선 (겉보기 압도적, 판정은 가는 심줄)
			start_attack(RadialBurst.new(CORE_POS, BURST_BEAMS))
		"orbit":
			start_attack(OrbitBeam.new(self, ppos, level >= 3 and phase_hard()))
		"lattice":
			start_attack(Lattice.new())
		"wall":                                  # 두 겹: 두 번째 벽이 조금 늦게 따라온다
			start_attack(BarrierWall.new(ppos))
			start_side(BarrierWall.new(ppos, 1.4))


func _draw_p2_purple() -> String:
	if p2_bag.is_empty():
		p2_bag = ["purple_snipe", "purple_orbit", "burst", "orbit", "lattice", "wall"]
		p2_bag.shuffle()
	if p2_bag.size() > 1 and p2_bag[p2_bag.size() - 1] == last:
		var tmp: String = p2_bag[p2_bag.size() - 1]
		p2_bag[p2_bag.size() - 1] = p2_bag[0]
		p2_bag[0] = tmp
	return p2_bag.pop_back()


func _orbit_purple_origins(w: int, _ppos: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var off := w % 2
	for k in 5:
		out.append(node_pos((k * 2 + off) % NODES))
	return out



func _seed() -> void:
	var to: Vector2 = SEED_TO[randi() % SEED_TO.size()]
	var i := node_toward((to - CORE_POS).angle())
	var o := node_pos(i)
	shots.spawn(o, (to - o).normalized() * SEED_SPEED * bolt_mult(), SEED_LIFE)
	set_glow(i, 1.0)
	emit(Ev.BOLT, o)


# ── 그리기 ─────────────────────────────────────────────
# 그림은 docs/ART_PIXEL.md 규격. 단위는 도트 칸, 원점은 코어 가운데(HUB). 궤도 띠만 셰이더가 입체로 풀어 찍는다
const HUB := Vector2(0, -527)                # 코어 가운데의 칸 모서리 (CORE_POS)
const DIRS := 48                             # 띠에 붙은 것들의 방향 그림 수
const BAND_STEPS := 32                       # 띠를 덮는 조각 수
const BAND_PAD := 15.0                       # 조각이 띠 가운데 선 밖으로 덮는 폭 (칸)
const RIM_Z := -45.0                         # 이보다 뒤로 돌아간 등만 몸통 뒤에 가려진다 (칸)
const WING_LAMPS := 8                        # 날개 한쪽의 이음 등
const SHEEN_EVERY := 5.0                     # 결계 벌집을 훑는 빛의 간격 (초)


func _make_layers() -> void:
	for paint: Callable in [_draw_back, _draw_bands.bind(false), _draw_body, _draw_bands.bind(true)]:
		var l := Node2D.new()
		l.show_behind_parent = true
		l.draw.connect(paint.bind(l) if paint.get_bound_arguments_count() == 0 else paint)
		add_child(l)
		layers.append(l)
	for i: int in [1, 3]:
		var m := ShaderMaterial.new()
		m.shader = BandShader
		m.set_shader_parameter("centre", HUB)
		m.set_shader_parameter("iron", PackedColorArray(Pal.IRON.slice(0, 8)))
		m.set_shader_parameter("front", i == 3)
		layers[i].material = m


func _process(_dt: float) -> void:
	const SAT_MID := Color(0.80, 0.84, 0.91, 1.0)
	for i in layers.size():
		# 태양전지판(0)·가시 고리(1, 3)는 묵직한 중경 톤, 중앙 몸통/결계 레이어(2)는 부품별로 분리
		layers[i].self_modulate = self_modulate if i == 2 else self_modulate * SAT_MID
	if _drawn == Vector2(t, death_t):
		return
	_drawn = Vector2(t, death_t)
	var pose := PackedVector4Array()
	var form := PackedVector4Array()
	for k in 3:
		var f := ring_flat(k)
		var q := ring_rot(k)
		pose.append(Vector4(f, sqrt(1.0 - f * f), cos(q), sin(q)))
		form.append(Vector4(RING_R[k] / Dot.D, Dots.RINGS[k]["w"], Dots.RINGS[k]["seg"], fposmod(t * RING_SPIN[k], TAU)))
	for i: int in [1, 3]:
		var m: ShaderMaterial = layers[i].material
		m.set_shader_parameter("pose", pose)
		m.set_shader_parameter("form", form)
	for l in layers:
		l.queue_redraw()


func _draw() -> void:
	_draw_lamps(self, true)
	_draw_charge()
	_draw_shards()
	if ink == self:
		draw_front(self)


func _one(c: CanvasItem, id: String, o := Vector2.ZERO, col := Color.WHITE) -> void:
	Dot.put(c, Dots.SHEET, Dots.ONE[id], HUB + o, col)


func _seq(c: CanvasItem, id: String, i: int, o := Vector2.ZERO, col := Color.WHITE) -> void:
	Dot.put(c, Dots.SHEET, Dots.SEQ[id][i], HUB + o, col)


## 띠 k 위 각도 a 의 자리 (칸, z + = 앞쪽)
func _on_band(k: int, a: float) -> Vector3:
	var p := (ring_point(k, a) - CORE_POS) / Dot.D
	var f := ring_flat(k)
	return Vector3(p.x, p.y, sin(a) * RING_R[k] / Dot.D * sqrt(1.0 - f * f))


## 화면에서 띠와 수직인 바깥쪽 방향
func _off_band(k: int, a: float) -> Vector2:
	var q := ring_rot(k)
	var n := Vector2(-sin(a), cos(a) * ring_flat(k)).rotated(q).orthogonal().normalized()
	return n if n.dot(Vector2(cos(a), sin(a) * ring_flat(k)).rotated(q)) >= 0.0 else -n


## 뒤: 태양 전지판 날개 (느리게 오르내린다) → 뒤쪽으로 돌아간 가시·포탑
func _draw_back(c: CanvasItem) -> void:
	var bob := Vector2(0, sin(t * 0.7) * 1.6)
	_one(c, "wings", bob)
	if not dead:
		for i in WING_LAMPS:                                 # 안쪽에서 끝으로 번지는 표시등
			if sin(t * 2.5 - i * 0.6) > 0.5:
				for sd: float in [-1.0, 1.0]:
					_one(c, "lamp", bob + Vector2(sd * (207 + i * 66), 0).floor())
	_draw_mounts(c, false)


## 띠에 붙은 가시·포탑·추진기 (띠보다 먼저 그려 밑동이 가려진다)
func _draw_mounts(c: CanvasItem, near: bool) -> void:
	var far := "" if near else "_far"
	for k in 3:
		var ring: Dictionary = Dots.RINGS[k]
		var spin: float = t * RING_SPIN[k]
		for q: Array in ring["spikes"]:
			_mount(c, k, spin + q[0], q[1], "spike1" if q[2] > 0 else "spike0", far, 3.0)
		for a: float in ring["guns"]:
			_mount(c, k, spin + a, 1.0, "gun", far, 0.0)
		for a: float in [] if dead else ring["jets"]:
			_mount(c, k, spin + a, 1.0, "jet%d" % (int(t * 14.0) % 2), far, 0.0)


func _mount(c: CanvasItem, k: int, a: float, sd: float, id: String, far: String, gap: float) -> void:
	var p := _on_band(k, a)
	if (p.z >= 0.0) != far.is_empty():
		return
	var d := _off_band(k, a) * sd
	_seq(c, id + far, posmod(roundi(d.angle() / TAU * DIRS), DIRS), Vector2(p.x, p.y) + d * gap)


## 궤도 띠: 셰이더가 찍을 자리만 조각으로 덮는다
func _draw_bands(near: bool) -> void:
	var c: CanvasItem = layers[3 if near else 1]
	var pts := PackedVector2Array()
	var idx := PackedInt32Array()
	for k in 3:
		for j in BAND_STEPS:
			var a := (j + 0.5) * TAU / BAND_STEPS
			var p := _on_band(k, a)
			if (p.z if near else -p.z) < -40.0:
				continue
			var p0 := _on_band(k, a - PI / BAND_STEPS)
			var p1 := _on_band(k, a + PI / BAND_STEPS)
			var half := Vector2(p1.x - p0.x, p1.y - p0.y) * 0.5
			var u := half.normalized()
			var v := u.orthogonal() * BAND_PAD
			u = half + u * BAND_PAD
			var o := HUB + Vector2(p.x, p.y)
			var n := pts.size()
			for q: Vector2 in [o - u - v, o + u - v, o + u + v, o - u + v]:
				pts.append(q * Dot.D)
			idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), idx, pts, PackedColorArray([Color.WHITE]))


## 띠 k 의 이 자리를 앞선 다른 띠가 덮고 있는가
func _covered(k: int, p: Vector3) -> bool:
	for j in 3:
		if j == k:
			continue
		var f := ring_flat(j)
		var s := sqrt(1.0 - f * f)
		var q := Vector2(p.x, p.y).rotated(-ring_rot(j))
		var r: float = RING_R[j] / Dot.D
		if absf(q.x) < r:
			for v: float in [sqrt(r * r - q.x * q.x), -sqrt(r * r - q.x * q.x)]:
				var z := (v - f * q.y) / s
				if z > p.z + 8.0 and absf(f * z - s * q.y) <= float(Dots.RINGS[j]["w"]) + 2.0:
					return true
	return false


## 띠에 박힌 등과 바깥 고리의 발사 노드 (밝아지면 곧 쏜다). 옆으로 돌아선 자리(깊이 0 근처)도 띠 위에 얹는다
func _draw_lamps(c: CanvasItem, near: bool) -> void:
	var far := "" if near and not dead else "_far"           # 부서지면 불이 죽는다
	for k in 2:
		for a: float in Dots.RINGS[k]["bulbs"]:
			var p := _on_band(k, t * RING_SPIN[k] + a)
			if (p.z >= RIM_Z and not _covered(k, p)) == near:
				_seq(c, "bulb" + far, 0, Vector2(p.x, p.y))
	for i in NODES:
		var p := _on_band(2, t * RING_SPIN[2] + i * TAU / NODES)
		if (node_glow[i] > 0.05 or (p.z >= RIM_Z and not _covered(2, p))) == near:      # 곧 쏘는 노드는 늘 맨 앞
			_seq(c, "node" + far, clampi(ceili(node_glow[i] * 3.0 - 0.15), 0, 3), Vector2(p.x, p.y))


## 곧 쏘는 노드로 모여드는 고리: 몸통 뒤로 돌아간 노드의 예고도 가려지지 않는다
func _draw_charge() -> void:
	for i in NODES:
		var g: float = node_glow[i]
		if g > 0.05:
			DotFx.arc(self, node_pos(i), (17.0 + 9.0 * (1.0 - g)) * Dot.D, Pal.GEM[5 if g > 0.6 else 4], 2.0)


## 몸통: 뒤쪽 등 → 살·톱니 고리·허브 → 코일 → 코어 → 결계 → 앞쪽 가시·포탑
func _draw_body(c: CanvasItem) -> void:
	_draw_lamps(c, false)
	_one(c, "body", Vector2.ZERO, BODY_TINT)
	if dead:
		_one(c, "coil_off", Vector2.ZERO, BODY_TINT)
	else:
		_seq(c, "coil", int(t * lerpf(9.0, 20.0, open_k)) % 5, Vector2.ZERO, BODY_TINT)
		for i in 32:                                         # 톱니 고리를 도는 표시등
			if (i % 4 == 1 or i % 4 == 2) and sin(t * 2.5 - i * 0.6) > 0.5:
				_one(c, "lamp", (Vector2.from_angle((i + 0.5) / 32.0 * TAU) * 109.5).floor(), BODY_TINT)
	_draw_core(c)
	_draw_barrier(c)
	_draw_mounts(c, true)


func _draw_core(c: CanvasItem) -> void:
	if dead:
		_one(c, "core_dead")
		var kk := death_t / 1.2
		if kk < 1.0:                                         # 터지며 퍼지는 고리 둘
			DotFx.arc(c, CORE_POS, CORE_R + kk * 480.0, Pal.GEM[5], 3.0)
			DotFx.arc(c, CORE_POS, CORE_R + kk * 260.0, Pal.GEM[3], 4.0)
		return
	var beat: float = 0.5 + 0.5 * sin(t * (3.0 + 4.0 * core.frac()))
	if core.flash > 0.35:
		_one(c, "core_hit")
	else:
		_seq(c, "core_open" if open_k > 0.5 else "core", mini(int(beat * 4.0), 3))
	if core.broken:                                          # 한 대면 터진다
		DotFx.arc(c, CORE_POS, (22.0 + 2.0 * beat) * Dot.D, Pal.GEM[5 if beat > 0.5 else 4], 2.0)


## 결계 구체: 닫힘 = 속을 자홍으로 물들인 막 + 비치는 벌집 (부딪힌 쪽이 번쩍), 열림 = 여섯 조각으로 갈라져 벌어진다. 닫히기 전에는 윤곽이 깜빡인다
func _draw_barrier(c: CanvasItem) -> void:
	if dead:
		return
	if barrier_open and open_left < CLOSE_WARN and sin(t * 20.0) > 0.0:
		_one(c, "warn")
	if open_k > 0.02:
		if open_k < 0.98:
			_seq(c, "burst", clampi(int(open_k * 7.0), 0, 6))
		return
	_one(c, "ward")
	var sheen := int(fposmod(t, SHEEN_EVERY) * 14.0)
	if sheen < Dots.SEQ["sheen"].size():
		_seq(c, "sheen", sheen)
	if barrier_flash > 0.0:
		_seq(c, "hit" if barrier_flash > 0.5 else "hit_dim", posmod(roundi(barrier_hit_n.angle() / TAU * 16.0), 16))
	for q in mini(cracks, 3):
		_one(c, "crack%d" % q)
	if guard_t > 0.0:                                        # 다시 닫힌 직후: 단단하게 봉인
		_seq(c, "seal", 1 if sin(t * 12.0) > 0.0 else 0)
