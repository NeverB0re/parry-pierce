extends "res://scripts/colossus_base.gd"
## 콜로서스 ⑤ 모함 (소환형). 기획: docs/BOSS_carrier.md
## 거대한 항공모함이 경기장 위쪽에 정박해 있다 — 배경이라 닿지 않지만 화면 위쪽을 가득 채우고 화면을 따라 천천히 움직인다 (ship_to_world, 원근).
## 플레이어가 실제로 싸우는 상대는 모함이 내보낸 드론 편대 셋(편대장 + 편대원 둘, 모두 9기)이다. 싸움은 두 막 (v0.228):
## 1막 차륜전: 한 편대만 앞에 나와 결판날 때까지 싸운다 (첫 편대 = 탄막, 나머지 둘은 무작위 순서). 다른 편대는 모함 앞을 작고 어둡게 날며
##   맞지도 겨눠지지도 않고, 성긴 지원 사격만 한다. 앞에 나온 편대는 플레이어 위쪽·옆쪽에 천천히 옮기는 자리를 잡고, 편대원 둘이 편대장 앞을 오가며 번갈아 가린다.
##   편대의 결판은 두 갈래: 편대장을 먼저 쓰러뜨리면 → 튕겨 나가며 편대원들과 차례로 부딪혀 편대가 전멸하고 편대장은 모함에 처박힌다 (지원 사격 없음, 결승에 반파된 채 나온다).
##   편대원을 먼저 다 잡으면 → 편대장이 모함 쪽으로 달아나 지원 사격을 한다 (결승에 멀쩡하게 나온다).
## 2막 혼성 포위: 편대장 셋이 납작한 타원으로 플레이어를 둘러싸고 저격 → 창 돌격 → 고리 파동을 이어 친다 (혼자 남은 편대장의 강화판). 모함은 포격을 멈춘다.
## 편대마다 패턴 셋 = 편대 패턴 둘 + 편대장 패턴 하나 (squad_*.gd). 편대장 패턴은 세 차례 안에 한 번은 나온다:
##   탄막 편대(금): 조준 부채 / 조준 연사 / 편대장 저격
##   돌격 편대(진홍, 근접 → 요격): 나란히 돌진 / 연속 돌진 / 편대장 창 돌격
##   결계 편대(보라, 패리 불가 → 퍼펙트 회피): 조여 드는 그물 / 꿰뚫는 창 / 편대장 고리 파동
## 모함 본체도 쏜다: 대형 포탄 한 발(터지며 잔탄) ↔ 주포(겨누는 아주 굵은 패리 불가 광선 한 줄기). 겹쳐도 되는 편대 패턴과는 함께 나오고
## (대형 포탄 = 탄막·결계 편대와, 주포 = 탄막 편대와), 아니면 따로 차례를 받는다. 돌격(근접)과는 절대 겹치지 않는다. 편대가 바뀌는 사이도 대형 포탄이 메운다.
## 지원 사격: 뒤에 있는 드론이 성긴 주황 잔탄 셋(지형)과 금색 탄 한 발(패리 연료)을 번갈아. 돌격 편대 앞에서는 금탄만, 근접·저격 중과 모함 패턴이 겹친 동안에는 쉰다.
## 편대가 하나 결판날 때마다 다음 편대가 사나워지고 (패턴 +15%, 탄 +8%), 모함은 더 기울고 가라앉으며 그 편대의 격납고가 터진다.
## 드론 = 외부 시스템. 약한 일격(돌진·차지)은 흠집(1)만 — 패턴을 파훼한 일격(리버스 드라이브·요격·동조)으로 부순다.
## 부서진 드론은 맞은 쪽으로 튕겼다가 원근으로 작아지며 모함으로 날아가 선체에 꽂혀 불탄다 (꽂힌 자리 = 체력 표시).
## 결승의 편대장 셋을 다 잡으면 갑판이 갈라지며 코어가 떨어져 나와 경기장으로 내려오고(CORE_POS), 최후의 발악(금빛 탄막의 바다)이 시작된다.
## 이때 코어는 리버스 드라이브 한 방이면 터지고, 돌진·차지는 튕겨 나온다 (반사탄도 안 들어간다).
## 바닥 y=0 (궤도 무대: 대기권 경계), 위쪽이 음수.

const ArmoredCore := preload("res://scripts/armored_core.gd")
const SquadGun := preload("res://scripts/attacks/squad_gun.gd")
const SquadRush := preload("res://scripts/attacks/squad_rush.gd")
const SquadVeil := preload("res://scripts/attacks/squad_veil.gd")
const CarrierShell := preload("res://scripts/attacks/carrier_shell.gd")
const CarrierCannon := preload("res://scripts/attacks/carrier_cannon.gd")
const OpenBarrage := preload("res://scripts/attacks/open_barrage.gd")

# ── 편대 ───────────────────────────────────────────────
const SQUADS := 3
const PER := 3                               # 편대당 기체 수 (0번 = 편대장)
const SQUAD_KIND := ["gun", "rush", "veil"]
const SQUAD_MODES := {"gun": ["fan", "stream", "snipe"], "rush": ["line", "chain", "lance"], "veil": ["net", "cross", "pulse"]}   # 마지막 = 편대장 패턴
const SQUAD_COL := [Color(1.0, 0.8, 0.35), Color(1.0, 0.24, 0.18), Color(0.85, 0.3, 0.75)]   # 금 / 진홍 / 보라 (색 규칙)
const LEADER_HP := 70                        # 편대장 (1막). 편대원 둘을 다 잡는 것과 같은 양이라 어느 길이든 걸리는 시간이 비슷하다
const WING_HP := 35                          # 편대원 하나
const FINAL_FLED := 42                       # 결승: 달아났던 편대장 (멀쩡하다)
const FINAL_HURT := 28                       # 결승: 모함에 처박혔던 편대장 (반파)
const ARMOR_HP := SQUADS * (LEADER_HP + (PER - 1) * WING_HP + FINAL_FLED)   # 1막 + 결승 체력 합 (게이지·플레이 기록용)
const CHIP := 1                              # 약한 일격(돌진·차지)은 이만큼만
const WING_SIZE := 62.0                      # 편대원 그림 크기
const LEADER_SIZE := 96.0                    # 편대장 그림 크기 (육중한 지휘기)
const WING_R := 50.0                         # 판정 반지름
const LEADER_R := 74.0

# ── 편대의 자리 ────────────────────────────────────────
enum { REAR, FRONT, CRASHING, CRASHED, FLED }   # 편대 상태: 뒤에서 대기 / 앞에서 싸움 / 편대장이 튕겨 나가며 충돌 중 / 전멸(편대장은 모함에 처박힘) / 편대장이 달아남
const ENTER_TIME := 0.9                      # 앞(결승은 포위 자리)으로 나오는 시간. 다 나오기 전에는 맞지 않는다
const FRONT_R := 560.0                       # 앞에 나온 편대는 플레이어에서 이만큼 떨어져
const FRONT_SWING := 62.0                    # 머리 위에서 좌우로 이만큼(도)까지만 옮긴다 (아래쪽 자리는 쓰지 않는다)
const FRONT_SPEED := 180.0                   # 자리를 옮기는 빠르기 (u/s). 플레이어가 멀리 가 버리면 그만큼 빨라진다
const LEADER_BACK := 110.0                   # 편대장은 편대원 뒤
const WEAVE := 200.0                         # 편대원 둘이 편대장 앞을 이만큼 좌우로 오간다 (번갈아 가려서 편대장을 바로 노릴 틈이 절반쯤 난다)
const WEAVE_SPEED := 1.25                    # 〃 빠르기 (rad/s)
const REAR_SLOTS := [Vector2(-980, -370), Vector2(120, -370)]   # 뒤에 있는 편대의 자리 (선체 기준, 갑판 위 하늘)
const REAR_SCALE := 0.5                      # 뒤에 있는 드론은 작게
const FINAL_R := Vector2(760, 520)           # 결승 포위 타원 (아래쪽 체력바에 닿지 않게 납작하다)
const FINAL_SPIN := 0.25                     # 〃 회전 (rad/s)
const CRASH_LEG := 0.32                      # 튕겨 나간 편대장이 다음 편대원에 부딪히기까지
const MOVE_K := 4.0                          # 드론이 원하는 자리로 미끄러지는 빠르기
const MOVE_K_FAR := 2.6                      # 〃 앞뒤로 오가는 동안 (날아가는 길이 보이게)
const ARENA := Rect2(-1150, -3000, 2300, 2780)

# ── 모함 (배경) ────────────────────────────────────────
const SHIP_ANCHOR := Vector2(0, -2600)      # 모함이 정박한 곳 (월드). 실제로 그리는 자리는 화면 쪽으로 당겨진다 (원근)
const SHIP_PAR := 0.35                       # 화면 가운데에서 SHIP_ANCHOR 쪽으로 이만큼 (작을수록 멀리 있어 화면에 붙어 있다)
const SHIP_SCALE := 0.8                      # 멀리 있지만 화면을 가득 채울 만큼 거대하다
const TILT := [0.0, 3.0, 6.0, 10.0]          # 편대가 결판날 때마다 모함이 뱃머리 쪽으로 기운다 (도)
const SINK := [0.0, 40.0, 90.0, 150.0]       # 〃 가라앉는다 (월드)
const DECK_CORE := Vector2(0, 40)            # 갑판 속 코어 자리 (선체 기준)
const VIEW_MID := -1500.0                   # 코어가 나오기 전 카메라가 끌리는 높이
const CORE_POS := Vector2(0, -2050)          # 떨어져 나온 코어가 내려와 머무는 곳 (월드, 최후의 발악)
const CORE_R := 60.0
const HANGARS := [Vector2(-760, 70), Vector2(0, 100), Vector2(760, 70)]   # 편대마다 격납고 (선체 기준)
const CANNON_BASE := Vector2(1240, 250)      # 뱃머리 아래 주포 포탑 (선체 기준)
const CANNON_LEN := 486.0                    # 포가 중심 → 포구 제동기 끝 (GUN_LEN + 제동기)
const GUN_LEN := 430.0                       # 포신 길이 (탄막 요새 v0.72 의 거대 포와 같은 생김새: 각진 포가 + 네모 포신 셋 + 슬롯 제동기)
const C_GUN_FACE := Color(0.13, 0.125, 0.13)
const C_GUN_SIDE := Color(0.07, 0.068, 0.075)
const BARRIER_R := 120.0                     # (open_barrage) 코어 둘레에서 탄이 나오는 반지름의 두 배

