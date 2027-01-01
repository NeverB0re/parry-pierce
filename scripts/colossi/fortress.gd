extends "res://scripts/colossus_base.gd"
## 콜로서스 ② 탄막 요새 (패리 중심형). 포신으로 뒤덮인 계단식 포격 성채 — 무한궤도 위에 층층이 쌓인 포대가 화면 위 끝 너머까지 솟는다.
## 그림은 통일 도트(scripts/fortress_dots.gd, tools/art/pixel/export_fortress.js 가 만든다). 판정·발사점은 그림 좌표에서 옮긴 값이라 함께 고친다.
## 핵심: 잔탄(작은 탄)은 피하거나 패리로 흡수, 주탄(큰 탄·유도탄)을 패리해 리버스 드라이브로 꽂는다.
## 페이즈: 1) 포격전 — 주 목표는 몸통 가운데(2층)의 코어 포대. 포방패가 닫혀 있으면 피해가 크게 준다. 쏠 차례에 포방패가 열리면
##            장갑에 싸인 에너지 코어가 드러나 힘을 모았다가 대구경 포탄을 만들어 쏜다 — 받아친 탄으로 때리면 코어 장갑이 떨어져 나간다 (체력제 BIG_HP).
##            보조 시스템(양옆 작은 포탑 둘·유도탄 포드 둘)은 몸 바깥쪽 가장자리에 작게 붙어 있다 — 부수면 그쪽에서 탄이 안 나올 뿐, 차례는 다른 발사점이 잇는다
##         2) 대구경 포가 부서지고 그 뒤에서 동력 코어가 드러난다
##         3) 코어 — 장갑 없이 드러나 있다 (한 대면 터진다). 반응로 폭주로 마지막 저항
## 플레이어는 경기장 가운데 위쪽에 머물며 보조 시스템과 닫힌 코어 포대를 때리다가, 대구경 포탄이 나오면 받아친다 (v0.74)
## 공격: 나선 탄막 · 부채 탄막(가운데 주탄) · 유도탄 · 연발 저격 · 프레스(근접, 회피 불가) · 동심원 파동(패리 불가)
##       · 반응로 폭주(코어 페이즈 전용). 코어 페이즈에선 기존 탄막도 강해진다(hard).
## 순서: 다섯 박이 한 바퀴 — 여는 탄막(가볍게) → 잇는 수 → 큰 탄막 → 잇는 수 → 대구경 포. 두 잇는 수는 연발 저격 하나와
##       특수기(프레스·파동) 하나이고, 어느 쪽이 먼저인지와 박마다 무엇이 나올지는 플레이어의 자리·상황이 고른다 (docs/DESIGN_pattern_framework.md)
## 탄막형이라 화면이 비지 않게: 쉬는 시간이 짧고, 유도탄은 다른 공격과 겹쳐 쏘며(보조 공격),
## 동심원 파동·올라가는 프레스는 판정을 남긴 채 다음 공격에 자리를 내준다. 같은 탄막을 연달아 쓰지 않는다.
## 회전형(spiral)은 반대로 다른 패턴이 쉴 때만 혼자 쓰고, 부채꼴 안에서만 뿌려 반대쪽이 비어 있다.
## 바닥 y=0, 위쪽이 음수. 몸 중심 x=0.

const ArmoredCore := preload("res://scripts/armored_core.gd")
const Spiral := preload("res://scripts/attacks/spiral.gd")
const Fan := preload("res://scripts/attacks/fan.gd")
const Homing := preload("res://scripts/attacks/homing.gd")
const Press := preload("res://scripts/attacks/press.gd")
const Rings := preload("res://scripts/attacks/rings.gd")
const Overload := preload("res://scripts/attacks/overload.gd")
const BigGun := preload("res://scripts/attacks/big_gun.gd")
const Snipe := preload("res://scripts/attacks/snipe.gd")
const Drizzle := preload("res://scripts/attacks/drizzle.gd")
const PurpleVolley := preload("res://scripts/attacks/purple_volley.gd")
const Dot := preload("res://scripts/dot_art.gd")
const Dots := preload("res://scripts/fortress_dots.gd")
const Pal := preload("res://scripts/dot_palette.gd")

# ── 구조 ───────────────────────────────────────────────
# 자리는 모두 그림(tools/art/pixel/fortress.js)과 같다: 그림 좌표 × 10/3
const REACTOR_POS := Vector2(0, -1393)      # 동력 코어 = 코어 포대 (문 안, 2층 가운데)
const ARMOR_HP := 200                       # = BIG_HP: 코어 포대의 체력이 곧 코어 장갑 (깎일수록 장갑판이 떨어져 나간다)
# 반응로 외곽선 (REACTOR_POS 기준): 모서리를 깎은 팔각형 + 위아래 냉각 돌기
const REACTOR_OUTLINE := [
	Vector2(-54, -144), Vector2(54, -144), Vector2(135, -90), Vector2(158, 0), Vector2(135, 90),
	Vector2(54, 144), Vector2(-54, 144), Vector2(-135, 90), Vector2(-158, 0), Vector2(-135, -90),
]
const BATTERIES := [Vector2(-620, -2020), Vector2(620, -2020)]      # 보조 포탑 (외부 시스템 0, 1): 3층 양옆 가장자리
const BATTERY_REST := 0.87                                          # 쉴 때 포신이 바깥 위를 보는 각 (포신은 플레이어를 따라 돈다: battery_tip)
const BARREL_LEN := 190.0
const SILOS := [Vector2(-793, -1233), Vector2(793, -1233)]           # 유도탄 포드 (외부 시스템 2, 3): 2층 바깥 가장자리
const SILO_MOUTH := Vector2(0, -240)                                # 포드 중심에서 탄두 끝까지
const SPIRE_TOP := Vector2(0, -2519)                                # 지붕 회전 포탑 (부서지지 않는 발사점)
const BG_GUNS := [Vector2(-837, -2352), Vector2(837, -2352)]        # 배경 포탑 포구 (부서지지 않는 발사점)
const GUN_PORT := Vector2(0, -1181)                                 # 닫힌 코어 포대 아래 작은 포문 (닫혀 있어도 간단한 탄막)
const VENTS := [Vector2(-467, -1319), Vector2(467, -1319)]          # 코어 페이즈 유도탄 배기구 (코어 양옆)

