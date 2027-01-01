extends "res://scripts/colossus_base.gd"
## 콜로서스 ① 관측자 (기본 조작 학습, 첫 보스). 헤일로를 진 기사형 거인 (docs/BOSS_observer.md).
## 코어(가슴 금고)는 처음부터 드러나 있다 — 세 가지 기본 동작이 각각 코어를 친다:
##   금빛 탄 패리 → 리버스 드라이브로 되꽂기 · 떠다니는 대검 요격 → 쳐낸 검이 코어에 꽂힘 · 방패 동심원(패리 불가) 완전 동조 → 강한 일격
## 부위는 어깨포 둘뿐 (부목표: 부수면 그쪽 탄이 멎는다). 코어 장갑(3×3 판)이 다 떨어지면 맨 결정 — 직접 한 대면 터진다.
## 페이즈는 1 그대로 (개방 연출 없음): 부위와 코어를 함께 노린다.
## 대표 공격: 어깨포 저격 · 대검 긋기(요격) · 방패 동심원(패리 불가). 필드 탄(유도탄·헤일로)은 별도 주기로 배치한다.
## 고르기는 한 바퀴씩 (PATTERNS 를 섞어 차례로 다 쓴 뒤 다시 섞는다): 고르게, 그러나 순서는 매번 다르게
## 튜토리얼 보스 (docs/BOSS_observer.md 4.1): 처음엔 잠들어 있다 (패턴 없음, 눈·헤일로가 꺼져 있음) — 플레이어가 둘러보며
## 심장을 자유롭게 때린다. 심장에 WAKE_DMG 가 쌓이면 깨어나 INTRO 순서(저격 → 동심원 → 대검)로 한 번씩 보여 준 뒤 바퀴로 돈다
## 바닥 y=0, 위쪽이 음수. 몸 중심 x=0.

const ArmoredCore := preload("res://scripts/armored_core.gd")
const MeleeWarn := preload("res://scripts/melee_warn.gd")
const HaloShot := preload("res://scripts/attacks/halo_shot.gd")
const Greatsword := preload("res://scripts/attacks/greatsword.gd")
const Rings := preload("res://scripts/attacks/rings.gd")
const Homing := preload("res://scripts/attacks/homing.gd")
const Snipe := preload("res://scripts/attacks/snipe.gd")
const Dot := preload("res://scripts/dot_art.gd")
const Dots := preload("res://scripts/observer_dots.gd")
const Pal := preload("res://scripts/dot_palette.gd")

# ── 구조 ───────────────────────────────────────────────
const HEART_POS := Vector2(0, -1790)        # 동력 코어 중심 (가슴 갑옷에 박힌 하트 컷 보석)
const ARMOR_HP := 240                       # 장갑 체력 (v0.84: 160 → 208 배운 걸 익히고 즐길 시간, v0.88: +10%, v0.96: 클리어 1:45 목표 — 늘 드러난 코어, 초당 2.2쯤). 다 부서져도 피해가 코어로 넘어가지 않는다
# 하트 컷 보석 외곽선 (단위, 직선 12각): 가운데 오목한 위 + 두 둥근 어깨 + 아래 뾰족한 끝
const HEART_SHAPE := [
	Vector2(0.0, -0.55), Vector2(0.38, -0.95), Vector2(0.78, -0.88), Vector2(1.0, -0.5), Vector2(0.95, -0.05), Vector2(0.5, 0.5),
	Vector2(0.0, 1.0), Vector2(-0.5, 0.5), Vector2(-0.95, -0.05), Vector2(-1.0, -0.5), Vector2(-0.78, -0.88), Vector2(-0.38, -0.95)]
const HEART_S := 165.0                      # 보석 크기
const HEART_IN := 0.58                      # 안쪽 심 크기 (바깥 면 = 장갑)
const WOUND_Y := -60.0                      # 대검이 박히는 상처의 높이 (HEART_POS 기준)
const PLATE_N := 12                         # 바깥 면 수 (외곽선 변마다 하나)
const PLATE_ORDER := [0, 6, 3, 9, 1, 7, 4, 10, 2, 8, 5, 11]   # 깨져 떨어지는 순서 (흩어지게)

const FOOT_REST := [Vector2(-230, 0), Vector2(230, 0)]
const SHOULDERS := [Vector2(-470, -2260), Vector2(470, -2260)]
const FIST_IDLE := [Vector2(-600, -1100), Vector2(600, -1100)]
const ARM_SEG := 620.0
# 떠다니는 대검: 회전축(sword_piv)에서 HILT_GAP 떨어진 날밑부터 칼끝까지가 날 (판정 반폭 BLADE_W)
const SWORD_REST := Vector2(840, -2050)
const HILT_GAP := 150.0
const HAND_UP := Vector2(760, -2850)         # 대검을 겨눌 때 오른손을 높이 든다
const HAND_DOWN := Vector2(800, -1350)       # 그을 때 내리친다
const BLADE_AT := 70.0               # 그림: 손잡이 기준점 ~ 날밑
const BLADE_L := 820.0               # 몸 높이에 맞먹는 대검
const BLADE_W := 58.0
# 방패 (왼손, 휘두르지 않는다): 가운데 수정에서 동심원
const SHIELD_OFF := 60.0             # 손에서 방패 가운데까지 (팔 방향)
const MUZZLES := [Vector2(-640, -2470), Vector2(640, -2470)]   # 양어깨 포대의 포구
const EYES := [Vector2(-62, -2605), Vector2(62, -2605)]

# ── 외부 시스템 ────────────────────────────────────────
const PART_HP := 30                         # 0 왼쪽 어깨포, 1 오른쪽 어깨포
const PART_R := [55.0, 55.0]

# 헤일로: 머리 뒤 렌즈 고리 (헤일로 사격 발사점, 부서지지 않음)
const HALO_C := Vector2(0, -2485)
const HALO_R := 860.0
const LENSES := 16

# ── 공격 고르기 ────────────────────────────────────────
const PATTERNS := ["snipe", "sword", "rings"]
const INTRO := ["snipe", "rings", "sword"]
const PLACEMENT_GAP := 2.8
const PLACEMENT_MAX := 8
const PLACEMENT_VOLLEY := 4
const PLACEMENT_STEER := 0.48
const WAKE_DMG := 12                 # 심장에 이만큼 쌓이면 깨어난다 (v0.95: 20 → 12, 차지 강습 네 번쯤)
const WAKE_DMG_RETRY := 3            # 리트라이·재전투 시: 두세 대(일반 돌진 3회 또는 차지 강습 1회)만 맞으면 바로 깨어난다
const WAKE_FALLBACK := 40.0          # 아무것도 안 해도 이만큼 지나면 깨어난다 (막힘 방지)
const WAKE_TIME := 1.4               # 깨어나는 연출 (눈·헤일로가 켜지고 대검이 떠오른다)

