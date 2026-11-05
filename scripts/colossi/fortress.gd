extends "res://scripts/colossus_base.gd"
## 콜로서스 ② 탄막 요새 (패리 중심형). 포신으로 뒤덮인 계단식 포격 성채 — 무한궤도 위에 층층이 쌓인 포대가 화면 위 끝 너머까지 솟는다.
## v0.151: 등록 부품을 기존 상태·판정·발사점에 연결한다. 옛 기획의 긴 포신이나 새 공격은 추가하지 않는다.
## 핵심: 잔탄(작은 탄)은 피하거나 패리로 흡수, 주탄(큰 탄·유도탄)을 패리해 리버스 드라이브로 꽂는다.
## 페이즈: 1) 포격전 — 주 목표는 몸통 가운데(2층)의 코어 포대. 포방패가 닫혀 있으면 피해가 크게 준다. 쏠 차례에 포방패가 열리면
##            장갑에 싸인 에너지 코어가 드러나 힘을 모았다가 대구경 포탄을 만들어 쏜다 — 받아친 탄으로 때리면 코어 장갑이 떨어져 나간다 (체력제 BIG_HP).
##            보조 시스템(양옆 작은 포탑 둘·유도탄 포드 둘)은 몸 바깥쪽 가장자리에 작게 붙어 있다 — 부수면 그쪽에서 탄이 안 나올 뿐, 차례는 다른 발사점이 잇는다
##         2) 대구경 포가 부서지고 그 뒤에서 동력 코어가 드러난다
##         3) 코어 — 장갑 없이 드러나 있다 (한 대면 터진다). 반응로 폭주로 마지막 저항
## 플레이어는 경기장 가운데 위쪽에 머물며 보조 시스템과 닫힌 코어 포대를 때리다가, 대구경 포탄이 나오면 받아친다 (v0.74)
## 공격: 나선 탄막 · 부채 탄막(가운데 주탄) · 유도탄 · 프레스(근접, 회피 불가, 드물게) · 동심원 파동(패리 불가, 드물게)
##       · 반응로 폭주(코어 페이즈 전용). 코어 페이즈에선 기존 탄막도 강해진다(hard).
## 탄막형이라 화면이 비지 않게: 쉬는 시간이 짧고, 유도탄은 다른 공격과 겹쳐 쏘며(보조 공격),
## 동심원 파동·올라가는 프레스는 판정을 남긴 채 다음 공격에 자리를 내준다. 같은 탄막을 연달아 쓰지 않는다.
## 회전형(spiral)은 반대로 다른 패턴이 쉴 때만 혼자 쓰고, 부채꼴 안에서만 뿌려 반대쪽이 비어 있다.
## 바닥 y=0, 위쪽이 음수. 몸 중심 x=0.

const Layout := preload("res://scripts/fortress_layout.gd")
const FortressArt := preload("res://scripts/fortress_art.gd")
const ArmoredCore := preload("res://scripts/armored_core.gd")
const Spiral := preload("res://scripts/attacks/spiral.gd")
const Fan := preload("res://scripts/attacks/fan.gd")
const Homing := preload("res://scripts/attacks/homing.gd")
const Press := preload("res://scripts/attacks/press.gd")
const Rings := preload("res://scripts/attacks/rings.gd")
const Overload := preload("res://scripts/attacks/overload.gd")
const BigGun := preload("res://scripts/attacks/big_gun.gd")

# ── 구조 ───────────────────────────────────────────────
const REACTOR_POS := Layout.REACTOR_POS
const ARMOR_HP := 250                       # = BIG_HP: 코어 포대의 체력이 곧 코어 장갑 (깎일수록 장갑판이 떨어져 나간다)
const CORE_R := Layout.CORE_R
# 반응로 외곽선 (REACTOR_POS 기준): 모서리를 깎은 팔각형 + 위아래 냉각 돌기
const REACTOR_OUTLINE := [
	Vector2(-60, -160), Vector2(60, -160), Vector2(150, -100), Vector2(175, 0), Vector2(150, 100),
	Vector2(60, 160), Vector2(-60, 160), Vector2(-150, 100), Vector2(-175, 0), Vector2(-150, -100),
]
const BATTERIES := Layout.BATTERIES
const BARREL_TIPS := Layout.BARREL_TIPS
const BARREL_LEN := Layout.BARREL_LEN
const SILOS := Layout.SILOS
const SPIRE_TOP := Layout.SPIRE_TOP
const BG_GUNS := Layout.BG_GUNS
const GUN_PORT := Vector2(0, -1310)                                 # 닫힌 코어 포대 아래 작은 포문 (닫혀 있어도 간단한 탄막)
const VENTS := [Vector2(-340, -1550), Vector2(340, -1550)]          # 코어 페이즈 유도탄 배기구 (코어 양옆)

# ── 외부 시스템 ────────────────────────────────────────
const PART_HP := 30
const PART_R := [46.0, 46.0, 50.0, 50.0, 190.0]
const BIG := 4                       # 대구경 포대 (외부 시스템 4): 체력제. 포방패가 닫힌 동안은 피해가 크게 줄고, 드러났을 때는 그대로 들어간다
const BIG_HP := 250                  # 주 공략 대상이라 튼튼하게 (v0.96: 클리어 1:55 목표 — 피해는 포가 열린 동안 절반만 들어가므로 수치가 낮아 보여도 시간은 길다) (리버스 드라이브 8 / PERFECT 16, 반사탄은 0.5~3)
const BIG_CLOSED_K := 0.15           # 포방패 너머로 들어가는 피해 비율
const BIG_OPEN_K := 0.5              # 열려 있어도 보통 일격은 절반만 (다른 탄으로 리버스 드라이브를 우겨넣어 금방 깨지지 않게)
const SHELL_RETURN_DMG := 20         # 반격 코어(관측자 보상)로 되돌린 주포 탄이 열린 코어에 꽂히면 — 특수 기믹
const BIG_EVERY := 5                 # 공격 이만큼마다 대구경 포 (단독 패턴, 너무 자주 열리면 금방 끝난다)
const GUN_HOLD := 1.5                # 대구경 포 차례에 필드가 비길 기다리는 최대 시간 (남은 탄·자리를 내준 공격)
const SHELL_OUT := 200.0             # 포탄이 만들어지는 자리 (코어 앞, 플레이어 쪽으로)
const SEGS := 8                      # 코어 장갑 조각 수 (조리개처럼 둘러싼 사다리꼴, 체력이 깎일수록 하나씩 떨어진다)
const SEG_ORDER := Layout.SEG_ORDER
const SEG_IN := 56.0
const SEG_OUT := 150.0
const SEG_GAP := 0.05
const OPEN_TIME := 1.6

# ── 공격 고르기 ────────────────────────────────────────
const FURY_PART := 0.04              # 부위 하나 부술 때마다 패턴 속도 +4% (탄 속도는 base 의 bolt_speedup)
const FURY_CORE := 0.15              # 코어가 깎일수록 패턴 속도 최대 +15% (v0.124: 모든 보스가 진행할수록 패턴·탄 둘 다 빨라지게)
const GAP := Vector2(0.2, 0.45)      # 공격 사이 쉬는 시간 (짧게: 한 번에 적게 쏘는 대신 끊기지 않게)
const GAP_CORE := Vector2(0.2, 0.45) # 코어 페이즈는 더 몰아친다
const GAP_SPIRAL := Vector2(0.5, 0.8) # 회전형 탄막 뒤: 남은 탄이 지나갈 시간을 준다 (겹치지 않게)
const CALM_SHOTS := 8                # 회전형 탄막은 필드의 탄이 이 이하이고 겹쳐 도는 공격이 없을 때만
const SPECIAL_EVERY := 5             # 특수기(프레스·동심원)는 이만큼 공격한 뒤에야 다시 (드물게, 연달아 쓰지 않음)