# ── 공격 고르기 ────────────────────────────────────────
const GAP := Vector2(0.1, 0.2)               # 차례 사이 (짧게: 화면이 비지 않게, v0.106)
const OVERLAP := {"big_shell": ["gun", "veil"], "cannon": ["gun"]}   # 모함 패턴이 함께 나와도 되는 편대 (위협 두 종류 이하, 보라 둘·근접과 겹침 없음)
const OVERLAP_DELAY := 0.8                   # 함께 나올 때 모함 패턴은 편대 패턴보다 조금 늦게
const LEAD_DUE := 2                          # 편대장 패턴이 이만큼 차례를 건너뛰었으면 다음은 반드시 편대장 패턴 (편대장을 노릴 틈)
const FURY_TEMPO := 0.15                     # 결판난 편대 하나마다 다음 편대의 패턴 속도
const FURY_BOLT := 0.08                      # 〃 탄 속도
const FURY_MAX := 2                          # 결승도 마지막 편대만큼만 사납다
const HARASS_EVERY := Vector2(2.2, 3.2)      # 지원 사격 간격 (결판난 편대마다 짧아진다)
const HARASS_VEIL := 1.3                     # 결계 편대가 앞에 있으면 지원 사격을 더 성기게
const HARASS_WIND := 0.45                    # 쏘기 전 그 드론이 빛난다
const HARASS_SPEED := 290.0                  # 금탄 (결승의 편대장)
const HARASS_FAR := 380.0                    # 〃 뒤에서 쏠 때 (멀리서 오므로 더 빠르게)
const RUSH_CLEAR := 450.0                    # 돌격은 플레이어 둘레 이만큼에 남은 탄이 없을 때만 시작
const RUSH_WAIT := 2.0                       # 돌격이 탄이 비키길 기다리는 최대 시간
const COVER_SPEED := 215.0                   # 지원 잔탄(주황)은 느리게
const COVER_SPREAD := 0.34                   # 〃 세 발 사이 각도 (몸이 넉넉히 지나간다)

# ── 색 ─────────────────────────────────────────────────
const C_HULL := Color(0.17, 0.19, 0.24)
const C_HULL_DARK := Color(0.09, 0.1, 0.13)
const C_HULL_LIT := Color(0.26, 0.29, 0.35)
const C_RIM := Color(0.5, 0.56, 0.66)
const C_HAZE := Color(0.03, 0.04, 0.08)
const C_LIGHT := Color(1.0, 0.75, 0.4)
const C_WINDOW := Color(0.6, 0.8, 1.0)
const C_CORE := Color(1.0, 0.5, 0.25)
const C_DRONE := Color(0.22, 0.24, 0.3)
const C_DRONE_DARK := Color(0.1, 0.11, 0.15)

var deployed := false                        # 편대가 격납고에서 출격했는가 (스테이지 시작: 플레이어가 날아오르면 출격. 부활 땐 이미 나와 있다)
var act := 1                                 # 1 = 차륜전, 2 = 편대장 셋의 결승
var squad_state: Array[int] = [REAR, REAR, REAR]
var squad_order: Array[int] = [0, 1, 2]      # 앞에 나오는 순서
var front := -1                              # 앞에 나온 편대 (-1 = 교대 중·결승)
var enter_t := 0.0                           # 앞(결승 자리)으로 나온 지 얼마나
var front_p := Vector2(0, -2000)             # 앞에 나온 편대의 자리 (월드)
var front_ph := 0.0                          # 〃 좌우로 옮기는 위상
var crash := {}                              # 튕겨 나가는 편대장 {s, t, from, wings}
var wreck: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]   # 처박힌 편대장의 자리 (선체 기준)
var tilt := 0.0                              # 모함이 기운 각도 (rad)
var ship_drop := 0.0
var final_a := 0.0
var final_next := 0                          # 결승에서 다음에 칠 편대장
var squad_t0 := 0.0                          # 지금 편대와 싸우기 시작한 시각 (플레이 기록용)
var squad_log: Array[Dictionary] = []        # 결판 기록 {squad, how, sec} (telemetry.gd 가 한 줄로 적는다)
var dpos: Array[Vector2] = []                # 드론 위치
var dwant: Array[Vector2] = []               # 드론이 가려는 자리
var dcmd: Array[bool] = []                   # 이번 프레임에 공격이 자리를 정해 주었나 (아니면 제자리)
var daim: Array[float] = []                  # 드론이 바라보는 방향
var daim_want: Array[float] = []
var dglow: Array[float] = []                 # 곧 쏜다 (빛)
var dscale: Array[float] = []                # 그림 크기 (뒤에 있으면 작다)
var active := -1                             # 지금 차례인 편대 (-1 = 모함 차례·쉬는 중)
var last_mode: Array[String] = ["", "", ""]
var lead_skip: Array[int] = [0, 0, 0]        # 편대장 패턴을 건너뛴 차례 수
var squad_turn := true                       # 다음이 편대 차례인가 (모함 차례와 번갈아)
var last_ship := ""
var ship_want := ""                          # 다음 모함 패턴
var ship_twice := false                      # 대형 포탄이 방금 두 번 이어졌다
var harass_t := 2.5                          # 다음 지원 사격까지
var rush_wait := 0.0                        # 돌격이 탄이 비키길 기다린 시간
var harass_i := -1                           # 지원 사격을 준비 중인 드론 (-1 = 없음)
var harass_wind := 0.0
var harass_gold := false                     # 이번 지원 사격이 금탄인가 (주황 잔탄과 번갈아)
var flung: Array[Dictionary] = []            # 부서져 모함으로 날아가는 드론 {from, dir, t, to(선체 기준), i}
var burns: Array[Dictionary] = []            # 선체에 꽂혀 타는 자리 {pos(선체 기준), t}
var cannon_aim := PI * 0.5                   # 주포 포신 방향
var cannon_glow := 0.0
var cannon_recoil := 0.0                     # 쏜 순간 포신이 뒤로 밀린다
var hull_shake := 0.0
var shield_flash := 0.0                      # 코어에 약한 일격이 튕김 (main 이 채운다)
var shield_hit_n := Vector2.UP


func _init() -> void:
	open_time = 2.8                              # 금이 번지고 → 선체가 갈라지고 → 코어가 나온다
	attack_gap = GAP
	core_assist_r = 150.0
	bolt_speedup_core = 0.0


func _ready() -> void:
	var outline := []
	for k in 16:
		outline.append(Vector2.from_angle(k * TAU / 16.0) * CORE_R * 1.5)
	core = ArmoredCore.new(self, CORE_POS, outline, ARMOR_HP, Rect2(), 0, 53)
	reset()


func reset() -> void:
	squad_state = [REAR, REAR, REAR]              # 부위 체력(part_max_hp)이 편대 상태를 보므로 super 보다 먼저
	act = 1
	super()
	var rest: Array[int] = [1, 2]                # 첫 편대는 패리 연료가 많은 탄막 편대, 나머지 둘은 무작위
	if randf() < 0.5:
		rest.reverse()
	squad_order = [0, rest[0], rest[1]]
	front = -1
	enter_t = 0.0
	crash = {}
	tilt = 0.0
	ship_drop = 0.0
	final_a = -PI * 0.5
	final_next = 0
	squad_t0 = 0.0
	squad_log.clear()
	dpos.clear()
	dwant.clear()
	dcmd.clear()
	daim.clear()
	daim_want.clear()
	dglow.clear()
	dscale.clear()
	for i in part_count():
		var h := _hangar_pos(i)
		dpos.append(h)                           # 격납고에서 쏟아져 나온다
		dwant.append(h)
		dcmd.append(false)
		daim.append(PI * 0.5)
		daim_want.append(PI * 0.5)
		dglow.append(0.0)
		dscale.append(0.2)
	front_p = look_at + Vector2(0, -FRONT_R)
	front_ph = 0.0
	deployed = false
	active = -1
	last_mode = ["", "", ""]
	lead_skip = [0, 0, 0]
	squad_turn = true
	last_ship = ""
	ship_want = ""
	ship_twice = false
	harass_t = 2.5
	rush_wait = 0.0
	harass_i = -1
	harass_wind = 0.0
	harass_gold = false
	flung.clear()
	burns.clear()
	cannon_aim = PI * 0.5
	cannon_glow = 0.0
	cannon_recoil = 0.0
	hull_shake = 0.0
	shield_flash = 0.0


# ── 드론 (외부 시스템) ─────────────────────────────────
func part_count() -> int:
	return SQUADS * PER


func squad_of(i: int) -> int:
	return i / PER


func is_leader(i: int) -> bool:
	return i % PER == 0


func leader_of(s: int) -> int:
	return s * PER


func _hangar_pos(i: int) -> Vector2:
	return ship_to_world(HANGARS[squad_of(i)]) + Vector2((i % PER - 1) * 50.0, 0)


## 앞에 나온 편대와 결승의 편대장만 노려지고 맞는다 (격납고 안·뒤에서 지원 중·나오는 중·튕겨 나가는 중에는 아니다)
func part_targetable(i: int) -> bool:
	if not deployed or not part_alive(i) or enter_t < ENTER_TIME:
		return false
	return act == 2 or squad_state[squad_of(i)] == FRONT


func part_max_hp(i: int) -> int:
	if not is_leader(i):
		return WING_HP
	return FINAL_FLED if squad_state[squad_of(i)] == FLED else LEADER_HP   # 처박혔던 편대장은 반파된 모습 그대로 나온다


func part_pos(i: int) -> Vector2:
	return dpos[i] if i < dpos.size() else Vector2.ZERO


func part_radius(i: int) -> float:
	return LEADER_R if is_leader(i) else WING_R


func drone_pos(i: int) -> Vector2:
	return dpos[i]


## 편대 s 의 살아 있는 기체 (편대장 먼저)
func squad_alive(s: int) -> Array:
	var out := []
	if s < 0:
		return out
	for k in PER:
		var i := s * PER + k
		if part_alive(i):
			out.append(i)
	return out


func squad_center(s: int) -> Vector2:
	var ids := squad_alive(s)
	if ids.is_empty():
		return look_at
	var c := Vector2.ZERO
	for i in ids:
		c += dpos[i]
	return c / ids.size()


## 공격이 드론을 그 자리로 보낸다 (미끄러져 간다)
func want_drone(i: int, p: Vector2) -> void:
	dwant[i] = _in_arena(p)
	dcmd[i] = true


## 공격이 드론을 그 자리에 바로 둔다 (겨누고 멈춤·들이받기·결계 대형)
func hold_drone(i: int, p: Vector2) -> void:
	dpos[i] = _in_arena(p)
	dwant[i] = dpos[i]
	dcmd[i] = true


func aim_drone(i: int, a: float) -> void:
	daim_want[i] = a


func set_drone_glow(i: int, v: float) -> void:
	dglow[i] = maxf(dglow[i], v)


func _in_arena(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, ARENA.position.x, ARENA.end.x), clampf(p.y, ARENA.position.y, ARENA.end.y))


## 드론 i 의 제자리: 앞에 나온 편대 / 뒤에서 지원하는 편대 / 결승 포위
func home_slot(i: int) -> Vector2:
	var s := squad_of(i)
	if act == 2:
		return _in_arena(final_slot(s))
	match squad_state[s]:
		FRONT:
			return _in_arena(front_slot(i))
		CRASHED:
			return ship_to_world(wreck[s])
	return rear_slot(i)


## 앞에 나온 편대: 편대장은 뒤에서 버티고, 편대원 둘이 그 앞을 좌우로 오가며 번갈아 가린다 (한 기가 가운데를 지날 때 다른 기는 끝에 있다)
func front_slot(i: int) -> Vector2:
	var d := (front_p - look_at).normalized()
	if d.length() < 0.1:
		d = Vector2.UP
	var k := i % PER
	var p := front_p
	if k == 0:
		p += d * LEADER_BACK
	else:
		p += d.orthogonal() * WEAVE * sin(t * WEAVE_SPEED + (k - 1) * PI * 0.5) + d * (k - 1.5) * 50.0
	return p + Vector2(sin(t * 2.1 + i), cos(t * 1.8 + i * 0.7)) * 10.0


