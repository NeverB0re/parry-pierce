extends "res://scripts/colossus_base.gd"
## 콜로서스 ① 관측자 (기본 조작 학습, 첫 보스). 헤일로를 진 기사형 거인 (docs/BOSS_observer.md).
## 코어(가슴 금고)는 처음부터 드러나 있다 — 세 가지 기본 동작이 각각 코어를 친다:
##   금빛 탄 패리 → 리버스 드라이브로 되꽂기 · 떠다니는 대검 요격 → 쳐낸 검이 코어에 꽂힘 · 방패 동심원(패리 불가) 완전 동조 → 강한 일격
## 부위는 어깨포 둘뿐 (부목표: 부수면 그쪽 탄이 멎는다). 코어 바깥 12면 장갑이 다 떨어지면 맨 결정 — 직접 한 대면 터진다.
## 페이즈는 1 그대로 (개방 연출 없음): 부위와 코어를 함께 노린다.
## 대표 공격: 어깨포 저격 · 대검 긋기 · 방패 동심원. 필드 탄은 별도 주기로 배치한다.
## 고르기는 한 바퀴씩 (PATTERNS 를 섞어 차례로 다 쓴 뒤 다시 섞는다): 고르게, 그러나 순서는 매번 다르게
## 튜토리얼 보스 (docs/BOSS_observer.md 4.1): 처음엔 잠들어 있다 (패턴 없음, 눈·헤일로가 꺼져 있음) — 플레이어가 둘러보며
## 심장을 자유롭게 때린다. 심장에 WAKE_DMG 가 쌓이면 깨어나 INTRO 순서(저격 → 동심원 → 대검)로 한 번씩 보여 준 뒤 바퀴로 돈다
## 바닥 y=0, 위쪽이 음수. 몸 중심 x=0.

const ObserverArt := preload("res://scripts/observer_art.gd")
const ArmoredCore := preload("res://scripts/armored_core.gd")
const MeleeWarn := preload("res://scripts/melee_warn.gd")
const HaloShot := preload("res://scripts/attacks/halo_shot.gd")
const Greatsword := preload("res://scripts/attacks/greatsword.gd")
const Rings := preload("res://scripts/attacks/rings.gd")
const Homing := preload("res://scripts/attacks/homing.gd")
const Snipe := preload("res://scripts/attacks/snipe.gd")

# ── 구조 ───────────────────────────────────────────────
const HEART_POS := Vector2(0, -1790)        # 동력 코어 중심 (가슴 갑옷에 박힌 하트 컷 보석)
const ARMOR_HP := 240                       # 장갑 체력 (v0.84: 160 → 208 배운 걸 익히고 즐길 시간, v0.88: +10%, v0.96: 클리어 1:45 목표 — 늘 드러난 코어, 초당 2.2쯤). 다 부서져도 피해가 코어로 넘어가지 않는다
const CORE_R := 62.0                        # 금고 안 결정 반지름
# 하트 컷 보석 외곽선 (단위, 직선 12각): 가운데 오목한 위 + 두 둥근 어깨 + 아래 뾰족한 끝
const HEART_SHAPE := [
	Vector2(0.0, -0.55), Vector2(0.38, -0.95), Vector2(0.78, -0.88), Vector2(1.0, -0.5), Vector2(0.95, -0.05), Vector2(0.5, 0.5),
	Vector2(0.0, 1.0), Vector2(-0.5, 0.5), Vector2(-0.95, -0.05), Vector2(-1.0, -0.5), Vector2(-0.78, -0.88), Vector2(-0.38, -0.95)]
const HEART_S := 165.0                      # 보석 크기
const HEART_IN := 0.58                      # 안쪽 심 크기 (바깥 면 = 장갑)
const PLATE_N := 12                         # 바깥 면 수 (외곽선 변마다 하나)
const PLATE_ORDER := [0, 6, 3, 9, 1, 7, 4, 10, 2, 8, 5, 11]   # 깨져 떨어지는 순서 (흩어지게)