# ── 색 ─────────────────────────────────────────────────
const EYE_GOLD := Color("ffe05a")
const EYE_PURPLE := Color("cf94ff")
const EYE_ART := {MeleeWarn.C: "blood", EYE_PURPLE: "violet", EYE_GOLD: "amber", Color.WHITE: "white"}   # eye_color → 눈 그림
# 심장에 난 상처 (날 반폭의 배수, 상처 가운데 기준): 벌어진 틈과 거기서 뻗는 금
const WOUND_GAP := [Vector2(-1.5, -0.1), Vector2(-0.9, -0.5), Vector2(0.9, -0.5), Vector2(1.5, 0.0), Vector2(0.9, 0.65), Vector2(0.1, 0.8), Vector2(-0.8, 0.6)]
const WOUND_CRACKS := [
	[Vector2(-1.3, 0.0), Vector2(-1.8, 0.6), Vector2(-1.7, 1.1), Vector2(-2.2, 1.5)],
	[Vector2(1.3, 0.0), Vector2(1.8, -0.4), Vector2(2.1, -0.2), Vector2(2.4, -0.7)],
	[Vector2(0.7, 0.6), Vector2(1.1, 1.2), Vector2(0.8, 1.8), Vector2(1.2, 2.4)],
	[Vector2(-0.4, 0.6), Vector2(-0.7, 1.3), Vector2(-0.2, 1.9), Vector2(-0.4, 2.8)]]
# 대검 칸 색 (_sword_runs 의 조각 순서): 식은 날 · 달아오른 날 · 긋는 날 / 손잡이
const BLADE_COL := [
	[Pal.IRON[0], Pal.IRON[7], Pal.IRON[5], Pal.IRON[8], Pal.IRON[4], Pal.IRON[3], Pal.IRON[2]],
	[Pal.IRON[0], Pal.BLOOD[4], Pal.BLOOD[2], Pal.BLOOD[6], Pal.BLOOD[1], Pal.BLOOD[1], Pal.BLOOD[0]],
	[Pal.IRON[0], Pal.BLOOD[5], Pal.BLOOD[3], Pal.BLOOD[7], Pal.BLOOD[2], Pal.BLOOD[1], Pal.BLOOD[0]]]
const HILT_COL := [Pal.IRON[0], Pal.IRON[3], Pal.IRON[1], Pal.BONE[0], Pal.BONE[3], Pal.BONE[4], Pal.BONE[1],
	Pal.BONE[0], Pal.BONE[3], Pal.BONE[0], Pal.BONE[2], Pal.BONE[4], Pal.BONE[5]]

var feet: Array[Vector2] = []
var fists: Array[Vector2] = []
var debris: Array[Dictionary] = []   # 부서져 떨어진 부위
var eye_glow := 0.0
var shield_glow := 0.0               # 동심원을 모으는 방패 수정 (보라)
var last := ""                       # 직전 패턴 (연달아 같은 것을 덜 고른다)
var cannon_glow: Array[float] = [0.0, 0.0]   # 발사 전 포구가 달아오르는 정도
var sword_piv := SWORD_REST          # 대검 회전축 (손잡이 쪽 끝)
var sword_ang := PI * 0.5            # 대검 방향 (회전축 → 칼끝)
var halo_glow: Array[float] = []     # 렌즈별 발사 전 발광
var bag: Array[String] = []          # 이번 바퀴에 남은 패턴
var placement_t := 0.7
var placement_homing := false
var awake := false
var fast_wake := false               # 리트라이·재도전 시 true → WAKE_DMG_RETRY 만 깎여도 즉시 기상
var wake_k := 0.0                    # 깨어난 정도 (그림: 눈·헤일로 밝기, 대검 높이)
var sleep_t := 0.0
var intro: Array[String] = []


func _init() -> void:
	attack_gap = Vector2(0.5, 0.9)               # 멍때릴 틈 없이 (기본 1.0~1.8 은 길었다)


func _ready() -> void:
	var outline := []                                  # 판정 = 보석 테 바깥
	for q in HEART_SHAPE:
		outline.append(q * HEART_S * 1.1)
	core = ArmoredCore.new(self, HEART_POS, outline, ARMOR_HP, Rect2(), 0, 11)   # 장갑 = 보석 바깥 면 (_draw_core)
	reset()


func reset() -> void:
	super()
	feet.clear()
	feet.append(FOOT_REST[0])
	feet.append(FOOT_REST[1])
	fists.clear()
	fists.append(FIST_IDLE[0])
	fists.append(FIST_IDLE[1])
	debris.clear()
	eye_glow = 0.0
	shield_glow = 0.0
	cannon_glow = [0.0, 0.0]
	sword_piv = SWORD_REST
	sword_ang = sword_rest_ang()
	halo_glow.clear()
	for k in LENSES:
		halo_glow.append(0.0)
	bag.clear()
	placement_t = 0.7
	placement_homing = false
	awake = false
	wake_k = 0.0
	sleep_t = 0.0
	intro.assign(INTRO)


# ── 외부 시스템 (어깨포 둘) ─────────────────────────────
func part_count() -> int:
	return 2


func part_max_hp(_i: int) -> int:
	return PART_HP


func part_radius(i: int) -> float:
	return PART_R[i]


func cannon_base(c: int) -> Vector2:
	var s := 1.0 if c == 1 else -1.0
	return SHOULDERS[c] + Vector2(s * 60.0, -110.0)


## 어깨포 발사점 (snipe.gd)
func cannon_origin(i: int) -> Vector2:
	return MUZZLES[i]


func part_pos(i: int) -> Vector2:
	return cannon_base(i).lerp(MUZZLES[i], 0.55)


## 코어는 처음부터 드러나 있다: 부위를 다 부숴도 개방 연출은 없다
func _should_open() -> bool:
	return false