## 뒤에 있는 편대: 모함 갑판 위 하늘을 작게 떠다닌다 (모함과 함께 움직인다)
func rear_slot(i: int) -> Vector2:
	var s := squad_of(i)
	var n := 0                                   # 뒤에 있는 편대들 가운데 몇 번째인가
	for q in s:
		n += 1 if squad_state[q] == REAR or squad_state[q] == FLED else 0
	var c: Vector2 = REAR_SLOTS[n % REAR_SLOTS.size()] + Vector2(sin(t * 0.5 + s * 2.0) * 130.0, cos(t * 0.8 + s) * 35.0)
	var k := i % PER
	return ship_to_world(c + Vector2([0.0, -170.0, 170.0][k], [0.0, 70.0, 70.0][k]))


## 결승: 편대장 셋이 플레이어를 가운데 둔 납작한 타원 위를 돈다
func final_slot(s: int) -> Vector2:
	var a := final_a + s * TAU / SQUADS
	var r := FINAL_R * (1.0 + 0.06 * sin(t * 0.9 + s))
	return look_at + Vector2(cos(a) * r.x, sin(a) * r.y)


## 플레이어에서 v 쪽으로 물러설 때의 방향: 1막에서는 플레이어 아래쪽에 서지 않고, 결승에서는 비스듬한 아래까지만 (하단 체력바에 가리지 않게)
func upper_dir(v: Vector2) -> Vector2:
	var d := v.normalized()
	if d.length() < 0.1:
		return Vector2.UP
	if act == 1 and d.y > -0.25 and look_at.y > ARENA.position.y + 400.0:
		return Vector2(0.968 if d.x >= 0.0 else -0.968, -0.25)
	if act == 2 and d.y > 0.5:
		return Vector2(0.866 if d.x >= 0.0 else -0.866, 0.5)
	return d


## 앞에 나온 편대의 자리를 옮긴다: 플레이어 머리 위에서 좌우로 천천히. 플레이어가 멀리 가 버리면 서둘러 따라간다
func _step_front(dt: float) -> void:
	front_ph += dt * 0.32
	var a := -PI * 0.5 + deg_to_rad(FRONT_SWING) * sin(front_ph)
	var goal := _in_arena(look_at + Vector2.from_angle(a) * FRONT_R)
	if goal.distance_to(look_at) < FRONT_R * 0.75:   # 경기장 꼭대기: 머리 위에 자리가 없으면 옆으로
		goal.x = look_at.x + FRONT_R * (-1.0 if look_at.x > 0.0 else 1.0)
	front_p = front_p.move_toward(goal, (FRONT_SPEED + maxf(0.0, front_p.distance_to(goal) - 200.0) * 2.5) * dt)


## 편대장 패턴 동안 편대원 i 의 자리: 앞으로 나선 편대장의 좌우 조금 뒤 (자리를 내주고 붙어 따라간다)
const ESCORT_SIDE := 170.0
const ESCORT_BACK := 70.0


func escort_slot(i: int) -> Vector2:
	var l := dpos[leader_of(squad_of(i))]
	var d := (look_at - l).normalized()
	if d.length() < 0.1:
		d = Vector2.DOWN
	var sd := 1.0 if i % PER == 1 else -1.0
	return l - d * ESCORT_BACK + d.orthogonal() * ESCORT_SIDE * sd


## 약한 일격은 흠집만. 1막의 편대장은 부서지는 대신 튕겨 나가며 편대를 무너뜨리고, 편대원이 다 부서지면 편대장이 달아난다 (편대마다 결판은 한 번)
func damage_part(i: int, dmg: int) -> bool:
	if not part_targetable(i):
		return false
	if dmg > 0 and dmg < FLINCH_DMG:
		dmg = CHIP
	var s := squad_of(i)
	var broke := false
	if act == 1 and is_leader(i) and part_hp[i] - dmg <= 0:
		part_flash[i] = 1.0
		emit(Ev.PART_BREAK, dpos[i])
		_start_crash(s)
		broke = true
	else:
		broke = super(i, dmg)
		if broke and act == 1 and squad_alive(s).size() == 1:
			_start_flee(s)
	_sync_core()
	return broke


## 남은 체력: 아직 결판나지 않은 편대는 결승 몫까지 (편대장이 달아나 체력을 되찾아도 게이지가 거꾸로 차지 않는다)
func hp_left() -> int:
	var hp := 0
	for v in part_hp:
		hp += maxi(0, v)
	if act == 1:
		for s in SQUADS:
			hp += FINAL_FLED if squad_state[s] == REAR or squad_state[s] == FRONT else 0
	return hp


func _sync_core() -> void:
	core.armor_hp = hp_left()


# ── 편대의 결판 ────────────────────────────────────────
## 편대장을 먼저 쓰러뜨렸다: 튕겨 나간 편대장이 남은 편대원에 차례로 부딪힌다 (_step_crash)
func _start_crash(s: int) -> void:
	var l := leader_of(s)
	var wings := squad_alive(s)
	wings.erase(l)
	wings.sort_custom(func(a, b): return dpos[a].distance_to(dpos[l]) < dpos[b].distance_to(dpos[l]))
	crash = {"s": s, "t": 0.0, "from": dpos[l], "wings": wings}
	part_hp[l] = FINAL_HURT
	part_stage[l] = _part_stage_of(l)
	_resolve(s, CRASHING, "crash")


## 편대원이 다 부서졌다: 편대장은 모함 쪽으로 달아나 지원 사격을 한다
func _start_flee(s: int) -> void:
	var l := leader_of(s)
	_resolve(s, FLED, "flee")
	part_hp[l] = FINAL_FLED
	part_stage[l] = 0


## 편대 하나가 결판났다: 그 편대의 공격을 거두고, 모함이 기울며 격납고가 터지고, 교대하는 동안을 대형 포탄이 메운다
func _resolve(s: int, state: int, how: String) -> void:
	squad_state[s] = state
	squad_log.append({"squad": SQUAD_KIND[s], "how": how, "sec": t - squad_t0})
	squad_t0 = t
	front = -1
	enter_t = 0.0
	harass_i = -1
	for la in lingering.duplicate():
		if la.kind == "snipe" or la.kind.begins_with("squad_"):
			lingering.erase(la)
	if atk != null and atk.kind.begins_with("squad_"):
		finish_attack()
	active = -1
	squad_turn = true
	hull_shake = 1.0
	for k in 7:
		_spawn_shard(ship_to_world(HANGARS[s] + Vector2((k - 3) * 50.0, -20.0)), randf_range(14.0, 26.0),
			Vector2.from_angle(-PI * 0.5 + (k - 3) * 0.34) * randf_range(380.0, 720.0))
	emit(Ev.CORE_STAGE, ship_to_world(HANGARS[s]), {"stage": squads_lost(), "fell": 1})
	if not _ship_firing():                       # 돌격 편대가 나올 차례면 주포로 메울 수도 있다 (번갈아). 결계 편대·결승 앞에서는 보라가 이어지지 않게 포탄만
		var next := squad_order.filter(func(q): return squad_state[q] == REAR)
		_use_ship("cannon" if last_ship == "big_shell" and not next.is_empty() and SQUAD_KIND[next[0]] == "rush" else "big_shell")
		start_side(_ship_attack(last_ship))


## 튕겨 나가는 편대장: 편대원에 부딪힐 때마다 그 기체가 터지고, 다 부딪히면 모함으로 날아가 처박힌다
func _step_crash(dt: float) -> void:
	var s: int = crash["s"]
	var l := leader_of(s)
	var wings: Array = crash["wings"]
	crash["t"] = float(crash["t"]) + dt
	var u := minf(1.0, float(crash["t"]) / CRASH_LEG)
	var from: Vector2 = crash["from"]
	var w: int = wings[0]
	dpos[l] = from.lerp(dpos[w], u * (0.5 + 0.5 * u))
	dwant[l] = dpos[l]
	if u < 1.0:
		return
	hit_from = from
	super.damage_part(w, part_hp[w])
	hit_from = Vector2.INF
	wings.pop_front()
	crash["t"] = 0.0
	crash["from"] = dpos[l]
	if wings.is_empty():
		wreck[s] = _hull_slot(l)
		flung.append({"from": dpos[l], "dir": (dpos[l] - from).normalized(), "t": 0.0, "to": wreck[s], "i": l})
		squad_state[s] = CRASHED
		crash = {}
	_sync_core()


## 다음 편대가 앞으로 나온다. 셋 다 결판났으면 편대장들의 결승
func _next_front() -> void:
	if not crash.is_empty():
		return
	for s in squad_order:
		if squad_state[s] == REAR:
			set_front(s)
			return
	if flung.any(func(f): return is_leader(int(f["i"]))):   # 마지막 편대장이 모함에 처박힌 뒤에
		return
	act = 2
	enter_t = 0.0
	final_a = -PI * 0.5
	final_next = 0
	_sync_core()


func set_front(s: int) -> void:
	if front >= 0 and squad_state[front] == FRONT:
		squad_state[front] = REAR
	front = s
	squad_state[s] = FRONT
	enter_t = 0.0
	front_p = _in_arena(look_at + Vector2(0, -FRONT_R))
	front_ph = 0.0


## 부서진 드론 i 가 꽂힐 자리 (선체 기준)
func _hull_slot(i: int) -> Vector2:
	return Vector2(lerpf(-1300.0, 1300.0, float(i) / (part_count() - 1)) + sin(i * 2.3) * 80.0, 20.0 + cos(i * 1.7) * 90.0)


var hit_from := Vector2.INF                  # 부딪혀 온 쪽 (편대장이 들이받음). INF = 플레이어가 쳤다


## 부서진 드론: 맞은 쪽으로 튕겼다가 모함 선체의 한 자리로 날아가 꽂힌다
func _on_part_broken(i: int) -> void:
	var dir := (dpos[i] - (look_at if hit_from == Vector2.INF else hit_from)).normalized()
	if dir.length() < 0.1:
		dir = Vector2.UP
	flung.append({"from": dpos[i], "dir": dir, "t": 0.0, "to": _hull_slot(i), "i": i})
	dglow[i] = 0.0
	if parts_left() == 1:                        # 마지막 기체: 모함에 크게 금이 가며 선체 파편이 튄다
		squad_log.append({"squad": "final", "how": "win", "sec": t - squad_t0})
		hull_shake = 1.0
		for k in 10:
			var a := -PI * 0.5 + (k - 4.5) * 0.3
			_spawn_shard(ship_to_world(DECK_CORE + Vector2((k - 4.5) * 60.0, -60.0)), randf_range(18.0, 34.0), Vector2.from_angle(a) * randf_range(500.0, 900.0))


## 결판난 편대 수 (다음 편대가 그만큼 사나워진다)
func squads_lost() -> int:
	var n := 0
	for s in SQUADS:
		n += 1 if squad_state[s] >= CRASHING else 0
	return n


func fury() -> int:
	return mini(FURY_MAX, squads_lost())