# ── 색 ─────────────────────────────────────────────────
const C_HULL := Color(0.085, 0.085, 0.095)
const C_HULL_DARK := Color(0.05, 0.05, 0.06)
const C_RIM := Color(0.5, 0.48, 0.44)
const C_RUST := Color(0.36, 0.2, 0.12)
const C_TREAD := Color(0.06, 0.06, 0.065)
const C_GLOW := Color(1.0, 0.78, 0.42)

var glow: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   # 발사 전 달아오름: 부위 0~3, 4 회전 포탑, 5 박격포, 6 반응로(보라), 7·8 배경 포탑, 9 포문
var gun_open := 0.0                  # 포방패가 열리고 포가 나온 정도 (0~1)
var gun_aim := PI * 0.5              # 포탄을 쏠 방향 (아래 = PI/2)
var gun_heat := 0.0                  # 쏘기 직전 포구가 달아오름
var gun_recoil := 0.0
var gun_exposed := false             # 포가 드러나 있다 = 제대로 피해가 들어간다
var gun_shake := 0.0                 # 맞고 휘청임
var since_gun := 0
var battery_aim: Array[float] = [0.0, 0.0]   # 보조 포탑 포신 방향 (플레이어를 천천히 따라간다)
var rear_aim: Array[float] = [-PI*0.75,-PI*0.25]
var spire_aim := PI*0.5
var port_aim := PI*0.5
var gun_hold := 0.0
var debris: Array[Dictionary] = []
var last := ""                       # 직전에 고른 주 공격 (같은 탄막 반복 방지)
var since_special := 0


func _init() -> void:
	open_time = OPEN_TIME
	attack_gap = GAP
	core_assist_r = 220.0


func _ready() -> void:
	FortressArt.warm()
	core = ArmoredCore.new(self, REACTOR_POS, REACTOR_OUTLINE, ARMOR_HP, Rect2(), 0, 23)   # 불규칙 장갑판 없음 (장갑 = 코어 포대의 조각 SEGS)
	reset()


func reset() -> void:
	super()
	rear_aim.assign([-PI*0.75,-PI*0.25])
	spire_aim=PI*0.5
	port_aim=PI*0.5
	debris.clear()
	last = ""
	since_special = 0
	for i in glow.size():
		glow[i] = 0.0
	gun_open = 0.0
	gun_aim = PI * 0.5
	gun_heat = 0.0
	gun_recoil = 0.0
	gun_exposed = false
	gun_shake = 0.0
	since_gun = 0
	gun_hold = 0.0
	for i in 2:
		battery_aim[i] = (BARREL_TIPS[i] - BATTERIES[i]).angle()


# ── 외부 시스템 ────────────────────────────────────────
func part_count() -> int:
	return 5


func part_max_hp(i: int) -> int:
	return BIG_HP if i == BIG else PART_HP


func part_radius(i: int) -> float:
	return PART_R[i]


## 보조 포탑 포구: 포신이 플레이어 쪽을 겨눈다
func battery_tip(i: int) -> Vector2:
	return BATTERIES[i] + Vector2.from_angle(battery_aim[i]) * BARREL_LEN


func part_pos(i: int) -> Vector2:
	if i == BIG:
		return gun_center()
	return BATTERIES[i] if i < 2 else SILOS[i - 2]


## 그림과 탄이 같은 회전축/각도/길이를 사용한다.
func cannon_pivot(cannon: int) -> Vector2:
	if cannon in [0,1]: return BATTERIES[cannon]
	if cannon in [-5,-6]: return Layout.REAR_PIVOTS[-5-cannon]
	return SPIRE_TOP if cannon==-1 else GUN_PORT
func cannon_angle(cannon: int) -> float:
	if cannon in [0,1]: return battery_aim[cannon]
	if cannon in [-5,-6]: return rear_aim[-5-cannon]
	return spire_aim if cannon==-1 else port_aim
func cannon_length(cannon: int) -> float:
	if cannon in [0,1]: return BARREL_LEN
	if cannon in [-5,-6]: return Layout.REAR_BARREL_LEN
	return Layout.SPIRE_BARREL_LEN if cannon==-1 else Layout.PORT_BARREL_LEN
func cannon_origin(cannon: int) -> Vector2:
	return cannon_pivot(cannon)+Vector2.from_angle(cannon_angle(cannon))*cannon_length(cannon)
func aim_cannon(cannon: int, angle: float, weight := 1.0) -> Vector2:
	if not cannon in [0,1,-1,-5,-6,-7]: return part_pos(cannon) if cannon in [2,3] else REACTOR_POS
	var value := lerp_angle(cannon_angle(cannon),angle,clampf(weight,0,1))
	if cannon in [0,1]: battery_aim[cannon]=value
	elif cannon in [-5,-6]: rear_aim[-5-cannon]=value
	elif cannon==-1: spire_aim=value
	else: port_aim=value
	return cannon_origin(cannon)
func _aim_driven(cannon: int) -> bool:
	for attack in active_attacks():
		if attack.kind in ["fan","spiral"] and attack.cannon==cannon: return true
		if attack.kind=="homing" and cannon in [-5,-6] and not part_alive(2) and not part_alive(3): return true
	return false


## 대구경 포대 중심 (포방패 가운데)과 포구 끝
func gun_center() -> Vector2:
	return CASEMATE.get_center()


func gun_muzzle() -> Vector2:
	return gun_center() + Vector2.from_angle(gun_aim) * SHELL_OUT


## 대구경 포대: 포방패가 닫혀 있으면 피해가 크게 준다 (둔탁하게 튕긴다). 드러났을 때 맞으면 한 번에 1/3 + 휘청이며 들어간다
func damage_part(i: int, dmg: int) -> bool:
	if i != BIG:
		return super(i, dmg)
	if not part_alive(i):
		return false
	if gun_exposed:
		if dmg >= 4:                                    # 큰 일격(리버스 드라이브 등)이면 휘청이며 들어간다. 반사탄 같은 작은 피해는 피해만
			_stagger_gun()
		return _hit_core_armor(maxi(1, int(round(dmg * BIG_OPEN_K))) if dmg > 0 else 0)
	part_flash[i] = 0.4
	return _hit_core_armor(int(floor(dmg * BIG_CLOSED_K)))


## 딜 가능: 대구경 포가 열려 있을 때 (포가 부서진 뒤에는 맨 코어)
func core_damageable() -> bool:
	return gun_exposed or phase >= 2


func _stagger_gun() -> void:
	gun_shake = 1.0
	for m in active_attacks():
		if m.kind == "big_gun":
			m.hit()