## 돌진 판정: 어깨포 → 심장 순 (잠든 동안은 어깨포가 꺼져 있어 심장만)
func strike_hit(p: Vector2, r: float) -> Dictionary:
	if dead:
		return {}
	var best := {}
	var best_d := INF
	for i in part_count():
		if not part_alive(i) or not awake:
			continue
		var d := p.distance_to(part_pos(i))
		if d < r + part_radius(i) and d < best_d:
			best_d = d
			var n := p - part_pos(i)
			best = {"kind": "part", "idx": i, "n": n.normalized() if n.length() > 0.1 else Vector2.UP}
	if not best.is_empty():
		return best
	return core.hit(p, r)


## 반사탄·HUD 화살표가 노리는 곳 = 코어
func target_pos(_from: Vector2) -> Vector2:
	return core.center


func assist_targets(from := Vector2.ZERO) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if dead:
		return out
	for i in part_count():
		if part_alive(i) and awake:
			out.append({"pos": part_pos(i), "r": part_radius(i)})
	out.append({"pos": core.center, "r": core_assist_r})
	for a in active_attacks():
		a.assist_targets(from, out)
	return out


## 체력 게이지: 코어 장갑만 (청록 보호 몫 없음)
func gauge_values() -> Vector3:
	return Vector3(core.armor_hp, ARMOR_HP, ARMOR_HP)


# ── 무기 ───────────────────────────────────────────────
## 쉬는 대검: 칼끝을 아래로, 플레이어 쪽으로 살짝 기운다 (잠든 동안은 축 늘어져 기울어 있다)
func sword_rest_ang() -> float:
	return PI * 0.5 + clampf((look_at.x - SWORD_REST.x) / 2000.0, -0.25, 0.25) * wake_k + 0.35 * (1.0 - wake_k)


## 깨어난다: 눈·헤일로가 켜지고 대검이 떠오른 뒤 첫 패턴
func wake() -> void:
	if awake:
		return
	awake = true
	next_t = WAKE_TIME
	emit(Ev.WAKE, EYES[0].lerp(EYES[1], 0.5))


## 헤일로 렌즈 k 의 위치 (천천히 돈다, _draw_halo 와 같다)
func lens_pos(k: int) -> Vector2:
	return HALO_C + Vector2.from_angle(k * TAU / LENSES + t * 0.06) * HALO_R


func sword_tip() -> Vector2:
	return sword_piv + Vector2.from_angle(sword_ang) * (HILT_GAP + BLADE_L)


## 방패 보석의 한가운데 = 그림이 실제로 찍히는 칸 (손이 들썩이면 함께 움직인다)
func shield_center() -> Vector2:
	var h := _hand(0)
	return Dot.corner(h + (h - SHOULDERS[0]).normalized() * SHIELD_OFF) * Dot.D


func _sword_busy() -> bool:
	return atk != null and atk.kind == "sword"


# ── 몸 ─────────────────────────────────────────────────
## 팔꿈치: 언제나 몸 바깥쪽으로 굽힌다. 굽는 쪽이 바뀌는 수평에서는 _hand 가 팔을 곧게 펴서 관절이 튀지 않는다
func _elbow(a: int, fist: Vector2) -> Vector2:
	var sh: Vector2 = SHOULDERS[a]
	var d := fist - sh
	var half := d.length() * 0.5
	var h := sqrt(maxf(0.0, ARM_SEG * ARM_SEG - half * half))
	var perp := d.orthogonal().normalized() * (1.0 if (a == 1) == (d.y >= 0.0) else -1.0)
	return sh + d * 0.5 + perp * h


# ── 진행 ───────────────────────────────────────────────
## 부서진 어깨포가 떨어져 나간다
func _on_part_broken(i: int) -> void:
	var s := 1.0 if i % 2 == 1 else -1.0
	var base := cannon_base(i)
	var mz: Vector2 = MUZZLES[i]
	debris.append({"pos": (base + mz) * 0.5, "half": (mz - base) * 0.5, "w": 54.0,
		"vel": Vector2(s * 260.0, -380.0), "rot": 0.0, "rotv": s * 3.5, "rest": false})


func _step_effects(dt: float) -> void:
	_step_debris(dt)


func _step_phase(dt: float) -> void:
	eye_glow = move_toward(eye_glow, 0.0, dt * 2.0)
	shield_glow = move_toward(shield_glow, 0.0, dt * 2.0)
	for k in halo_glow.size():
		halo_glow[k] = move_toward(halo_glow[k], 0.0, dt * 1.5)
	for i in 2:
		cannon_glow[i] = move_toward(cannon_glow[i], 0.0, dt * 2.0)
	if not awake:                                        # 잠들어 있다: 심장에 피해가 쌓이면(또는 오래 지나면) 깨어난다
		sleep_t += dt
		var need := WAKE_DMG_RETRY if fast_wake else WAKE_DMG
		if ARMOR_HP - core.armor_hp >= need or sleep_t >= WAKE_FALLBACK:
			wake()
	wake_k = move_toward(wake_k, 1.0 if awake else 0.0, dt / WAKE_TIME)
	if not _sword_busy():                                # 쉬는 대검: 제자리에서 천천히 오르내린다 (잠든 동안은 낮게 가라앉아 있다)
		sword_piv = SWORD_REST + Vector2(sin(t * 0.7) * 14.0, sin(t * 1.1) * 26.0 * wake_k + 420.0 * (1.0 - wake_k))
		sword_ang = lerp_angle(sword_ang, sword_rest_ang(), 1.0 - exp(-2.0 * dt))
	var reach: Vector2 = FIST_IDLE[1]                    # 오른손: 대검은 원격 조종 — 손은 높이 들었다가(자세) 긋는 순간 내리친다 (그림만)
	var rate := 4.0
	if _sword_busy():
		match atk.phase:
			"rise", "set", "warn":
				reach = HAND_UP
				rate = 5.0
			"swing", "hold":
				reach = HAND_DOWN
				rate = 16.0
	fists[1] = fists[1].lerp(reach, 1.0 - exp(-rate * dt))


## 한 바퀴씩 고른다: 패턴 다섯을 섞어 차례로 쓰고, 다 쓰면 다시 섞는다 (바퀴가 바뀌어도 같은 패턴이 연달아 나오지 않게).
## 대검(근접)은 날아오는 탄이 걷힌 뒤에만 — 제 차례에 잠깐(SWORD_HOLD) 기다리고, 그래도 안 걷히면 다음 패턴을 먼저 쓴다.
## 대검만 남았으면 기다린 뒤 그대로 긋는다 (바퀴 밖의 탄막을 끼우지 않는다: 탄막만 이어지던 v0.81 버그)
## 심장이 깎일수록 사나워진다: 패턴 진행 최대 +20%, 탄 속도 최대 +15% (v0.107 — 모든 보스가 진행할수록 빨라지게)
const FURY_TEMPO := 0.2
const FURY_BOLT := 0.15