# ── 외부 시스템 ────────────────────────────────────────
const PART_HP := 70                  # v0.211: 30 → 70. 튼튼해진 대신 부서질 때 코어에 고정 피해가 들어간다
const PART_BREAK_DMG := 25           # 보조 시스템이 부서지면 코어 장갑에 들어가는 고정 피해 (= 장갑 조각 한 장. 문이 닫혀 있어도)
const PART_R := [66.0, 66.0, 72.0, 72.0, 171.0]
const BIG := 4                       # 대구경 포대 (외부 시스템 4): 체력제. 포방패가 닫힌 동안은 어떤 공격도 통하지 않고, 드러났을 때만 들어간다
const BIG_HP := 200                  # v0.205: 250 → 200 (닫힌 문 완전 차단·대형 탄막 뒤 열린 딜타임이 줄어 클리어가 늘어짐 — 다른 보스와 비슷한 1분 초중반으로). 주 공략 대상이라 튼튼하게 (v0.96: 클리어 1:55 목표 — 피해는 포가 열린 동안 절반만 들어가므로 수치가 낮아 보여도 시간은 길다) (리버스 드라이브 8 / PERFECT 16, 반사탄은 0.5~3)
const BIG_OPEN_K := 0.5              # 열려 있어도 보통 일격은 절반만 (다른 탄으로 리버스 드라이브를 우겨넣어 금방 깨지지 않게)
const SHELL_RETURN_DMG := 20         # 반격 코어(관측자 보상)로 되돌린 주포 탄이 열린 코어에 꽂히면 — 특수 기믹
const GUN_HOLD := 1.5                # 대구경 포 차례에 필드가 비길 기다리는 최대 시간 (남은 탄·자리를 내준 공격)
const SHELL_OUT := 180.0             # 포탄이 만들어지는 자리 (코어 앞, 플레이어 쪽으로)
const SEGS := 8                      # 코어 장갑 조각 수 (조리개처럼 둘러싼 사다리꼴, 체력이 깎일수록 하나씩 떨어진다)
const SEG_ORDER := [0, 4, 2, 6, 1, 5, 3, 7]   # 남은 수가 n 이면 앞의 n 장이 남는다 (뒤에서부터 떨어진다)
const SEG_IN := 96.0
const SEG_OUT := 144.0
const SEG_GAP := 0.05
const OPEN_TIME := 1.6

# ── 공격 고르기 ────────────────────────────────────────
const FURY_PART := 0.04              # 부위 하나 부술 때마다 패턴 속도 +4% (탄 속도는 base 의 bolt_speedup)
const FURY_CORE := 0.15              # 코어가 깎일수록 패턴 속도 최대 +15% (v0.124: 모든 보스가 진행할수록 패턴·탄 둘 다 빨라지게)
const GAP := Vector2(0.2, 0.45)      # 공격 사이 쉬는 시간 (짧게: 한 번에 적게 쏘는 대신 끊기지 않게)
const GAP_CORE := Vector2(0.2, 0.45) # 코어 페이즈는 더 몰아친다
const GAP_SPIRAL := Vector2(0.5, 0.8) # 회전형 탄막 뒤: 남은 탄이 지나갈 시간을 준다 (겹치지 않게)
const CALM_SHOTS := 8                # 회전형 탄막은 필드의 탄이 이 이하이고 겹쳐 도는 공격이 없을 때만
const CYCLE := ["light", "link", "heavy", "link", "gun"]   # 페이즈 1 한 바퀴 (대구경 포는 다섯 번에 한 번, 단독: 너무 자주 열리면 금방 끝난다)
const CYCLE_CORE := ["heavy", "link"]                     # 코어 페이즈: 큰 탄막과 잇는 수만 번갈아
const LINKS := ["snipe", "special"]                       # 한 바퀴의 잇는 수 (순서는 그때그때)
const LINKS_CORE := ["snipe", "snipe", "special"]         # 코어 페이즈: 연발이 주력, 특수기는 드물게
const SPECIAL_WAIT := 3                                  # 특수기 없이 잇는 수가 이만큼 지나면 다음은 특수기 (받아치기만 이어지지 않게)
const SNIPE_LEAD := Snipe.TRACK + Snipe.CONTACT_AT        # 저격을 시작하고 첫 탄이 닿기까지
const LIGHT_WAVES := 3               # 여는 부채 (곁가지로 붙는 부채는 SIDE_WAVES)
const LIGHT_COUNT := 9               # v0.250: 11 → 9 (2스테이지 잔탄 밀도 ~20% 완화)
const SIDE_WAVES := 2
const SIDE_COUNT := 7                # v0.250: 9 → 7

# 대형 탄막 (요새 전용 값. 탄 사이 틈은 모듈 기본값과 같게)
const FAN_WAVES := 4                 # 좌우 번갈아 두 번씩
const FAN_COUNT := 12                # v0.250: 15 → 12
const FAN_SPREAD := 2.1
const FAN_COUNT_HARD := 17           # v0.250: 21 → 17
const FAN_SPREAD_HARD := 1.9
const SPIRAL_SWEEP := 1.05
const SPIRAL_DURATION := 3.4
const SPIRAL_DURATION_HARD := 4.0
const SPIRAL_RATE := 0.122           # v0.250: 0.102 → 0.122 (잔탄 간격 ~20% 여유)
const SPIRAL_RATE_HARD := 0.098      # v0.250: 0.081 → 0.098
const OVERLOAD_RINGS := 10
const VOLLEY_SHOTS := 2              # 연발 저격 발수 (2·3페이즈는 VOLLEY_SHOTS_LATE)
const VOLLEY_SHOTS_LATE := 3

var glow: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   # 발사 전 달아오름: 부위 0~3, 4 회전 포탑, 5 박격포, 6 반응로(보라), 7·8 배경 포탑, 9 포문
var gun_open := 0.0                  # 포방패가 열리고 포가 나온 정도 (0~1)
var gun_aim := PI * 0.5              # 포탄을 쏠 방향 (아래 = PI/2)
var gun_heat := 0.0                  # 쏘기 직전 포구가 달아오름
var gun_recoil := 0.0
var gun_exposed := false             # 포가 드러나 있다 = 제대로 피해가 들어간다
var gun_shake := 0.0                 # 맞고 휘청임
var shield_flash := 0.0              # 닫힌 포방패에 무언가 부딪힘: 문이 번쩍이고 전력 도관이 문으로 빛을 몬다 (main 도 채운다)
var shield_hit_n := Vector2.UP       # 부딪힌 쪽
var battery_aim: Array[float] = [0.0, 0.0]   # 보조 포탑 포신 방향 (플레이어를 천천히 따라간다)
const AIM_HOLD := 0.3                # 겨눔 명령이 끊긴 뒤 그 방향을 유지하는 시간 (그 뒤 포신은 다시 플레이어를 천천히 따라간다)
const AIM_REST := {-1: PI * 0.5, -5: PI * 0.35, -6: PI * 0.65, -7: PI * 0.5}   # 회전 포탑·배경 포탑·포문의 쉬는 방향
var emitter_aim := {}                # 부위가 아닌 발사점(-1·-5·-6·-7)의 포신 방향
var aim_hold := {}                   # 발사점 번호 → 겨눔 유지 남은 시간
var gate_burst := 0.0                # 문이 막 열렸다: 크게 한 번 번쩍 (1 → 0)
var core_t := 0.0                    # 코어가 드러나 있은 시간 (맥박의 박자)
var spin := 0.0                      # 지붕 포탑이 돈 각
var debris: Array[Dictionary] = []
var last := ""                       # 직전에 고른 주 공격 (같은 탄막 반복 방지)
var beat := 0                        # 한 바퀴의 몇 번째 박인가
var core_cycle := false
var p2_debut := false                # 2P(코어 개방) 진입 직후 첫 수로 보라 포격 확정 공개
var last_was_purple := false         # 보라 패턴 2연속 금지              # 코어 페이즈의 바퀴를 돌고 있다
var links: Array = []                # 이번 바퀴에 남은 잇는 수
var want := ""                       # 다음 잇는 수로 정해 둔 것 (공정해질 때까지 기다린다)
var hold := 0.0                      # 이 박이 필드가 비기를 기다린 시간
var last_light := ""
var last_heavy := ""
var last_special := ""
var plain_links := 0                 # 마지막 특수기 뒤로 지나간 연발 수