## 반격 코어로 되돌린 주포 탄이 열린 코어에 꽂혔다: 피해 SHELL_RETURN_DMG (특수 기믹). 그 밖은 보통 규칙
func damage(hit: Dictionary, dmg: int) -> bool:
	if hit.get("shell", false) and hit.get("kind", "") == "part" and int(hit.get("idx", -1)) == BIG and gun_exposed and part_alive(BIG):
		flinch()
		_stagger_gun()
		emit(Ev.STOMP, gun_center())
		_hit_core_armor(SHELL_RETURN_DMG)
		return false
	return super(hit, dmg)


## 코어 포대 체력 = 코어 장갑: 깎인 만큼 장갑 조각(SEGS 장)이 하나씩 떨어져 나간다 (조각이 튀고 흔들림)
func _hit_core_armor(d: int) -> bool:
	var before := segs_left()
	var broke := super.damage_part(BIG, d)
	core.armor_hp = maxi(0, part_hp[BIG])
	if d > 0:
		core.flash = 1.0
	var after := segs_left()
	for n in range(after, before):                      # 떨어져 나간 조각: 그 모양 그대로 튀어 나간다
		var k: int = SEG_ORDER[n]
		var a := k * TAU / SEGS
		var poly := _seg_poly(a)
		var cen := Vector2.ZERO
		for q in poly:
			cen += q
		cen /= poly.size()
		var pts := PackedVector2Array()
		for q in poly:
			pts.append(q - cen)
		shards.append({"pos": gun_center() + cen, "vel": Vector2.from_angle(a) * randf_range(420.0, 650.0) + Vector2(0, -320), "rot": 0.0, "rotv": randf_range(-5.0, 5.0), "pts": pts, "art": k, "center": cen})
		emit(Ev.CORE_STAGE, gun_center() + cen, {"stage": SEGS - n, "fell": 1})
	return broke


## 코어 포대의 손상은 장갑 조각(SEGS)이 보여 주므로, 공통 손상 단계(튀는 파편·끊긴 테두리·균열)는 쓰지 않는다
func _part_stage_of(i: int) -> int:
	return 0 if i == BIG else super(i)


## 남은 장갑 조각 수 (체력 비례)
func segs_left() -> int:
	if not part_alive(BIG):
		return 0
	return int(ceil(float(part_hp[BIG]) / BIG_HP * SEGS - 0.001))


## 장갑 조각 하나 (가운데 기준): a 방향의 사다리꼴 — 안쪽 SEG_IN, 바깥 SEG_OUT, 옆 틈 SEG_GAP
func _seg_poly(a: float) -> PackedVector2Array:
	var h := PI / SEGS - SEG_GAP
	return PackedVector2Array([Vector2.from_angle(a - h) * SEG_IN, Vector2.from_angle(a - h) * SEG_OUT, Vector2.from_angle(a + h) * SEG_OUT, Vector2.from_angle(a + h) * SEG_IN])


## 대구경 포대가 부서지면 코어가 열린다 (나머지 외부 시스템은 조건이 아니다)
func _should_open() -> bool:
	return not part_alive(BIG)


## 체력 게이지 (v0.75): 코어 포대 체력만, 코어를 바짝 두른 작은 링 (빨강). 보조 시스템·보호 몫(청록)은 따로 그리지 않는다 — 장갑 조각이 떨어지는 게 보이니까
const GAUGE_R := 176.0               # 장갑 조각 바깥(SEG_OUT)과 하우징 사이

func gauge_values() -> Vector3:
	return Vector3(maxf(0.0, part_hp[BIG]), BIG_HP, BIG_HP)


func gauge_radius() -> float:
	return GAUGE_R


func _draw_gauge() -> void:
	if dead or gauge_vis <= 0.0: return
	BossGauge.draw(self,gun_center(),GAUGE_R,gauge_values(),gauge_lag,gauge_hit,minf(1.0,gauge_vis/GAUGE_FADE))


func target_pos(from: Vector2) -> Vector2:
	if phase >= 2 or gun_exposed:
		return core.center if phase >= 2 else gun_center()
	var best := Vector2.INF
	for i in 4:
		if part_alive(i) and (best == Vector2.INF or part_pos(i).distance_to(from) < best.distance_to(from)):
			best = part_pos(i)
	return gun_center() if best == Vector2.INF else best


func part_emphasis(i: int) -> float:
	if i != BIG:
		return 1.0
	return 2.2 if gun_exposed else 0.35


## 코어 포대 표적: 코어 둘레의 붉은 원 하나 (다른 표적 테두리와 같은 굵기). 드러나면 굵고 밝게 맥동한다
## 보조 포탑·사일로는 그림의 외곽을 따라 윤곽선을 그린다 (코어 포대는 기본 원)
func _rim_part(i: int) -> bool:
	return i != BIG


## 부서진 포대는 포신이, 사일로는 해치가 떨어져 나간다
func _on_part_broken(i: int) -> void:
	var s := 1.0 if i % 2 == 1 else -1.0
	if i == BIG:                                        # 코어 장갑이 다 떨어졌다: 맨 코어가 바로 드러난다 (다음 페이즈)
		gun_exposed = false
		_bare_core()
		return
	if i < 2:
		var b: Vector2 = BATTERIES[i]
		var tip: Vector2 = battery_tip(i)
		debris.append({"pos": (b + tip) * 0.5, "half": (tip - b) * 0.5, "w": 26.0, "vel": Vector2(s * 280.0, -360.0), "rot": 0.0, "rotv": s * 3.2, "rest": false})
	else:
		var p: Vector2 = SILOS[i - 2]
		debris.append({"pos": p + Vector2(0, -36), "half": Vector2(44, 0), "w": 24.0, "vel": Vector2(s * 320.0, -300.0), "rot": 0.0, "rotv": s * 4.0, "rest": false})


# ── 진행 ───────────────────────────────────────────────
func _step_effects(dt: float) -> void:
	for d in debris:
		if d["rest"]:
			continue
		var v: Vector2 = d["vel"]
		v.y += 1500.0 * dt
		d["vel"] = v
		var p: Vector2 = d["pos"] + v * dt
		var rot: float = float(d["rot"]) + float(d["rotv"]) * dt
		var half: Vector2 = d["half"]
		var reach := absf(half.rotated(rot).y) + float(d["w"]) * 0.5
		if p.y + reach >= 0.0:
			p.y = -reach
			d["rest"] = true
			emit(Ev.DEBRIS_LAND, Vector2(p.x, 0))
		d["pos"] = p
		d["rot"] = rot


func _step_phase(dt: float) -> void:
	attack_gap = GAP_CORE if phase == 3 else GAP
	if last == "spiral":
		attack_gap = GAP_SPIRAL
	for i in glow.size():
		glow[i] = move_toward(glow[i], 0.0, dt * 2.0)
	gun_recoil = move_toward(gun_recoil, 0.0, dt * 3.0)
	for cannon in [0,1,-1,-5,-6,-7]:
		if not _aim_driven(cannon):
			aim_cannon(cannon,(look_at-cannon_pivot(cannon)).angle(),1.0-exp(-3.0*dt))
	gun_shake = move_toward(gun_shake, 0.0, dt * 1.2)
	if not part_alive(BIG):
		gun_open = 0.0
	elif aux_gone():                                    # 보조 시스템이 다 부서졌다: 포방패가 열린 채로 (주포 차례를 기다리지 않고 바로 때린다)
		gun_open = move_toward(gun_open, 1.0, dt / 0.7)
		gun_exposed = gun_open >= 1.0
	elif not is_lingering("big_gun") and (atk == null or atk.kind != "big_gun"):   # 포가 들어가며 포방패가 닫힌다
		gun_open = move_toward(gun_open, 0.0, dt / 0.6)
	if phase >= 2 and not core.broken:                 # 디버그 건너뛰기 등
		_bare_core()