const HIPS := [Vector2(-210, -1020), Vector2(210, -1020)]
const FOOT_REST := [Vector2(-230, 0), Vector2(230, 0)]
const LEG_SUBMERGE := 600.0          # 다리 그림을 용암 아래까지 잇는다. 표적·공격 좌표에는 쓰지 않는다.
const SHOULDERS := [Vector2(-470, -2260), Vector2(470, -2260)]
const PAULDRON_SIZE := Vector2(440,220)
const FIST_IDLE := [Vector2(-700, -2020), Vector2(720, -1630)]
const HAND_GUARD := Vector2(760, -1780)
const ELBOW_GUARD := Vector2(650, -1900)
# 떠다니는 대검: 회전축(sword_piv)에서 HILT_GAP 떨어진 날밑부터 칼끝까지가 날 (판정 반폭 BLADE_W)
const SWORD_REST := Vector2(1180, -2050)
const HILT_GAP := 150.0
const HAND_UP := Vector2(800, -1830)         # 손목만 조금 들어 원격 조종한다
const HAND_DOWN := Vector2(770, -1740)       # 긋는 순간에도 어깨 아래의 작은 동작
const BLADE_AT := 70.0               # 그림: 손잡이 끝 ~ 날밑
const BLADE_L := 820.0               # 몸 높이에 맞먹는 대검
const BLADE_W := 58.0
# 방패 (왼손, 휘두르지 않는다): 가운데 수정에서 동심원
const SHIELD_OFF := Vector2(-120, 1020)     # 상단을 짚는 손목에서 수정 중심까지
const SHIELD_HALF := Vector2(390.0, 1000.0)  # 방패 반폭 · 반길이: 몸 옆을 다 가리는 거대한 탑 방패
const MUZZLES := [Vector2(-640, -2600), Vector2(640, -2600)]   # 견갑 위 포대와 함께 올라간 실제 포구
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
const WAKE_FALLBACK := 40.0          # 아무것도 안 해도 이만큼 지나면 깨어난다 (막힘 방지)
const WAKE_TIME := 1.4               # 깨어나는 연출 (눈·헤일로가 켜지고 대검이 떠오른다)

# ── 색 ─────────────────────────────────────────────────
const C_BODY := Color("233b49")
const C_BODY_DARK := Color("172b3a")
const C_RIM := Color("63858a")
const C_CLOAK := Color(0.05, 0.045, 0.07)
const C_BONE := Color(0.78, 0.75, 0.68)
const C_EYE := Color(1.0, 0.78, 0.42)
const C_UNPARRY := Color(0.6, 0.08, 0.36)       # 패리 불가 = 검붉은 보라 (회피 돌진으로만 피한다)
const C_UNPARRY_CORE := Color(1.0, 0.62, 0.86)
const EYE_GOLD := Color("ffe05a")
const EYE_PURPLE := Color("cf94ff")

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
var wake_k := 0.0                    # 깨어난 정도 (그림: 눈·헤일로 밝기, 대검 높이)
var sleep_t := 0.0
var intro: Array[String] = []
var cannon_aim: Array[float] = [0.0,0.0]


func _init() -> void:
	attack_gap = Vector2(0.5, 0.9)               # 멍때릴 틈 없이 (기본 1.0~1.8 은 길었다)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ObserverArt.warm()
	var outline := []                                  # 판정 = 보석 테 바깥
	for q in HEART_SHAPE:
		outline.append(q * HEART_S * 1.1)
	core = ArmoredCore.new(self, HEART_POS, outline, ARMOR_HP, Rect2(), 0, 11)   # 장갑 = 보석 바깥 면 (_draw_core)
	reset()


func reset() -> void:
	super()
	for i in 2: cannon_aim[i]=(MUZZLES[i]-cannon_base(i)).angle()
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
	return SHOULDERS[c] + Vector2(s * 55.0, -250.0)

func pauldron_center(c: int) -> Vector2:
	return SHOULDERS[c]+Vector2(-40.0 if c == 0 else 40.0,-75.0)


## 받침은 고정하고 포신·실제 발사점·조준 외곽만 같은 축으로 회전한다.
func cannon_origin(i: int) -> Vector2:
	return cannon_base(i)+Vector2.from_angle(cannon_aim[i])*cannon_base(i).distance_to(MUZZLES[i])

func cannon_pivot(cannon: int) -> Vector2:
	return cannon_base(cannon)


func aim_cannon(cannon: int, angle: float, weight := 1.0) -> Vector2:
	cannon_aim[cannon] = lerp_angle(cannon_aim[cannon], angle, weight)
	return cannon_origin(cannon)


func aim_homing(target: Vector2, weight: float) -> void:
	for i in 2:
		if part_alive(i): cannon_aim[i]=lerp_angle(cannon_aim[i],(target-cannon_base(i)).angle(),weight)

func homing_launch_dir(i: int) -> Vector2:
	return Vector2.from_angle(cannon_aim[i])

func part_pos(i: int) -> Vector2:
	return cannon_base(i).lerp(MUZZLES[i], 0.55)


## 어깨포 그림 외곽: 수평 포가와 조향 포신을 감싸는 시각적 윤곽. 판정에는 쓰지 않는다.
func part_outline(i: int) -> PackedVector2Array:
	var b := cannon_base(i)
	var mz: Vector2 = cannon_origin(i)
	var d := (mz - b).normalized()
	var n := d.orthogonal()
	return Geometry2D.convex_hull(PackedVector2Array([b+Vector2(-64,-52),b+Vector2(64,-52),b+Vector2(64,44),b+Vector2(-64,44),b+d*30+n*24,b+d*30-n*24,mz+d*20+n*24,mz+d*20-n*24]))


func _rim_part(_i: int) -> bool:
	return true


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


## 잠든 동안은 어깨포 표적 테두리를 그리지 않는다 (처음엔 심장만 노리게)
func _draw_part_marks() -> void:
	if awake:
		super()