func _init() -> void:
	open_time = OPEN_TIME
	attack_gap = GAP
	core_assist_r = 200.0


func _ready() -> void:
	core = ArmoredCore.new(self, REACTOR_POS, REACTOR_OUTLINE, ARMOR_HP, Rect2(), 0, 23)   # 불규칙 장갑판 없음 (장갑 = 코어 포대의 조각 SEGS)
	reset()


func reset() -> void:
	super()
	debris.clear()
	last = ""
	beat = 0
	core_cycle = false
	p2_debut = false
	last_was_purple = false
	links.clear()
	want = ""
	hold = 0.0
	last_light = ""
	last_heavy = ""
	last_special = ""
	plain_links = 0
	for i in glow.size():
		glow[i] = 0.0
	gun_open = 0.0
	gun_aim = PI * 0.5
	gun_heat = 0.0
	gun_recoil = 0.0
	gun_exposed = false
	gun_shake = 0.0
	shield_flash = 0.0
	shield_hit_n = Vector2.UP
	gate_burst = 0.0
	core_t = 0.0
	spin = 0.0
	for i in 2:
		battery_aim[i] = -BATTERY_REST if i == 1 else BATTERY_REST - PI
	emitter_aim = AIM_REST.duplicate()
	aim_hold.clear()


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


## 대구경 포대 중심 (포방패 가운데)과 포구 끝
func gun_center() -> Vector2:
	return REACTOR_POS


func gun_muzzle() -> Vector2:
	return gun_center() + Vector2.from_angle(gun_aim) * SHELL_OUT


## 닫힌 포방패: 1페이즈 문이 닫혀 있을 때는 돌진·반사탄이 막히지 않고 그대로 통과한다 (v0.250: 중앙 동선 막힘 해소)
func gate_closed() -> bool:
	return phase == 1 and not dead and part_alive(BIG) and not gun_exposed


func part_targetable(i: int) -> bool:
	if i == BIG and gate_closed():
		return false
	return super(i)


func _hits_gate(hit: Dictionary) -> bool:
	return gate_closed() and hit.get("kind", "") == "part" and int(hit.get("idx", -1)) == BIG


func blocks_strike(hit: Dictionary, kind: String, perfect: bool, strong: bool) -> bool:
	return _hits_gate(hit) or super(hit, kind, perfect, strong)


func block_sound() -> String:
	return "gate_block"


func reflect_blocked(hit: Dictionary) -> bool:
	return _hits_gate(hit)


func takes_reflect(hit: Dictionary) -> bool:
	return not _hits_gate(hit) and super(hit)


## 닫힌 문은 조준 보조가 끌어당기지 않는다 (직접 부딪히면 그대로 튕긴다)
func assist_targets(from := Vector2.ZERO) -> Array[Dictionary]:
	var out := super(from)
	if gate_closed():
		for i in range(out.size() - 1, -1, -1):
			if out[i]["pos"] == gun_center():
				out.remove_at(i)
	return out


## 대구경 포대: 포방패가 닫혀 있으면 피해가 없다. 드러났을 때 맞으면 휘청이며 들어간다
func damage_part(i: int, dmg: int) -> bool:
	if i != BIG:
		return super(i, dmg)
	if not part_alive(i):
		return false
	if gun_exposed:
		if dmg >= 4:                                    # 큰 일격(리버스 드라이브 등)이면 휘청이며 들어간다. 반사탄 같은 작은 피해는 피해만
			_stagger_gun()
		return _hit_core_armor(maxi(1, int(round(dmg * BIG_OPEN_K))) if dmg > 0 else 0)
	shield_flash = 1.0
	return false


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
	if _hits_gate(hit):                                 # 닫힌 문: 움찔하지도 않는다
		shield_flash = 1.0
		return false
	if hit.get("shell", false) and hit.get("kind", "") == "part" and int(hit.get("idx", -1)) == BIG and gun_exposed and part_alive(BIG):
		flinch()
		_stagger_gun()
		emit(Ev.GUN_KICK, gun_center(), {"dir": Vector2.from_angle(gun_aim)})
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
		shards.append({"pos": gun_center() + cen, "vel": Vector2.from_angle(a) * randf_range(420.0, 650.0) + Vector2(0, -320), "rot": 0.0, "rotv": randf_range(-5.0, 5.0), "pts": pts})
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

func gauge_values() -> Vector3:
	return Vector3(maxf(0.0, part_hp[BIG]), BIG_HP, BIG_HP)


## 겨냥 표적 (반사탄·반격 코어): 닫힌 코어 포대는 피해가 안 들어가므로, 드러났을 때만 노린다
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
	if part_alive(BIG):                                 # 전선을 타고 코어까지 터진다. 마지막 한 칸은 직접 때려야 한다
		_hit_core_armor(mini(PART_BREAK_DMG, part_hp[BIG] - 1))
	if i < 2:
		var b: Vector2 = BATTERIES[i]
		var tip: Vector2 = battery_tip(i)
		debris.append({"pos": (b + tip) * 0.5, "half": (tip - b) * 0.5, "w": 26.0, "vel": Vector2(s * 280.0, -360.0), "rot": 0.0, "rotv": s * 3.2, "rest": false})
	else:
		var p: Vector2 = SILOS[i - 2]
		debris.append({"pos": p + Vector2(0, -36), "half": Vector2(30, 0), "w": 40.0, "vel": Vector2(s * 320.0, -300.0), "rot": 0.0, "rotv": s * 4.0, "rest": false})


# ── 진행 ───────────────────────────────────────────────
func _step_effects(dt: float) -> void:
	spin += dt * (0.6 + 2.5 * glow[4])
	if gun_exposed or phase >= 2:
		if core_t == 0.0:
			gate_burst = 1.0
		core_t += dt
	else:
		core_t = 0.0
	gate_burst = maxf(0.0, gate_burst - dt / CORE_BEAT)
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
	shield_flash = maxf(0.0, shield_flash - dt * 2.0)
	for id in aim_hold.keys():
		aim_hold[id] -= dt
		if aim_hold[id] <= 0.0:
			aim_hold.erase(id)
	for i in 2:                                         # 보조 포탑 포신이 플레이어를 따라 돈다 (쏘는 중에는 겨눔 명령이 우선)
		if not aim_hold.has(i):
			battery_aim[i] = lerp_angle(battery_aim[i], (look_at - BATTERIES[i]).angle(), 1.0 - exp(-3.0 * dt))
	for id in emitter_aim:
		if not aim_hold.has(id):
			emitter_aim[id] = lerp_angle(emitter_aim[id], (look_at - cannon_origin(id)).angle(), 1.0 - exp(-1.5 * dt))
	for a in active_attacks():                              # 저격 중인 포신은 조준선을 바로 따라간다
		if a.kind != "snipe":
			continue
		if a.part == 0 or a.part == 1:
			battery_aim[a.part] = lerp_angle(battery_aim[a.part], (a.ship - BATTERIES[a.part]).angle(), 1.0 - exp(-14.0 * dt))
		elif emitter_aim.has(a.part):
			emitter_aim[a.part] = lerp_angle(emitter_aim[a.part], (a.ship - cannon_origin(a.part)).angle(), 1.0 - exp(-14.0 * dt))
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