## 보조 시스템(포탑·사일로)이 다 부서지고 코어 포대만 남았다 → 포대가 늘 열려 있다
func aux_gone() -> bool:
	return part_alive(BIG) and parts_left() == 1


## 코어 포대가 부서지면 장갑 없이 드러난 코어만 남는다 (한 대면 터진다)
func _bare_core() -> void:
	core.armor_hp = 0
	core.broken = true
	core.guard = 0.0


## 공격 고르기: 한 번에 큰 패턴 하나 (+ 가끔 작은 곁가지). 대구경 포 차례(BIG_EVERY)에는 포 혼자 쏜다 — 필드가 빌 때까지 잠깐(GUN_HOLD) 기다렸다가.
## 탄막 발사점은 살아 있는 후보(보조 포탑·회전 포탑·배경 포탑·닫힌 포문) 중 플레이어에게서 먼 쪽 — 보조 시스템을 부숴도 차례는 그대로, 방향만 바뀐다
func _choose(ppos: Vector2) -> void:
	var hard := phase == 3
	var calm: bool = lingering.is_empty() and shots.size() <= CALM_SHOTS
	if phase == 1 and part_alive(BIG) and since_gun + 1 >= BIG_EVERY:   # 대구경 포 차례: 단독 (겹치는 탄막 없이)
		if not calm and gun_hold < GUN_HOLD:
			gun_hold += 0.1
			next_t = 0.1
			return
		since_gun = 0
		gun_hold = 0.0
		since_special += 1
		_pick("big_gun", BigGun.new())
		return
	since_special += 1
	since_gun += 1
	var main_kind := ""
	var high := ppos.y < -1900.0
	if since_special >= SPECIAL_EVERY and randf() < (0.75 if high else 0.35):   # 드물게: 천장 프레스(근접) / 반응로 동심원 파동(패리 불가)
		since_special = 0
		var press_ok := shots_clear(ppos)
		main_kind = "press" if press_ok and (high or randf() < 0.4) else "rings"
	else:
		var pool: Array[String] = ["spiral", "fan", "fan"]
		if hard:
			pool.append("overload")
			pool.append("overload")
		while pool.has(last):
			pool.erase(last)
		if not calm:
			while pool.has("spiral"):
				pool.erase("spiral")
		if pool.is_empty():
			pool.append("fan")
		main_kind = pool[randi() % pool.size()]
	var em := _emitter(ppos)
	var c: int = em[0]
	var org: Vector2 = em[1]
	match main_kind:
		"press":
			_pick("press", Press.new())
		"rings":                                            # 패리 불가 동심원 + 가벼운 부채 (모으는 동안 비지 않게)
			_pick("rings", Rings.new(REACTOR_POS))
			var lf2 = Fan.new(c, org, ppos, false)
			lf2.wave_n = 2
			lf2.count = 9
			lf2.wind = 0.5
			start_side(lf2)
		"spiral":
			var sp := Spiral.new(c, org, ppos, hard)
			sp.fixed = true
			sp.center = nearest_dir(org, ppos, DIRS_DOWN)
			_pick("spiral", sp)
		"fan":
			var f := Fan.new(c, org, ppos, hard)
			f.fixed = true
			f.aim = nearest_dir(org, ppos, DIRS_DOWN)
			if not hard:                                    # 한꺼번에 너무 많지 않게
				f.wave_n = 2
				f.count = 11
				f.wind = 0.6
			_pick("fan", f)
			if randf() < 0.45 and not is_lingering("homing"):   # 가끔: 유도탄이 곁들여진다 (포드 → 없으면 배경 포탑)
				start_side(Homing.new())
		_:
			_pick("overload", Overload.new(REACTOR_POS))


func _pick(kind: String, a) -> void:
	last = kind
	start_attack(a)


## 탄막 발사점 [발광 번호, 위치]: 살아 있는 후보 중 무작위 둘을 골라 플레이어에게서 더 먼 쪽 (탄이 날아올 시간).
## 후보 = 보조 포탑(살아 있으면) · 회전 포탑 · 배경 포탑 둘 · 닫힌 대구경 포대의 포문 (코어 페이즈는 회전 포탑·배경 포탑)
## 보조 포탑이 살아 있으면 절반은 그 포탑이 쏜다 (부술 이유가 보이게: 부수면 그쪽 탄이 멎는다)
func _emitter(ppos: Vector2) -> Array:
	var cands := [[-1,cannon_origin(-1)],[-5,cannon_origin(-5)],[-6,cannon_origin(-6)]]
	if phase == 1:
		var bats := []
		for i in 2:
			if part_alive(i):
				bats.append([i, battery_tip(i)])
		if not bats.is_empty() and randf() < 0.5:
			var fb: Array = bats[0]
			for bt in bats:
				if ppos.distance_to(bt[1]) > ppos.distance_to(fb[1]):
					fb = bt
			return fb
		cands.append_array(bats)
		if part_alive(BIG) and gun_open <= 0.0:
			cands.append([-7,cannon_origin(-7)])
	var a: Array = cands[randi() % cands.size()]
	var b: Array = cands[randi() % cands.size()]
	return a if ppos.distance_to(a[1]) >= ppos.distance_to(b[1]) else b


## 유도탄 발사점 [[번호, 위치]]: 페이즈 1은 살아 있는 사일로, 코어 페이즈는 배기구 둘
func homing_origins() -> Array:
	var out := []
	if phase == 3:
		out.append([-1, VENTS[0]])
		out.append([-1, VENTS[1]])
		return out
	for k in 2:
		if part_alive(2 + k):
			out.append([2 + k, SILOS[k] + Vector2(0, -60)])
	if out.is_empty():                                  # 포드를 다 부숴도 차례는 쉬지 않는다: 배경 포탑이 잇는다
		out.append([-5,cannon_origin(-5)])
		out.append([-6,cannon_origin(-6)])
	return out


## 발사 전 발광: 0~3 부위, -1 회전 포탑(코어 페이즈 배기구 포함), -4 반응로(동심원 파동), -5·-6 배경 포탑, -7 포문
func set_glow(c: int, v: float) -> void:
	glow[_glow_idx(c)] = v


func glow_of(c: int) -> float:
	return glow[_glow_idx(c)]


static func _glow_idx(c: int) -> int:
	if c >= 0:
		return c
	match c:
		-4:
			return 6
		-1:
			return 4
		-5:
			return 7
		-6:
			return 8
		-7:
			return 9
	return 5


# ── 그리기 ─────────────────────────────────────────────
func _draw() -> void:
	_draw_heat_aura()
	_draw_backdrop()
	_draw_searchlight()
	_draw_stacks()
	_draw_smoke()
	_draw_tiers()
	_draw_spine()
	_draw_sponsons()
	_draw_roof()
	_draw_casemate()
	if phase >= 2:
		_draw_reactor()
	_draw_ciws()
	_draw_bg_guns()
	_draw_batteries()
	_draw_silos()
	_draw_treads()
	_draw_part_marks()
	# 체력은 HUD의 하단 중앙 바에서 표시한다.
	_draw_debris()
	_draw_shards()
	for a in active_attacks():
		a.draw()
	shots.draw(self)