## 탄 속도: 드론이 줄수록, 편대가 결판날수록 빨라진다
func bolt_mult() -> float:
	return (1.0 + 0.04 * (part_count() - parts_left()) + FURY_BOLT * fury()) * (1.0 + LEVEL_SPEEDUP * level)


## 패턴 속도: 편대가 결판날수록 빨라진다 (움찔하면 잠깐 느려지는 것은 그대로)
func pattern_scale() -> float:
	return super() * (1.0 + FURY_TEMPO * fury())


## 편대는 플레이어를 따라 움직이므로 끌릴 곳이 없다: 코어가 나오기 전엔 전장 한가운데를 본다
func view_focus() -> float:
	return CORE_POS.y if phase >= 2 else VIEW_MID


func target_pos(from: Vector2) -> Vector2:
	if phase >= 2:
		return CORE_POS
	var best := front_p                          # 교대하는 사이: 편대가 나올 자리
	var bd := INF
	for i in part_count():
		if part_targetable(i) and dpos[i].distance_to(from) < bd:
			bd = dpos[i].distance_to(from)
			best = dpos[i]
	return best


## 드러난 코어: 리버스 드라이브만 들어간다 (돌진·차지는 튕긴다)
func blocks_strike(hit: Dictionary, kind: String, _perfect: bool, _strong: bool) -> bool:
	return hit.get("kind", "") == "core" and kind != "power"


func gauge_values() -> Vector3:
	return Vector3(hp_left(), ARMOR_HP, 0)


# ── 모함 (배경): 원근 좌표 · 주포 ───────────────────────
## 선체 기준 좌표 → 지금 화면에서 모함이 보이는 월드 자리 (멀리 있어 화면을 따라 천천히 움직인다)
func ship_to_world(local: Vector2) -> Vector2:
	var c := view_c + (SHIP_ANCHOR - view_c) * SHIP_PAR
	return c + Vector2(0, ship_drop) + (local * SHIP_SCALE).rotated(tilt)


## 주포 포구 (월드). cannon_aim 은 월드 각도라 기운 선체 안에서는 그만큼 뺀다
func cannon_world() -> Vector2:
	return ship_to_world(CANNON_BASE + Vector2.from_angle(cannon_aim - tilt) * CANNON_LEN)


func set_cannon_aim(a: float) -> void:
	cannon_aim = a


## 주포를 at 쪽으로 돌린다: 포가(회전축)에서 잰 방향 — 포구에서 재면 포신이 돌 때마다 포구가 옮겨 가
## 가까운 표적에서 각도가 프레임마다 두 값 사이를 오간다 (포신이 둘로 갈라져 X 자로 보이던 원인, v0.118)
func aim_cannon(at: Vector2) -> void:
	cannon_aim = (at - ship_to_world(CANNON_BASE)).angle()


func set_cannon_glow(v: float) -> void:
	cannon_glow = maxf(cannon_glow, clampf(v, 0.0, 1.0))


## 주포가 쐈다: 포신이 뒤로 밀렸다 돌아온다
func cannon_kick() -> void:
	cannon_recoil = 1.0


## 저격(snipe.gd)이 부른다: 쏘는 드론이 달아오른다
func set_glow(i: int, v: float) -> void:
	if i >= 0 and i < part_count() and part_alive(i):
		set_drone_glow(i, v)


## 저격 발사점 = 그 드론 (편대장). 쏘기 전에 부서지면 SquadGun 이 저격을 접는다
func cannon_origin(i: int) -> Vector2:
	return dpos[i]


## 갈라짐 연출의 단계 (페이즈 2: open_t / open_time). 금 → 갈라짐 → 코어가 나옴
const SPLIT_CRACK := 0.45                    # 이때까지 금이 선체 끝까지 번진다
const SPLIT_OPEN := 0.3                      # 이때부터 가운데가 벌어진다
const SPLIT_EMERGE := 0.55                   # 이때부터 코어가 갈라진 틈에서 나와 내려온다


func split_k() -> float:
	if phase < 2:
		return 0.0
	if phase >= 3 or dead:
		return 1.0
	return clampf(open_t / maxf(open_time, 0.1), 0.0, 1.0)


## 떨어져 나온 코어의 그림 위치: 갈라진 틈에서 나와 CORE_POS 로 내려온다 (원근으로 커지며)
func core_draw_pos() -> Vector2:
	var k := clampf((split_k() - SPLIT_EMERGE) / (1.0 - SPLIT_EMERGE), 0.0, 1.0)
	return ship_to_world(DECK_CORE).lerp(CORE_POS, k * k * (3.0 - 2.0 * k))


# ── 진행 ───────────────────────────────────────────────
const FLING_KNOCK := 0.28                    # 맞은 쪽으로 튕기는 시간
const FLING_FLY := 1.1                       # 모함까지 날아가는 시간 (원근으로 작아진다. 불꽃 꼬리가 보이게 조금 느리게)
const FLING_KNOCK_D := 240.0


## 날아가는 드론의 지금 위치와 크기 배율
func fling_state(f: Dictionary, at := -1.0) -> Array:
	var tt := float(f["t"]) if at < 0.0 else at
	var from: Vector2 = f["from"]
	var dir: Vector2 = f["dir"]
	var knock := from + dir * FLING_KNOCK_D
	if tt < FLING_KNOCK:
		var k := tt / FLING_KNOCK
		return [from.lerp(knock, 1.0 - (1.0 - k) * (1.0 - k)), 1.0]
	var u := clampf((tt - FLING_KNOCK) / FLING_FLY, 0.0, 1.0)
	var to := ship_to_world(f["to"])
	var mid := knock.lerp(to, 0.5) + Vector2(0, -260.0)
	var p := knock.lerp(mid, u).lerp(mid.lerp(to, u), u)
	return [p, lerpf(1.0, SHIP_SCALE * 0.45, u)]


func _step_effects(dt: float) -> void:
	hull_shake = maxf(0.0, hull_shake - dt * 2.5)
	shield_flash = maxf(0.0, shield_flash - dt * 3.0)
	cannon_glow = maxf(0.0, cannon_glow - dt * 1.5)
	cannon_recoil = maxf(0.0, cannon_recoil - dt * 2.5)
	if phase == 2:                                # 선체가 갈라지는 동안 계속 흔들린다
		hull_shake = maxf(hull_shake, 0.7)
	for i in dglow.size():
		dglow[i] = move_toward(dglow[i], 0.0, dt * 2.0)
	for b in burns:
		b["t"] = float(b["t"]) + dt
	for f in flung.duplicate():
		f["t"] = float(f["t"]) + dt
		if float(f["t"]) >= FLING_KNOCK + FLING_FLY:   # 선체에 꽂혔다: 불이 붙고 모함이 휘청
			flung.erase(f)
			burns.append({"pos": f["to"], "t": 0.0})
			hull_shake = 1.0
			emit(Ev.CORE_STAGE, ship_to_world(f["to"]), {"stage": burns.size(), "fell": 1})


func _step_phase(dt: float) -> void:
	tilt = lerpf(tilt, deg_to_rad(TILT[squads_lost()]), 1.0 - exp(-1.4 * dt))
	ship_drop = lerpf(ship_drop, SINK[squads_lost()], 1.0 - exp(-1.4 * dt))
	if phase == 3 and not core.broken:           # 코어가 드러났다: 껍질 없이 한 방이면 터진다
		core.armor_hp = 0
		core.broken = true
		core.guard = 0.0
	if not deployed:                             # 출격 전: 격납고에 숨어 있다가 플레이어가 날아오르면 쏟아져 나온다
		if hold_attacks:
			for i in part_count():
				dpos[i] = _hangar_pos(i)
				dwant[i] = dpos[i]
			return
		deployed = true
		squad_t0 = t
	if phase == 1:
		if not crash.is_empty():
			_step_crash(dt)
		if act == 1 and front < 0:
			_next_front()
		else:
			if enter_t < ENTER_TIME and enter_t + dt >= ENTER_TIME:
				next_t = minf(next_t, 0.1)
			enter_t += dt
	_step_front(dt)
	final_a += FINAL_SPIN * dt
	var lead_cmd: Array[bool] = []               # 편대장이 공격에 불려 나갔는가 (편대장 패턴): 편대원이 좌우로 비켜 따라붙는다
	for s in SQUADS:
		var l := leader_of(s)
		lead_cmd.append(part_alive(l) and dcmd[l])
	for i in part_count():
		if not part_alive(i):
			continue
		var s := squad_of(i)
		if squad_state[s] == CRASHING and is_leader(i):   # 튕겨 나가는 중 (_step_crash 가 옮긴다)
			dcmd[i] = false
			continue
		var fore := act == 2 or squad_state[s] == FRONT or squad_state[s] == CRASHING
		if not dcmd[i]:
			dwant[i] = _in_arena(escort_slot(i)) if not is_leader(i) and lead_cmd[s] else home_slot(i)
			daim_want[i] = (look_at - dpos[i]).angle()
		var mk := MOVE_K if fore and (enter_t >= ENTER_TIME or dcmd[i]) else MOVE_K_FAR
		dpos[i] = dpos[i].lerp(dwant[i], 1.0 - exp(-mk * dt)) if squad_state[s] != CRASHED or act == 2 else dwant[i]
		daim[i] = lerp_angle(daim[i], daim_want[i], 1.0 - exp(-8.0 * dt))
		dscale[i] = lerpf(dscale[i], 1.0 if fore else REAR_SCALE, 1.0 - exp(-MOVE_K * dt))
		dcmd[i] = false
	if phase == 1 and not hold_attacks:
		_harass(dt)


## 지원 사격을 할 수 있는 드론: 1막은 뒤에 있는 기체(대기 편대·달아난 편대장), 결승은 차례가 아닌 편대장
func support_ids() -> Array[int]:
	var out: Array[int] = []
	for i in part_count():
		if not part_alive(i):
			continue
		var st := squad_state[squad_of(i)]
		if (act == 2 and squad_of(i) != active) or (act == 1 and (st == REAR or st == FLED)):
			out.append(i)
	return out


## 지원 사격: 뒤에 있는 드론 하나가 잠깐 빛난 뒤 플레이어 쪽으로 성긴 주황 잔탄 셋 ↔ 금색 탄 한 발.
## 돌격 편대 앞과 결승에서는 금탄만. 근접 예고·돌진·저격 중과, 편대 패턴에 모함 패턴이 겹친 동안에는 쉰다 (동시에 둘까지)
func _harass(dt: float) -> void:
	var quiet := melee_warning() or attack_kind() == "squad_rush" or is_lingering("snipe") or (active >= 0 and _ship_firing()) or enter_t < ENTER_TIME
	if harass_i >= 0:
		if quiet or not support_ids().has(harass_i):
			harass_i = -1
			return
		harass_wind += dt
		set_drone_glow(harass_i, harass_wind / HARASS_WIND)
		daim_want[harass_i] = (look_at - dpos[harass_i]).angle()
		if harass_wind >= HARASS_WIND:
			var o := dpos[harass_i]
			var d := (look_at - o).normalized()
			if harass_gold or _front_kind() == "" or _front_kind() == "rush":   # 교대 중이거나 돌격 편대 앞이면 잔탄을 깔지 않는다 (돌격과 겹친다)
				shots.spawn(o + d * 50.0, d * (HARASS_SPEED if act == 2 else HARASS_FAR) * bolt_mult(), 6.0, 0.0, 0.0, Projectiles.Kind.BOLT, Projectiles.STRAY)
			else:
				for k in 3:
					var e := d.rotated((k - 1) * COVER_SPREAD)
					shots.spawn(o + e * 50.0, e * COVER_SPEED * bolt_mult(), 8.0, 0.0, 0.0, Projectiles.Kind.SMALL)
			emit(Ev.BOLT, o)
			harass_i = -1
		return
	harass_t -= dt * (1.0 + 0.3 * fury())
	if harass_t > 0.0 or quiet:
		return
	harass_t = randf_range(HARASS_EVERY.x, HARASS_EVERY.y) * (HARASS_VEIL if _front_kind() == "veil" else 1.0)
	var idle := support_ids()
	if idle.is_empty():
		return
	harass_i = idle[randi() % idle.size()]
	harass_gold = act == 2 or _front_kind() == "rush" or not harass_gold
	harass_wind = 0.0