## 공격 고르기: 바퀴(CYCLE)의 지금 박에 맞는 수 하나. 박이 요구하는 조건(빈 필드 등)이 안 맞으면 0.1초씩 기다렸다 다시 본다 (GUN_HOLD 까지).
## 탄막 발사점은 살아 있는 후보(보조 포탑·회전 포탑·배경 포탑·닫힌 포문) 중 플레이어에게서 먼 쪽 — 보조 시스템을 부숴도 차례는 그대로, 방향만 바뀐다
func _choose(ppos: Vector2) -> void:
	if phase >= 2 and not core_cycle:                  # 코어가 드러났다: 새 바퀴 + 보라 포격 확정 데뷔
		core_cycle = true
		p2_debut = true
		beat = 0
		links.clear()
		want = ""
	if p2_debut:
		if is_lingering("snipe") or is_lingering("press"):   # 금탄 저격·프레스와 보라 포격 동시 겹침 방지
			next_t = 0.15
			return
		p2_debut = false
		beat += 1
		pick_note = "p2_debut"
		_start_move("purple_barrage", "heavy", ppos)
		return
	var cycle: Array = CYCLE_CORE if core_cycle else CYCLE
	var role: String = cycle[beat % cycle.size()]
	var calm: bool = lingering.is_empty() and shots.size() <= CALM_SHOTS
	var kind := ""
	match role:
		"gun":
			if calm or hold >= GUN_HOLD:
				kind = "big_gun"
		"link":
			kind = _pick_link(ppos, calm)
		"light":
			kind = _pick_light(ppos, calm)
		_:
			kind = _pick_heavy(ppos, calm)
	if kind == "":                                     # 아직 때가 아니다
		hold += 0.1
		next_t = 0.1
		return
	hold = 0.0
	beat += 1
	pick_note = role
	_start_move(kind, role, ppos)


## 여는 탄막: 대구경 포가 물러난 빈 필드에서 유도탄·가벼운 부채·나선(혼자, 필드가 잦아들었을 때만) 중 하나
func _pick_light(ppos: Vector2, calm: bool) -> String:
	var kind := pick_move({
		"hunt": {"zone": {"corner": 1.3, "near": 1.2}, "sit": {"dry": 2.0}},
		"fan": {"zone": {"near": 0.7, "far": 1.2, "corner": 0.6}},
		"spiral": {"ok": calm, "zone": {"corner": 0.5}, "sit": {"hurt": 0.5}},
	}, ppos, last_light)
	last_light = kind
	return kind


## 큰 탄막: 넓은 부채가 기본, 필드가 잦아들었으면 나선, 코어 페이즈엔 폭주와 보라 포격 (보라 2연속 금지)
func _pick_heavy(ppos: Vector2, calm: bool) -> String:
	var kind := pick_move({
		"fan": {"zone": {"near": 0.7, "far": 1.2, "corner": 0.6}},
		"spiral": {"ok": calm and (phase == 3 or last_light != "spiral"), "zone": {"corner": 0.5}, "sit": {"hurt": 0.5}},
		"overload": {"ok": phase == 3 and last_heavy != "overload", "w": 1.2,
			"zone": {"near": 0.5, "far": 1.3}, "sit": {"camp": 1.5, "crowd": 0.5}},
		"purple_barrage": {"ok": phase == 3 and not last_was_purple and last_heavy != "purple_barrage", "w": 1.4,
			"zone": {"far": 1.2}, "sit": {"camp": 1.3}},
	}, ppos, last_heavy)
	last_heavy = kind
	return kind


## 잇는 수: 플레이어의 자리·상황으로 하나를 정해 두고(want) 그 수가 공정해질 때까지 기다린다. GUN_HOLD 를 넘기면 지금 되는 다른 수로 바꾼다.
## 연발은 필드가 잦아든 뒤에 (대구경 포가 나와 있거나 파동이 닿는 순간과 겹치면 더 기다린다), 프레스는 날아오는 탄이 걷힌 뒤에, 파동은 다른 보라·근접이 없을 때
func _pick_link(ppos: Vector2, calm: bool) -> String:
	if links.is_empty():
		links = (LINKS_CORE if core_cycle else LINKS).duplicate()
	var special := links.has("special")
	var moves := {
		"snipe": {"ok": links.has("snipe") and not (special and plain_links >= SPECIAL_WAIT), "w": float(links.count("snipe")),
			"zone": {"far": 1.3, "near": 0.8}, "sit": {"crowd": 0.6, "dry": 1.5}},
		"press": {"ok": special, "w": (0.7 if ppos.y < Press.STOP_Y else 0.15) * _again("press"),
			"zone": {"near": 1.5}, "sit": {"sync": 2.0, "camp": 1.5, "hurt": 0.5}},
		"rings": {"ok": special and not last_was_purple, "w": 0.5 * _again("rings"), "sit": {"camp": 1.5, "hurt": 0.5}},
	}
	if want == "" or not moves[want]["ok"]:
		want = pick_move(moves, ppos)
	var fair := {
		"snipe": not is_lingering("big_gun") and (calm or hold >= GUN_HOLD) and answer_clear(SNIPE_LEAD, ppos),
		"press": shots_clear(ppos),
		"rings": not is_lingering("rings") and not is_lingering("press"),
	}
	var kind := want
	if not fair[want]:
		if hold < GUN_HOLD:
			return ""
		for k in moves:
			moves[k]["ok"] = moves[k]["ok"] and fair[k]
		kind = pick_move(moves, ppos)
		if kind == "":
			return ""
	want = ""
	if kind == "snipe":
		links.erase("snipe")
		plain_links += 1
	else:
		plain_links = 0
		links.erase("special")
		last_special = kind
	return kind


func _again(kind: String) -> float:
	return 0.15 if last_special == kind else 1.0