func pattern_scale() -> float:
	return super() * (1.0 + FURY_TEMPO * core.frac())


func bolt_mult() -> float:
	return super() * (1.0 + FURY_BOLT * core.frac())


func step(dt: float, ppos: Vector2) -> void:
	super(dt, ppos)
	if not dead:
		_step_placement(dt, ppos)


## 대표 패턴을 한 바퀴씩 고른다. 퍼지는 동심원·저격탄이 남아 있으면 기다린다.
func _choose(ppos: Vector2) -> void:
	if not awake:
		next_t = 0.3
		return
	if is_lingering("rings") or shots.grp.has(Projectiles.SNIPE):
		next_t = 0.2
		return
	var list: Array[String] = intro if not intro.is_empty() else bag
	if list.is_empty():
		bag.assign(PATTERNS)
		bag.shuffle()
		if bag[0] == last:
			bag.push_back(bag.pop_front())
		list = bag
	pick_note = "bag" if intro.is_empty() else "intro"
	if intro.is_empty() and bag.size() > 1:                    # 한 바퀴에 한 번씩은 그대로, 순서만 자리·상황으로 고른다
		var next := pick_move({
			"snipe": {"ok": bag.has("snipe") and last != "snipe" and _sniper_cannon(ppos) >= 0 and not is_lingering("homing"),
				"zone": {"far": 1.5, "near": 0.7}, "sit": {"dry": 1.5}},
			"rings": {"ok": bag.has("rings") and last != "rings", "sit": {"camp": 2.0, "hurt": 0.6}},
			"sword": {"ok": bag.has("sword") and last != "sword", "zone": {"near": 1.3}, "sit": {"sync": 2.0, "hurt": 0.6}},
		}, ppos)
		if next != "":
			bag.erase(next)
			bag.push_front(next)
	var kind: String = list[0]
	var cannon := -1
	if kind == "snipe":
		cannon = _sniper_cannon(ppos)
		if cannon < 0:
			list.pop_front()
			next_t = 0.2
			return
		# 느린 유도탄의 포신 회전이 끝나면 저격 포신을 잡는다.
		if is_lingering("homing"):
			next_t = 0.2
			return
	list.pop_front()
	last = kind
	match kind:
		"snipe":
			var shot := Snipe.new(cannon)
			start_attack(shot)
			shot.start(ppos)
		"rings":
			var rings := Rings.new(shield_center())
			rings.source = shield_center
			rings.count = 2
			rings.gap = 0.45
			start_attack(rings)
		"sword":
			var gs := Greatsword.new()
			start_attack(gs)
			gs.aim_at(ppos)


func _sniper_cannon(ppos: Vector2) -> int:
	var selected := -1
	var farthest := Snipe.MIN_RANGE
	for cannon in 2:
		if not part_alive(cannon):
			continue
		var reach := cannon_origin(cannon).distance_to(ppos)
		if reach >= farthest:
			selected = cannon
			farthest = reach
	return selected


## 필드 배치는 대표 공격과 별도 시계로 진행하며, 적 배치탄의 총량을 제한한다.
func _step_placement(dt: float, ppos: Vector2) -> void:
	if not awake or hold_attacks or intro.has("snipe"):
		return
	if not intro.is_empty() and atk != null and atk.kind == "snipe":
		return  # 첫 저격은 배치탄 없이 보여 준다.
	placement_t = maxf(0.0, placement_t - dt)
	if atk != null and atk.kind == "snipe" and atk.in_beats():
		return  # 저격의 박자를 다른 금탄이 빼앗지 않게, 1박부터 닿을 때까지는 새 배치탄을 미룬다.
	if placement_t > 0.0 or is_lingering("halo") or is_lingering("homing"):
		return
	var placed := 0
	for i in shots.size():
		if shots.mine[i] == 0 and shots.grp[i] == Projectiles.STRAY:
			placed += 1
	if placed > PLACEMENT_MAX - PLACEMENT_VOLLEY:
		return
	var use_homing: bool = placement_homing and (atk == null or atk.kind != "snipe")
	if use_homing:
		var missiles := Homing.new()
		missiles.placement = true
		missiles.steer = PLACEMENT_STEER
		start_side(missiles)
	else:
		var halo := HaloShot.new()
		halo.placement = true
		start_side(halo)
		halo.pick(ppos)
	placement_homing = not use_homing
	placement_t = PLACEMENT_GAP


## 유도탄 발사점 (homing.gd): 살아 있는 어깨포의 포구마다 한 발, 둘 다 부서지면 방패 보석(-1)
func homing_origins() -> Array:
	var out := []
	for i in 2:
		if part_alive(i):
			out.append([i, MUZZLES[i]])
	if out.is_empty():
		out.append([-1, shield_center()])
	return out


## 발사 전 발광: -1 = 방패 보석 금빛(유도탄, 눈도 같이), -4 = 방패 보석 보라(동심원), 0·1 = 포구
func set_glow(c: int, v: float) -> void:
	if c == -4:
		shield_glow = v
	elif c < 0:
		eye_glow = v
	else:
		cannon_glow[c] = v


func glow_of(c: int) -> float:
	if c == -4:
		return shield_glow
	return eye_glow if c < 0 else cannon_glow[c]


func _step_debris(dt: float) -> void:
	for d in debris:
		if d["rest"]:
			continue
		var v: Vector2 = d["vel"]
		v.y += 1500.0 * dt
		d["vel"] = v
		var pp: Vector2 = d["pos"] + v * dt
		var rot: float = float(d["rot"]) + float(d["rotv"]) * dt
		var half: Vector2 = d["half"]
		var reach := absf(half.rotated(rot).y) + float(d["w"]) * 0.5
		if pp.y + reach >= 0.0:                   # 바닥에 닿으면 그대로 눕는다
			pp.y = -reach
			d["rest"] = true
			emit(Ev.DEBRIS_LAND, Vector2(pp.x, 0))
		d["pos"] = pp
		d["rot"] = rot