## ── 대기 모션 (그림만, 판정·발사점은 그대로) ──
## 첨탑 탐조등: 옅은 빛줄기가 경기장을 천천히 훑다가 플레이어 쪽으로 조금 끌린다
func _draw_searchlight() -> void:
	if dead:
		return
	var o := Vector2(0, -2960)                                     # 함교 위 탐조등
	var to_p := (look_at - o).angle()
	var a := lerp_angle(PI * 0.5 + sin(t * 0.35) * 1.1, to_p, 0.35)
	var pts := PackedVector2Array([o, o + Vector2.from_angle(a - 0.09) * 2600.0, o + Vector2.from_angle(a + 0.09) * 2600.0])
	draw_colored_polygon(pts, Color(1.0, 0.92, 0.7, 0.035))
	draw_line(o, o + Vector2.from_angle(a) * 2600.0, Color(1.0, 0.92, 0.7, 0.05), 6.0)


## 뒤쪽 열기 후광: 용광로처럼 달아오른 붉은 빛 (크기를 느끼게)
func _draw_heat_aura() -> void:
	var dim := 1.0 if not dead else maxf(0.0, 1.0 - death_t * 0.6)
	var flick := 0.85 + 0.15 * sin(t * 3.1) * sin(t * 1.7)
	_soft_glow(Vector2(0, -1400), 1500.0, Color(1.0, 0.38, 0.12), 0.13 * dim * flick)
	_soft_glow(Vector2(0, -200), 950.0, Color(1.0, 0.4, 0.1), 0.12 * dim)       # 차대 아래 바닥 열기










## ── 포격 성채 (그림만) ─────────────────────────────────
# 층: [아래 반폭, 위 반폭, 아래 y, 위 y]. 위층일수록 좁아져 층마다 턱(난간)이 생긴다
const TIERS := Layout.TIERS
const ROOF := [430.0, 360.0, -2700.0, -3000.0]
const CASEMATE := Layout.CASEMATE
const C_BACK := Color(0.055, 0.06, 0.075)            # 배경 포탑 (멀리, 푸른 기)
const DEPTH := Vector2(110.0, -70.0)                  # 비스듬히 본 깊이 (오른쪽 옆면·층 윗면이 보인다)
const C_FACE := Color(0.13, 0.125, 0.13)              # 정면 장갑
const C_SIDE := Color(0.07, 0.068, 0.075)             # 옆면 (그늘)
const C_TOP := Color(0.2, 0.19, 0.18)                 # 층 윗면 (빛을 받는 난간)


func _tier_poly(tr: Array) -> PackedVector2Array:
	var bw: float = tr[0]
	var tw: float = tr[1]
	var by: float = tr[2]
	var ty: float = tr[3]
	var ch := 40.0                                    # 모서리를 깎는다
	return PackedVector2Array([Vector2(-bw, by), Vector2(bw, by), Vector2(tw, ty + ch), Vector2(tw - ch, ty), Vector2(-tw + ch, ty), Vector2(-tw, ty + ch)])


## 성채 뒤편의 배경 포탑들 (멀리, 어둡게): 양옆으로 높이 솟은 탑과 포신 — 화면을 끝까지 채운다. 판정 없음
func _draw_backdrop() -> void:
	for side in [-1,1]:
		var mount := FortressArt.rear_mount(side)
		var height := -1100.0-mount.y
		FortressArt.fit(self,"rear_tower",mount+Vector2(0,height*0.5),Vector2(240,height),0,side<0,Color(0.5,0.58,0.64))
	for sd in [-1.0, 1.0]:
		for k in range(1,2):
			var x: float = sd * (930.0 - k * 330.0)
			var top := -2650.0 - k * 520.0
			var w := 150.0 - k * 20.0
			draw_colored_polygon(PackedVector2Array([Vector2(x - w, -1100), Vector2(x + w, -1100), Vector2(x + w * 0.8, top), Vector2(x - w * 0.8, top)]), C_BACK)
			draw_line(Vector2(x - w * 0.8, top), Vector2(x + w * 0.8, top), Color(C_RIM, 0.15), 3.0)
			var base := Vector2(x, top + 40.0)
			var a: float = (look_at-base).angle()
			_cap(base, base + Vector2.from_angle(a) * 260.0, 30.0, C_BACK)
			draw_circle(base, 48.0, C_BACK)
			for q in 4:                                               # 창 불빛
				var on := 0.5 + 0.5 * sin(t * 1.3 + q * 1.7 + k + sd)
				draw_rect(Rect2(x - 12, top + 140 + q * 220, 24, 34), Color(1.0, 0.6, 0.25, 0.12 + 0.15 * on))


## 층층이 쌓인 성채 몸통: 층마다 장갑판·리벳·녹 줄무늬, 층 사이 턱에서 용광로 빛이 새어 나오고, 왼쪽 위에서 테두리 빛
func _draw_tiers() -> void:
	var lit := 1.0 if not dead else 0.25
	for ti in range(TIERS.size()-1,-1,-1):
		var tr: Array = TIERS[ti]
		FortressArt.fit(self,["tier_lower","tier_middle","tier_upper"][ti],Vector2(0,(tr[2]+tr[3])*0.5),Vector2(tr[0]*2,tr[2]-tr[3]),0,false,Color.WHITE.darkened(1.0-lit))
		var fl := 0.6+0.4*sin(t*2.3+ti)
		draw_line(Vector2(-tr[1]+20,tr[3]+22),Vector2(tr[1]-20,tr[3]+22),Color(0.75,0.18,0.05,0.15*fl*lit),6)
	# 새 화구의 창 위치에만 낮은 명도의 일렁임을 얹는다.
	for row in 2:
		for k in 7:
			var pulse := 0.55+0.45*sin(t*(3.0+k*0.3)+row*1.7+k)
			draw_rect(Rect2(-820+k*270,-818-row*190,110,10),Color(0.8,0.25,0.05,0.10*pulse*lit))


func _draw_spine() -> void:
	var lit := 0.25 if dead else 1.0
	var heat: float = gun_heat
	if phase>=2 and not dead: heat=0.45+0.35*float(int(t*9.0)%3!=0)
	for side in [-1,1]: FortressArt.fit(self,"conduit",Vector2(side*310,-2335),Vector2(44,1190),0,false,Color.WHITE.darkened(1.0-lit))
	FortressArt.fit(self,"grille",Vector2(0,-2310),Vector2(512,552),0,false,Color.WHITE.darkened(1.0-lit))
	for q in 10:
		var y := -2535.0+q*50.0
		var f := 0.5+0.5*sin(t*2.2+q*0.6)
		draw_rect(Rect2(-194,y-5,388,10),Color(0.8,0.2,0.05,(0.04+0.08*f+0.35*heat)*lit))
	for side in [-1,1]:
		for k in 3:
			var u := fmod(t*(0.25+1.4*heat)+k/3.0+(0.5 if side>0 else 0.0),1.0)
			var py := lerpf(CASEMATE.position.y-30,ROOF[2],u)
			draw_rect(Rect2(side*310-7,py-34,14,68),Color(1.0,0.55,0.2,(0.2+0.7*heat)*(1.0-u*0.5)*lit))