func _front_kind() -> String:
	return SQUAD_KIND[front] if front >= 0 else ""


func _on_attack_finished() -> void:
	active = -1
	attack_gap = GAP


func _choose(ppos: Vector2) -> void:
	if phase == 2:
		return
	if phase == 3:                               # 최후의 발악: 코어에서 금빛 탄막의 바다 (끝나면 다시)
		start_attack(OpenBarrage.new(CORE_POS, true))
		return
	if enter_t < ENTER_TIME or (act == 1 and front < 0):   # 다음 편대가 나오는 중
		next_t = 0.1
		return
	if act == 2:
		_choose_final()
		return
	var k: String = SQUAD_KIND[front]
	if not squad_turn:
		if not lingering.is_empty():             # 모함 패턴이 아직 도는 중이면 겹쳐 쏘지 않고 기다린다
			next_t = 0.15
			return
		squad_turn = true                        # 모함 차례: 대형 포탄 ↔ 주포 번갈아
		_use_ship(_next_ship(ppos))
		pick_note = "ship"
		start_attack(_ship_attack(last_ship))
		return
	var mode := _pick_mode(front)
	if not _fits_lingering(k) or (mode == "snipe" and not lingering.is_empty()):   # 돌격은 모함 패턴이 걷힌 뒤에만, 저격은 혼자서만
		next_t = 0.15
		return
	if k == "rush" and not _rush_clear(ppos):    # 터진 포탄의 탄막이 비켜난 뒤에만 들이받는다 (탄막 + 근접 겹침 금지)
		next_t = 0.1
		rush_wait += 0.1
		if rush_wait >= RUSH_WAIT:               # 오래 안 비키면 주포가 그 틈을 메우고, 돌격은 그다음에
			rush_wait = 0.0
			_use_ship("cannon")
			pick_note = "ship"
			start_attack(_ship_attack("cannon"))
		return
	rush_wait = 0.0
	squad_turn = false
	last_mode[front] = mode
	lead_skip[front] = 0 if mode == SQUAD_MODES[k][2] else lead_skip[front] + 1
	pick_note = "squad"
	_start_squad(front, mode)
	if mode == "snipe":
		return
	if k == "gun" and lead_skip[front] >= LEAD_DUE:   # 다음은 편대장 저격: 모함 패턴을 겹치지 않고 바로 잇는다
		squad_turn = true
		return
	var ship := _next_ship(ppos)                 # 겹쳐도 되는 조합이면 모함 패턴이 함께 (조금 늦게), 아니면 다음 차례에 따로
	if OVERLAP[ship].has(k) and not _ship_lingering():
		_use_ship(ship)
		var a = _ship_attack(ship)
		a.t = -OVERLAP_DELAY
		start_side(a)
		squad_turn = true


## 돌격을 시작해도 되는가: 다가오는 탄이 없고, 둘레에 깔린 탄막도 비켜났다 (견제 사격 한 발은 세지 않는다)
func _rush_clear(ppos: Vector2) -> bool:
	if not shots_clear(ppos):
		return false
	for k in shots.size():
		if shots.mine[k] != 1 and shots.grp[k] != Projectiles.STRAY and ppos.distance_to(shots.pos[k]) < RUSH_CLEAR:
			return false
	return true


func _start_squad(s: int, mode: String) -> void:
	active = s
	match SQUAD_KIND[s]:
		"gun":
			start_attack(SquadGun.new(s, mode))
		"rush":
			start_attack(SquadRush.new(s, mode))
		"veil":
			start_attack(SquadVeil.new(s, mode))


## 결승: 저격 → 창 돌격 → 고리 파동을 살아 있는 편대장이 차례로 이어 친다. 플레이어를 지나간 고리(squad_veil 이 자리를 내준다)가
## 바깥으로 퍼지는 동안 다음 저격은 시작해도 되지만, 창 돌격(근접)은 아무것도 남지 않았을 때만
func _choose_final() -> void:
	for n in SQUADS:
		var s := (final_next + n) % SQUADS
		if not part_alive(leader_of(s)):
			continue
		var k: String = SQUAD_KIND[s]
		if _ship_lingering() or (k == "rush" and not lingering.is_empty()):
			next_t = 0.1
			return
		final_next = (s + 1) % SQUADS
		pick_note = "final"
		_start_squad(s, SQUAD_MODES[k][2])
		return


func _use_ship(ship: String) -> void:
	ship_twice = ship == last_ship
	last_ship = ship
	ship_want = ""


## 다음 모함 패턴: 대형 포탄 ↔ 주포 번갈아. 탄막 편대가 앞에 없으면 패리할 거리가 대형 포탄뿐이므로 가끔 한 번 더 이어진다 (고른 것은 쏠 때까지 그대로).
## 결계 편대가 앞에 있으면 대형 포탄만
func _next_ship(ppos: Vector2) -> String:
	if last_ship == "":
		return "big_shell"
	if _front_kind() == "veil":                  # 결계 편대도 주포도 패리할 수 없는 보라: 이어지지 않게 포탄만 섞는다
		return "big_shell"
	if ship_want == "":
		var no_gold := _front_kind() != "gun"
		ship_want = pick_move({
			"big_shell": {"ok": last_ship == "cannon" or (no_gold and not ship_twice), "w": 0.6, "sit": {"dry": 1.5}},
			"cannon": {"ok": last_ship == "big_shell", "sit": {"hurt": 0.6, "camp": 1.5}},
		}, ppos)
	return ship_want


func _ship_attack(kind_: String):
	return CarrierShell.new() if kind_ == "big_shell" else CarrierCannon.new()


## 모함이 지금 쏘는 중인가 (자기 차례든, 편대 패턴에 겹쳐서든)
func _ship_firing() -> bool:
	return _ship_lingering() or attack_kind() == "cannon" or attack_kind() == "big_shell"


## 모함 패턴(대형 포탄·주포)이 아직 도는가 — 같은 모함 패턴이 둘 겹쳐 나오지 않게
func _ship_lingering() -> bool:
	return is_lingering("cannon") or is_lingering("big_shell")


## 지금 도는 모함 패턴들이 이 편대 종류와 함께 나와도 되는가
func _fits_lingering(squad_kind: String) -> bool:
	for la in lingering:
		if not OVERLAP.get(la.kind, []).has(squad_kind):
			return false
	return true


## 편대 s 가 지금 쓸 수 있는 패턴: 편대 패턴 둘은 편대원이 남아 있을 때만 (그물은 두 기 이상), 편대장 패턴은 편대장이 살아 있을 때만.
## 편대장 혼자면 편대장 패턴만 — 대신 강화된다 (결승. 공격 모듈이 squad_solo 로 안다)
func squad_modes(s: int) -> Array:
	var all: Array = SQUAD_MODES[SQUAD_KIND[s]]
	var n := squad_alive(s).size()
	var lead := part_alive(leader_of(s))
	var out := []
	if n - (1 if lead else 0) > 0:
		for m in all.slice(0, 2):
			if m == "net" and n < 2:                 # 그물은 두 기 이상이 줄을 이어야 한다
				continue
			out.append(m)
	if lead:
		out.append(all[2])
	return out


## 편대장 혼자 남았는가 (편대장 패턴 강화)
func squad_solo(s: int) -> bool:
	return part_alive(leader_of(s)) and squad_alive(s).size() == 1


## 편대 s 의 패턴: 직전 패턴은 피하고, 편대장 패턴이 LEAD_DUE 차례 안 나왔으면 편대장 패턴
func _pick_mode(s: int) -> String:
	var modes := squad_modes(s)
	var lead: String = SQUAD_MODES[SQUAD_KIND[s]][2]
	if lead_skip[s] >= LEAD_DUE and modes.has(lead):
		return lead
	if modes.size() > 1 and not lingering.is_empty():       # 저격은 도는 모함 패턴이 없을 때만 (다른 모드가 있으면 그쪽으로)
		modes.erase("snipe")
	if modes.size() > 1:
		modes.erase(last_mode[s])
	return modes[randi() % modes.size()]


# ── 그리기 ─────────────────────────────────────────────
func _draw() -> void:
	_draw_ship()
	_draw_drones(false)
	for f in flung:
		_draw_fling_trail(f)
		var st := fling_state(f)
		_draw_drone(st[0], int(f["i"]), float(st[1]), 1.0, float(f["t"]) * 14.0)
		_draw_burning(st[0], float(st[1]))
	_draw_drones(true)
	_draw_part_marks()
	_draw_shards()
	if ink == self:
		draw_front(self)


## 부서져 날아가는 드론의 불꽃 꼬리: 지나온 길을 따라 불덩이 → 검은 연기로 (모함에 꽂히는 길이 눈에 보이게)
func _draw_fling_trail(f: Dictionary) -> void:
	var tt := float(f["t"])
	var n := 44
	var pts: Array[Vector2] = []
	var scs: Array[float] = []
	for k in n + 1:                                                 # 0 = 드론 바로 뒤 … n = 꼬리 끝
		var back := k * 0.018
		if tt - back < 0.0:
			break
		var st := fling_state(f, tt - back)
		var u := float(k) / n
		pts.append(Vector2(st[0]) + Vector2(sin(t * 23.0 + k * 0.9), cos(t * 19.0 + k * 1.3)) * 9.0 * u * float(st[1]))
		scs.append(st[1])
	for k in range(pts.size() - 2, -1, -1):                         # 꼬리 끝(연기)부터 그려서 불길이 위에 오게
		var u := float(k) / n
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var sc: float = scs[k]
		if u < 0.5:                                                 # 불길: 굵고 밝게 → 가늘고 붉게
			var w := lerpf(46.0, 18.0, u / 0.5) * sc
			draw_line(a, b, Color(1.0, 0.4, 0.08, 0.3 * (1.0 - u)), w * 1.8)
			draw_line(a, b, Color(1.0, 0.62 - 0.3 * u, 0.18, 0.9 * (1.0 - u * 1.4)), w)
			draw_line(a, b, Color(1.0, 0.95, 0.7, 0.9 * maxf(0.0, 1.0 - u * 3.0)), w * 0.4)
		else:                                                       # 연기: 넓어지며 옅어진다
			draw_line(a, b, Color(0.17, 0.16, 0.17, 0.5 * (1.0 - u)), lerpf(24.0, 60.0, u) * sc)