## 체력 게이지: 코어 장갑만 (청록 보호 몫 없음)
func gauge_values() -> Vector3:
	return Vector3(core.armor_hp, ARMOR_HP, ARMOR_HP)


func _draw_gauge() -> void:
	if dead or gauge_vis <= 0.0: return
	BossGauge.draw(self,HEART_POS,gauge_radius(),gauge_values(),gauge_lag,gauge_hit,minf(1.0,gauge_vis/GAUGE_FADE),false,true)


func gauge_radius() -> float:
	return HEART_S * 1.36 + 20.0


# ── 무기 ───────────────────────────────────────────────
## 휴면은 수직, 활성 상태는 조금 기울인 준비 자세. 대검의 실제 공격 단계는 기존 궤적을 따른다.
func sword_rest_ang() -> float:
	return PI*0.5 + (-0.13+sin(t*0.9)*0.025+clampf((look_at.x-SWORD_REST.x)/2000.0,-0.02,0.02))*wake_k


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


func shield_center() -> Vector2:
	return fists[0] + SHIELD_OFF


func _sword_busy() -> bool:
	return atk != null and atk.kind == "sword"


# ── 몸 ─────────────────────────────────────────────────
func foot_rect(i: int) -> Rect2:
	var f := feet[i]+Vector2((-35.0 if i == 0 else 35.0)*wake_k,LEG_SUBMERGE)
	return Rect2(f.x - 130.0, f.y - 110.0, 260.0, 110.0)


func knee_of(i: int) -> Vector2:
	var ankle := leg_ankle(i)
	var side := -1.0 if i == 0 else 1.0
	# 길어진 종아리 아래쪽은 용암에 가린다. 휴면은 직립, 활성 상태는 얕게 체중을 옮긴다.
	return HIPS[i].lerp(ankle,0.5)+Vector2(side*(18.0+sin(t*0.8+side)*4.0)*wake_k,0)

func leg_ankle(i: int) -> Vector2:
	return feet[i]+Vector2((-35.0 if i == 0 else 35.0)*wake_k,LEG_SUBMERGE-100.0)


func elbow_of(a: int) -> Vector2:
	return _arm_bent(a)

## 화면 오른쪽의 조종 손은 어깨 아래에 둔다. 미세 움직임도 팔·손에 같은 점을 쓴다.
func hand_pos(a: int) -> Vector2:
	if a == 0: return fists[0]
	var bob := Vector2(sin(t*1.3)*8.0,cos(t*1.1)*10.0)*wake_k if not dead else Vector2.ZERO
	return fists[1]+bob

func hand_angle(a: int) -> float:
	if a == 0: return 0.0
	return clampf((hand_pos(1)-elbow_of(1)).angle(),-0.12,0.35)

func _arm_bent(a: int) -> Vector2:
	if a == 0: return Vector2(-570,-2070)+Vector2(0,sin(t*0.8)*5.0*wake_k)
	return Vector2(610,-1840).lerp(ELBOW_GUARD,wake_k)+(hand_pos(1)-HAND_GUARD)*0.20


# ── 진행 ───────────────────────────────────────────────
## 부서진 어깨포가 떨어져 나간다
func _on_part_broken(i: int) -> void:
	var s := 1.0 if i % 2 == 1 else -1.0
	var base := cannon_base(i)
	var mz: Vector2 = cannon_origin(i)
	debris.append({"pos": (base + mz) * 0.5, "half": (mz - base) * 0.5, "w": 54.0,
		"vel": Vector2(s * 260.0, -380.0), "rot": 0.0, "rotv": s * 3.5, "rest": false})


func _step_effects(dt: float) -> void:
	_step_debris(dt)


func _step_phase(dt: float) -> void:
	var aiming := false
	for attack in active_attacks():
		if attack.kind in ["homing", "snipe"]: aiming = true
	if not aiming:
		for i in 2: cannon_aim[i]=lerp_angle(cannon_aim[i],(MUZZLES[i]-cannon_base(i)).angle(),1.0-exp(-3.0*dt))
	eye_glow = move_toward(eye_glow, 0.0, dt * 2.0)
	shield_glow = move_toward(shield_glow, 0.0, dt * 2.0)
	for k in halo_glow.size():
		halo_glow[k] = move_toward(halo_glow[k], 0.0, dt * 1.5)
	for i in 2:
		cannon_glow[i] = move_toward(cannon_glow[i], 0.0, dt * 2.0)
	if not awake:                                        # 잠들어 있다: 심장에 피해가 쌓이면(또는 오래 지나면) 깨어난다
		sleep_t += dt
		if ARMOR_HP - core.armor_hp >= WAKE_DMG or sleep_t >= WAKE_FALLBACK:
			wake()
	wake_k = move_toward(wake_k, 1.0 if awake else 0.0, dt / WAKE_TIME)
	if not _sword_busy():                                # 쉬는 대검: 제자리에서 천천히 오르내린다 (잠든 동안은 낮게 가라앉아 있다)
		sword_piv = SWORD_REST + Vector2(sin(t * 0.7) * 14.0, sin(t * 1.1) * 26.0 * wake_k + 420.0 * (1.0 - wake_k))
		sword_ang = lerp_angle(sword_ang, sword_rest_ang(), 1.0 - exp(-2.0 * dt))
	var reach: Vector2 = FIST_IDLE[1].lerp(HAND_GUARD,wake_k) # 원격 조종: 손을 조금만 든다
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