func _draw_sponsons() -> void:
	for ti in TIERS.size():
		var tr: Array = TIERS[ti]
		for sd in [-1.0, 1.0]:
			for k in 2:
				if k == 1 and ti >= 1:                             # 보조 시스템(2층 유도탄 포드 · 3층 보조 포탑)이 이 자리를 쓴다
					continue
				var f := 0.3 + 0.4 * k
				var y: float = lerpf(tr[3], tr[2], f)
				var x: float = sd * lerpf(tr[1], tr[0], f)
				var p := Vector2(x - sd * 30.0, y)
				var base_a: float = -PI * 0.5 + sd * (0.75 + 0.2 * k)
				var to_p := (look_at - p).angle()
				var a: float = to_p
				var ph: float = fmod(t * 0.45 + ti * 0.31 + k * 0.53 + (0.5 if sd > 0.0 else 0.0), 1.0)
				var recoil := 26.0 * maxf(0.0, 1.0 - ph * 8.0)
				var len := 240.0 - ti * 30.0
				var b0 := p - Vector2.from_angle(a) * recoil
				var tint := Color(0.38,0.43,0.47)
				FortressArt.fit(self,"barrel",b0+Vector2.from_angle(a)*len*0.5,Vector2(len,42-ti*3),(a),false,tint)
				FortressArt.fit(self,"turret",p,Vector2.ONE*(112-ti*8),0,false,tint)
				if not dead and ph < 0.06:
					draw_circle(b0 + Vector2.from_angle(a) * (len + 20.0), 34.0, Color(1.0, 0.82, 0.45, 0.8))


## 지붕: 함교(불 켜진 창) + 회전 포탑(나선 포화 = SPIRE_TOP) + 레이더 + 안테나 돛대 (천장 너머로)
func _draw_roof() -> void:
	for side in [-1,1]:
		draw_line(Vector2(side*180,-3000),Vector2(side*210,-3400),Color("0b1824"),12)
		draw_circle(Vector2(side*210,-3090),8,Color(1.0,0.3,0.2,0 if dead else 0.5+0.5*float(int(t*2.0+side)%2)))
	FortressArt.fit(self,"bridge",Vector2(0,-2850),Vector2(860,300),0,false,Color.WHITE.darkened(0.75 if dead else 0.0))
	for k in 6:
		var on := 0.0 if dead else (0.35 if int(t*0.7+k*3.1)%7==0 else 1.0)
		draw_rect(Rect2(-310+k*105,-2942,64,22),Color(0.84,0.68,0.45,0.75*on))
	var o := Vector2(-260,-3020)
	var width := 90.0*cos(t*1.4)
	draw_line(o+Vector2(0,40),o,Color("0b1824"),14)
	draw_colored_polygon(PackedVector2Array([o+Vector2(-width,-10),o+Vector2(width,-10),o+Vector2(width*0.7,26),o+Vector2(-width*0.7,26)]),Color("233b49"))
	draw_line(o+Vector2(-width,-10),o+Vector2(width,-10),Color("63858a"),3)


func _draw_casemate() -> void:
	var rc := CASEMATE
	var center := rc.get_center()
	var alive := part_alive(BIG)
	var op := gun_open if alive else 0.85
	draw_rect(rc.grow(30),Color("0b1824"))
	FortressArt.fit(self,"frame",center,Vector2(560,460))
	if op>0:
		draw_rect(rc,Color("172b3a"))
		for q in 3:
			var y := rc.position.y+70+q*130
			draw_line(Vector2(rc.position.x+20,y),Vector2(rc.end.x-20,y),Color("304954"),14)
	if alive and op>0:
		_draw_core_unit(center+Vector2(sin(t*53),cos(t*47))*12*gun_shake,op)
	# 내부 헤더 레일의 고정 실린더가 문 상단 브래킷을 수평으로 당긴다.
	draw_rect(Rect2(-760,rc.position.y-36,1520,48),Color("0b1824"))
	draw_line(Vector2(-755,rc.position.y-30),Vector2(755,rc.position.y-30),Color("385965"),5)
	for side in [-1,1]: FortressArt.hydraulic(self,side,op,not alive)
	for side in [-1,1]:
		var at := center+Vector2(side*(128+230*op),0)
		var angle := 0.0
		if not alive and side>0:
			var pivot := Vector2(at.x-122,rc.end.y)
			angle=0.35
			at=pivot+Vector2(122,-200).rotated(angle)
		FortressArt.fit(self,"shutter" if alive else "shutter_broken",at,Vector2(244,400),angle,side>0,Color.WHITE.lerp(Color(1.3,1.2,1.1),part_flash[BIG]*0.3))
	if alive and op<=0.01:
		var heat := 0.5+0.5*sin(t*1.7)
		draw_line(Vector2(0,rc.position.y+10),Vector2(0,rc.end.y-10),Color(1.0,0.55,0.2,0.3+0.3*heat),6)
	if not alive and not dead:
		for k in 5:
			var life := fmod(t*0.5+k*0.2,1.0)
			CombatArt.stamp(self,"smoke",center+Vector2(sin(t+k*1.7)*60,-life*300),Vector2.ONE*(60+life*120),Color(1,1,1,0.4*(1.0-life)))