func _start_move(kind: String, role: String, ppos: Vector2) -> void:
	var hard := phase == 3
	var alone := lingering.is_empty()                  # 곁가지는 남아 도는 공격이 없을 때만 (한 번에 둘까지)
	var em := _emitter(ppos)
	var c: int = em[0]
	var org: Vector2 = em[1]
	match kind:
		"big_gun":
			_pick("big_gun", BigGun.new())
		"snipe":
			var sn := Snipe.new(sniper_muzzles()[0], VOLLEY_SHOTS if phase == 1 else VOLLEY_SHOTS_LATE)
			_pick("snipe", sn)
			sn.start(ppos)
			start_side(Drizzle.new(sn))
		"press":
			_pick("press", Press.new())
		"rings":                                            # 패리 불가 동심원 + 가벼운 부채 (모으는 동안 비지 않게)
			_pick("rings", Rings.new(REACTOR_POS))
			if alone:
				start_side(_light_fan(c, org, ppos, SIDE_WAVES, SIDE_COUNT))
		"hunt":                                             # 유도탄이 주인공 + 가벼운 부채
			_pick("homing", Homing.new())
			if alone:
				start_side(_light_fan(c, org, ppos, SIDE_WAVES, SIDE_COUNT))
		"spiral":
			var sp := Spiral.new(c, org, ppos, hard)
			sp.fixed = true
			sp.center = nearest_dir(org, ppos, DIRS_DOWN)
			sp.sweep = SPIRAL_SWEEP
			sp.duration = SPIRAL_DURATION_HARD if hard else SPIRAL_DURATION
			sp.rate = SPIRAL_RATE_HARD if hard else SPIRAL_RATE
			_pick("spiral", sp)
		"fan" when role == "light":
			_pick("fan", _light_fan(c, org, ppos))
		"fan":
			var f := Fan.new(c, org, ppos, hard)
			f.fixed = true
			f.wave_n = FAN_WAVES
			f.count = FAN_COUNT_HARD if hard else FAN_COUNT
			f.spread = FAN_SPREAD_HARD if hard else FAN_SPREAD
			f.pair = _fan_pair(ppos)
			f.part = -2                                     # 한쪽 포탑을 부숴도 다른 쪽은 계속 (Fan 이 부서진 쪽만 멎게 한다)
			if not hard:
				f.wind = 0.6
			_pick("fan", f)
			var worn: bool = phase == 1 and part_hp[BIG] * 2 <= BIG_HP
			if alone and (worn or last_light == "fan" and phase == 1 or randf() < 0.45):   # 유도탄이 곁들여진다: 가끔, 부채로 연 바퀴(모양을 바꾼다)와 주포가 반 넘게 깎인 뒤엔 늘
				start_side(Homing.new())
		"purple_barrage":
			var pv := PurpleVolley.new(func(_w: int, _p: Vector2) -> Array[Vector2]: return [BG_GUNS[0], BG_GUNS[1]], 2, 330.0, 2, 0.52)
			_pick("purple_barrage", pv)
		_:
			var ov := Overload.new(REACTOR_POS)
			ov.rings_n = OVERLOAD_RINGS
			_pick("overload", ov)


## 가벼운 부채: 여는 탄막과 곁가지로 쓴다
func _light_fan(c: int, org: Vector2, ppos: Vector2, waves := LIGHT_WAVES, count := LIGHT_COUNT) -> Fan:
	var f := Fan.new(c, org, ppos, false)
	f.wave_n = waves
	f.count = count
	f.wind = 0.5
	return f


func _pick(kind: String, a) -> void:
	last = kind
	last_was_purple = kind in ["rings", "purple_barrage"]
	start_attack(a)


## 탄막 발사점 [발광 번호, 위치]: 살아 있는 후보 중 무작위 둘을 골라 플레이어에게서 더 먼 쪽 (탄이 날아올 시간).
## 후보 = 보조 포탑(살아 있으면) · 회전 포탑 · 배경 포탑 둘 · 닫힌 대구경 포대의 포문 (코어 페이즈는 회전 포탑·배경 포탑)
## 보조 포탑이 살아 있으면 절반은 그 포탑이 쏜다 (부술 이유가 보이게: 부수면 그쪽 탄이 멎는다)
func _emitter(ppos: Vector2) -> Array:
	var cands := [[-1, SPIRE_TOP], [-5, BG_GUNS[0]], [-6, BG_GUNS[1]]]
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
			cands.append([-7, GUN_PORT])
	var a: Array = cands[randi() % cands.size()]
	var b: Array = cands[randi() % cands.size()]
	return a if ppos.distance_to(a[1]) >= ppos.distance_to(b[1]) else b


## 대형 부채의 좌우 발사점 [[번호, 위치, 방향]]: 가끔(페이즈 1) 살아 있는 보조 포탑, 아니면 배경 포탑
func _fan_pair(ppos: Vector2) -> Array:
	var use_bats := phase == 1 and randf() < 0.5
	var out := []
	for k in 2:
		var id := k if use_bats and part_alive(k) else -5 - k
		var org := cannon_origin(id)
		out.append([id, org, nearest_dir(org, ppos, DIRS_DOWN)])
	return out


## 연발 저격 포구: 살아 있는 보조 포탑, 둘 다 부서지면 배경 포탑
func sniper_muzzles() -> Array[int]:
	var out: Array[int] = []
	for i in 2:
		if part_alive(i):
			out.append(i)
	if out.is_empty():
		out.append(-5)
		out.append(-6)
	return out


func sniper_muzzle(id: int) -> int:
	return id if sniper_muzzles().has(id) else sniper_muzzles()[0]


func sniper_next(id: int) -> int:
	var m := sniper_muzzles()
	return m[(m.find(id) + 1) % m.size()]


func cannon_origin(id: int) -> Vector2:
	if id == 0 or id == 1:
		return battery_tip(id)
	match id:
		-5:
			return BG_GUNS[0]
		-6:
			return BG_GUNS[1]
		-7:
			return GUN_PORT
	return SPIRE_TOP


## 발사점 id 의 포신을 angle 로 돌리고 (weight = 한 번에 도는 몫) 탄이 나갈 자리를 돌려준다. 공격 모듈(aim_source)이 부른다
func aim_cannon(id: int, angle: float, weight := 1.0) -> Vector2:
	var k := clampf(weight, 0.0, 1.0)
	if id == 0 or id == 1:
		battery_aim[id] = lerp_angle(battery_aim[id], angle, k)
		aim_hold[id] = AIM_HOLD
	elif emitter_aim.has(id):
		emitter_aim[id] = lerp_angle(emitter_aim[id], angle, k)
		aim_hold[id] = AIM_HOLD
	return cannon_origin(id)


## 조준 각도를 재는 축 (보조 포탑은 받침, 나머지는 발사점 그대로)
func cannon_pivot(id: int) -> Vector2:
	if id == 0 or id == 1:
		return BATTERIES[id]
	return cannon_origin(id)


## 부위가 아닌 발사점의 포신 방향
func emitter_angle(id: int) -> float:
	return emitter_aim.get(id, PI * 0.5)


## 옅은 탄막 발사점 [번호, 위치]: 저격하지 않는 곳 중 플레이어에게서 가장 먼 곳
func drizzle_origin(avoid: int, ppos: Vector2) -> Array:
	var best := -1
	for id in [-5, -6]:
		if id != avoid and ppos.distance_to(cannon_origin(id)) > ppos.distance_to(cannon_origin(best)):
			best = id
	return [best, cannon_origin(best)]


## 유도탄 발사점 [[번호, 위치]]: 페이즈 1은 살아 있는 사일로, 코어 페이즈는 배기구 둘
func homing_origins() -> Array:
	var out := []
	if phase == 3:
		out.append([-1, VENTS[0]])
		out.append([-1, VENTS[1]])
		return out
	for k in 2:
		if part_alive(2 + k):
			out.append([2 + k, SILOS[k] + SILO_MOUTH])
	if out.is_empty():                                  # 포드를 다 부숴도 차례는 쉬지 않는다: 배경 포탑이 잇는다
		out.append([-5, BG_GUNS[0]])
		out.append([-6, BG_GUNS[1]])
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