# ── 그리기 ─────────────────────────────────────────────
## 도트 그림 (docs/ART_PIXEL.md): 부위 그림은 tools/art/pixel/export_observer.js 가 observer.js 에서 잘라 낸 것.
## 움직임은 칸 단위로만 하고, 색은 공용 팔레트 단색만 쓴다 (반투명·번짐 없음)
func _draw() -> void:
	_draw_halo()
	_put("cloak", Vector2.ZERO, sin(t * 0.9) * 2.0, BODY_TINT)
	_draw_vents()
	_put("legs", Vector2.ZERO, 0.0, BODY_TINT)
	_draw_torso()
	_draw_core()
	_draw_arms()
	_draw_head()
	_draw_floating_sword()
	_draw_debris()
	_draw_shards()
	if ink == self:
		draw_front(self)


## 거인이 숨쉬듯 무게를 실었다 뺀다
func sway() -> Vector2:
	return sink(18.0, 1.7)


func _hit_tilt_gain() -> float:
	return 1.0


## 부위 그림 한 장 (o = 기준 칸). v 를 주면 단계·각도별 그림에서 고른다
func _put(id: String, o := Vector2.ZERO, v := 0.0, col := Color.WHITE) -> void:
	Dot.put(self, Dots.SHEET, Dots.ONE[id] if Dots.ONE.has(id) else Dot.frame(Dots.SEQ[id], v), o, col)


## 칸 좌표 도형을 o 만큼 옮겨 칠한다
func _paint(runs: PackedVector2Array, col: Color, o: Vector2) -> void:
	draw_set_transform(o * Dot.D)
	Dot.paint(self, runs, col)
	draw_set_transform(Vector2.ZERO)


## 연기 덩어리 (p = 칸 좌표, r = 반지름 칸)
func _puff(p: Vector2, r: float, lit: bool) -> void:
	if r >= 2.0:
		var k := 0
		while k < Dots.PUFF_R.size() - 1 and Dots.PUFF_R[k + 1] <= r + 0.5:
			k += 1
		_put("puff_lit" if lit else "puff", p.floor(), k)


## 표적 윤곽선 (차지·조준 중, 맞은 순간): 붉은 단색, 사거리 밖이면 어둡게
func _rim(id: String, k: float, flash: float) -> void:
	if flash > 0.5:
		_put(id, Vector2.ZERO, 0.0, Pal.BLOOD[7])
	elif k > 0.12:
		_put(id, Vector2.ZERO, 0.0, Pal.BLOOD[4] if k > 0.45 else Pal.BLOOD[3])


func _draw_torso() -> void:
	_put("torso", Vector2.ZERO, 0.0, BODY_TINT)
	if dead or wake_k < 0.5:                                           # 잠들거나 멎으면 이음매 빛이 꺼진다
		_put("seam_dark", Vector2.ZERO, 0.0, BODY_TINT)
	elif sin(t * 1.8) > 0.6:
		_put("seam_lit", Vector2.ZERO, 0.0, BODY_TINT)


## 동력 코어: 가슴 갑옷 한가운데 박힌 하트 컷 보석. 위로 굵은 동력관 둘이 몸속으로 이어져 맥박마다 빛이 흘러 들어간다.
## 보석 바깥 고리 면 열두 장이 장갑 — 깎일수록 정해진 순서로 한 장씩 깨져 떨어지고, 안쪽의 붉게 뛰는 심이 드러난다.
## 장갑이 다 떨어지면 심만 남아 깜빡인다 (한 대면 터진다)
func _draw_core() -> void:
	var hc := Dot.cell(HEART_POS)
	if dead:
		_put("core_dead")
		_put("heart", Vector2.ZERO, 0)
		_put("claws")
		var k := death_t / 1.2
		if k < 1.0:                                                     # 터지는 순간: 도트 고리가 퍼진다
			_paint(Dot.ring(18.0 + k * 120.0, 3.0), Pal.BLOOD[6 - int(k * 3.0)], hc)
			_paint(Dot.ring(18.0 + k * 72.0, 2.0), Pal.BLOOD[7 - int(k * 3.0)], hc)
		return
	var f: float = core.frac()
	var beat := pow(maxf(0.0, sin(t * (3.2 + f * 3.0))), 6.0)          # 심장 박동 (짧게 쿵)
	_put("core")
	var u := fmod(t * (0.9 + f) * 0.5, 1.0)                            # 동력관을 타고 심장으로 흘러드는 빛
	for sd in [-1.0, 1.0]:
		var p := Vector2(108, -596).bezier_interpolate(Vector2(66, -598), Vector2(48, -578), Vector2(30, -532), u).floor()
		_paint(Dot.disc(2.5), Pal.BLOOD[5], Vector2(p.x if sd > 0.0 else -p.x - 1.0, p.y))
	var hit: bool = core.flash > 0.4
	var left := plates_left()
	for n in range(PLATE_N - left, PLATE_N):                           # 남은 바깥 면 (장갑)
		_put("facet_hot" if hit else "facet", Vector2.ZERO, PLATE_ORDER[n])
	for n in range(PLATE_N - left, PLATE_N):
		_put("ridge", Vector2.ZERO, PLATE_ORDER[n])
	if core.broken:                                                    # 껍질이 다 깨짐: 한 대면 터지는 심만
		_draw_open_heart(hc)
	else:
		var rest := 2 if wake_k >= 0.5 else 1
		_put("heart", _tremble(), 3 if hit else rest + int(beat > 0.35))
	_put("claws")
	for k in int(f * 6.0):                                             # 연기: 손상이 클수록 많이
		var life := fmod(t * 0.5 + k * 0.17, 1.0)
		_puff(hc + Vector2(sin(k * 2.3 + t * 0.8) * 32.0, -38.0 - life * 52.0), 10.4 * sin(PI * sqrt(life)), life < 0.5)
	var rim := 0.0
	if focus_glow > 0.0:                                               # 방향 지정·차지 중: 노릴 수 있는 심장 테두리가 붉게
		var in_reach := HEART_POS.distance_to(focus_from) <= focus_reach + 200.0
		rim = focus_glow * (1.0 if in_reach else 0.35)
	_rim("heart_rim", maxf(rim, core.flash), core.flash)


## 심장의 떨림 (칸): 드러난 심은 늘, 대검이 꽂힌 동안은 꽂힌 순간부터 잦아들며
func _tremble() -> Vector2:
	var amp := 2.0 if core.broken else 0.0
	if _sword_busy() and atk.phase == "stuck":
		amp = maxf(amp, 2.0 if atk.t < 0.35 else 2.0 * float(int(t * 6.0) % 3 == 0))
	return (Vector2(sin(t * 53.0), cos(t * 47.0)) * amp).round()