func _draw_core_unit(c: Vector2, op: float) -> void:
	var heat := gun_heat
	var beat := 0.5 + 0.5 * sin(t * (5.0 + heat * 10.0))
	var red := Color(C_HEART).lerp(Color.WHITE, core.flash * 0.5)
	for k in 4:                                                        # 고정 버팀대 (틀 귀퉁이 → 하우징, 직선)
		var a := PI * 0.25 + k * PI * 0.5
		var p0 := c + Vector2.from_angle(a) * 285.0
		var p1 := c + Vector2.from_angle(a) * 190.0
		draw_line(p0, p1, C_SIDE, 34.0)
		draw_line(p0, p1, C_FACE, 20.0)
		draw_rect(Rect2(p0 - Vector2(16, 16), Vector2(32, 32)), C_HULL_DARK)
	var oct := func(rr: float, rot := PI / 8.0) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for q in 8:
			pts.append(c + Vector2.from_angle(rot + q * TAU / 8.0) * rr)
		return pts
	var housing: PackedVector2Array = oct.call(200.0)
	draw_colored_polygon(housing, Color("233b49"))
	FortressArt.fit(self,"core_housing",c,Vector2.ONE*400)
	var hl := housing.duplicate()
	hl.append(housing[0])
	draw_polyline(hl, Color(C_RIM, 0.8), 4.0)
	for q in housing:                                                  # 하우징 볼트
		draw_rect(Rect2(q.lerp(c, 0.08) - Vector2(6, 6), Vector2(12, 12)), C_TOP)
	var chamber: PackedVector2Array = oct.call(162.0)
	draw_colored_polygon(chamber, Color(0.25, 0.04, 0.03).lerp(red, 0.35 + 0.35 * heat + 0.1 * beat))   # 에너지실 (조각이 떨어진 자리로 보인다)
	for k in SEGS:                                                     # 에너지실 안쪽 방사선 (직선)
		var a := k * TAU / SEGS
		draw_line(c + Vector2.from_angle(a) * 40.0, c + Vector2.from_angle(a) * 160.0, Color(1.0, 0.75, 0.5, 0.25 + 0.4 * heat), 3.0)
	var left := segs_left()
	for n in range(SEGS - left, SEGS):                                 # 남은 장갑 조각: 어두운 강철 + 바깥 모서리 빛 + 안쪽 모서리 붉은 열
		var k: int = SEG_ORDER[n]
		var a := k * TAU / SEGS
		var poly := _seg_poly(a)
		var wp := PackedVector2Array()
		for q in poly:
			wp.append(c + q)
		FortressArt.fit(self,"core_armor_%d"%k,c,Vector2.ONE*400,0,false,Color.WHITE.lerp(Color(1.4,1.3,1.2),core.flash*0.25))
		draw_line(wp[1], wp[2], Color(0.77,0.66,0.48,0.7), 3.0)
		draw_line(wp[0], wp[3], Color(red, 0.6 + 0.4 * heat), 3.0)
		var mid := c + Vector2.from_angle(a) * (SEG_IN + SEG_OUT) * 0.5
		draw_line(mid - Vector2.from_angle(a + PI * 0.5) * 18.0, mid + Vector2.from_angle(a + PI * 0.5) * 18.0, C_HULL_DARK, 6.0)   # 조각 위 홈
	var cs := (40.0 + 16.0 * heat + 3.0 * beat) * op                  # 가운데 마름모 결정 (천천히 돈다)
	var ca := t * 0.4
	FortressArt.fit(self,"crystal",c,Vector2(cs*2,cs*1.4),ca,false,Color.WHITE.lerp(Color(1.4,1.3,1.1),heat*0.5))
	if heat > 0.0:                                                     # 빨려 드는 직선 빛줄기 (여덟 방향)
		for k in SEGS:
			var a := k * TAU / SEGS + PI / SEGS
			var u := fmod(t * 1.8 + k * 0.29, 1.0)
			var p0 := c + Vector2.from_angle(a) * lerpf(380.0, 60.0, u)
			draw_line(p0, p0 - Vector2.from_angle(a) * 70.0, Color(1.0, 0.85, 0.6, heat * (0.3 + 0.7 * u)), 4.0)
	if gun_recoil > 0.5:                                               # 쏜 순간: 앞쪽으로 빛이 터진다
		_soft_glow(c + Vector2.from_angle(gun_aim) * SHELL_OUT, 150.0 * gun_recoil, Color(1.0, 0.85, 0.5), 0.8 * gun_recoil)


## 부서지지 않는 발사점: 지붕 회전 포탑 · 배경 포탑 포구 둘 · 닫힌 대구경 포대 아래 포문 (판정 없음, 쏘기 전에 달아오른다)
func _draw_bg_guns() -> void:
	var g := glow[4]
	var direction := Vector2.from_angle(spire_aim)
	FortressArt.fit(self,"barrel",SPIRE_TOP+direction*Layout.SPIRE_BARREL_LEN*0.5,Vector2(Layout.SPIRE_BARREL_LEN,32),spire_aim,false,Color(0.45,0.52,0.57))
	FortressArt.fit(self,"turret",SPIRE_TOP,Vector2.ONE*132,0,false,Color(0.45,0.52,0.57))
	if g>0: draw_circle(cannon_origin(-1),16+14*g,Color(C_GLOW,0.3+0.55*g))
	for k in 2:
		FortressArt.rear_head(self,-1 if k==0 else 1,rear_aim[k])
		var heat := glow[7+k]
		if heat>0: draw_circle(cannon_origin(-5-k),16+14*heat,Color(C_GLOW,0.25+0.6*heat))
	if part_alive(BIG) and phase==1:
		var tip := cannon_origin(-7)
		FortressArt.fit(self,"barrel",GUN_PORT.lerp(tip,0.5),Vector2(Layout.PORT_BARREL_LEN,28),port_aim,false,Color(0.45,0.52,0.57))
		draw_circle(GUN_PORT,25,Color("172b3a"))
		var heat := glow[9]
		if heat>0: draw_circle(tip,12+12*heat,Color(C_GLOW,0.3+0.6*heat))


## 근접 방공포 (잔탄의 출처): 층 난간마다 작은 포탑이 줄지어 플레이어를 따라 돌고, 가끔 짧게 번쩍인다
func _draw_ciws() -> void:
	for ti in TIERS.size():
		var tr: Array = TIERS[ti]
		var ty: float = tr[3]
		var tw: float = tr[1]
		var n := 6 - ti
		for k in n:
			var u := -0.85 + 1.7 * k / maxf(1.0, n - 1.0)
			var p := Vector2(u * (tw - 60.0), ty - 6.0)
			if ti == 2 and absf(p.x) < 320.0:
				continue
			if ti == 1 and absf(absf(p.x) - 310.0) < 70.0:          # 가운데 동력 도관 자리
				continue
			var a := (look_at - p).angle()
			_cap(p, p + Vector2.from_angle(a) * 46.0, 12.0, C_HULL_DARK)
			draw_circle(p, 24.0, C_HULL)
			draw_arc(p, 24.0, PI, TAU, 12, Color(C_RIM, 0.6), 3.0)
			if not dead and int(t * 9.0 + k * 3.0 + ti * 5.0) % 23 == 0:
				draw_circle(p + Vector2.from_angle(a) * 52.0, 12.0, Color(1.0, 0.85, 0.45, 0.8))


## 굴뚝 둘: 3층 지붕 양옆으로 높이 솟고, 끝에서 불꽃이 일렁인다 (연기는 _draw_smoke)
func _draw_stacks() -> void:
	for s2 in [-1.0, 1.0]:
		var top := Vector2(s2*590,-3150)
		FortressArt.fit(self,"stack",Vector2(s2*590,-2925),Vector2(112,450),0,false,Color.WHITE.darkened(0.75 if dead else 0.0))
		if dead:
			continue
		for k in 4:
			var ph := fmod(t * 2.4 + k * 0.27 + (0.5 if s2 > 0.0 else 0.0), 1.0)
			draw_circle(top + Vector2(sin(t * 7.0 + k * 2.0) * 10.0, -30.0 - ph * 90.0), 28.0 * (1.0 - ph) + 6.0, Color(1.0, 0.55 + 0.35 * (1.0 - ph), 0.15, 0.55 * (1.0 - ph)))


## 무한궤도: 성채 전체를 받치는 거대한 궤도 둘. 바퀴가 돌고, 궤도판이 흐르고, 용암을 긁어 불똥이 튄다 (그림만)
func _draw_treads() -> void:
	for sd in [-1.0, 1.0]:
		var x0: float = sd * 80.0
		var x1: float = sd * 1150.0
		var rc := Rect2(minf(x0, x1), -420.0, absf(x1 - x0), 400.0)
		for k in 6:
			var at := Vector2(rc.position.x+90+k*(rc.size.x-180)/5.0,-220)
			FortressArt.fit(self,"wheel",at,Vector2.ONE*156,t*1.5*sd)
		FortressArt.fit(self,"track_frame",rc.get_center(),rc.size)
		var roll := fmod(t * 60.0, 70.0)
		for k in 16:                                                   # 궤도판 (흐른다)
			var x := rc.position.x + fmod(k * 70.0 + roll * sd + 1120.0, rc.size.x)
			draw_line(Vector2(x, -420.0), Vector2(x, -396.0), Color(C_RIM, 0.45), 6.0)
			draw_line(Vector2(x, -44.0), Vector2(x, -20.0), Color(C_RIM, 0.45), 6.0)
		if not dead:                                                   # 용암을 긁는 불똥
			for k in 3:
				var ph := fmod(t * 1.8 + k * 0.33 + (0.5 if sd > 0.0 else 0.0), 1.0)
				var sp := Vector2(rc.position.x + rc.size.x * (0.2 + 0.3 * k), -20.0) + Vector2(-sd * ph * 160.0, -ph * 120.0 + ph * ph * 140.0)
				draw_circle(sp, 6.0 * (1.0 - ph) + 2.0, Color(1.0, 0.7, 0.3, 0.9 * (1.0 - ph)))