## 날아가는 드론 몸에 붙은 불길
func _draw_burning(p: Vector2, sc: float) -> void:
	var fl := 0.7 + 0.3 * sin(t * 31.0)
	draw_circle(p, 46.0 * sc * fl, Color(1.0, 0.5, 0.12, 0.35))
	for k in 3:
		var q := p + Vector2.from_angle(t * 9.0 + k * TAU / 3.0) * 22.0 * sc
		draw_circle(q, 16.0 * sc * fl, Color(1.0, 0.75, 0.3, 0.8))


## 배경의 항공모함 (선체 기준 좌표로 그린 뒤 ship_to_world 로 옮긴다): 장갑 선체 + 비행갑판 + 함교 + 갑판 포탑 + 격납고 + 하부 포대 + 주포 + 엔진.
## 먼 거리의 옅은 안개를 덮는다
func _draw_ship() -> void:
	var sh := Vector2(sin(t * 47.0), cos(t * 39.0)) * 10.0 * hull_shake * hull_shake
	draw_set_transform(ship_to_world(Vector2.ZERO) + sh, tilt, Vector2(SHIP_SCALE, SHIP_SCALE))
	# 선체
	var hull := PackedVector2Array([Vector2(-1820, -190), Vector2(1600, -190), Vector2(1860, -150), Vector2(1700, 40), Vector2(1450, 230),
		Vector2(-1350, 260), Vector2(-1640, 140), Vector2(-1820, -20)])
	draw_colored_polygon(hull, C_HULL)
	draw_colored_polygon(PackedVector2Array([Vector2(-1640, 140), Vector2(1580, 140), Vector2(1450, 230), Vector2(-1350, 260)]), C_HULL_DARK)   # 아래쪽 그늘
	for row in [-80.0, 30.0]:                                          # 장갑판 줄 + 리벳
		draw_line(Vector2(-1800, row), Vector2(1780, row), Color(C_HULL_DARK, 0.9), 5.0)
		for k in 36:
			draw_rect(Rect2(-1762.7 + k * 100.0, row - 16.7, 5.4, 5.4), Color(C_RIM, 0.35))   # 점은 네모로 (묶어 그려져 훨씬 가볍다)
	for k in 12:                                                       # 세로 이음매
		var x := -1650.0 + k * 280.0
		draw_line(Vector2(x, -180), Vector2(x - 30, 250), Color(C_HULL_DARK, 0.8), 4.0)
	for k in 8:                                                        # 선체 창 줄
		for j in 6:
			var on := 0.5 + 0.5 * sin(t * 0.7 + k * 1.3 + j * 2.1)
			draw_rect(Rect2(-1500 + k * 360.0 + j * 34.0, -50, 20, 10), Color(C_WINDOW, 0.15 + 0.35 * on))
	for k in 5:                                                        # 뱃머리 경고 줄무늬
		var x := 1500.0 + k * 60.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, -150), Vector2(x + 30, -150), Vector2(x - 10, -60), Vector2(x - 40, -60)]), Color(1.0, 0.7, 0.2, 0.35))
	var ol := hull.duplicate()
	ol.append(hull[0])
	draw_polyline(ol, Color(C_RIM, 0.55), 5.0)
	# 비행갑판
	draw_rect(Rect2(-1900, -232, 3800, 46), C_HULL_DARK)
	draw_line(Vector2(-1900, -232), Vector2(1880, -232), Color(C_RIM, 0.6), 4.0)
	for k in 30:                                                       # 활주로 표시 + 유도등
		draw_line(Vector2(-1800 + k * 120.0, -209), Vector2(-1750 + k * 120.0, -209), Color(1, 1, 1, 0.25), 3.0)
		var on := 0.5 + 0.5 * sin(t * 3.0 - k * 0.5)
		draw_circle(Vector2(-1800 + k * 120.0, -226), 5.0, Color(C_LIGHT, 0.25 + 0.55 * on))
	for k in 5:                                                        # 갑판 포탑 (쌍열 포신이 천천히 돈다)
		var b := Vector2(-1500 + k * 520.0, -240)
		var a := -PI * 0.5 + sin(t * 0.6 + k) * 0.7
		draw_circle(b, 46.0, C_HULL)
		draw_arc(b, 46.0, PI, TAU, 16, Color(C_RIM, 0.5), 3.0)
		for sd in [-12.0, 12.0]:
			var o: Vector2 = b + Vector2.from_angle(a).orthogonal() * sd
			draw_line(o, o + Vector2.from_angle(a) * 110.0, C_HULL_DARK, 12.0)
	# 함교
	var isl := PackedVector2Array([Vector2(700, -232), Vector2(1120, -232), Vector2(1060, -560), Vector2(780, -560)])
	draw_colored_polygon(isl, C_HULL)
	draw_colored_polygon(PackedVector2Array([Vector2(820, -560), Vector2(1020, -560), Vector2(990, -700), Vector2(850, -700)]), C_HULL_LIT)
	draw_polyline(PackedVector2Array([isl[0], isl[3], isl[2], isl[1]]), Color(C_RIM, 0.5), 4.0)
	for k in 4:
		for j in 5:
			var on := 0.5 + 0.5 * sin(t * 1.1 + k + j * 1.7)
			draw_rect(Rect2(800 + j * 48.0, -520 + k * 62.0, 30, 16), Color(C_WINDOW, 0.25 + 0.4 * on))
	draw_rect(Rect2(870, -680, 100, 22), Color(C_WINDOW, 0.6))       # 함교 창
	draw_line(Vector2(920, -700), Vector2(920, -900), C_HULL_DARK, 14.0)   # 마스트
	draw_line(Vector2(860, -820), Vector2(980, -820), C_HULL_DARK, 8.0)
	var ra := t * 1.6
	draw_line(Vector2(920, -880) - Vector2.from_angle(ra) * Vector2(110, 18), Vector2(920, -880) + Vector2.from_angle(ra) * Vector2(110, 18), C_RIM, 8.0)
	draw_circle(Vector2(920, -910), 10.0, Color(1.0, 0.3, 0.25, 0.4 + 0.5 * float(int(t * 2.0) % 2)))
	draw_rect(Rect2(1070, -400, 60, 168), C_HULL_DARK)              # 굴뚝
	for k in 3:
		var life := fmod(t * 0.4 + k * 0.33, 1.0)
		draw_circle(Vector2(1100 + life * 60.0, -420 - life * 220.0), 26.0 + life * 50.0, Color(0.3, 0.32, 0.36, 0.3 * (1.0 - life)))
	# 격납고: 아직 결판나지 않은 편대는 안쪽이 그 편대 색으로 밝고, 결판난 편대의 격납고는 터져서 불탄다
	for s in HANGARS.size():
		var h: Vector2 = HANGARS[s]
		var alive := squad_state[s] < CRASHING
		draw_rect(Rect2(h + Vector2(-190, -80), Vector2(380, 160)), C_HULL_DARK)
		draw_rect(Rect2(h + Vector2(-170, -62), Vector2(340, 124)), Color(SQUAD_COL[s], 0.4 if alive else 0.04))
		for g in 5:
			draw_line(h + Vector2(-170, -62 + g * 31.0), h + Vector2(170, -62 + g * 31.0), Color(C_HULL_DARK, 0.85), 4.0)
		draw_rect(Rect2(h + Vector2(-190, -80), Vector2(380, 160)), Color(C_RIM, 0.5), false, 4.0)
		for sd in [-1.0, 1.0]:                                          # 유도등
			var on := 0.5 + 0.5 * sin(t * 6.0 + s + sd)
			draw_circle(h + Vector2(sd * 210.0, -60), 9.0, Color(SQUAD_COL[s], (0.3 + 0.6 * on) if alive else 0.1))
		if not alive:
			_draw_hangar_blown(h, s)
	# 하부 포대
	for k in 9:
		var b := Vector2(-1250 + k * 300.0, 245)
		draw_circle(b, 40.0, C_HULL_DARK)
		draw_line(b, b + Vector2(sin(t * 0.8 + k) * 30.0, 90), C_HULL, 16.0)
	# 주포 (뱃머리 아래): 포신이 겨누는 쪽을 향하고, 모을수록 포구가 달아오른다
	_draw_main_gun(sh)
	_draw_traffic()
	# 고물 엔진
	for k in 4:
		var e := Vector2(-1830, -130 + k * 80.0)
		draw_rect(Rect2(e + Vector2(-60, -30), Vector2(70, 60)), C_HULL_DARK)
		draw_circle(e + Vector2(-70, 0), 40.0 + 8.0 * sin(t * 9.0 + k), Color(0.45, 0.7, 1.0, 0.3))
		draw_circle(e + Vector2(-70, 0), 20.0, Color(0.85, 0.95, 1.0, 0.75))
	for sd in [-1.0, 1.0]:                                             # 항해등 (양 끝)
		var on := float(int(t * 1.5 + (0.5 if sd > 0 else 0.0)) % 2)
		draw_circle(Vector2(sd * 1820.0, -250), 12.0, Color(1.0, 0.25, 0.2, 0.3 + 0.6 * on) if sd < 0 else Color(0.3, 1.0, 0.45, 0.3 + 0.6 * on))
	# 꽂힌 드론이 타는 자리
	for b in burns:
		var p: Vector2 = b["pos"]
		var fl := 0.6 + 0.4 * sin(t * 13.0 + p.x)
		draw_circle(p, 60.0, Color(0.05, 0.03, 0.02, 0.9))
		draw_circle(p, 34.0 * fl, Color(1.0, 0.5, 0.15, 0.85))
		draw_circle(p, 15.0 * fl, Color(1.0, 0.9, 0.5))
		for k in 3:
			var life := fmod(t * 0.5 + k * 0.33 + p.x * 0.001, 1.0)
			draw_circle(p + Vector2(sin(t + k) * 24.0, -50.0 - life * 260.0), 24.0 + life * 50.0, Color(0.2, 0.2, 0.24, 0.4 * (1.0 - life)))
	draw_colored_polygon(PackedVector2Array([Vector2(-2000, -950), Vector2(2000, -950), Vector2(2000, 300), Vector2(-2000, 300)]), Color(C_HAZE, 0.38))   # 거리의 안개 (배경으로 물러나 보이게)
	if split_k() > 0.0:                                                # 마지막 편대가 부서졌다: 금이 번지고 선체가 갈라진다 (안개 위에 또렷하게)
		_draw_hull_split(split_k())
	draw_set_transform(Vector2.ZERO, 0.0)
	if phase >= 2 and not dead:
		var cp := core_draw_pos()
		var deck := ship_to_world(DECK_CORE)
		if split_k() > SPLIT_EMERGE:
			draw_line(deck, cp, Color(C_CORE, 0.25), 10.0)             # 모함과 이어진 동력선
			draw_line(deck, cp, Color(1.0, 0.85, 0.6, 0.5), 3.0)
		if phase == 3:
			_draw_exposed_core(CORE_POS, CORE_R, C_CORE)
		elif split_k() > SPLIT_EMERGE:                                 # 갈라진 틈에서 나와 내려오는 코어
			var k := clampf((split_k() - SPLIT_EMERGE) / (1.0 - SPLIT_EMERGE), 0.0, 1.0)
			_soft_glow(cp, CORE_R * 3.0, C_CORE, 0.4)
			draw_circle(cp, CORE_R * lerpf(SHIP_SCALE * 0.6, 1.0, k), Color(C_CORE, 0.9))
			draw_circle(cp, CORE_R * lerpf(SHIP_SCALE * 0.6, 1.0, k) * 0.5, Color(1, 0.95, 0.8))
		if shield_flash > 0.0:                                          # 약한 일격이 튕김
			draw_arc(CORE_POS, CORE_R * 1.8, 0.0, TAU, 32, Color(1, 1, 1, 0.8 * shield_flash), 6.0)
	if dead:
		var kk := minf(1.0, death_t / 1.4)
		draw_circle(CORE_POS, CORE_R + kk * 500.0, Color(C_CORE, 0.5 * (1.0 - kk)))
		draw_arc(CORE_POS, CORE_R + kk * 900.0, 0.0, TAU, 48, Color(1, 0.95, 0.8, 1.0 - kk), 8.0)