func step(dt: float, ppos: Vector2) -> void:
	super(dt, ppos)
	if not dead:
		_step_placement(dt, ppos)


## 심장이 깎일수록 대표 패턴과 기존 탄이 빨라진다.
const FURY_TEMPO := 0.2
const FURY_BOLT := 0.15


func pattern_scale() -> float:
	return super() * (1.0 + FURY_TEMPO * core.frac())


func bolt_mult() -> float:
	return super() * (1.0 + FURY_BOLT * core.frac())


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
		var pivot := cannon_base(cannon)
		var reach := pivot.distance_to(ppos) - pivot.distance_to(MUZZLES[cannon])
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
			out.append([i, cannon_origin(i)])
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
func _draw() -> void:
	_draw_halo()
	_draw_vents()
	_draw_cloak()
	_draw_legs()
	_draw_torso()
	_draw_seams()
	if not sword_embedded(): _draw_core()
	_draw_arms()
	_draw_head()
	_draw_floating_sword()
	if sword_embedded(): _draw_core()
	_draw_part_marks()
	# 체력은 HUD의 하단 중앙 바에서 표시한다.
	_draw_debris()
	_draw_shards()
	for a in active_attacks():
		a.draw()
	shots.draw(self)


func _draw_cloak() -> void:
	var sw := sin(t * 0.9) * 18.0
	# 기존 실밥의 맥동을 새 망토의 실제 끝단에 연결한다.
	ObserverArt.cloak(self,sw,Color(C_EYE,0.22+0.12*sin(t*2.0)))


func _draw_legs() -> void:
	for i in 2:
		var hip: Vector2 = HIPS[i]
		var knee := knee_of(i)
		var ankle := leg_ankle(i)
		ObserverArt.joint(self,knee,144.0)
		ObserverArt.limb(self,"thigh",hip,knee,340.0)
		ObserverArt.limb(self,"shin",knee,ankle,280.0)
		var rect := foot_rect(i)
		ObserverArt.fit(self,"boot",rect.get_center(),rect.size)


func _draw_torso() -> void:
	ObserverArt.torso(self,(-16.0+sin(t*0.8)*8.0)*wake_k)