## 배기 연기: 상부 장갑 양쪽 굴뚝에서 피어오른다
func _draw_smoke() -> void:
	if dead:
		return
	for s in [-1.0, 1.0]:
		var o := Vector2(s * 590.0, -3200.0)                            # 굴뚝 끝에서
		for k in 6:
			var life := fmod(t * 0.3 + k / 6.0 + (0.33 if s > 0.0 else 0.0), 1.0)
			var p := o + Vector2(s * life * 120.0 + sin(t * 1.5 + k * 1.7) * 18.0, -life * 380.0)
			CombatArt.stamp(self, "smoke", p, Vector2.ONE * (44.0 + life * 120.0), Color(1, 1, 1, 0.3 * (1.0 - life)))










## 보조 포탑 (외부 시스템 0·1): 3층 양옆 가장자리의 작은 쌍열 포탑. 부서지면 포신이 떨어지고 그루터기에서 불씨
func _draw_batteries() -> void:
	for i in 2:
		var base: Vector2 = BATTERIES[i]
		var tip := battery_tip(i)
		var direction := (tip-base).normalized()
		var normal := direction.orthogonal()
		var rim := rim_color(i)
		if part_alive(i) and rim.a>0:
			for side in [-1,1]:
				_cap(base+normal*14*side,tip+normal*14*side,30,Color(rim,rim.a*0.22))
				_cap(base+normal*14*side,tip+normal*14*side,24,rim)
		var status := "broken" if not part_alive(i) else ("damaged" if part_hp[i]*2<=PART_HP else "normal")
		FortressArt.turret(self,base,battery_aim[i],status,Color.WHITE.lerp(Color(1.4,1.3,1.2),part_flash[i]*0.5))
		if part_alive(i):
			var heat := glow[i]
			draw_circle(tip,16+14*heat,Color(C_GLOW,0.12+0.55*heat))
			if rim.a>0:
				draw_arc(base,64,PI,TAU,24,Color(rim,rim.a*0.22),16)
				draw_arc(base,64,PI,TAU,24,rim,4.5)
		else:
			draw_circle(base+direction*40,10,Color(C_HEART,0.25+0.15*sin(t*4)))


func _draw_silos() -> void:
	for k in 2:
		var at: Vector2 = SILOS[k]
		var alive := part_alive(2+k)
		var heat := glow[2+k]
		var status := "broken" if not alive else ("damaged" if part_hp[2+k]*2<=PART_HP else "normal")
		FortressArt.pod(self,at,status,heat,Color.WHITE.lerp(Color(1.4,1.3,1.2),part_flash[2+k]*0.5))
		var rc := Rect2(at-Vector2(52,62),Vector2(104,124))
		if alive:
			rim_poly(PackedVector2Array([rc.position,Vector2(rc.end.x,rc.position.y),rc.end,Vector2(rc.position.x,rc.end.y)]),rim_color(2+k),4.5)
			if heat>0:
				draw_rect(Rect2(at.x-heat*26,at.y-48,heat*52,24),Color(C_GLOW,0.3+0.6*heat))
		else:
			draw_circle(at+Vector2(0,-36),10,Color(C_HEART,0.3+0.15*sin(t*4+k)))


func _draw_reactor() -> void:
	var hc := REACTOR_POS
	if dead:
		var k := minf(1.0, death_t / 1.2)
		draw_circle(hc, CORE_R + k * 240.0, Color(C_HEART, 0.5 * (1.0 - k)))
		draw_arc(hc, CORE_R + k * 450.0, 0.0, TAU, 48, Color(1, 0.9, 0.7, 1.0 - k), 6.0)
		return
	_draw_exposed_core(hc, CORE_R, C_HEART)
	FortressArt.fit(self,"crystal",hc,Vector2.ONE*CORE_R*2,t*0.4,false,Color.WHITE.lerp(Color(1.3,1.2,1.0),core.flash))
	for v in VENTS:                                   # 코어 페이즈 유도탄 배기구
		var g := glow[4]
		draw_circle(v, 40.0, C_HULL_DARK)
		draw_arc(v, 40.0, 0.0, TAU, 20, C_RIM, 4.0)
		draw_circle(v, 14.0 + 12.0 * g, Color(C_GLOW, 0.3 + 0.6 * g))
	var ra: float = core.flash                       # 맞은 순간 잠깐 붉은 테두리
	if focus_glow > 0.0:
		var in_reach := hc.distance_to(focus_from) <= focus_reach + 200.0
		_soft_glow(hc, 300.0, C_HEART, focus_glow * (0.35 if in_reach else 0.12))       # 노릴 수 있는 코어가 빛나고 붉은 테두리
		ra = maxf(ra, focus_glow * (1.0 if in_reach else 0.35))
	if ra > 0.0:
		draw_arc(hc, CORE_R + 40.0, 0.0, TAU, 48, Color(C_TARGET, minf(1.0, ra) * 0.22), 14.0)
		draw_arc(hc, CORE_R + 40.0, 0.0, TAU, 48, Color(C_TARGET, minf(1.0, ra)), 4.0)


func _draw_debris() -> void:
	for d in debris:
		var half: Vector2 = d.half
		var barrel: bool = float(d.w)>25
		FortressArt.fit(self,"barrel" if barrel else "hatch",d.pos,Vector2(half.length()*2,float(d.w)*1.8),float(d.rot)+half.angle(),false,Color(0.6,0.66,0.7))
		var ember: Vector2 = d.pos+(-half).rotated(float(d.rot))
		draw_circle(ember,float(d.w)*0.35,Color(C_HEART,0.2))

## 실제 조각 위치/속도/회전은 유지하고 떨어진 장갑에도 같은 재질을 쓴다.
func _draw_shards() -> void:
	for shard in shards:
		draw_set_transform(shard.pos,float(shard.rot))
		if shard.has("art"):
			FortressArt.fit(self,"core_armor_%d"%shard.art,-shard.center,Vector2.ONE*400)
		else:
			var pts: PackedVector2Array = shard.pts
			var col: Color = shard.get("col",core.C_STEEL)
			draw_colored_polygon(pts,col)
			var edge := pts.duplicate()
			edge.append(pts[0])
			draw_polyline(edge,col.darkened(0.4),3)
	draw_set_transform(Vector2.ZERO,0)


func pattern_scale() -> float:
	return super() * (1.0 + FURY_PART * (part_count() - parts_left()) + FURY_CORE * core.frac())