## 드론은 기체 외곽을 따라 윤곽선을 그린다 (_draw_drone)
func _rim_part(_i: int) -> bool:
	return true


## 모함 둘레의 작은 기체들 (그림만, 선체 기준): 멀리서 점처럼 보이는 함재기 편대가 선체를 따라 순찰하고, 몇 대는 격납고를 드나든다.
## 작은 삼각형 몸체 + 깜빡이는 항법등 + 엔진 불빛 (거대한 모함의 크기와 살아 있는 기지라는 설정을 보탠다)
func _draw_traffic() -> void:
	for f in 4:                                                        # 순찰 편대 넷: 선체 위아래를 천천히 가로지른다
		var dir := 1.0 if f % 2 == 0 else -1.0
		var y: float = [-420.0, -300.0, -560.0, -370.0][f]          # 모두 갑판 위 (경기장으로 내려와 적처럼 보이지 않게)
		var x := fposmod(t * 140.0 * (1.0 + f * 0.15) * dir + f * 900.0, 4400.0) - 2200.0
		for k in 3:                                                    # 세 대씩 V 자
			var p := Vector2(x - dir * k * 46.0, y + (k - 1) * 30.0 * float(k != 0) * (1.0 if k == 1 else -1.0) + sin(t * 1.3 + f) * 20.0)
			_draw_tiny_craft(p, Vector2(dir, 0.0), f * 3 + k)
	for h in HANGARS.size():                                           # 격납고를 드나드는 몇 대 (나왔다가 위로 돌아 나간다)
		var u := fmod(t * 0.18 + h * 0.37, 1.0)
		var base: Vector2 = HANGARS[h]
		var p := base + Vector2(sin(u * TAU) * 260.0, -u * 760.0)
		var d := Vector2(cos(u * TAU) * 260.0 * TAU, -760.0).normalized()
		if u < 0.85:
			_draw_tiny_craft(p, d, 20 + h)


func _draw_tiny_craft(p: Vector2, d: Vector2, seed_i: int) -> void:
	var n := d.orthogonal()
	draw_colored_polygon(PackedVector2Array([p + d * 22.0, p - d * 14.0 + n * 14.0, p - d * 8.0, p - d * 14.0 - n * 14.0]), Color(0.3, 0.33, 0.4))
	draw_circle(p - d * 14.0, 5.0, Color(0.6, 0.85, 1.0, 0.8))         # 엔진 불빛
	if int(t * 2.0 + seed_i * 0.7) % 2 == 0:                           # 항법등
		draw_rect(Rect2(p + n * 13.0 - Vector2(2.7, 2.7), Vector2(5.4, 5.4)), Color(1.0, 0.3, 0.25, 0.9))
		draw_rect(Rect2(p - n * 13.0 - Vector2(2.7, 2.7), Vector2(5.4, 5.4)), Color(0.3, 1.0, 0.45, 0.9))


## 주포 (뱃머리 아래, 선체 기준 좌표계 안에서): 선체에 박힌 장갑 포탑 + 겨누는 쪽으로 도는 각진 포가 + 네모난 포신 셋 + 슬롯 달린 포구 제동기.
## 탄막 요새 v0.72 의 거대 포 생김새를 다시 쓴다. 모을수록 포구가 달아오르고, 쏘면 포신이 뒤로 밀린다
func _draw_main_gun(sh: Vector2) -> void:
	var cb := CANNON_BASE
	draw_rect(Rect2(cb + Vector2(-190, -150), Vector2(380, 150)), C_HULL_DARK)          # 선체에 박힌 포탑 받침
	draw_rect(Rect2(cb + Vector2(-190, -150), Vector2(380, 150)), Color(C_RIM, 0.5), false, 4.0)
	for k in 4:
		draw_line(cb + Vector2(-170 + k * 110.0, -140), cb + Vector2(-170 + k * 110.0, -10), C_HULL, 8.0)
	var ship_x := Transform2D(tilt, Vector2(SHIP_SCALE, SHIP_SCALE), 0.0, ship_to_world(Vector2.ZERO) + sh)
	draw_set_transform_matrix(ship_x * Transform2D(cannon_aim - tilt, cb))
	var L := GUN_LEN - 70.0 * cannon_recoil
	var mantlet := PackedVector2Array([Vector2(-150, -150), Vector2(10, -150), Vector2(70, -100), Vector2(70, 100), Vector2(10, 150), Vector2(-150, 150)])
	draw_colored_polygon(mantlet, C_GUN_SIDE)
	draw_colored_polygon(PackedVector2Array([Vector2(-130, -128), Vector2(0, -128), Vector2(48, -88), Vector2(48, 88), Vector2(0, 128), Vector2(-130, 128)]), C_GUN_FACE)
	for q in 3:                                                        # 포가 장갑 띠
		draw_line(Vector2(-110 + q * 45, -120), Vector2(-110 + q * 45, 120), C_HULL_DARK, 6.0)
	for y in [-64.0, 0.0, 64.0]:                                       # 네모난 포신 셋
		draw_rect(Rect2(60.0, y - 24.0, L - 60.0, 48.0), C_GUN_SIDE)
		draw_rect(Rect2(60.0, y - 16.0, L - 60.0, 32.0), C_GUN_FACE)
		draw_line(Vector2(60.0, y - 16.0), Vector2(L, y - 16.0), Color(C_RIM, 0.4), 3.0)
		for q in 2:                                                    # 포신 고정 띠
			var x := 60.0 + (L - 60.0) * (0.3 + q * 0.35)
			draw_rect(Rect2(x - 10.0, y - 30.0, 20.0, 60.0), C_HULL_DARK)
		draw_rect(Rect2(L, y - 32.0, 56.0, 64.0), C_HULL_DARK)           # 포구 제동기 (네모, 옆으로 슬롯)
		for q in 2:
			draw_rect(Rect2(L + 10.0 + q * 22.0, y - 32.0, 10.0, 14.0), Color(0.02, 0.02, 0.02))
			draw_rect(Rect2(L + 10.0 + q * 22.0, y + 18.0, 10.0, 14.0), Color(0.02, 0.02, 0.02))
		if cannon_glow > 0.0:                                          # 모을수록 포구가 달아오른다
			draw_rect(Rect2(L + 46.0, y - 14.0, 14.0, 28.0), Color(1.0, 0.75, 0.85, 0.4 + 0.6 * cannon_glow))
	if cannon_glow > 0.0:
		_soft_glow(Vector2(L + 70.0, 0.0), 140.0 * cannon_glow + 30.0, Color("dba9f6"), 0.5 * cannon_glow)
	draw_set_transform_matrix(ship_x)


## 선체가 갈라진다 (선체 기준 좌표계 안에서, k = 0~1): 가운데에서 금이 번개처럼 선체 끝까지 번지고(빛나는 균열),
## 가운데가 들쭉날쭉하게 벌어지며 안에서 붉은 빛이 새고, 그 틈에서 코어가 나온다 (core_draw_pos)
func _draw_hull_split(k: float) -> void:
	var crack := clampf(k / SPLIT_CRACK, 0.0, 1.0)
	var open := clampf((k - SPLIT_OPEN) / (1.0 - SPLIT_OPEN), 0.0, 1.0)
	var o := DECK_CORE
	var dirs := [0.05, -0.28, 0.32, PI - 0.05, PI + 0.3, PI - 0.33, -PI * 0.5, PI * 0.5, -0.9, PI + 0.95]
	var lens := [1750.0, 1500.0, 1450.0, 1750.0, 1450.0, 1400.0, 300.0, 260.0, 600.0, 650.0]
	for c in dirs.size():                                              # 번지는 금
		var d := Vector2.from_angle(float(dirs[c]))
		var n := d.orthogonal()
		var pts := PackedVector2Array([o])
		var segs := 14
		var reach: float = float(lens[c]) * crack
		for q in range(1, segs + 1):
			var u := float(q) / segs
			var p := o + d * reach * u + n * sin(q * 2.7 + c * 1.9) * 38.0 * u
			p.y = clampf(p.y, -225.0, 255.0)
			pts.append(p)
		draw_polyline(pts, Color(1.0, 0.45, 0.12, 0.35), 26.0)
		draw_polyline(pts, Color(1.0, 0.75, 0.4, 0.9), 9.0)
		draw_polyline(pts, Color(1.0, 0.97, 0.85), 3.0)
	if open <= 0.0:
		return
	var w := 30.0 + 320.0 * open                                       # 벌어진 틈 (들쭉날쭉)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for q in 9:
		var y := lerpf(-240.0, 270.0, q / 8.0)
		var jag := sin(q * 3.1) * 40.0 * open
		left.append(Vector2(o.x - w + jag, y))
		right.append(Vector2(o.x + w + jag * 0.6, y))
	var gap := left.duplicate()
	for q in range(right.size() - 1, -1, -1):
		gap.append(right[q])
	draw_colored_polygon(gap, Color(0.05, 0.015, 0.01))
	_soft_glow(o, 260.0 + 260.0 * open, C_CORE, 0.45 * open)          # 안에서 새는 빛
	draw_polyline(left, Color(1.0, 0.6, 0.25, 0.9), 10.0)              # 찢어진 가장자리가 달아오른다
	draw_polyline(right, Color(1.0, 0.6, 0.25, 0.9), 10.0)
	draw_polyline(left, Color(1.0, 0.95, 0.75), 3.0)
	draw_polyline(right, Color(1.0, 0.95, 0.75), 3.0)