## 동력 코어: 가슴 갑옷 한가운데 박힌 하트 컷 보석 (직선 면만). 강철 테(베젤)와 고정 발톱이 붙들고,
## 위로 굵은 동력관 둘(대동맥처럼)이 몸속으로 이어져 맥박마다 빛이 흘러 들어간다.
## 보석 바깥 12면이 장갑 — 깎일수록 정해진 순서로 한 장씩 깨져 떨어지고, 그 자리로 안쪽의 붉게 뛰는 심이 드러난다.
## 장갑이 다 떨어지면 심만 남아 깜빡인다 (한 대면 터진다)
func _draw_core() -> void:
	var hc := HEART_POS
	if dead:
		var k := minf(1.0, death_t / 1.2)
		draw_circle(hc, CORE_R + k * 240.0, Color(C_HEART, 0.5 * (1.0 - k)))
		draw_arc(hc, CORE_R + k * 450.0, 0.0, TAU, 48, Color(1, 0.9, 0.7, 1.0 - k), 6.0)
		return
	var f: float = core.frac()
	var beat := pow(maxf(0.0, sin(t * (3.2 + f * 3.0))), 6.0)          # 심장 박동 (짧게 쿵)
	for sd in [-1.0, 1.0]:                                             # 동력관 (대동맥): 보석 위에서 몸속으로
		var a := hc + Vector2(sd * 75.0, -150.0)
		var b := hc + Vector2(sd * 150.0, -330.0)
		var c := hc + Vector2(sd * 330.0, -390.0)
		draw_polyline(PackedVector2Array([a, b, c]), C_BODY_DARK, 58.0)
		draw_polyline(PackedVector2Array([a, b, c]), C_BODY, 38.0)
		draw_polyline(PackedVector2Array([a + Vector2(-8, 0), b + Vector2(-8, 0), c + Vector2(0, -10)]), Color(C_RIM, 0.35), 3.0)
		var u := fmod(t * (0.9 + f), 1.0)                              # 흘러가는 빛
		var p := a.lerp(b, u * 2.0) if u < 0.5 else b.lerp(c, u * 2.0 - 1.0)
		draw_circle(p, 12.0, Color(C_HEART, 0.5 + 0.4 * beat))
	ObserverArt.fit(self,"bezel",hc,Vector2.ONE*460.0)
	if core.broken:                                                    # 껍질이 다 깨짐: 한 대면 터지는 심만
		_draw_exposed_core(hc, CORE_R, C_HEART)
		ObserverArt.fit(self,"heart_inner",hc,Vector2.ONE*(CORE_R*2.4),0.0,Color(1,1,1,0.8+0.2*beat))
	else:
		ObserverArt.fixed(self,"heart_inner",Rect2(hc-Vector2.ONE*192.0,Vector2.ONE*384.0),Color.WHITE.darkened(0.15-0.15*beat).lerp(Color.WHITE,core.flash*0.5))
		_soft_glow(hc, 260.0 + 60.0 * beat, C_HEART, 0.12 + 0.12 * beat)
	var left := plates_left()
	for n in range(PLATE_N - left, PLATE_N):                           # 남은 바깥 면 (장갑): 어두운 붉은 결정 + 빛 받는 모서리
		var k: int = PLATE_ORDER[n]
		ObserverArt.fixed(self,"heart_facet_%02d" % k,Rect2(hc-Vector2.ONE*192.0,Vector2.ONE*384.0),Color.WHITE.lerp(Color(1.3,1.3,1.3),core.flash*0.3))
	var smoke := int(f * 6.0)                                          # 연기: 손상이 클수록 많이
	for k in smoke:
		var life := fmod(t * 0.5 + k * 0.17, 1.0)
		var sp := hc + Vector2(sin(k * 2.3 + t * 0.8) * 120.0, -140.0 - life * 190.0)
		CombatArt.stamp(self, "smoke", sp, Vector2.ONE * (28.0 + life * 60.0), Color(1, 1, 1, 0.35 * (1.0 - life)))
	var heart_rim: float = core.flash               # 맞은 순간 잠깐 하트 테두리가 붉게
	if focus_glow > 0.0:                           # 방향 지정·차지 중: 노릴 수 있는 심장이 빛나고 하트 테두리가 붉게
		var in_reach := hc.distance_to(focus_from) <= focus_reach + 200.0
		_soft_glow(hc, 330.0, C_HEART, focus_glow * (0.35 if in_reach else 0.12))
		heart_rim = maxf(heart_rim, focus_glow * (1.0 if in_reach else 0.35) * (0.75 + 0.25 * sin(t * 6.0)))
	rim_poly(_heart(1.3), Color(C_TARGET, minf(1.0, heart_rim)), 5.0)