# ── 그리기 (통일 도트, docs/ART_PIXEL.md) ────────────────
# 그림은 fortress_dots.gd 의 조각을 도트 격자에 맞춰 찍는다. 좌우 대칭 그림이라 기준은 늘 칸 모서리(Dot.corner)다
const SIDE_GUNS := [[Vector2(633, -2227), -0.6, 0], [Vector2(803, -1540), 0.8, 1], [Vector2(977, -837), 0.82, 2], [Vector2(1000, -567), 0.62, 2]]   # 옆 포신: [오른쪽 자리, 쉴 때 올려다보는 각, 크기]
const CIWS := [Vector2(500, -2467), Vector2(707, -1793), Vector2(148, -1080), Vector2(503, -1080), Vector2(770, -1080)]   # 근접 방공포 (오른쪽)
const STACK_TOPS := Vector2(139, -770)       # 굴뚝 끝 (칸)
const BAT_PLATE := -531                      # 포탑 받침 윗줄 (칸): 이 위는 둥근 몸통
const LEAF_SLIDE := 52.0                     # 문짝이 열리며 옆으로 들어가는 칸 수
const CORE_BEAT := 0.6                       # 열린 코어의 맥박 간격 (초): 번쩍임이 1초에 두 번을 넘지 않게


func _draw() -> void:
	_put("body", Vector2.ZERO, 0.0, BODY_TINT_DARK)
	if dead:
		_put("body_off", Vector2.ZERO, 0.0, BODY_TINT_DARK)
	elif phase >= 2:
		_put("body_hot", Vector2.ZERO, 0.0, BODY_TINT_DARK)
	_draw_stacks()
	_draw_bg_guns()
	_draw_ciws()
	_draw_spire()
	_draw_side_guns()
	_draw_gate()
	_draw_gun_port()
	_draw_pipes()
	_draw_batteries()
	_draw_silos()
	_draw_treads()
	_put("ram", Vector2.ZERO, 0.0, BODY_TINT_DARK)
	_draw_core_marks()
	_draw_debris()
	_draw_shards()
	if ink == self:
		draw_front(self)


## 무거운 차체가 궤도 위에서 천천히 가라앉았다 떠오른다
func sway() -> Vector2:
	return sink(18.0, 1.5)


func _hit_tilt_gain() -> float:
	return 1.0


## 부위 그림 한 장 (o = 기준 칸). v 를 주면 단계·각도별 그림에서 고른다
func _put(id: String, o := Vector2.ZERO, v := 0.0, col := Color.WHITE) -> void:
	Dot.put(self, Dots.SHEET, Dots.ONE[id] if Dots.ONE.has(id) else Dot.frame(Dots.SEQ[id], v), o, col)


## 방향 a 로 돌린 부품 (그림은 0~360도, step 도마다 한 장)
func _turn(id: String, p: Vector2, a: float, col := Color.WHITE) -> void:
	var step: float = Dots.SEQ[id]["step"]
	_put(id, Dot.corner(p), fposmod(rad_to_deg(a) + step * 0.5, 360.0) - step * 0.5, col)


## 문틀 안에서 옆으로 밀린 그림: 틀 밖으로 나간 만큼은 잘라 낸다
func _slide(f: Array, left: bool, s: int, col := Color.WHITE) -> void:
	var g := f.duplicate()
	g[2] -= s
	if left:
		g[0] += s
	else:
		g[4] += s
	Dot.put(self, Dots.SHEET, g, Vector2.ZERO, col)


func _paint(runs: PackedVector2Array, col: Color, o: Vector2) -> void:
	draw_set_transform(o * Dot.D)
	Dot.paint(self, runs, col)
	draw_set_transform(Vector2.ZERO)