## 드론들. fore = 앞에 나온 편대·결승의 편대장 (차례인 편대는 밝게, 나머지는 조금 어둡게), 아니면 뒤에 있는 편대 (작고 어둡게, 앞의 것들보다 먼저 그린다)
func _draw_drones(fore: bool) -> void:
	if not deployed:
		return
	for i in part_count():
		if not part_alive(i):
			continue
		var s := squad_of(i)
		var st := squad_state[s]
		if (act == 2 or st == FRONT or st == CRASHING) != fore:
			continue
		if st == CRASHING and is_leader(i):                                # 튕겨 나가며 편대원을 들이받는 편대장
			_draw_drone(dpos[i], i, 1.0, 1.0, t * 14.0)
			_draw_burning(dpos[i], 1.3)
			continue
		if st == CRASHED and act == 1:                                     # 모함에 처박힌 편대장 (날아가는 동안은 flung 이 그린다)
			if not flung.any(func(f): return int(f["i"]) == i):
				_draw_drone(dpos[i], i, SHIP_SCALE * 0.45, 0.15, 2.4 - daim[i])
			continue
		if st == FLED and act == 1 and dscale[i] > REAR_SCALE + 0.03:      # 달아나는 편대장: 불꽃을 길게 뿜는다
			var back := (dpos[i] - dwant[i]).limit_length(260.0)
			draw_line(dpos[i], dpos[i] + back, Color(1.0, 0.5, 0.15, 0.35), 40.0 * dscale[i])
			draw_line(dpos[i], dpos[i] + back * 0.7, Color(1.0, 0.9, 0.6, 0.8), 14.0 * dscale[i])
		var on := s == active or active < 0
		_draw_drone(dpos[i], i, dscale[i], (1.0 if on else 0.7) if fore else 0.35, 0.0, fore)


## 터진 격납고 (선체 기준 좌표계 안에서): 휘어진 틀 안에서 불길이 일렁이고 검은 연기가 오른다
func _draw_hangar_blown(h: Vector2, s: int) -> void:
	draw_colored_polygon(PackedVector2Array([h + Vector2(-215, -60), h + Vector2(-120, -120), h + Vector2(30, -92), h + Vector2(150, -128), h + Vector2(222, -30),
		h + Vector2(190, 84), h + Vector2(40, 72), h + Vector2(-90, 106), h + Vector2(-205, 66)]), Color(0.05, 0.03, 0.03))
	for k in 5:
		var fl := 0.65 + 0.35 * sin(t * (9.0 + k) + k * 2.0 + s)
		var p := h + Vector2(-140.0 + k * 70.0, 30.0 - 12.0 * fl)
		draw_circle(p, 52.0 * fl, Color(0.85, 0.28, 0.06, 0.75))
		draw_circle(p + Vector2(0, 8), 26.0 * fl, Color(1.0, 0.7, 0.25, 0.9))
	for k in 4:
		var life := fmod(t * 0.35 + k * 0.25 + s * 0.13, 1.0)
		draw_circle(h + Vector2(sin(t * 0.8 + k) * 50.0, -90.0 - life * 380.0), 40.0 + life * 85.0, Color(0.16, 0.15, 0.18, 0.5 * (1.0 - life)))


## target = 살아 있는 드론: 차지·조준 중이거나 막 맞았으면 기체 외곽이 붉게 빛난다 (평소엔 강철색 테두리).
## 편대 색은 조종석 창(편대장은 감지 눈)과 추진기 불꽃에만 — 윤곽선으로 편대를 칠하지 않는다 (v0.113)
func _draw_drone(p: Vector2, i: int, scale_k: float, lit: float, spin: float, target := false) -> void:
	var col: Color = SQUAD_COL[squad_of(i)]
	var rim := Color(C_RIM, 0.35 + 0.3 * lit)                      # 강철색 테두리
	var hot := false
	if target:
		var rc := rim_color(i)
		rim = rim.lerp(Color(rc, 1.0), rc.a)
		hot = rc.a > 0.3
	var g: float = dglow[i] if i < dglow.size() else 0.0
	var a: float = (daim[i] if i < daim.size() else 0.0) + spin
	if is_leader(i):
		draw_set_transform(p, a, Vector2.ONE * LEADER_SIZE * scale_k)
		_leader_body(col, lit, g, rim, hot)
	else:
		draw_set_transform(p, a, Vector2.ONE * WING_SIZE * scale_k)
		_wing_body(col, lit, g, rim, hot)
	draw_set_transform(Vector2.ZERO, 0.0)


static func _mirror(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		out.append(Vector2(q.x, -q.y))
	return out


func _poly(pts: Array, fill: Color, edge: Color, w: float, glow := false) -> void:
	var pa := PackedVector2Array(pts)
	draw_colored_polygon(pa, fill)
	var ol := pa.duplicate()
	ol.append(pa[0])
	if glow:                                                           # 표적 윤곽선: 바깥으로 번진다
		draw_polyline(ol, Color(edge, edge.a * 0.3), w * 3.5)
	draw_polyline(ol, edge, w)


## 편대원: 날렵한 요격기 (단위 크기, 앞 = +x). 앞으로 젖힌 날개 + 쌍 꼬리날개 + 날개 끝 기관포 + 편대 색 조종석 + 편대 색 불꽃의 쌍 엔진
func _wing_body(col: Color, lit: float, g: float, rim: Color, hot: bool) -> void:
	var body := C_DRONE.lightened(0.12 * lit)
	var dark := C_DRONE_DARK
	var edge := rim
	var wing := [Vector2(0.2, 0.14), Vector2(-0.05, 0.92), Vector2(-0.38, 0.95), Vector2(-0.42, 0.16)]
	for side in [wing, _mirror(wing)]:
		_poly(side, dark, edge, 0.04, hot)
	for sd in [1.0, -1.0]:                                             # 날개 판 이음 + 날개 끝 기관포 (쏠 때만 포구가 달아오른다)
		draw_line(Vector2(0.05, 0.55 * sd), Vector2(-0.28, 0.6 * sd), Color(C_RIM, 0.25), 0.03)
		draw_line(Vector2(-0.2, 0.93 * sd), Vector2(0.28, 0.93 * sd), dark, 0.07)
		if g > 0.0:
			draw_circle(Vector2(0.3, 0.93 * sd), 0.035, Color(col, g))
	var fin := [Vector2(-0.55, 0.12), Vector2(-0.95, 0.45), Vector2(-0.9, 0.12)]
	for side in [fin, _mirror(fin)]:
		_poly(side, dark, edge, 0.035, hot)
	var hull := [Vector2(1.05, 0.0), Vector2(0.6, 0.12), Vector2(-0.2, 0.19), Vector2(-0.8, 0.15), Vector2(-0.9, 0.0),
		Vector2(-0.8, -0.15), Vector2(-0.2, -0.19), Vector2(0.6, -0.12)]
	_poly(hull, body, edge, 0.035, hot)
	draw_line(Vector2(0.55, 0), Vector2(-0.75, 0), Color(dark, 0.9), 0.025)   # 등줄기
	draw_line(Vector2(-0.1, 0.12), Vector2(-0.1, -0.12), Color(dark, 0.9), 0.02)
	_poly([Vector2(0.62, 0.0), Vector2(0.42, 0.08), Vector2(0.18, 0.07), Vector2(0.18, -0.07), Vector2(0.42, -0.08)],
		Color(col.lightened(0.2), 0.55 + 0.35 * g), Color(1, 1, 1, 0.4), 0.015)   # 조종석
	for sd in [0.08, -0.08]:                                           # 쌍 엔진 (편대 색 불꽃)
		draw_circle(Vector2(-0.9, sd), 0.07, dark)
		var fl := 0.12 + 0.05 * sin(t * 30.0 + sd * 40.0)
		draw_circle(Vector2(-1.02 - fl, sd), 0.09, Color(col, 0.35 * lit))
		draw_circle(Vector2(-0.98 - fl, sd), 0.07, Color(col.lightened(0.2), 0.7 * lit))
		draw_circle(Vector2(-0.95, sd), 0.04, Color(1, 0.97, 0.9, 0.85 * lit))


## 편대장: 육중한 지휘 포격기 (단위 크기, 앞 = +x). 두꺼운 장갑 몸통 + 넓은 날개 끝 엔진 포드(편대 색 불꽃) + 쌍 주포 + 편대 색 감지 눈 + 계급 갈매기 문장
func _leader_body(col: Color, lit: float, g: float, rim: Color, hot: bool) -> void:
	var body := C_DRONE.lightened(0.14 * lit)
	var dark := C_DRONE_DARK
	var edge := rim
	var wing := [Vector2(0.3, 0.28), Vector2(-0.15, 1.02), Vector2(-0.62, 1.0), Vector2(-0.55, 0.32)]
	for side in [wing, _mirror(wing)]:
		_poly(side, dark, edge, 0.03, hot)
	for sd in [1.0, -1.0]:                                             # 날개 끝 엔진 포드
		_poly([Vector2(-0.05, 0.9 * sd), Vector2(-0.75, 0.9 * sd), Vector2(-0.8, 1.12 * sd), Vector2(-0.05, 1.12 * sd)], body, edge, 0.03, hot)
		var fl := 0.1 + 0.04 * sin(t * 26.0 + sd * 3.0)
		draw_circle(Vector2(-0.9 - fl, 1.01 * sd), 0.1, Color(col, 0.35 * lit))
		draw_circle(Vector2(-0.85 - fl, 1.01 * sd), 0.08, Color(col.lightened(0.2), 0.7 * lit))
		draw_circle(Vector2(-0.82, 1.01 * sd), 0.05, Color(1, 0.97, 0.9, 0.85 * lit))
		draw_line(Vector2(-0.1, 0.62 * sd), Vector2(-0.45, 0.66 * sd), Color(C_RIM, 0.25), 0.03)   # 날개 판 이음
	for sd in [0.15, -0.15]:                                           # 쌍 주포
		draw_line(Vector2(0.35, sd), Vector2(1.2, sd), dark, 0.11)
		draw_line(Vector2(0.4, sd), Vector2(1.18, sd), Color(C_RIM, 0.5), 0.03)
		if g > 0.0:                                                    # 쏠 때만 포구가 달아오른다
			draw_circle(Vector2(1.2, sd), 0.06, Color(col, g))
	var hull := [Vector2(0.85, 0.0), Vector2(0.55, 0.34), Vector2(-0.45, 0.4), Vector2(-0.82, 0.22), Vector2(-0.82, -0.22),
		Vector2(-0.45, -0.4), Vector2(0.55, -0.34)]
	_poly(hull, body, edge, 0.035, hot)
	_poly([Vector2(0.45, 0.0), Vector2(0.2, 0.24), Vector2(-0.35, 0.26), Vector2(-0.35, -0.26), Vector2(0.2, -0.24)],
		C_HULL_LIT.darkened(0.2 * (1.0 - lit)), Color(dark, 0.9), 0.025)   # 등 장갑판
	for k in 3:                                                        # 계급 갈매기 문장 (도장, 강철색)
		var x := -0.15 - k * 0.14
		draw_polyline(PackedVector2Array([Vector2(x - 0.08, 0.16), Vector2(x, 0.0), Vector2(x - 0.08, -0.16)]), Color(C_RIM, 0.45 + 0.2 * lit), 0.04)
	draw_circle(Vector2(0.28, 0.0), 0.12, dark)                         # 감지 눈 (곧 쏘면 커진다)
	draw_circle(Vector2(0.28, 0.0), 0.08 + 0.04 * g, Color(col.lightened(0.3), 0.7 + 0.3 * g))
	draw_circle(Vector2(0.3, -0.03), 0.025, Color(1, 1, 1, 0.8))
	for sd in [0.2, 0.0, -0.2]:                                        # 꼬리 엔진 셋
		draw_circle(Vector2(-0.86, sd), 0.06, dark)
		draw_circle(Vector2(-0.94, sd), 0.045, Color(col.lightened(0.3), 0.75 * lit))