## 하트 컷 외곽선 (직선 12각, HEART_POS 기준 k 배, off 만큼 옮김)
func _heart(k: float, off := Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in HEART_SHAPE:
		out.append(HEART_POS + off + q * HEART_S * k)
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
		shards.append({"pos": c, "vel": out * randf_range(300.0, 480.0) + Vector2(0, -300), "rot": 0.0, "rotv": randf_range(-4.0, 4.0), "pts": pts, "col": Color(0.5, 0.1, 0.12)})
	return broke


func _draw_arms() -> void:
	for a in 2:
		var sh: Vector2 = SHOULDERS[a]
		var el := elbow_of(a)
		var wrist := hand_pos(a)
		ObserverArt.joint(self,el,126.0)
		ObserverArt.limb(self,"upper_arm",sh,el,264.0)
		ObserverArt.limb(self,"forearm",el,wrist,232.0)
		ObserverArt.fit(self,"pauldron",pauldron_center(a),PAULDRON_SIZE)
		_draw_cannon(a)
	_draw_shield()
	# 방패와 어깨 뒤에 손가락이 숨지 않게 손은 마지막에 그린다.
	for a in 2: ObserverArt.hand(self,hand_pos(a),a == 0,hand_angle(a))
	if awake and not dead:
		var palm := hand_pos(1)+Vector2(230,-35).rotated(hand_angle(1))
		var glow := 0.65+0.15*sin(t*5.0)
		draw_circle(palm,45.0,Color(C_EYE,0.15*glow))
		draw_arc(palm,24.0,0.0,TAU,16,Color(C_EYE,0.75*glow),4.0)


## 떠다니는 대검: 오른손에서 손잡이로 옅은 빛 줄기(조종). 긋기를 예고·긋는 동안 날이 진홍으로 달아오른다
func _draw_floating_sword() -> void:
	var d := Vector2.from_angle(sword_ang)
	var hot := 0.0
	if atk != null and atk.kind == "sword":
		match atk.phase:
			"warn":
				hot = 0.5 + 0.5 * sin(t * 18.0)
			"swing":
				hot = 1.0
			"set":
				hot = 0.35
	if not dead:
		var grip := sword_piv + d * (HILT_GAP - BLADE_AT - 60.0)
		var flick := 0.6 + 0.4 * sin(t * 7.0)
		draw_line(hand_pos(1)+Vector2(230,-35).rotated(hand_angle(1)), grip, Color(C_EYE, 0.07 * flick * wake_k), 26.0)
		draw_line(hand_pos(1)+Vector2(230,-35).rotated(hand_angle(1)), grip, Color(C_EYE, 0.25 * flick * wake_k), 3.0)
	_draw_sword(sword_piv + d * (HILT_GAP - BLADE_AT), d, hot)


static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	out.append(pts[0])
	return out


## 대검: 손잡이 + 날밑 + 곧은 날(끝만 깎은 직선) + 가운데 홈. 그을 때 날 테두리가 진홍으로 달아오른다. f = 손잡이(날밑에서 BLADE_AT 뒤)
func _draw_sword(f: Vector2, d: Vector2, hot: float) -> void:
	var n := d.orthogonal()
	var g := f+d*BLADE_AT
	var tip := g+d*BLADE_L
	var blade := PackedVector2Array([g+n*BLADE_W,tip-d*120.0+n*BLADE_W*0.85,tip,tip-d*120.0-n*BLADE_W*0.85,g-n*BLADE_W])
	if hot > 0.0: draw_polyline(_closed(blade),Color(MeleeWarn.C,0.25*hot),22.0)
	var visible_length := 1088.0
	if sword_embedded(): visible_length = (HEART_POS.y-95.0-(g.y-d.y*ObserverArt.SWORD_GUARD_OFFSET))/d.y
	ObserverArt.sword(self,g,d,Color.WHITE.lerp(MeleeWarn.C,0.25*hot),visible_length)
	if hot > 0.0: draw_polyline(_closed(blade),Color(MeleeWarn.C,0.5+0.5*hot),5.0)

## 낙하 후 박힌 칼끝과 빠져나오는 첫 구간만 코어 뒤에 가린다.
func sword_embedded() -> bool:
	if atk == null or atk.kind != "sword" or atk.phase not in ["fling","stuck","return"]: return false
	var d := Vector2.from_angle(sword_ang)
	return d.y > 0.95 and absf(sword_tip().x-HEART_POS.x) < 95.0 and sword_tip().y > HEART_POS.y-95.0


## 탑 방패 (왼손): 모서리를 깎은 직사각 판 + 안쪽 판 + 가로 띠 + 가운데 수정(동심원 발사점).
## 동심원을 모을 때(shield_glow) 수정과 테두리가 보라로 차오른다
func _draw_shield() -> void:
	var ax := Vector2.DOWN  # 바닥을 짚는 방패는 기울이거나 흔들지 않는다
	var nx := ax.orthogonal()
	var c := shield_center()
	var hl := SHIELD_HALF.y
	var hw := SHIELD_HALF.x
	var ch := 110.0
	var outer := PackedVector2Array([
		c + ax * hl + nx * (hw - ch), c + ax * (hl - ch) + nx * hw, c - ax * (hl - ch) + nx * hw, c - ax * hl + nx * (hw - ch),
		c - ax * hl - nx * (hw - ch), c - ax * (hl - ch) - nx * hw, c + ax * (hl - ch) - nx * hw, c + ax * hl - nx * (hw - ch)])
	ObserverArt.fit(self,"shield",c,SHIELD_HALF*2.0,ax.angle()-PI*0.5)
	var cr := PackedVector2Array([c + ax * 190.0, c + nx * 125.0, c - ax * 190.0, c - nx * 125.0])   # 가운데 수정
	var g := shield_glow
	if g > 0.0:                                                        # 모으는 중: 보라 빛이 수정으로 빨려 들고 테두리가 차오른다
		draw_circle(c, 220.0 + 260.0 * g, Color(C_UNPARRY, 0.18 * g))
		draw_polyline(_closed(outer), Color(C_UNPARRY_CORE, 0.6 * g), 6.0)
		for k in 6:
			var a := k * TAU / 6.0 + t * 0.5
			var u := fmod(t * 1.6 + k * 0.17, 1.0)
			draw_line(c + Vector2.from_angle(a) * lerpf(560.0, 170.0, u), c + Vector2.from_angle(a) * lerpf(500.0, 120.0, u), Color(C_UNPARRY_CORE, g * u), 4.0)
	var eg := eye_glow                                                 # 탄막을 쏠 때 (어깨포가 다 부서진 뒤): 금빛으로 달아오른다
	if eg > 0.0:
		draw_circle(c, 160.0 + 140.0 * eg, Color(C_EYE, 0.2 * eg))
	draw_colored_polygon(cr, C_UNPARRY.darkened(0.4).lerp(C_UNPARRY, g).lerp(C_EYE, eg))
	draw_colored_polygon(PackedVector2Array([c + ax * 90.0, c + nx * 56.0, c - ax * 90.0, c - nx * 56.0]), Color(C_UNPARRY_CORE, 0.35 + 0.15 * sin(t * 1.6) + 0.5 * g))
	draw_polyline(_closed(cr), Color(C_BONE, 0.6), 3.0)


## 어깨포: 각진 포좌 상자 + 곧은 포신 + 포구 제퇴기 (직선). 부서지면 포좌만 남고 그을린다
func _draw_cannon(a: int) -> void:
	var b := cannon_base(a)
	var mz: Vector2 = cannon_origin(a)
	var d := (mz-b).normalized()
	# 어깨 장갑과 별개인 고정 받침. 포구만 회전하고 표적 판정 중심은 유지한다.
	ObserverArt.fit(self,"pedestal",b+Vector2(0,60),Vector2(160,32))
	if part_alive(a):
		ObserverArt.cannon(self,"cannon_damaged" if part_hp[a]*2 <= PART_HP else "cannon",b,mz)
		if awake and not dead: rim_poly(part_outline(a),rim_color(a),5.0)
		var g := cannon_glow[a]
		var on := 0.1+0.9*wake_k
		draw_circle(mz,18.0+22.0*g,Color(C_EYE,(0.12+0.5*g)*on))
		draw_circle(mz,8.0+6.0*g,Color(C_EYE,(0.55+0.45*g)*on))
	else:
		ObserverArt.cannon(self,"cannon_broken",b,mz)
		_draw_stump(b+d*40.0,d,30.0)


## 부서진 단면: 들쭉날쭉한 끝 + 꺼져가는 불씨
func _draw_stump(p: Vector2, dir: Vector2, r: float) -> void:
	var o := dir.orthogonal()
	var pts := PackedVector2Array([p + o * r, p + dir * r * 0.5 + o * r * 0.5, p + dir * r * 0.2, p + dir * r * 0.7 - o * r * 0.3, p - o * r])
	draw_colored_polygon(pts, C_BODY_DARK)
	draw_circle(p + dir * r * 0.2, r * 0.35, Color(C_HEART, 0.25 + 0.15 * sin(t * 4.0)))


func _draw_debris() -> void:
	for d in debris:
		var p: Vector2 = d["pos"]
		var half: Vector2 = d["half"]
		draw_set_transform(p, float(d["rot"]))
		var hn := half.orthogonal().normalized() * float(d["w"]) * 0.5
		draw_colored_polygon(PackedVector2Array([-half + hn, half + hn, half - hn, -half - hn]), C_BODY_DARK)
		draw_polyline(PackedVector2Array([-half + hn, half + hn, half - hn, -half - hn, -half + hn]), Color(C_RIM, 0.4), 3.0)
		draw_circle(-half, float(d["w"]) * 0.35, Color(C_HEART, 0.2))
	draw_set_transform(Vector2.ZERO, 0.0)


## 감시 후광 (관측자의 상징, 그림만): 머리 뒤에 걸린 거대한 렌즈 고리. 렌즈들이 차례로 깜빡이며 돌고,
## 플레이어 쪽 렌즈가 가장 밝게 빛나 늘 지켜보는 느낌. 뒤로 옅은 호박빛 후광과 가는 주사선
func _draw_halo() -> void:
	var c := HALO_C
	var dim := 1.0 if not dead else maxf(0.0, 1.0 - death_t * 0.6)
	_soft_glow(c, 1450.0, C_EYE, 0.12 * dim)
	var r := HALO_R
	draw_arc(c, r, 0.0, TAU, 96, C_BODY_DARK, 46.0)                    # 고리 몸통
	draw_arc(c, r + 23.0, 0.0, TAU, 96, Color(C_RIM, 0.35), 3.0)
	draw_arc(c, r - 23.0, 0.0, TAU, 96, Color(C_RIM, 0.2), 2.0)
	for k in LENSES:
		var angle := (k+0.5)*TAU/LENSES+t*0.06
		ObserverArt.fit(self,"halo_segment",c+Vector2.from_angle(angle)*r,Vector2(2*r*sin(PI/LENSES)+12,70),angle+PI*0.5)
	for k in 6:                                                         # 고리를 받치는 지지대 (몸 뒤로 사라진다)
		var a := k * TAU / 6.0 + PI / 6.0
		draw_line(c + Vector2.from_angle(a) * 380.0, c + Vector2.from_angle(a) * (r - 20.0), Color(C_BODY_DARK, 0.9), 22.0)
	var to_p := (look_at - c).angle()
	for k in LENSES:                                                    # 렌즈 16개: 천천히 돌며 차례로 깜빡, 플레이어 쪽이 가장 밝다
		var a := k * TAU / LENSES + t * 0.06
		var p := lens_pos(k)
		var seq := 0.5 + 0.5 * sin(t * 2.2 - k * 0.8)
		var watch := maxf(0.0, cos(angle_difference(a, to_p))) ** 6
		var g := (0.25 + 0.45 * seq + 0.6 * watch) * dim * (0.12 + 0.88 * wake_k)   # 잠든 동안은 렌즈도 어둡다
		ObserverArt.fit(self,"lens",p,Vector2.ONE*68.0,a)
		draw_circle(p, 14.0 + 8.0 * watch, Color(C_EYE, minf(1.0, g)))
		if watch > 0.3:
			draw_circle(p, 48.0 + 30.0 * watch, Color(C_EYE, 0.12 * watch * dim))
		var hg: float = halo_glow[k] if k < halo_glow.size() else 0.0
		if hg > 0.0:                                                    # 헤일로 사격: 쏠 렌즈가 금빛으로 커지며 달아오른다
			draw_circle(p, 50.0 + 70.0 * hg, Color(C_EYE, 0.25 * hg))
			draw_circle(p, 16.0 + 20.0 * hg, Color(1.0, 0.92, 0.7, 0.6 + 0.4 * hg))
	var sweep := fmod(t * 0.25, 1.0) * TAU                              # 주사선: 고리 안을 천천히 훑는다
	draw_line(c, c + Vector2.from_angle(sweep) * r, Color(C_EYE, 0.06 * dim), 10.0)


## 몸통의 작은 호박빛 맥동과 같은 금속 재질의 반사광. 푸른 외곽 발광과 구분한다.
func _draw_seams() -> void:
	var pulse := 0.5 + 0.5 * sin(t * 1.8)
	var lit := 1.0 if not dead else 0.2
	for k in 4:                                                         # 갈비뼈 판 (가슴 문 양옆)
		var y := -2180.0 + k * 150.0
		for s in [-1.0, 1.0]:
			var a := Vector2(s * 190.0, y)
			var b := Vector2(s * (430.0 - k * 22.0), y + 70.0)
			# 정적인 패널 선은 새 흉갑에 포함되어 있다. 기존 맥동광만 겹친다.
			draw_line(a + Vector2(0, 9), b + Vector2(0, 9), Color(C_EYE, (0.07 + 0.09 * pulse) * lit), 2.0)
	for s in [-1.0, 1.0]:                                               # 옆구리 호박빛 이음매
		draw_polyline(PackedVector2Array([Vector2(s * 470, -2330), Vector2(s * 455, -2000), Vector2(s * 390, -1700), Vector2(s * 300, -1320)]),
			Color(C_EYE, (0.04 + 0.06 * pulse) * lit), 3.0)
	draw_polyline(PackedVector2Array([Vector2(-500, -2250), Vector2(-400, -1700), Vector2(-310, -1300)]), Color(0.39,0.46,0.45,0.09), 3.0)
	for i in 2:
		var hip: Vector2 = HIPS[i]
		var knee := knee_of(i)
		draw_line(hip + Vector2(-80, 0), knee + Vector2(-70, 0), Color(0.39,0.46,0.45,0.07), 2.5)


## 어깨 배기구에서 주기적으로 증기가 뿜어져 오른다 (대기 모션)
func _draw_vents() -> void:
	if dead:
		return
	for s in [-1.0, 1.0]:
		var o := Vector2(s * 330.0, -2370.0)
		for k in 5:
			var life := fmod(t * 0.45 + k * 0.2 + (0.5 if s > 0.0 else 0.0), 1.0)
			var p := o + Vector2(s * (20.0 + life * 70.0) + sin(t * 2.0 + k) * 12.0, -life * 260.0)
			CombatArt.stamp(self, "smoke", p, Vector2.ONE * (36.0 + life * 92.0), Color(1, 1, 1, 0.22 * (1.0 - life)))


## 머리·시선은 같은 변환을 쓴다. 고개가 기울어도 두 눈이 같은 플레이어를 바라본다.
func head_pose() -> Transform2D:
	var tilt := 0.0
	if not dead:
		tilt = clampf((look_at.x - 0.0) / 1200.0, -1.0, 1.0) * 0.07 + sin(t * 0.6) * 0.02
	var neck := Vector2(0, -2380)
	return Transform2D(tilt,neck+Vector2(0,sin(t*1.2)*4.0))*Transform2D(0.0,-neck)

func eyes_offset() -> Vector2:
	var local_target := head_pose().affine_inverse()*look_at
	var direction := local_target-EYES[0].lerp(EYES[1],0.5)
	return Vector2(clampf(direction.x/900.0,-1,1)*26.0,clampf(direction.y/850.0,-1,1)*15.0)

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

func _draw_head() -> void:
	draw_set_transform_matrix(head_pose())
	ObserverArt.fixed(self,"head",Rect2(-640,-3160,1280,896))
	var glow := (0.92+0.08*eye_glow)*lerpf(0.025,1.0,wake_k)
	if dead:
		glow = maxf(0.0,0.9-death_t*0.6)
	var tint := eye_color()
	var offset := eyes_offset()
	for e in EYES:
		var center: Vector2 = e+offset
		draw_circle(center,42.0+eye_glow*12.0,Color(tint,0.035*glow))
		draw_circle(center,30.0+eye_glow*6.0,Color(tint,0.065*glow))
		draw_circle(center,16.0+eye_glow*3.0,Color(tint,glow))
		draw_circle(center+Vector2(-3,-3),5.0,Color(tint.lightened(0.65),glow))
	draw_set_transform(Vector2.ZERO)