## 칸 모서리가 가운데인 채운 원 (대칭 그림 위에 얹는 불빛)
static func _orb(r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for y in range(-roundi(r), roundi(r)):
		var x := roundf(sqrt(maxf(0.0, r * r - (y + 0.5) * (y + 0.5))))
		if x > 0.0:
			out.append(Vector2(-x, y + 0.5) * Dot.D)
			out.append(Vector2(x, y + 0.5) * Dot.D)
	return out


## 칸 모서리가 가운데인 팔각 고리 (코어 테두리와 같은 모양)
static func _octagon(r: float, w: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var ro := roundi(r)
	var ri := ro - w
	for y in range(-ro, ro):
		var j := absf(y + 0.5)
		var xo := roundf(minf(ro, ro * 1.4142 - j))
		var xi := roundf(minf(ri, ri * 1.4142 - j)) if j < ri else 0.0
		if xi <= 0.0:
			out.append(Vector2(-xo, y + 0.5) * Dot.D)
			out.append(Vector2(xo, y + 0.5) * Dot.D)
			continue
		for s in [-1.0, 1.0]:
			out.append(Vector2(minf(s * xi, s * xo), y + 0.5) * Dot.D)
			out.append(Vector2(maxf(s * xi, s * xo), y + 0.5) * Dot.D)
	return out


## 쏘기 직전 포구 불빛
func _lamp(p: Vector2, g: float) -> void:
	if g > 0.05 and not dead:
		_paint(_orb(2.0 + 5.0 * g), Pal.AMBER[3], Dot.corner(p))
		_paint(_orb(1.0 + 3.4 * g), Pal.AMBER[5], Dot.corner(p))


## 연기 한 덩이 (칸 좌표, 반지름 칸)
func _puff(p: Vector2, r: float, lit: bool) -> void:
	if r < 2.0:
		return
	var k := 0
	for n in Dots.PUFF_R.size():
		if Dots.PUFF_R[n] <= r + 0.75:
			k = n
	_put("puff" if lit else "puff_dark", p.floor(), k)


## 표적 윤곽: 차지·조준 중에 붉게, 맞은 순간 하얗게
func _rim(id: String, k: float, flash: float) -> void:
	if flash > 0.5:
		_put(id, Vector2.ZERO, 0.0, Pal.BLOOD[7])
	elif k > 0.12:
		_put(id, Vector2.ZERO, 0.0, Pal.BLOOD[4] if k > 0.45 else Pal.BLOOD[3])


## 굴뚝 둘: 불꽃이 일렁이고 연기가 피어오른다
func _draw_stacks() -> void:
	if dead:
		return
	for s in [-1.0, 1.0]:
		var top := Vector2(s * STACK_TOPS.x, STACK_TOPS.y)
		for n in range(5, -1, -1):
			var life := (n + fmod(t * 0.9 + (0.5 if s > 0.0 else 0.0), 1.0)) / 6.0
			_puff(top + Vector2(s * life * 12.0 + sin(n * 1.4 - t * 0.6 + s) * 5.0, -14.0 - life * 78.0), 12.5 * minf(1.0, (1.0 - life) * 1.6), life < 0.45)
		_put("flame", top, int(t * 8.0 + (2.0 if s > 0.0 else 0.0)) % 4)


## 배경 포탑 둘 (부서지지 않는 발사점)
func _draw_bg_guns() -> void:
	for k in 2:
		_turn("bg_gun", BG_GUNS[k], emitter_angle(-5 - k), BODY_TINT_DARK)
		_put("bg", Dot.corner(BG_GUNS[k]), 0.0, BODY_TINT_DARK)
		_lamp(BG_GUNS[k], glow[7 + k])


## 근접 방공포 (잔탄의 출처): 층 난간마다 작은 포탑이 플레이어를 따라 돌고, 가끔 짧게 번쩍인다
func _draw_ciws() -> void:
	for n in CIWS.size() * 2:
		var p: Vector2 = CIWS[n >> 1] * Vector2(1.0 if n % 2 else -1.0, 1.0)
		var a := (look_at - p).angle()
		_turn("ciws", p, a, BODY_TINT_DARK)
		if not dead and int(t * 9.0 + n * 5.0) % 23 == 0:
			CombatArt.DotFx.put(self, CombatArt.DotFx.seq("fire_8", 0.2), p + Vector2.from_angle(a) * 62.0)


## 지붕 회전 포탑: 네 포신이 돌고, 쏠 때는 긴 포신 하나가 겨눈다
func _draw_spire() -> void:
	var c := Dot.corner(SPIRE_TOP)
	var g := glow[4]
	_put("spire", c, fposmod(rad_to_deg(spin) + 1.5, 90.0) - 1.5, BODY_TINT_DARK)
	if g > 0.01 or aim_hold.has(-1):
		_turn("spire_gun", SPIRE_TOP, emitter_angle(-1), BODY_TINT_DARK)
	_put("spire_cap", c, 0.0, BODY_TINT_DARK)
	_lamp(SPIRE_TOP, g)


## 층 옆으로 뻗은 포신들: 플레이어 쪽으로 조금 기울고, 번갈아 헛발을 쏜다 (그림만)
func _draw_side_guns() -> void:
	for n in SIDE_GUNS.size() * 2:
		var gun: Array = SIDE_GUNS[n >> 1]
		var s := 1.0 if n % 2 else -1.0
		var p: Vector2 = gun[0] * Vector2(s, 1.0)
		var a: float = -PI * 0.5 + s * (PI * 0.5 - gun[1])
		a += 0.5 * sin(angle_difference(a, (look_at - p).angle()))       # 기체 쪽으로 조금만 돈다 (등 뒤로 지나가도 휙 뒤집히지 않는다)
		var ph := fmod(t * 0.45 + (n >> 1) * 0.31 + (0.5 if s > 0.0 else 0.0), 1.0)
		var d := Vector2.from_angle(a)
		var kick := 0.0 if dead else 26.0 * maxf(0.0, 1.0 - ph * 8.0)
		_turn("side_gun_%d" % gun[2], p - d * kick, a, BODY_TINT_DARK)
		_put("side_%d" % gun[2], Dot.corner(p), 0.0, BODY_TINT_DARK)
		if not dead and ph < 0.06:
			CombatArt.DotFx.put(self, CombatArt.DotFx.seq("fire_18", ph / 0.06), p + d * (180.0 + 25.0 * gun[2] - kick))


## 코어 포대: 닫히면 전력으로 잠긴 두 문짝, 열리면 안쪽 코어가 맥박 친다 ("여기를 때려라")
func _draw_gate() -> void:
	var c := Dot.corner(REACTOR_POS)
	var open := 1.0 if phase >= 2 else gun_open
	var lit := open > 0.0 and not dead
	var gate_col := Color.WHITE if lit else BODY_TINT_DARK
	if open > 0.0:
		_draw_core_room(c)
	if open < 1.0 or part_alive(BIG):
		var s := roundi(open * LEAF_SLIDE)
		for i in 2:
			_slide(Dots.ONE[("leaf_lit" if lit else "leaf") + ("_r" if i else "_l")], i == 0, s, gate_col)
		for i in 4:                                                    # 자물쇠 네 쪽 = 보조 시스템 넷. 부순 만큼 꺼진다
			_slide(Dots.SEQ["lock_on" if part_alive(i) and not lit and not dead else "lock_off"]["f"][i], i % 2 == 0, s, gate_col)
	_put("gate_lit" if lit else "gate", Vector2.ZERO, 0.0, gate_col)
	if lit and gate_burst > 0.65:                                      # 열리는 순간: 보석 테두리가 한 번 번쩍
		_put("gem_rim", Vector2.ZERO, 0.0, Pal.BLOOD[7])
	var hit := shield_flash if gate_closed() else 0.0
	if hit > 0.0:                                                      # 막힌 자리: 청록 물결
		var at := Dot.cell(REACTOR_POS + shield_hit_n * SHELL_OUT)
		for k in 2:
			_paint(Dot.ring(8.0 + (40.0 + 20.0 * k) * (1.0 - hit), 2.0), Pal.CYAN[4 if hit > 0.6 else (3 if hit > 0.3 else 2)], at)


## 열린 코어: 방, 남은 장갑 조각, 보석
func _draw_core_room(c: Vector2) -> void:
	var beat := 1 if not dead and fmod(core_t, CORE_BEAT) < CORE_BEAT * 0.5 else 0
	_put("room", Vector2.ZERO, beat)
	if dead:
		var k := minf(1.0, death_t / 1.2)
		if k < 1.0:
			for n in 2:
				_paint(_octagon(16.0 + k * (110.0 + 50.0 * n), 3), Pal.BLOOD[6 - int(k * 3.0)], c)
		return
	for u in 8:                                                        # 힘을 모은다: 빛줄기가 코어로 빨려 든다
		if gun_heat > 0.0:
			var d := Vector2.from_angle((u + 0.5) * TAU / 8.0)
			var r := lerpf(102.0, 30.0, fmod(t * 1.8 + u * 0.29, 1.0))
			_paint(Dot.line(d * r, d * (r + 5.0 + 9.0 * gun_heat), 1), Pal.BLOOD[4], c)
	var shake := Vector2(roundf(sin(t * 60.0) * gun_shake * 3.0), 0.0)
	for n in segs_left():
		_put("shard", shake, SEG_ORDER[n])
	_put("gem", shake, beat)
	if gun_recoil > 0.5:
		_lamp(gun_muzzle(), gun_recoil)


## 열려 있는 동안 코어의 박동이 투명한 물결로 퍼지고, 열리는 순간엔 크게 한 번 퍼진다 (색이 없어 공격과 헷갈리지 않는다)
func warp_rings() -> Array[Vector4]:
	if dead or (phase < 2 and gun_open <= 0.0):
		return []
	var c := position + REACTOR_POS
	if gate_burst > 0.0:
		return [Vector4(c.x, c.y, (50.0 + 130.0 * (1.0 - gate_burst)) * Dot.D, 2.0)]
	var u := fmod(core_t, CORE_BEAT) / CORE_BEAT
	return [Vector4(c.x, c.y, (54.0 + 34.0 * u) * Dot.D, 2.0 if u < 0.5 else 1.0)]


## 닫힌 코어 포대 아래 작은 포문, 코어 페이즈의 배기구 둘
func _draw_gun_port() -> void:
	if part_alive(BIG) and phase == 1:
		_turn("port_gun", GUN_PORT, emitter_angle(-7))
	_put("port", Dot.corner(GUN_PORT))
	_lamp(GUN_PORT, glow[9])
	if phase >= 2:
		for v in VENTS:
			_lamp(v, glow[4])
	if glow[6] > 0.05 and not dead:                                    # 동심원 파동 (패리 불가): 보랏빛이 모여든다
		for k in 8:
			var d := Vector2.from_angle((k + 0.5) * TAU / 8.0)
			var r := lerpf(110.0, 52.0, fmod(t * 1.6 + k * 0.37, 1.0))
			_paint(Dot.line(d * r, d * (r + 5.0 + 7.0 * glow[6]), 2), Pal.VIOLET[5], Dot.corner(REACTOR_POS))


## 보조 포탑: 쌍포신이 플레이어를 겨눈다. 부서지면 찢긴 받침만 남는다
func _draw_batteries() -> void:
	for i in 2:
		var id := "bat_r" if i else "bat_l"
		if not part_alive(i):
			_draw_wreck(id, BATTERIES[i])
			continue
		_put(id + "_back")
		_put(id)
		_draw_hurt(i, id)
		_turn("bat_gun", BATTERIES[i], battery_aim[i])
		_draw_hurt(i, id, BAT_PLATE)                                     # 포신은 받침 앞, 둥근 몸통 뒤
		_lamp(battery_tip(i), glow[i])
		_draw_part_state(i, id)


## 유도탄 포드: 쏠 차례면 탄두가 밀려 올라온다
func _draw_silos() -> void:
	for k in 2:
		var id := "silo_r" if k else "silo_l"
		var i := 2 + k
		if not part_alive(i):
			_draw_wreck(id, SILOS[k])
			continue
		_put(id + "_back")
		_put(id + "_heads", Vector2(0, -roundf(5.0 * minf(1.0, glow[i] * 1.5))))
		_put(id)
		_draw_hurt(i, id)
		_draw_part_state(i, id)


## 부위의 금 (1 금, 2 이상 갈라짐). bottom 을 주면 부위 그림까지 그 줄(칸) 위쪽만 다시 덮는다
func _draw_hurt(i: int, id: String, bottom := 0) -> void:
	var fs := []
	if bottom < 0:
		fs.append(Dots.ONE[id])
	if part_stage[i] > 0:
		fs.append(Dot.frame(Dots.SEQ[id + "_hurt"], part_stage[i]))
	for f in fs:
		var g: Array = f.duplicate()
		if bottom < 0:
			g[3] = mini(g[3], bottom - g[5])
		if g[3] > 0:
			Dot.put(self, Dots.SHEET, g)


## 표적 윤곽과, 거의 부서졌을 때(3단계)의 연기
func _draw_part_state(i: int, id: String) -> void:
	var st: int = part_stage[i]
	if phase == 1 and not dead:
		_rim(id + "_rim", rim_color(i).a, part_flash[i])
	if st >= 3 and not dead:
		_draw_part_smoke(part_pos(i) / Dot.D)


func _draw_wreck(id: String, p: Vector2) -> void:
	_put(id + "_dead", Vector2.ZERO, 0.0, BODY_TINT_DARK)
	if not dead:
		_draw_part_smoke(p / Dot.D)


func _draw_part_smoke(p: Vector2) -> void:
	for k in 4:
		var life := fmod(t * 0.6 + k * 0.25, 1.0)
		_puff(p + Vector2(sin(k * 1.7 + t) * 4.0, -8.0 - life * 48.0), 7.2 * sin(PI * sqrt(life)), life < 0.5)


## 전력 도관: 살아 있는 장치에서 문의 자물쇠로 빛이 흐른다. 닫힌 문을 때리면 네 줄기가 한꺼번에 문으로 달린다
func _draw_pipes() -> void:
	var hit := shield_flash if gate_closed() else 0.0
	for i in 4:
		if not part_alive(i):
			_put("pipe_dead_%d" % i, Vector2.ZERO, 0.0, BODY_TINT_DARK)
			if not dead and int(t * 11.0 + i * 3) % 5 < 2:             # 끊긴 끝에서 튀는 불꽃
				var e := _path_at(Dots.PIPES[i], 0.13).floor() + Vector2(0, 14)
				_paint(Dot.line(Vector2(0, 0), Vector2.from_angle(PI * 0.5 + sin(t * 37.0 + i)) * 8.0, 2), Pal.CYAN[4], e)
			continue
		_put("pipe_%d" % i, Vector2.ZERO, 0.0, BODY_TINT)
		if gate_closed():
			_put("flow_%d" % i, Vector2.ZERO, int(t * 7.0) % 5, BODY_TINT)
		if hit > 0.0:
			var p := _path_at(Dots.PIPES[i], (1.0 - hit) * 1.4).round()
			_paint(_orb(6.0), Pal.CYAN[4], p)
			_paint(_orb(4.0), Pal.CYAN[5], p)


## 꺾은선 pts 의 길이 비율 u 자리
static func _path_at(pts: Array, u: float) -> Vector2:
	var total := 0.0
	for j in range(1, pts.size()):
		total += pts[j - 1].distance_to(pts[j])
	var left := clampf(u, 0.0, 1.0) * total
	for j in range(1, pts.size()):
		var seg: float = pts[j - 1].distance_to(pts[j])
		if left <= seg:
			return pts[j - 1].lerp(pts[j], left / seg)
		left -= seg
	return pts[pts.size() - 1]


## 무한궤도: 제자리에서 천천히 돌며 바닥을 긁어 불똥이 튄다
func _draw_treads() -> void:
	_put("treads", Vector2.ZERO, 0 if dead else int(t * 5.0) % 10, BODY_TINT_DARK)
	if dead:
		return
	for n in 6:
		var s := 1.0 if n % 2 else -1.0
		var ph := fmod(t * 1.8 + n * 0.17, 1.0)
		var at := Vector2(s * (90.0 + 75.0 * (n >> 1) - ph * 43.0), -5.0 - ph * 32.0 + ph * ph * 38.0)
		_paint(_orb(2.0 - ph), Pal.AMBER[4 if ph < 0.5 else 3], at.round())


## 때려야 할 코어의 윤곽: 차지·조준 중 붉게, 맞은 순간 하얗게. 닫힌 문은 표시하지 않는다 (때려도 튕긴다)
func _draw_core_marks() -> void:
	if dead:
		return
	if phase == 1:
		if gun_exposed:
			_rim("gem_rim", rim_color(BIG).a, part_flash[BIG])
		return
	var near := REACTOR_POS.distance_to(focus_from) <= focus_reach + 200.0
	_rim("gem_rim", maxf(core.flash, focus_glow * (1.0 if near else 0.35)), core.flash)


## 떨어지는 장갑 조각: 검은 테두리 한 겹 + 왼쪽 위에서 빛 받는 모서리
func _draw_shards() -> void:
	for sd in shards:
		var pts := PackedVector2Array()
		for q in sd["pts"]:
			pts.append(((sd["pos"] as Vector2) / Dot.D).round() + q.rotated(sd["rot"]) / Dot.D)
		for lit in Geometry2D.offset_polygon(pts, -1.2):
			for edge in Geometry2D.offset_polygon(lit, 1.2):        # 다시 부풀려 뾰족한 꼬리를 자른다
				Dot.paint(self, Dot.poly(edge), Pal.IRON[0])
			Dot.paint(self, Dot.poly(lit), Pal.IRON[6])
		for face in Geometry2D.offset_polygon(pts, -2.6):
			Dot.paint(self, Dot.poly(Transform2D(0.0, Vector2(0.7, 0.7)) * face), Pal.IRON[4])


## 떨어져 나간 포신(긴 것)과 포드 조각
func _draw_debris() -> void:
	for d in debris:
		var half: Vector2 = d["half"]
		var a := half.angle() + float(d["rot"])
		if half.length() > 60.0:
			_turn("bat_gun", d["pos"] - half.rotated(d["rot"]), a)
		else:
			_turn("chunk", d["pos"], a)


## 진행할수록 사나워진다: 부위 파괴·코어 피해만큼 패턴이 빨라진다 (움찔 감속은 그대로)
func pattern_scale() -> float:
	return super() * (1.0 + FURY_PART * (part_count() - parts_left()) + FURY_CORE * core.frac())