## 대검이 박힌 상처 (날보다 먼저 그린다): 날 폭보다 넓게 벌어진 어두운 틈과 거기서 뻗는 금. 아물수록 틈은 닫히고 금은 끝에서부터 짧아진다
func _draw_wound(k: float) -> void:
	var at := Dot.cell(HEART_POS + Vector2(0, WOUND_Y)) + _tremble()
	var w := BLADE_W / Dot.D
	for crack: Array in WOUND_CRACKS:
		for i in ceili((crack.size() - 1) * k):
			_paint(Dot.line(crack[i] * w, crack[i + 1] * w, [4, 2, 1][i]), Pal.BLOOD[0], at)   # 뿌리는 굵고 끝은 한 칸
	var gap := PackedVector2Array()
	for q: Vector2 in WOUND_GAP:
		gap.append(q * w * Vector2(1.0, k))
	_paint(Dot.poly(gap), Pal.BLOOD[0], at)


## 드러난 심에서 투명한 물결이 거듭 퍼진다 ("여기를 때려라". 색이 없어 공격과 헷갈리지 않는다)
func warp_rings() -> Array[Vector4]:
	if dead or core == null or not core.broken:
		return []
	var c := position + HEART_POS
	var out: Array[Vector4] = []
	for k in 2:
		var u := fmod(t * 1.6 + k * 0.5, 1.0)
		out.append(Vector4(c.x, c.y, (20.0 + 44.0 * u) * Dot.D, 2.0 if u < 0.5 else 1.0))
	return out


## 드러난 심: 하얗게 깜빡이며 떨리고, 전기가 튄다
func _draw_open_heart(hc: Vector2) -> void:
	_put("heart", _tremble(), 3 if sin(t * 18.0) > 0.0 else 2)
	for k in 6:                                                        # 튀는 전기
		if int(t * 20.0 + k * 3.0) % 3 == 0:
			continue
		var a := k * TAU / 6.0 + sin(t * 3.0 + k) * 0.6
		var q := Vector2.from_angle(a) * 10.0
		for s in 3:
			var q2 := q + Vector2.from_angle(a + sin(t * 41.0 + k * 7.0 + s * 2.3) * 0.9) * 9.0
			_paint(Dot.line(q, q2, 2), Pal.BLOOD[7 - s], hc)
			q = q2


## 하트 컷 외곽선 (직선 12각, HEART_POS 기준 k 배)
func _heart(k: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in HEART_SHAPE:
		out.append(HEART_POS + q * HEART_S * k)
	return out


## 바깥 면 k (0~11): 외곽선의 k 번째 변과 안쪽 심 사이의 사다리꼴
func _facet(k: int) -> PackedVector2Array:
	var o := _heart(1.0)
	var i := _heart(HEART_IN)
	var k2 := (k + 1) % o.size()
	return PackedVector2Array([o[k], o[k2], i[k2], i[k]])


## 남은 바깥 면 수 (장갑 체력 비례)
func plates_left() -> int:
	if core.broken:
		return 0
	return int(ceil(float(core.armor_hp) / ARMOR_HP * PLATE_N - 0.001))


## 코어 피해: 깎인 만큼 바깥 면이 그 모양 그대로 튀어 떨어진다
func damage_core(dmg: int) -> bool:
	var before := plates_left()
	var broke := super(dmg)
	var after := plates_left()
	for n in range(PLATE_N - before, PLATE_N - after):
		var fc := _facet(PLATE_ORDER[n])
		var c := (fc[0] + fc[1] + fc[2] + fc[3]) * 0.25
		var pts := PackedVector2Array()
		for q in fc:
			pts.append(q - c)
		var out := (c - HEART_POS).normalized() if c.distance_to(HEART_POS) > 1.0 else Vector2.UP
		shards.append({"pos": c, "vel": out * randf_range(300.0, 480.0) + Vector2(0, -300), "rot": 0.0, "rotv": randf_range(-4.0, 4.0), "pts": pts, "col": Pal.BLOOD[3]})
	return broke


## 떨어지는 파편: 칸에 맞춘 단색 조각 + 빛 받는 모서리 한 줄
func _draw_shards() -> void:
	for sd in shards:
		var pts := PackedVector2Array()
		for q in sd["pts"]:
			pts.append((sd["pos"] + q.rotated(sd["rot"])) / Dot.D)
		Dot.paint(self, Dot.poly(pts), sd.get("col", Pal.IRON[4]))
		Dot.paint(self, Dot.line(pts[0], pts[1], 2), Pal.BLOOD[5] if sd.has("col") else Pal.IRON[6])


## 그림 속 손 위치: 대기 중에는 손이 들썩인다 (판정·패턴은 fists 를 쓴다)
func _hand(a: int) -> Vector2:
	if a == 1 and (_sword_busy() or fists[1].y < SHOULDERS[1].y + ARM_SEG):   # 들고 내리는 동안: 수평에 가까울수록 팔을 곧게 편다
		var d: Vector2 = fists[1] - SHOULDERS[1]
		var u := d.normalized()
		return SHOULDERS[1] + u * lerpf(d.length(), ARM_SEG * 2.0, 1.0 - smoothstep(0.0, 1.0, absf(u.y)))
	if dead:
		return fists[a]
	return fists[a] + Vector2(sin(t * 1.3 + a * 2.1) * 16.0, cos(t * 1.1 + a * 1.3) * 22.0)


func _draw_arms() -> void:
	for a in 2:
		var side := "_r" if a == 1 else "_l"
		var sh: Vector2 = SHOULDERS[a]
		var f := _hand(a)
		var el := _elbow(a, f)
		var fc := Dot.corner(f)
		var ang := rad_to_deg((f - el).angle())                        # 아래팔 방향
		_put("upper" + side, Dot.corner(sh), rad_to_deg((el - sh).angle()), BODY_TINT)
		_put("fore" + side, fc, ang, BODY_TINT)
		if ang > 55.0 and ang < 125.0:                                 # 거의 아래로 뻗으면 손을 똑바로 세운 그림
			_put("hand" + side, fc, 0.0, BODY_TINT)
		else:
			_put("hand_turn", fc, ang, BODY_TINT)
		_put("cuff" + side, fc, ang, BODY_TINT)
		_put("elbow", Dot.cell(el), 0.0, BODY_TINT)
		if a == 0:
			_draw_shield()
		_put("shoulder" + side, Vector2.ZERO, 0.0, BODY_TINT)
		_draw_cannon(a)


## 떠다니는 대검: 오른손에서 손잡이로 흐르는 빛 알갱이(조종). 긋기를 예고·긋는 동안 날이 진홍으로 달아오른다
func _draw_floating_sword() -> void:
	var d := Vector2.from_angle(sword_ang)
	var hot := 0
	if _sword_busy():
		match atk.phase:
			"set":
				hot = 1
			"warn":
				hot = 2 if sin(t * 18.0) > 0.0 else 1
			"swing":
				hot = 2
	if not dead and wake_k > 0.5:
		var a := _hand(1) / Dot.D
		var b := (sword_piv + d * (HILT_GAP - BLADE_AT - 90.0)) / Dot.D
		var n := int(a.distance_to(b) / 14.0)
		for k in n:
			var q := a.lerp(b, (k + fmod(t * 2.0, 1.0)) / n)
			_paint(Dot.disc(1.0), Pal.AMBER[4], q.floor())
	var at := Dot.corner(sword_piv + d * (HILT_GAP - BLADE_AT))
	var wound: float = atk.wound() if _sword_busy() else 0.0
	var cut := INF                                                     # 이 아래 줄의 날은 심장 속이라 그리지 않는다
	if _sword_busy() and atk.buried():
		at += _tremble()
		cut = (Dot.cell(HEART_POS + Vector2(0, WOUND_Y)).y + _tremble().y + 4.0 - at.y) * Dot.D
	if wound > 0.0:
		_draw_wound(wound)
	var parts := _sword_runs(roundi(rad_to_deg(sword_ang)))
	var cols: Array = BLADE_COL[hot] + HILT_COL
	draw_set_transform(at * Dot.D)
	for i in parts.size():
		Dot.paint(self, _above(parts[i], cut), cols[i])
	draw_set_transform(Vector2.ZERO)


## y 가 cut 보다 위인 가로줄 토막만
static func _above(runs: PackedVector2Array, cut: float) -> PackedVector2Array:
	if cut == INF:
		return runs
	var out := PackedVector2Array()
	for i in range(0, runs.size(), 2):
		if runs[i].y < cut:
			out.append_array([runs[i], runs[i + 1]])
	return out


## 대검 조각들의 가로줄 토막 (1도 단위로 한 번만 만든다). 칸 좌표 (u = 날 너비 방향, v = 칼끝 방향), 원점 = 날밑에서 BLADE_AT 뒤
var _sword_cache := {}
func _sword_runs(deg: int) -> Array:
	deg = posmod(deg, 360)
	if _sword_cache.has(deg):
		return _sword_cache[deg]
	var d := Vector2.from_angle(deg_to_rad(deg))
	var n := d.orthogonal() * -1.0
	var lit := 1.0 if n.x * -0.5 + n.y * -0.85 > 0.0 else -1.0         # 빛 받는 쪽 날
	var tip := (BLADE_AT + BLADE_L) / Dot.D
	var q := func(uv: Array) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in range(0, uv.size(), 2):
			pts.append(n * float(uv[i]) + d * float(uv[i + 1]))
		return Dot.poly(pts)
	var hw := BLADE_W / Dot.D                                          # 날 반폭 = 판정 반폭
	var iw := hw - 1.0
	var across := func(u: float, v0: float, v1: float) -> PackedVector2Array:   # 날 너비 방향 줄
		return Dot.line(n * -u + d * v0, n * u + d * v1)
	var edge := func(s: float) -> PackedVector2Array:                 # 날 가장자리 띠: 곧은 부분 + 칼끝 쪽
		var e: PackedVector2Array = q.call([(iw - 4.0) * s, 26, iw * s, 26, iw * s, tip - 28, (iw - 4.0) * s, tip - 30])
		e.append_array(q.call([(iw - 4.0) * s, tip - 30, iw * s, tip - 28, 0, tip - 2, 0, tip - 9]))
		return e
	var wrap := PackedVector2Array()
	for v in range(-24, 20, 6):
		wrap.append_array(across.call(5.0, v, v))
	var nick: PackedVector2Array = Dot.line(n * -34.0 + d * 16.0, n * -34.0 + d * 24.0)   # 날밑 양 끝의 홈
	nick.append_array(Dot.line(n * 34.0 + d * 16.0, n * 34.0 + d * 24.0))
	var pommel := d * -36.0
	var out := [
		q.call([-hw, 24, hw, 24, hw, tip - 28, 0, tip, -hw, tip - 28]),                       # 날 테두리
		q.call([0, 26, iw * lit, 26, iw * lit, tip - 28, 0, tip - 2]),                         # 밝은 쪽
		q.call([0, 26, -iw * lit, 26, -iw * lit, tip - 28, 0, tip - 2]),                       # 어두운 쪽
		edge.call(lit), edge.call(-lit),                                                       # 날 선
		q.call([-3, 26, 3, 26, 3, tip - 56, 0, tip - 48, -3, tip - 56]),                       # 피홈
		q.call([0, 26, -3 * lit, 26, -3 * lit, tip - 56, 0, tip - 48]),                        # 피홈의 그늘
		q.call([-6.4, -30, 6.4, -30, 6.4, 20, -6.4, 20]), q.call([-5.4, -30, 5.4, -30, 5.4, 20, -5.4, 20]), wrap,   # 손잡이
		q.call([-44, 14, 44, 14, 44, 26, -44, 26]), q.call([-43, 15, 43, 15, 43, 25, -43, 25]),                     # 날밑
		q.call([-43, 15, 43, 15, 43, 18, -43, 18]), nick,
		q.call([-10, 12, 10, 12, 10, 28, -10, 28]), q.call([-9, 13, 9, 13, 9, 27, -9, 27]),                         # 날밑 가운데
		_moved(Dot.disc(10.0), pommel), _moved(Dot.disc(9.0), pommel), _moved(Dot.disc(7.0), pommel + Vector2(-1.5, -1.5)), _moved(Dot.disc(2.5), pommel + Vector2(-3, -3))]   # 자루 끝
	_sword_cache[deg] = out
	return out


static func _moved(runs: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by.floor() * Dot.D) * runs


## 탑 방패: 언제나 똑바로 선다. 동심원을 모으면 수정이 보라로 차오르고 빛이 빨려 들며, 탄막을 쏠 때는 금빛
func _draw_shield() -> void:
	var c := Dot.corner(shield_center())
	_put("shield", c, 0.0, BODY_TINT)
	var g := shield_glow
	if g > 0.05 and g >= eye_glow:
		_put("gem_violet", c, 1.0 + g * 2.0)
		if g > 0.5:
			_put("shield_rim", c, 0.0, Pal.VIOLET[4])
		for k in 8:
			var a := (k + 0.5) * TAU / 8.0
			var r := lerpf(144.0, 48.0, fmod(t * 1.6 + k * 0.37, 1.0))
			_paint(Dot.line(Vector2.from_angle(a) * r, Vector2.from_angle(a) * (r + 10.0), 2), Pal.VIOLET[5], c)
	elif eye_glow > 0.05:
		_put("gem_gold", c, 1.0 + eye_glow * 2.0)


## 어깨포: 부서지면 그을린 포좌만 남고 연기가 오른다
func _draw_cannon(a: int) -> void:
	var side := "_r" if a == 1 else "_l"
	if not part_alive(a):
		_put("stump" + side, Vector2.ZERO, 0.0, BODY_TINT)
		var p: Vector2 = (cannon_base(a) + (MUZZLES[a] - cannon_base(a)).normalized() * 40.0) / Dot.D
		if not dead:
			for k in 4:
				var life := fmod(t * 0.6 + k * 0.25, 1.0)
				_puff(p + Vector2(sin(k * 1.7 + t) * 4.0, -life * 52.0), 7.2 * sin(PI * sqrt(life)), life < 0.5)
		return
	_put("cannon" + side)
	if not dead and wake_k > 0.5:                                      # 잠든 동안은 포구 불이 꺼져 있다
		_put(("muzzle_hot" if cannon_glow[a] > 0.4 else "muzzle") + side)
	if part_stage[a] > 0:
		_put("cannon_hurt" + side, Vector2.ZERO, part_stage[a])
	if awake and not dead:
		_rim("cannon_rim" + side, rim_color(a).a, part_flash[a])


func _draw_debris() -> void:
	for d in debris:
		var half: Vector2 = d["half"]
		_put("debris", Dot.corner(d["pos"]), fposmod(rad_to_deg(half.angle() + float(d["rot"])) + 5.0, 360.0) - 5.0)


## 감시 후광 (관측자의 상징, 그림만): 머리 뒤에 걸린 거대한 렌즈 고리. 렌즈가 돌며 차례로 밝아지고
## 플레이어 쪽 렌즈가 늘 밝다. 헤일로 사격을 할 렌즈만 금빛으로 달아오른다
func _draw_halo() -> void:
	_put("ring", Vector2.ZERO, 0.0, BODY_TINT)
	var to_p := (look_at - HALO_C).angle()
	for k in LENSES:
		var a := k * TAU / LENSES + t * 0.06
		var g := halo_glow[k]
		var lv := 0
		if g > 0.05 and not dead:
			lv = 4 if g > 0.4 else 3
		elif (not dead or death_t < k * 0.1) and wake_k * LENSES > k:   # 깨어날 때 차례로 켜지고, 죽으면 차례로 꺼진다
			lv = 2 if sin(t * 2.2 - k * 0.8) > 0.75 or absf(angle_difference(a, to_p)) < TAU / LENSES else 1
		_put("lens%d" % lv, Dot.cell(lens_pos(k)), 0.0, Color.WHITE if lv >= 3 else BODY_TINT)


## 등 뒤 배기 연기: 양쪽에서 끊임없이 피어올라 점점 작아진다
func _draw_vents() -> void:
	if dead:
		return
	for s in [-1.0, 1.0]:
		for n in range(6, -1, -1):
			var k := n + fmod(t * 0.9 + (0.5 if s > 0.0 else 0.0), 1.0)
			var r := minf(6.8 + 1.5 * k - maxf(0.0, (k - 3.0) * 3.6), 4.0 + k * 8.0)
			_puff(Vector2(s * (102.0 + k * 1.6) + sin(k * 1.3 - t * 0.7 + s) * 8.0, -664.0 - 16.0 * k), r, k < 4.0)


## 현재 패턴이 우선이며, 끝난 뒤에도 남은 적 탄·흡수하지 않은 고리는 같은 색을 유지한다.
func eye_color() -> Color:
	if atk != null:
		if atk.kind == "sword" and atk.phase in ["rise","set","warn","swing","hold"]: return MeleeWarn.C
		if atk.kind == "rings": return EYE_PURPLE
		if atk.kind in ["snipe","homing","halo"]: return EYE_GOLD
	for attack in lingering:
		if attack.kind == "rings":
			for k in attack.count:
				if not attack.dodged_rings.has(k) and attack._radius(k) <= attack.MAX_R: return EYE_PURPLE
	for attack in lingering:
		if attack.kind in ["homing", "halo"]: return EYE_GOLD
	for i in shots.size():
		if shots.mine[i] == 0: return EYE_GOLD
	return Color.WHITE


## 머리: 플레이어 쪽으로 고개를 내밀고 숨 쉬듯 오르내린다 (칸 단위, 그림만). 눈동자는 두 칸 더 좇는다
func _draw_head() -> void:
	var o := Vector2.ZERO
	var look := Vector2.ZERO
	if not dead and wake_k > 0.5:
		o = Vector2(roundf(clampf(look_at.x / 1200.0, -1.0, 1.0) * 4.0), roundf(sin(t * 1.2) * 1.6))
		look = (look_at - EYES[0].lerp(EYES[1], 0.5)).normalized() * 2.0
		look = look.round()
	_put("head", o, 0.0, BODY_TINT)
	if dead or wake_k < 0.5:   # 숨구멍의 불빛도 갈비 틈과 함께 꺼진다
		_put("head_dark", o, 0.0, BODY_TINT)
	var glow := (0.55 + 0.45 * eye_glow) * (0.08 + 0.92 * wake_k)   # 잠든 동안은 눈이 꺼져 있다
	if dead:
		glow = maxf(0.0, 0.55 - death_t * 0.4)
	var lv := 0 if glow < 0.15 else (1 if glow < 0.4 else (2 if glow < 0.8 else 3))
	var id: String = "eye_" + EYE_ART[eye_color()]
	for x in [-20.0, 19.0]:
		_put(id, o + look + Vector2(x, -710.0), lv)
