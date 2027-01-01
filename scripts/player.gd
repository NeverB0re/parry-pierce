extends Node2D
## 플레이어: 작은 로켓. 머리는 평소 마우스 방향, 노즐 화염 길이가 추진 상태(활공/낙하)를 보여준다.
## 시뮬레이션은 main.gd 가 step() 으로 직접 호출한다(히트스톱/슬로모션 제어 때문).

const DotFx := preload("res://scripts/dot_fx.gd")
const P := DotFx.P
const HexShield := preload("res://scripts/hex_shield.gd")
const PlayerStats := preload("res://scripts/player_stats.gd")
const BASE_STATS := preload("res://data/player_stats.tres")

# ── 튜닝값 ─────────────────────────────────────────────
const RADIUS := 12.0
const GRAVITY := 900.0
const BASE_FALL := 480.0         # 마우스가 수평일 때 낙하 속도 상한
const DIVE_FALL := 1000.0        # 마우스를 아래로: 빨리 떨어진다
const BRAKE := 2600.0            # 역추진: 반대쪽 조준 시 초당 줄이는 속도
const BOUNCE_FREE := 260.0       # 적중 후 이만큼 튕겨 나올 때까지는 브레이크·표적 쪽 조종이 걸리지 않는다
const BOUNCE_LOCK_MAX := 0.6     # 그래도 이 시간이 지나면 풀린다
const BRAKE_FROM := 500.0        # 이 속도보다 빠를 때만 줄인다 (돌진 뒤 남은 관성. 평소 비행·낙하는 그대로)
const THRUST := 560.0            # 약한 무한 추진(좌우/하강)
const AIR_DRAG := 0.9
const PLATFORM_SPEED := 260.0
const GHOST_GAP := 62.0          # 회피 잔상 사이 간격 (기체 길이의 절반쯤)
const DASH_SPEED := 2600.0       # 돌진: 무적 + 표적에 닿으면 피해 1. 사거리 약 730px. 자원 없이 쿨다운만
const DRIVE_KEEP_MAX := 1800.0    # 돌진이 끝난 뒤 남는 속도 상한 (차지 강습까지는 그대로, PERFECT 드라이브만 걸린다)
const DASH_KEEP := 0.5          # 돌진이 끝난 뒤 남기는 속도 비율 (위쪽 관성은 남기지 않는다)
const DASH_DAMAGE := 1
const CHARGE_HOVER := 0.15       # 이 시간 이상 누르면 차지 자세(공중 정지)로 들어간다
const CHARGE_AUTO := 0.9         # 차지 완료 후 이 시간이 지나면 자동 발사 (v0.44: 1.3 → 0.9)
const CHARGE_SPEED := 3600.0     # 차지 돌진: 빠르게 꽂힌다. 사거리 약 950px (요격 고정이면 무제한)
const CHARGE_DASH_TIME := 0.265
const PERFECT_EVADE_GRAZE := 16.0   # 퍼펙트 회피로 인정하는 근접 여유 (몸 반지름에 더함)
const PERFECT_EVADE_INVULN := 0.8   # 퍼펙트 회피 성공 시 추가 무적 (회피 직후 다른 곳에 맞는 일 방지)
const PARRY_PUSH := 1100.0          # 휩쓰는 팔을 그냥 패리하면: 피해 없이 반대쪽으로 튕겨나기만 한다
const PARRY_PUSH_SHIELD := 0.5
const PERFECT_WINDOW := 0.07     # 패리 누른 뒤 이 시간 안에 막으면 PERFECT
const PARRY_MIN := 0.09          # 짧게 눌러도 이 시간만큼은 패리 유지
const PARRY_COOLDOWN := 0.55     # 끝까지 버틴 뒤 재입력 대기 (남발 방지)
const PARRY_RELEASE_CD := 0.25   # 중간에 뗐을 때 재입력 대기
const PARRY_DASH_SPEED := 3900.0 # 일반 패리의 리버스 드라이브: 느리고 사거리가 있다 (NORMAL_DRIVE_TIME). 월드가 느려져도 플레이어는 실시간
const PARRY_DASH_SPEED_PERFECT := 9000.0   # PERFECT: 거의 순간이동처럼 (끝나면 잔상 궤적, main.on_power_dash_end)
const PARRY_DASH_TIME := 0.22
const NORMAL_DRIVE_TIME := 0.32  # 일반 패리 드라이브 사거리 ≈ 1250px. PERFECT 패리만 사거리 무제한
const UNLIMITED_REACH := 3200.0  # 리버스 드라이브·요격: 사거리 무제한 (표적·벽·천장·바닥에 닿을 때까지). 조준선·어시스트는 이 거리까지 본다
const UNLIMITED_MAX_T := 1.2     # 그래도 이 시간이 지나면 끝난다 (안전장치)
const REFLECT_RADIUS_NORMAL := 70.0   # 반사 코어 반경: 일반 리버스 드라이브
const REFLECT_RADIUS_PERFECT := 105.0 # 반사 코어 반경: PERFECT 리버스 드라이브
const REFLECT_CAP_NORMAL := 6         # 반사 코어 최대 반사 수: 일반 리버스 드라이브
const REFLECT_CAP_PERFECT := 12       # 반사 코어 최대 반사 수: PERFECT 리버스 드라이브
const POWER_RADIUS := 8.0        # 패리 돌진은 타격 범위도 넓다
# 직격 후: v0.6 방식 — 위로 솟구치고, 들어온 반대쪽으로 약간 밀리며, 마우스 좌우로 조종한다
const BOUNCE_STEER := 750.0      # 튕길 때 마우스 좌우 방향으로 더하는 가로 속도 (좌우 조종)
const ASSIST_SLACK := 60.0           # 사거리 여유
const CHARGE_ASSIST_SCALE := 0.72    # 차지 강습 일반 표적 오토에임 각도 배수 (요격 표적은 1.0 유지, 빈 공간 회피 시 보스 쪽 빨림 완화)
const BOUNCE_THRUST := 2.0       # 튕겨나는 동안 좌우 추진 배율
const NORMAL_DRIVE_SHIELD := 0.5 # 일반 패리 드라이브: 착지·적중 후 짧은 무적
const STRONG_SHIELD := 1.0       # PERFECT 리버스 드라이브·완전 동조 차지 적중 후 튕겨나는 동안 무적 (돌진하면 끝)
const BOUNCE_LIFT := 1.0         # 튕김 방향에 더하는 위쪽 몫 (표적 옆을 치면 45도로 솟구친다. 표적 아래에서 치면 0 → 아래로 떨어져 나온다)
const STRIKE_SHIELD := 0.6       # 요격 후 튕겨나는 동안 무적 (돌진하면 끝)
                                 # 일반 돌진 적중은 무적 없이 튕기기만 한다 (잔탄만 막는 옅은 실드 SMALL_GUARD_HIT) — 일반 공격 연타로 무적을 도배하지 못하게
const SMALL_GUARD_HIT := 0.3
const PRESS_PIN_SPEED := 2300.0  # 프레스(천장 근접공격)를 패리하면 이 속도로 아래로 내리꽂힌다
const PRESS_PIN_TIME := 1.0
const STUN_INVULN := 0.4         # 스턴이 끝난 뒤 추가 무적
const DASH_PARRY_GRACE := 0.12   # 돌진패리: 일반 돌진이 끝난 직후에도 이만큼은 돌진 중으로 친다
const CHAIN_TIME := 4.0          # 강습 코어: 이 시간 안에 다음 요격이 없으면 연쇄가 끊긴다
const CHAIN_BONUS := 2           # 연쇄 한 단계당 요격 피해 +2
const CHAIN_MAX := 3
const QUICK_TIME := 3.0          # 요격 성공: 이 시간 안의 다음 차지는 절반 시간에 모인다 (동조와 달리 피해 배율 없음)
const STRIKE_PASS := 0.25         # 적중 직후 이 시간 안에 시작한 일반 돌진은, 방금 맞힌 표적의 원 안쪽에서만 충돌하지 않는다 (적 안에서 빠져나오는 돌진이 멈추지 않게)
const CHASE_SPEED := 760.0        # 추격 (강철 새): 마우스 쪽으로 좌우로만 움직이는 빠르기
const CHASE_PULL := 7.0           # 마우스에 가까워지면 부드럽게 멎는다
const CHASE_RISE := 1300.0        # 달리는 높이로 되돌아가는 빠르기
const FLIP_TIME := 0.32              # 플립: 이동은 마우스를 따르며 이 시간 동안 뒤집어 무적
const FLIP_COOLDOWN := 0.5           # 시작부터 잰다
const FLIP_BUFFER := 0.16
const CHASE_STUN := 0.3
const CHASE_INVULN := 1.6
const DASH_INVULN := 0.16        # 일반 돌진(0.28초)의 무적 구간
const SMALL_GUARD := 0.25        # 일반 돌진이 끝난 직후 이 시간 동안 잔탄에 맞지 않는다 (옅은 실드)
const HEAT_RING_HOLD := 1.0      # 다 회복된 뒤 이만큼 보였다가
const HEAT_RING_FADE := 0.4      # 이만큼에 걸쳐 사라진다
const HEAT_RING_BREAK := 0.7     # 셋째 피격으로 셀이 깨질 때 빈 링이 붉게 깜빡이는 시간
const HURT_PUSH := 500.0
const HURT_POP := 380.0          # 맞으면 살짝 솟구친다
const LAUNCH_SPEED := 1850.0     # 발판에서의 첫 돌진 = 발사. 정점 약 y -2400 (어깨 높이)
const LAUNCH_FLOAT := 0.25       # 발사 직후 중력 없음
const LAUNCH_STEER := 0.25       # 발사 방향에 마우스 좌우가 반영되는 정도
const ROT_SPEED := 12.0          # 머리가 마우스를 따라 도는 빠르기
const AIM_DEADZONE := 40.0       # 마우스가 기체에 이만큼 가까우면 방향 유지 (떨림 방지)
const WALL_L := -1450.0
const WALL_R := 1450.0
const CEILING := -3080.0         # 보이는 천장 아랫면 (뿔 끝 -3030 바로 위)
const PLAT_CENTER := Vector2(650, -40)   # 시작 발판 윗면 중앙
const PLAT_HALF := 90.0


var main: Node
var boss: Node
var stats: PlayerStats = BASE_STATS.duplicate()   # 업그레이드가 바꿀 수 있는 수치 (scripts/player_stats.gd). 기본값의 복사본

var vel := Vector2.ZERO
var on_platform := false
var dash_t := 0.0
var dash_kind := ""              # "dash" | "charge" | "power"
var dash_total := 0.28
var perfect_dash := false        # PERFECT 패리 돌진
var reflect_left := 0            # 이번 리버스 드라이브에서 남은 반사 코어 횟수
var sync_charge := false         # 완전 동조(4배) 차지 강습: PERFECT 드라이브처럼 빠르다
var evade_window := 0.0          # 퍼펙트 회피 판정이 남은 시간
var evade_inv_t := 0.0           # 퍼펙트 회피로 얻은 무적이 남은 시간 (회피 무적 판단용)
var evade_rewarded := false      # 이번 돌진에서 이미 퍼펙트 회피 보상을 받음
var evade_invuln := 0.0          # 이번 퍼펙트 회피로 얻은 추가 무적 길이 (돌진 중 다른 공격에 닿을 때마다 이 길이로 되돌린다)
var assist_lock := false          # 에임 어시스트가 표적에 붙어 있음
var assist_pos := Vector2.ZERO   # 붙은 표적 위치
var assist_r := 0.0
var dash_held := false           # 좌클릭을 누르고 있는 중 (스턴 중 선입력 판단용)
var buffed := false              # 퍼펙트 회피 버프: 다음 차지 공격 피해 2배, 차지 시간 절반
var buff_strong := false         # 패리 불가 공격을 퍼펙트 회피해 얻은 강한 버프 (4배)
var buff_t := 0.0                # 동조 남은 시간
var last_hit_strong := false     # 방금 일격이 강한 버프를 소모했는가 (main.gd 가 이펙트에 사용)
var queued_press := false        # 스턴 중 누른 좌클릭: 회복하면 차지 시작
var pending_kind := ""           # 쿨다운 중에 뗀 돌진: 쿨다운이 끝나는 즉시 나간다
var parry_queue := 0.0           # 패리 쿨다운 중 누른 입력 기억
var charging := false            # 좌클릭 누르는 중 (짧게 떼면 돌진, 다 모으면 차지 돌진)
var charge_t := 0.0
var charged_notified := false
var dash_cd := 0.0
var charge_cd := 0.0             # 차지 강습 후 다음 차지가 완료될 수 있을 때까지
var quick_t := 0.0               # 빠른 차지 남은 시간 (요격 성공으로 얻는다)
var chain := 0                   # 강습 코어: 연쇄 요격 횟수 (요격 피해 +2 씩, 최대 +6). 시간이 지나거나 맞으면 끊긴다
var chain_t := 0.0
var heat_vis := 0.0              # 잔탄 체력 링이 보이는 남은 시간 (과열 중엔 계속 가득)
var heat_cells := 0              # 링에 차오른 칸 = 쌓인 과열 (바뀌는 순간을 알아 번쩍임을 준다)
var heat_flash := 0.0            # 칸이 깎이거나 돌아온 순간의 번쩍임
var heat_flash_k := 0            # 번쩍이는 칸
var heat_break := 0.0            # 셀이 깨진 직후: 빈 링이 붉게 깜빡인다
var graze_flash := 0.0           # 잔탄 피격 표시 전용. 냉각으로 단계가 바뀔 때는 흔들리지 않는다.
var parry_active := false
var parry_held := false
var parry_t := 0.0
var parry_cd := 0.0
var aim_phase := false           # 패리 성공 → 슬로우 → 방향 지정
var aim_left := 0.0
var aim_perfect := false
var aim_boost := false           # 돌진패리 성공 → 이어지는 리버스 드라이브가 청록 조준선·꼬리로 보인다 (연출만)
var power_boost := false         # 지금 리버스 드라이브가 돌진패리에서 나왔다 (피해 DASH_PARRY_MULT 배)
const DASH_PARRY_MULT := 1.2      # 돌진패리 보상: 리버스 드라이브 피해 20% 더
var invuln := 0.0                # 피격 후 무적
var bouncing := false            # 직격 후 튕겨나는 중
var bounce_from := Vector2.ZERO  # 튕겨나기 시작한 자리 (BOUNCE_FREE 만큼 멀어질 때까지는 브레이크·표적 쪽 조종이 걸리지 않는다)
var bounce_lock_t := 0.0         # 그 잠금이 남은 시간 (BOUNCE_LOCK_MAX 안전장치)
var bounce_rise := 0.0           # 직격 튕김의 처음 솟구치는 속도 (0 = 직격 튕김 아님). 통제 회복 판정용
var parry_hit := false           # 이번 패리 판정에서 무언가를 막았다 → 판정이 끝나도 패리 쿨다운 없음
var shield_t := 0.0              # 돌진/직격 후 무적
var small_guard := 0.0           # 일반 돌진이 끝난 직후: 잔탄만 맞지 않는 시간
var strike_pass_t := 0.0         # 적중 직후 남은 시간: 이때 시작한 일반 돌진은 맞힌 표적의 원 안쪽을 통과한다
var pass_target := {}            # 방금 맞힌 표적 {kind, idx}
var dash_age := 0.0
var flipping := false            # 추격의 플립 중
var flip_dir := 1.0
var flip_want := 0.0             # 플립 선입력
var held := false               # 보스가 붙잡아 두는 중 (흡입 굴착): 요격 돌진만 나간다
var intercept_lock := false     # 이번 돌진 경로에 요격할 수 있는 공격이 있다: 닿을 때까지 표적(방어막·코어·부위)은 통과한다 (요격 최우선)
var dash_pass := false           # 지금 돌진이 그 표적의 원 안쪽을 빠져나오는 중 (원을 벗어나면 꺼진다)
var dash_parry_t := 0.0          # 일반 돌진이 끝난 뒤 돌진패리가 아직 인정되는 시간
var shield_max := 1.0
var stun := 0.0
var launch_t := 0.0
var aim := Vector2.UP
var facing := -PI * 0.5
var trail: Array[Vector2] = []
var exhaust: Array[Vector2] = []        # 분사 자취: 노즐에서 뿜긴 자리 (새것부터, 월드 좌표)
var exhaust_vel: Array[Vector2] = []    # 그 분사가 흘러가는 속도 (방향 = 뿜을 때의 기체 뒤쪽)
var ghost_at := Vector2.INF              # 마지막으로 회피 잔상을 남긴 곳 (INF = 회피 중이 아님)
var parry_flash := 0.0
var frozen := false              # 승리/용암 연출 중 정지
var ship_view: CanvasItem        # 기체를 대신 그리는 맨 앞 층 (main.gd). 없으면 _draw 가 직접 그린다
var _jitter := Vector2.ZERO      # 차지 중 떨림 (그림만)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST      # 도트가 번지지 않게


func reset(pos: Vector2, platform := false) -> void:
	position = pos
	vel = Vector2.ZERO
	on_platform = platform
	flipping = false
	flip_want = 0.0
	dash_t = 0.0
	dash_kind = ""
	perfect_dash = false
	reflect_left = 0
	sync_charge = false
	charging = false
	charge_t = 0.0
	bouncing = false
	dash_cd = 0.0
	bounce_rise = 0.0
	parry_hit = false
	charge_cd = 0.0
	quick_t = 0.0
	chain = 0
	chain_t = 0.0
	heat_vis = 0.0
	heat_cells = 0
	heat_flash = 0.0
	heat_break = 0.0
	graze_flash = 0.0
	small_guard = 0.0
	strike_pass_t = 0.0
	pass_target = {}
	dash_pass = false
	dash_parry_t = 0.0
	evade_window = 0.0
	evade_rewarded = false
	dash_held = false
	buffed = false
	buff_strong = false
	buff_t = 0.0
	queued_press = false
	pending_kind = ""
	parry_queue = 0.0
	parry_active = false
	parry_held = false
	parry_cd = 0.0
	aim_phase = false
	aim_boost = false
	power_boost = false
	invuln = 0.0
	shield_t = 0.0
	stun = 0.0
	launch_t = 0.0
	aim = Vector2.UP
	facing = -PI * 0.5
	frozen = false
	visible = true
	trail.clear()
	exhaust.clear()
	exhaust_vel.clear()
	queue_redraw()


## 근접공격(팔·프레스)은 회피 불가: 일반 돌진의 무적으로는 통과할 수 없다 (리버스 드라이브·차지 강습·피격 후 무적 등은 그대로)
func is_immune_melee() -> bool:
	return frozen or aim_phase or shield_t > 0.0 or invuln > 0.0 or launch_t > 0.0 or (dash_t > 0.0 and dash_kind != "dash")


## 일반 돌진은 처음 DASH_INVULN 동안만 무적이다 (끝 무렵 탄 속에 들어가 있으면 맞는다 — 탄으로 파고드는 데 위험이 따르게)
func is_immune() -> bool:
	return frozen or aim_phase or (dash_t > 0.0 and (dash_kind != "dash" or flipping or dash_age < DASH_INVULN)) or shield_t > 0.0 or invuln > 0.0 or launch_t > 0.0


## 모든 돌진은 표적에 닿으면 타격한다 (일반 돌진도 피해 1)
func is_attacking() -> bool:
	return dash_t > 0.0 and dash_kind != ""


## 반사 코어가 지금 탄을 되돌리는 중인가
## 반사 코어: 리버스 드라이브 돌진 중 둘레 탄을 되돌린다 (일반·PERFECT 모두, 최대 개수 제한)
func is_reflecting() -> bool:
	return stats.reflect and dash_kind == "power" and dash_t > 0.0 and reflect_left > 0


## 현재 리버스 드라이브의 반사 반경 (PERFECT 가 더 넓다)
func reflect_radius() -> float:
	return REFLECT_RADIUS_PERFECT if perfect_dash else REFLECT_RADIUS_NORMAL


## 카메라용: 차지가 절반 넘게 모였을 때부터 0 → 1 (짧게 누르는 연속 돌진에는 카메라가 움직이지 않게)
func charge_view() -> float:
	if not charging:
		return 0.0
	var need := charge_need()
	return clampf((charge_t - need * 0.5) / (need * 0.5), 0.0, 1.0)


## 차지 완료에 필요한 시간 (퍼펙트 회피 버프나 요격 직후의 빠른 차지가 있으면 절반)
func charge_need() -> float:
	return stats.charge_time * (0.5 if buffed or quick_t > 0.0 else 1.0)


func is_charged() -> bool:
	return charging and charge_t >= charge_need()


func is_hovering_charge() -> bool:
	return charging and charge_t >= CHARGE_HOVER


func can_dash() -> bool:
	return not (frozen or aim_phase or stun > 0.0 or dash_cd > 0.0 or dash_t > 0.0)


## 좌클릭 누름: 발판 위면 발사, 아니면 모으기 시작 (짧게 떼면 돌진, 다 모아 떼면 차지 돌진)
func press_dash() -> void:
	dash_held = true
	if frozen or aim_phase:
		return
	if chasing():
		flip_want = FLIP_BUFFER
		return
	if on_platform and stun <= 0.0:
		_launch()
		return
	if stun > 0.0:
		queued_press = true             # 추락(스턴) 중 선입력: 회복하자마자 모으기 시작
		return
	pending_kind = ""
	charging = true
	charge_t = 0.0
	charged_notified = false


## 추격 중 (좌우 이동 + 플립만)
func chasing() -> bool:
	return boss != null and boss.chase_on()


## 추격의 회피: 이동은 평소대로 마우스를 따르며 제자리에서 한 바퀴 구른다. 돌진의 회피 규칙(퍼펙트 회피)을 그대로 쓰고 구르는 내내 무적이다
func _flip() -> void:
	var dx: float = main.aim_offset(position).x
	flip_dir = signf(dx) if absf(dx) > 12.0 else (signf(vel.x) if absf(vel.x) > 1.0 else 1.0)
	flip_want = 0.0
	flipping = true
	dash_kind = "dash"
	pending_kind = ""
	dash_pass = false
	dash_total = FLIP_TIME
	dash_t = FLIP_TIME
	dash_cd = FLIP_COOLDOWN
	evade_window = stats.perfect_evade_window
	evade_rewarded = false
	intercept_lock = false
	dash_age = 0.0
	bouncing = false
	main.on_dash(position, Vector2(flip_dir, 0.0), "dash")


## 추격의 움직임: 중력 없이 달리는 높이를 지키며 마우스를 따라 좌우로만 간다
func _step_chase(m: Vector2, dt: float) -> void:
	var want := 0.0
	if stun <= 0.0 and m.length() > AIM_DEADZONE:
		want = clampf(m.x * CHASE_PULL, -CHASE_SPEED, CHASE_SPEED)
	vel.x = lerpf(vel.x, want, 1.0 - exp(-(5.0 if stun > 0.0 else 16.0) * dt))
	vel.y = lerpf(vel.y, clampf((boss.chase_y() - position.y) * 6.0, -CHASE_RISE, CHASE_RISE), 1.0 - exp(-10.0 * dt))


## 좌클릭 뗌: 다 모았으면 차지 돌진, 아니면 일반 돌진 (모은 시간이 버려지지 않는다)
func release_dash() -> void:
	dash_held = false
	queued_press = false
	if not charging:
		return
	var kind := "charge" if is_charged() else "dash"
	charging = false
	_fire(kind)


## 쿨다운 중이면 기억했다가 끝나는 즉시 (짧은 돌진은 거의 끝났을 때만 기억)
func _fire(kind: String) -> void:
	if held and not (kind == "charge" and _intercept_on_path(UNLIMITED_REACH)):
		main.on_held_struggle(position)
		return
	if can_dash():
		_dash(kind)
	elif kind == "charge" or (dash_cd <= stats.dash_buffer and dash_t <= 0.0):
		pending_kind = kind


## 차지 취소(피격/패리 전환)
func cancel_charge() -> void:
	charging = false
	pending_kind = ""


func _dash(kind: String) -> void:
	dash_kind = kind
	pending_kind = ""
	dash_pass = kind == "dash" and strike_pass_t > 0.0 and not pass_target.is_empty()
	var spd := DASH_SPEED
	dash_total = stats.dash_time
	if kind == "charge":
		spd = CHARGE_SPEED
		dash_total = CHARGE_DASH_TIME
		sync_charge = buffed and buff_strong
		if sync_charge:                          # 완전 동조: PERFECT 패리 드라이브처럼 거의 순간이동, 사거리 무제한
			spd = PARRY_DASH_SPEED_PERFECT
			dash_total = PARRY_DASH_TIME
	dash_t = dash_total
	dash_cd = stats.dash_cooldown
	if kind == "charge":
		charge_cd = stats.charge_cooldown
		quick_t = 0.0
	evade_window = stats.perfect_evade_window if kind == "dash" else 0.0
	evade_rewarded = false
	vel = aim * spd
	intercept_lock = kind == "charge" and _intercept_on_path(UNLIMITED_REACH)
	dash_age = 0.0
	bouncing = false
	if bounce_rise > 0.0:                    # 직격 튕김 중 돌진: 튕김 무적은 여기서 끝 (돌진 자체가 무적)
		bounce_rise = 0.0
		shield_t = 0.0
	main.on_dash(position, aim, kind)


func _launch() -> void:
	on_platform = false
	launch_t = LAUNCH_FLOAT
	vel = Vector2(aim.x * LAUNCH_STEER, -1.0).normalized() * LAUNCH_SPEED
	main.on_launch(position)


## 우클릭/Space 누름: 패리 판정 (모으던 차지는 취소)
func parry_press() -> void:
	parry_held = true
	queued_press = false
	if frozen or aim_phase or parry_active or stun > 0.0:
		return
	if parry_cd > 0.0:
		parry_queue = stats.parry_buffer            # 쿨다운이 곧 끝나면 그때 발동
		return
	parry_active = true
	parry_hit = false
	parry_t = 0.0


func parry_release() -> void:
	parry_held = false


func parry_reach() -> float:
	return RADIUS + (stats.parry_reach if parry_active else 0.0)


## 탄 패리 성공: 시간이 느려지고 방향을 정한다 → 패리 돌진
## 돌진패리: 스스로 돌진해(일반 돌진·차지 강습, 끝난 직후 잠깐 포함) 탄막으로 다가가며 하는 패리. PERFECT 판정은 타이밍대로이고,
## 대신 이어지는 리버스 드라이브 뒤 돌진·차지 쿨다운이 바로 돌아온다. (리버스 드라이브 중에는 해당 없음)
func is_dash_parry() -> bool:
	return (dash_t > 0.0 and (dash_kind == "dash" or dash_kind == "charge")) or dash_parry_t > 0.0


func on_parry_success(perfect: bool, boosted := false) -> void:
	dash_parry_t = 0.0
	parry_active = false
	parry_cd = 0.0
	cancel_charge()                              # 패리에 성공하면 차지는 끊긴다 (리버스 드라이브가 대신 나간다)
	queued_press = false
	dash_t = 0.0
	_end_dash()
	on_platform = false
	launch_t = 0.0
	vel = Vector2.ZERO
	aim_phase = true
	aim_perfect = perfect
	aim_boost = boosted
	aim_left = stats.aim_time_perfect if perfect else stats.aim_time
	parry_flash = 1.0


## 잔탄 흡수: 패리 판정은 그대로 열려 있다. 판정이 끝나면 쿨다운은 평소대로 돈다 —
## 잔탄은 패리 연타로 버티는 대상이 아니다 (돌진 무적·회피가 안전망, v0.128 규칙 변경). 주탄 패리만 쿨다운을 없앤다
func on_absorb() -> void:
	pass


## 프레스(천장 근접공격)를 패리: 막기는 했지만 거대한 힘에 아래로 내리꽂힌다 (제어 불능, 융해 지대로)
func on_press_pin() -> void:
	parry_active = false
	parry_cd = 0.0
	cancel_charge()
	queued_press = false
	dash_t = 0.0
	_end_dash()
	bouncing = false
	bounce_rise = 0.0
	on_platform = false
	launch_t = 0.0
	vel = Vector2(0.0, PRESS_PIN_SPEED)
	stun = PRESS_PIN_TIME
	shield_t = PRESS_PIN_TIME                    # 막기는 했으니 피해는 없다 (대신 내리꽂힘)
	shield_max = PRESS_PIN_TIME
	parry_flash = 0.6


## 휩쓰는 팔을 그냥 패리: 피해는 없지만 패리 돌진도 없다. 팔 반대쪽으로 튕겨나기만 한다
func on_parry_push(away: Vector2) -> void:
	parry_active = false
	parry_cd = 0.0
	cancel_charge()
	dash_t = 0.0
	_end_dash()
	on_platform = false
	launch_t = 0.0
	vel = away.normalized() * PARRY_PUSH
	bouncing = true
	shield_t = PARRY_PUSH_SHIELD
	shield_max = PARRY_PUSH_SHIELD
	parry_flash = 0.6


## 지금 조준 중인 리버스 드라이브의 사거리 (PERFECT 또는 돌파 코어 돌진패리 = 무제한)
func parry_dash_reach() -> float:
	return UNLIMITED_REACH if (aim_perfect or (aim_boost and stats.breakthrough)) else PARRY_DASH_SPEED * NORMAL_DRIVE_TIME


## 차지 강습 사거리 (완전 동조면 무제한: 조준선 길이)
func charge_reach() -> float:
	return UNLIMITED_REACH if buffed and buff_strong else CHARGE_SPEED * CHARGE_DASH_TIME


## 조준선의 길이: 지금 놓으면 실제로 닿는 거리. 경로에 요격할 공격이 있으면 요격 고정(intercept_lock)과 똑같이 무제한
func aim_line_reach() -> float:
	var reach := parry_dash_reach() if aim_phase else charge_reach()
	return UNLIMITED_REACH if reach < UNLIMITED_REACH and _intercept_on_path(UNLIMITED_REACH) else reach


## 사거리 무제한 돌진인가 (PERFECT 리버스 드라이브, 돌파 코어 돌진패리, 완전 동조 차지, 요격 고정된 리버스 드라이브·차지 강습)
func _unlimited() -> bool:
	return (dash_kind == "power" and (perfect_dash or (power_boost and stats.breakthrough) or chasing())) or (dash_kind == "charge" and sync_charge) or ((dash_kind == "power" or dash_kind == "charge") and intercept_lock)


## 돌진 경로(지금 위치 → 조준 방향 reach)에 요격할 수 있는 공격 판정이 걸려 있는가
func _intercept_on_path(reach: float) -> bool:
	var at := 0.0
	while true:
		var q := position + aim * at
		var hb: Dictionary = boss.clash_box(q)
		if not hb.is_empty() and boss.overlaps(hb, q, RADIUS + 30.0):
			return true
		if at >= reach:
			break
		at = minf(reach, at + maxf(40.0, float(hb.get("gap", 0.0)) - RADIUS - 30.0))   # 촉수는 판정까지 남은 거리(gap)를 안다: 그만큼은 건너뛴다 (매 프레임 그리는 조준선이 무겁지 않게)
	return false


## 방향 지정 종료 → 마우스 방향으로 패리 돌진(공격 판정, 강한 데미지)
func launch_parry_dash() -> void:
	if not aim_phase:
		return
	aim_phase = false
	dash_kind = "power"
	perfect_dash = aim_perfect
	reflect_left = REFLECT_CAP_PERFECT if aim_perfect else REFLECT_CAP_NORMAL
	power_boost = aim_boost
	aim_boost = false
	dash_total = PARRY_DASH_TIME if aim_perfect else NORMAL_DRIVE_TIME
	dash_t = dash_total
	dash_cd = stats.dash_cooldown
	if power_boost:                              # 돌진패리 보상: 돌진·차지 쿨다운이 바로 돌아온다
		dash_cd = 0.0
		charge_cd = 0.0
	vel = aim * (PARRY_DASH_SPEED_PERFECT if aim_perfect else PARRY_DASH_SPEED)
	parry_cd = PARRY_RELEASE_CD
	intercept_lock = _intercept_on_path(UNLIMITED_REACH)
	dash_age = 0.0
	main.on_parry_launch(position, aim)


## 일반 돌진 중 공격이 스치는지 검사할 상태인가 (main.gd 가 공격 판정과 겹치는지 검사)
func can_evade_reward() -> bool:
	return dash_kind == "dash" and dash_t > 0.0 and evade_window > 0.0 and not evade_rewarded


## 퍼펙트 회피 (돌진 시작 직후 공격이 스침): 다음 차지 강화 + 무적 연장 + 돌진 쿨다운 즉시 초기화.
## 그냥 무적으로 통과한 것은 보상·연출이 없다
func try_evade_reward(strong := false) -> void:
	if evade_window <= 0.0:
		return
	evade_rewarded = true
	buffed = true
	buff_strong = buff_strong or strong            # 이미 강한 버프가 있으면 약한 회피로 내려가지 않는다
	buff_t = stats.sync_time                       # 다시 얻으면 지속 시간 갱신
	evade_invuln = PERFECT_EVADE_INVULN * (1.5 if strong else 1.0)
	invuln = maxf(invuln, evade_invuln)            # 성공 직후 다른 공격에 맞지 않도록 무적 연장
	evade_inv_t = evade_invuln
	dash_cd = dash_t                               # 이 돌진이 끝나는 즉시 다시 돌진할 수 있다
	main.on_perfect_evade(position, strong)


## 퍼펙트 회피에 성공한 돌진이 진행되는 동안(기본 회피 무적 시간) 다른 공격과 닿을 때마다 추가 무적을 처음 길이로 되돌린다
## (도착한 자리에서도 무사할 확률을 높인다)
func can_refresh_evade() -> bool:
	return evade_rewarded and dash_kind == "dash" and dash_t > 0.0


func refresh_evade_invuln() -> void:
	invuln = maxf(invuln, evade_invuln)
	evade_inv_t = maxf(evade_inv_t, evade_invuln)


## 회피 무적 중인가: 일반 돌진의 무적 구간 또는 퍼펙트 회피 무적. 이때 통과한 공격은 그 뒤로 맞지 않는다 (main.gd).
## 근접공격은 일반 돌진 무적으로 못 피하므로 퍼펙트 회피 무적만 친다
func dodge_immune(melee := false) -> bool:
	var dash_window := dash_t > 0.0 and dash_kind == "dash" and (flipping or dash_age < DASH_INVULN)
	return evade_inv_t > 0.0 or (dash_window and not melee)


## 피격: 잠시 조작 불가(스턴), 살짝 솟구친 뒤 추락
func on_hurt(push: Vector2) -> void:
	chain = 0                                       # 맞으면 연쇄 요격이 끊긴다
	chain_t = 0.0
	dash_parry_t = 0.0
	cancel_charge()
	_clear_buff()
	queued_press = dash_held                       # 누르고 있었다면 스턴이 끝나자마자 모으기 시작
	evade_window = 0.0
	var sx := signf(push.x) if absf(push.x) > 0.05 else (1.0 if randf() < 0.5 else -1.0)
	vel = Vector2(sx * HURT_PUSH, -HURT_POP)
	stun = stats.stun_time
	invuln = stats.stun_time + STUN_INVULN
	dash_t = 0.0
	dash_kind = ""
	perfect_dash = false
	reflect_left = 0
	parry_active = false
	bouncing = false
	on_platform = false
	launch_t = 0.0
	flipping = false
	if chasing():                                   # 추격: 짧게 휘청이며 길 안쪽으로 밀리고, 벽을 빠져나올 때까지 무적
		var back: float = boss.chase_x(position) - position.x
		vel = Vector2(clampf(back * 5.0, -HURT_PUSH, HURT_PUSH), 0.0)
		stun = CHASE_STUN
		invuln = CHASE_INVULN
		queued_press = false


func step(dt: float) -> void:
	if frozen:
		queue_redraw()
		return
	if buffed:                                    # 동조 지속 시간: 월드 시간으로 줄어든다 (슬로우 중엔 느리게)
		buff_t -= dt * main.world_scale()
		if buff_t <= 0.0 and not (dash_t > 0.0 and dash_kind == "charge"):   # 끝날 무렵 시전한 차지 강습은 끝날 때까지 유지
			_clear_buff()
	var m: Vector2 = main.aim_offset(position)
	assist_lock = false
	if m.length() > AIM_DEADZONE:
		aim = m.normalized()
		if aim_phase:                                 # 에임 어시스트: 사거리 안 표적이 조준선 가까이 있으면 살짝 끌어당긴다
			aim = _assisted(aim, parry_dash_reach(), POWER_RADIUS)
		elif is_charged() or pending_kind == "charge":
			aim = _assisted(aim, charge_reach(), 0.0, CHARGE_ASSIST_SCALE)
	if aim_phase:
		facing = lerp_angle(facing, aim.angle(), 1.0 - exp(-ROT_SPEED * 2.0 * dt))
		queue_redraw()
		return

	dash_cd = maxf(0.0, dash_cd - dt)
	charge_cd = maxf(0.0, charge_cd - dt)
	if not charging:                              # 모으는 중에는 줄지 않는다 (쏠 때 소모)
		quick_t = maxf(0.0, quick_t - dt)
	small_guard = maxf(0.0, small_guard - dt)
	strike_pass_t = maxf(0.0, strike_pass_t - dt)
	evade_window = maxf(0.0, evade_window - dt)
	evade_inv_t = maxf(0.0, evade_inv_t - dt)
	parry_cd = maxf(0.0, parry_cd - dt)
	invuln = maxf(0.0, invuln - dt)
	dash_parry_t = maxf(0.0, dash_parry_t - dt)
	shield_t = maxf(0.0, shield_t - dt)
	if shield_t <= 0.0:
		bounce_rise = 0.0
	if shield_t <= 0.0:
		bouncing = false
	launch_t = maxf(0.0, launch_t - dt)
	bounce_lock_t = maxf(0.0, bounce_lock_t - dt)
	parry_flash = maxf(0.0, parry_flash - dt * 4.0)
	if chain > 0:
		chain_t -= dt
		if chain_t <= 0.0:
			chain = 0
	_step_heat_ring(dt)
	if stun > 0.0:
		stun -= dt
		if stun <= 0.0:
			stun = 0.0
			main.on_stun_recover(position)
			if queued_press and dash_held:
				queued_press = false
				press_dash()
	var chase := chasing()
	if chase:
		cancel_charge()
		on_platform = false
		launch_t = 0.0
		if flip_want > 0.0 and can_dash():
			_flip()
		flip_want = maxf(0.0, flip_want - dt)
	if pending_kind != "" and can_dash() and not on_platform:
		if held:
			pending_kind = ""
		else:
			_dash(pending_kind)
	if charging:
		charge_t += dt
		if charge_cd > 0.0:                   # 차지 쿨다운 중: 모이지 않는다 (감속·떨림도 없음). 끝나면 0부터 모인다. 그 전에 떼면 일반 돌진
			charge_t = 0.0
		if charge_t >= charge_need() and not charged_notified:
			charged_notified = true
			main.on_charged(position)
		if is_charged() and not held and charge_t >= charge_need() + CHARGE_AUTO:   # 차지 완료 후 잠시 지나면 자동 발사
			charging = false
			_fire("charge")
	if parry_queue > 0.0:
		parry_queue -= dt
		if parry_cd <= 0.0 and parry_held and not parry_active and stun <= 0.0:
			parry_queue = 0.0
			parry_active = true
			parry_hit = false
			parry_t = 0.0
	if parry_active:
		parry_t += dt
		if parry_t > stats.parry_hold_max:
			parry_active = false
			parry_cd = 0.0 if parry_hit else PARRY_COOLDOWN     # 막은 게 있으면 쿨다운 없이 바로 다시
		elif not parry_held and parry_t >= PARRY_MIN:
			parry_active = false
			parry_cd = 0.0 if parry_hit else PARRY_RELEASE_CD

	if on_platform:
		vel.y = 0.0
		var want := 0.0
		if absf(m.x) > 30.0:
			want = signf(m.x) * PLATFORM_SPEED
		vel.x = move_toward(vel.x, want, 2000.0 * dt)
	elif dash_t > 0.0:
		dash_age += dt
		if flipping:
			_step_chase(m, dt)
		if _unlimited():                       # 리버스 드라이브·요격 고정: 닿거나 경기장 끝에 갈 때까지 계속
			if dash_t < 0.001 or (position.y >= -RADIUS and vel.y > 0.0) or dash_age >= UNLIMITED_MAX_T:   # 벽·천장에 닿으면 _move 가 dash_t 를 거의 0으로
				dash_t = 0.0
		else:
			dash_t -= dt
		if dash_t <= 0.0:
			if not flipping:
				vel = (vel * DASH_KEEP).limit_length(DRIVE_KEEP_MAX)   # 아주 빠른 PERFECT 드라이브가 끝나도 튕겨 날아가지 않게
			var perfect_end := (dash_kind == "power" and perfect_dash) or (dash_kind == "charge" and sync_charge)   # 완전 동조 차지 = PERFECT 와 같은 착지 무적
			if dash_kind == "dash" or dash_kind == "charge":   # 일반 돌진·차지 강습: 무적 없이 잔탄만 잠깐 막는다
				small_guard = SMALL_GUARD
				dash_parry_t = DASH_PARRY_GRACE
			var grace := stats.power_grace if perfect_end else (NORMAL_DRIVE_SHIELD if dash_kind == "power" else 0.0)
			if grace > 0.0:                   # 착지 무적: PERFECT 리버스 드라이브는 길게, 일반 패리 드라이브는 짧게
				shield_max = grace
				shield_t = grace
			_end_dash()
	elif chase:
		_step_chase(m, dt)
	elif launch_t > 0.0:
		pass                                  # 발사 직후: 중력 없이 곧게 솟는다
	else:
		var fall_cap := BASE_FALL
		if stun > 0.0:
			fall_cap = DIVE_FALL
		elif m.length() > AIM_DEADZONE:
			var bounce_lock := bounce_lock_t > 0.0 and position.distance_to(bounce_from) < BOUNCE_FREE   # 적중 직후엔 마우스가 아직 표적을 가리켜도 충분히 튕겨 나온다
			var opp := -vel.dot(aim)                   # 역추진: 날아가는 반대쪽을 조준하면 그 방향 속도를 빨리 죽인다 (돌진 뒤 미끄러짐 제어)
			if opp > 0.0 and not bouncing and not bounce_lock and vel.length() > BRAKE_FROM:   # 평소 비행 속도 아래로는 안 줄인다 (위를 조준해 공중에 멈추지 않게)
				vel += aim * minf(minf(opp, BRAKE * dt), vel.length() - BRAKE_FROM)
			if aim.x * vel.x < 0.0 and not bounce_lock:   # 좌우 방향 전환(낙하 중 포함): 가로 속도는 속도와 상관없이 빨리 꺾인다
				vel.x = move_toward(vel.x, 0.0, BRAKE * absf(aim.x) * dt)
			if not (bounce_lock and aim.x * vel.x < 0.0):   # 튕겨 나오는 쪽 반대로(표적 쪽) 미는 조종도 BOUNCE_FREE 까지는 막는다
				vel.x += aim.x * THRUST * (BOUNCE_THRUST if bouncing else 1.0) * dt
			if aim.y > 0.0:
				vel.y += aim.y * THRUST * dt
				fall_cap = lerpf(BASE_FALL, DIVE_FALL, aim.y)
			else:
				fall_cap = lerpf(BASE_FALL, stats.glide_fall, -aim.y)
		if is_hovering_charge():              # 차지 중엔 완전히 멈추지 않고 서서히 가라앉는다 (공중 정지 회피 습관 방지, 짧은 요격 차지는 유지)
			vel.y += GRAVITY * 0.55 * dt
			vel.y = move_toward(vel.y, 0.0, 500.0 * dt)
			vel.x -= vel.x * 2.0 * dt
		else:
			vel.y += GRAVITY * dt
			vel.x -= vel.x * AIR_DRAG * dt
		if vel.y > fall_cap:
			vel.y = move_toward(vel.y, fall_cap, 2500.0 * dt)

	_step_held(dt)
	if boss != null and not held and not on_platform and dash_t <= 0.0:     # 보스가 기체를 끈다·밀어낸다 (돌진 중에는 이겨낸다)
		position += boss.player_drag(position) * dt
	_move(dt)
	if frozen:
		return

	# 머리 방향: 평소엔 마우스, 돌진·발사·튕김 중엔 진행 방향, 스턴 중엔 빙글빙글
	if chase and (dash_t <= 0.0 or flipping):          # 추격: 기수는 늘 위. 옆으로 갈 때만 기운다
		facing = lerp_angle(facing, -PI * 0.5 + clampf(vel.x / 1500.0, -0.45, 0.45), 1.0 - exp(-ROT_SPEED * dt))
	elif stun > 0.0:
		facing += 14.0 * dt
	else:
		var tdir := aim
		if (dash_t > 0.0 or launch_t > 0.0 or bouncing) and vel.length() > 60.0:
			tdir = vel.normalized()
		facing = lerp_angle(facing, tdir.angle(), 1.0 - exp(-ROT_SPEED * dt))

	if dash_t > 0.0 and dash_kind == "dash" and main != null:   # 회피 잔상: 지나온 길에 같은 간격으로 남긴다
		if ghost_at == Vector2.INF: ghost_at = position
		while ghost_at.distance_to(position) >= GHOST_GAP:
			ghost_at = ghost_at.move_toward(position, GHOST_GAP)
			main.fx.ghost(ghost_at, facing + PI * 0.5)
	else:
		ghost_at = Vector2.INF
	_vent(dt)
	trail.push_front(position)
	if trail.size() > 16:
		trail.pop_back()
	queue_redraw()


## 보스의 흡입에 붙잡힘: 중력·조종·돌진이 모두 꺾이고 붙잡는 자리로 끌려간다 (이미 요격에 들어간 돌진과 리버스 드라이브만 이겨낸다)
func _step_held(dt: float) -> void:
	var to: Vector2 = boss.player_hold(position) if boss != null else Vector2.INF
	var now := to != Vector2.INF and not (dash_t > 0.0 and (intercept_lock or dash_kind == "power"))
	if held and not now:
		vel = vel.limit_length(200.0) if dash_t <= 0.0 else vel
	held = now
	if not held:
		return
	if dash_t > 0.0:
		dash_t = 0.0
		_end_dash()
	on_platform = false
	launch_t = 0.0
	vel = ((to - position) / maxf(dt, 0.001)).limit_length(boss.player_hold_speed(position))


## 단단한 몸에 부딪힘: 피해 없이 팅 하고 바깥(n)으로 튕겨 나온다
const HULL_BOUNCE := 640.0


func _on_hull(n: Vector2) -> void:
	var slide := vel - n * vel.dot(n)
	dash_t = 0.0
	_end_dash()
	bounce_from = position
	bounce_lock_t = BOUNCE_LOCK_MAX
	small_guard = maxf(small_guard, SMALL_GUARD_HIT)
	vel = n * HULL_BOUNCE + slide.limit_length(220.0)
	main.on_hull(position - n * RADIUS, n)


func _move(dt: float) -> void:
	var steps := clampi(int(ceil(vel.length() * dt / 6.0)), 1, 28)
	var sdt := dt / steps
	for s in steps:
		var prev_y := position.y
		position += vel * sdt
		if on_platform:
			position.x = clampf(position.x, PLAT_CENTER.x - PLAT_HALF + RADIUS, PLAT_CENTER.x + PLAT_HALF - RADIUS)
			position.y = PLAT_CENTER.y - RADIUS
			continue
		# 차지 강습·리버스 드라이브가 근접공격(팔·프레스)에 부딪히면 요격 (부위 타격보다 먼저)
		if (dash_kind == "charge" or dash_kind == "power") and dash_t > 0.0 and main.try_clash(position):
			return
		# 표적(부위·코어)은 돌진 중에만 충돌한다. 그 밖에는 통과하며 접촉 피해도 없다 (피해는 적의 공격으로만)
		if is_attacking() and not intercept_lock:
			var hit: Dictionary = boss.strike_hit(position, RADIUS + (POWER_RADIUS if dash_kind == "power" else 0.0))
			if dash_pass and (hit.is_empty() or str(hit.get("kind", "")) != str(pass_target.get("kind", "")) or int(hit.get("idx", -1)) != int(pass_target.get("idx", -1))):
				dash_pass = false                  # 방금 맞힌 표적의 원을 벗어났다 (또는 다른 표적): 이제부터 정상 충돌 (뒤돌아 다시 때릴 수 있다)
			if not hit.is_empty() and not dash_pass:
				_on_strike(hit)
				if frozen:
					return
		if dash_t > 0.0 and boss != null:             # 때릴 수 없는 단단한 몸 (표적·요격 판정이 먼저)
			var hull: Vector2 = boss.hull_hit(position, RADIUS, vel)
			if hull != Vector2.ZERO:
				_on_hull(hull)
				return
		# 벽/천장 (사거리 무제한 돌진은 여기서 끝난다. 보스별 arena_half 연동)
		var wall_r: float = boss.arena_half() if boss != null else WALL_R
		var wall_l: float = -wall_r
		if dash_t > 0.0 and _unlimited() and ((position.x < wall_l + RADIUS and vel.x < 0.0) or (position.x > wall_r - RADIUS and vel.x > 0.0) or (position.y < CEILING + RADIUS and vel.y < 0.0)):
			dash_t = minf(dash_t, 0.0001)
		if position.x < wall_l + RADIUS:
			position.x = wall_l + RADIUS
			vel.x = absf(vel.x) * 0.5
		elif position.x > wall_r - RADIUS:
			position.x = wall_r - RADIUS
			vel.x = -absf(vel.x) * 0.5
		if position.y < CEILING + RADIUS:
			position.y = CEILING + RADIUS
			vel.y = absf(vel.y) * 0.3
		if boss != null:                              # 보스가 세운 벽 (반응로 방벽·압착판): 지나갈 수 없다 (돌진 판정은 위에서 먼저 처리된다)
			var bx0: float = boss.wall_x_min()
			var bx1: float = boss.wall_x_max()
			var by0: float = boss.wall_y_min()
			if position.x < bx0 + RADIUS:
				position.x = bx0 + RADIUS
				vel.x = absf(vel.x) * 0.4
			elif position.x > bx1 - RADIUS:
				position.x = bx1 - RADIUS
				vel.x = -absf(vel.x) * 0.4
			if position.y < by0 + RADIUS:
				position.y = by0 + RADIUS
				vel.y = absf(vel.y) * 0.4
				if dash_t > 0.0:
					dash_t = minf(dash_t, 0.0001)
		# 발판 (재출격 직후 등 발판이 떠 있을 때만)
		var top := PLAT_CENTER.y - RADIUS
		if main.plat_on and vel.y >= 0.0 and prev_y <= top + 0.5 and position.y >= top \
				and absf(position.x - PLAT_CENTER.x) <= PLAT_HALF:
			position.y = top
			on_platform = true
			vel = Vector2.ZERO
			dash_t = 0.0
			_end_dash()
			return
		# 용암
		if position.y > -RADIUS * 0.3:
			main.on_lava(position)
			return


## 공격 돌진 종료(적중·빗나감 모두). 패리 돌진이 끝나면 슬로우가 풀리고 밀려난 팔이 돌아간다
func _end_dash() -> void:
	flipping = false
	var was_power := dash_kind == "power"
	var was_perfect := perfect_dash
	var was_sync := sync_charge
	var was_buffed_charge := dash_kind == "charge" and buffed
	sync_charge = false
	dash_kind = ""
	perfect_dash = false
	reflect_left = 0
	power_boost = false
	dash_pass = false
	intercept_lock = false
	if was_power:
		main.on_power_dash_end(was_perfect)
	if was_sync or was_buffed_charge:
		main.on_sync_charge_end(was_sync)


## 이번 돌진의 피해량과 버프 소모
func _strike_damage() -> int:
	match dash_kind:
		"power":                                    # 돌진패리에서 나온 리버스 드라이브는 DASH_PARRY_MULT 배
			var d: int = stats.power_damage_perfect if perfect_dash else stats.power_damage
			return int(round(d * DASH_PARRY_MULT)) if power_boost else d
		"charge":
			return stats.charge_damage * _buff_mult()
	return DASH_DAMAGE


func _buff_mult() -> int:
	if buffed:
		return stats.evade_buff_mult_strong if buff_strong else stats.evade_buff_mult
	return 1


func _on_strike(hit: Dictionary) -> void:
	pass_target = {"kind": hit.get("kind", ""), "idx": hit.get("idx", -1)}
	var dir := vel.normalized()
	var kind := dash_kind
	var dmg := _strike_damage()
	var was_buffed := buffed and kind == "charge"
	last_hit_strong = was_buffed and buff_strong
	if last_hit_strong:                          # 완전 동조 차지 적중: 차지 쿨다운이 바로 돌아온다
		charge_cd = 0.0
	if was_buffed:                               # 퍼펙트 회피 버프는 차지 공격 한 번에 소모된다
		_clear_buff()
	main.on_strike(hit, dmg, position, dir, kind, was_buffed, last_hit_strong)
	if frozen:
		return
	bounce_off(dir, kind, false, hit.get("n", Vector2.ZERO))
	if hit.get("kind", "") == "core" or hit.get("kind", "") == "shield":   # 큰 코어·방어막: 튕김이 껍질 안쪽(예: 아래에서 맞혀 위로)을 향하면 바깥으로 되튄다 (코어 안에 박히지 않게)
		var n: Vector2 = hit["n"]
		var vn := vel.dot(n)
		if vn < 0.0:                               # 그대로 바깥으로 되튕긴다 (세기·무적은 그 일격 그대로)
			vel -= n * vn * 2.0


## 요격 피해: 리버스 드라이브로 요격하면 리버스 드라이브 피해(12, PERFECT 16) 그대로, 차지 강습이면 clash_damage
func intercept_damage() -> int:
	if dash_kind == "power":
		last_hit_strong = false
		return _strike_damage() + chain_bonus()
	return clash_damage() + chain_bonus()


## 받아치기: 휩쓰는 팔에 차지 돌진이 부딪힘 → 피해량 반환 (버프가 있으면 2배, 소모)
## 요격에는 강한 버프(4배)가 걸리지 않는다. 동조가 있으면 일반 배율(2배)만 적용하고 소모한다
func clash_damage() -> int:
	var dmg := stats.clash_damage * (stats.evade_buff_mult if buffed else 1)
	last_hit_strong = false
	_clear_buff()
	return dmg


## 과열 링: 잔탄에 맞을 때마다 한 칸씩 차오르고(main.heat), 가득 차면 실드 셀이 깨진다. 식거나 드라이브로 적을 맞히면 한 칸 빠진다.
## 과열이 있으면 보이고, 다 식으면 잠시 뒤 사라진다. 칸이 바뀌면 그 칸이 번쩍인다
func _step_heat_ring(dt: float) -> void:
	graze_flash = maxf(0.0, graze_flash - dt * 3.5)
	var cells: int = int(main.heat)
	heat_flash = maxf(0.0, heat_flash - dt * 3.0)
	heat_break = maxf(0.0, heat_break - dt)
	if cells != heat_cells:
		heat_flash_k = maxi(cells, heat_cells) - 1      # 새로 찬 칸, 또는 방금 빠진 칸
		heat_flash = 1.0
		heat_cells = cells
	if int(main.heat) > 0 or heat_break > 0.0:
		heat_vis = HEAT_RING_HOLD + HEAT_RING_FADE
	else:
		heat_vis = maxf(0.0, heat_vis - dt)


## 셋째 잔탄으로 셀이 깨짐 (main.gd): 빈 링을 잠깐 붉게 보인 뒤 가득 찬 링으로
func on_heat_break() -> void:
	heat_break = HEAT_RING_BREAK
	heat_vis = HEAT_RING_HOLD + HEAT_RING_FADE


func on_small_hit() -> void:
	graze_flash = 1.0


## 요격 성공 (main.gd): 기본 시스템 — 차지 쿨다운이 바로 초기화된다 (연속 요격). 강습 코어가 있으면 연쇄 요격 단계도 오른다
func on_intercept() -> void:
	charge_cd = 0.0
	quick_t = QUICK_TIME
	if stats.assault:
		chain = mini(chain + 1, CHAIN_MAX)
		chain_t = CHAIN_TIME


## 강습 코어: 연쇄 요격으로 붙는 요격 피해
func chain_bonus() -> int:
	return chain * CHAIN_BONUS if stats.assault else 0


func _clear_buff() -> void:
	buffed = false
	buff_strong = false
	buff_t = 0.0


## 직격 후 위로 솟구친다 (차지·패리 돌진일수록 조금 더 높이). 좌우는 마우스(스틱)로 조종.
## 차지 강습(요격 포함)·리버스 드라이브가 적중하면 돌진 쿨다운을 돌려준다 (튕겨나는 중에도 바로 돌진). 일반 돌진은 그대로
## 튕김 무적(STRIKE_SHIELD)은 요격과 PERFECT 리버스 드라이브, 일반 리버스 드라이브는 짧게(NORMAL_DRIVE_SHIELD). 일반 돌진·차지 강습 적중은 잔탄만 잠깐 막는다
## n = 맞은 표면의 바깥 방향 (표적 → 기체). 없으면 들어온 반대 방향
func bounce_off(dir: Vector2, kind := "dash", intercept := false, n := Vector2.ZERO) -> void:
	var perfect := (kind == "power" and perfect_dash) or (kind == "charge" and sync_charge)   # 완전 동조 차지 = PERFECT 와 같은 튕김 무적·반작용
	var k := _recoil(kind, perfect)
	dash_t = 0.0
	_end_dash()
	bouncing = true
	bounce_from = position
	bounce_lock_t = BOUNCE_LOCK_MAX
	if kind == "power" and not perfect and not intercept:   # 일반 패리 드라이브: 짧은 무적
		shield_t = NORMAL_DRIVE_SHIELD
		shield_max = NORMAL_DRIVE_SHIELD
	elif not intercept and not perfect:          # 무적 없음, 잔탄만 잠깐 막는다
		shield_t = 0.0
		small_guard = maxf(small_guard, SMALL_GUARD_HIT)
	else:
		shield_t = STRONG_SHIELD if perfect else STRIKE_SHIELD   # 튕겨나는 동안 무적 (돌진하면 끝)
		shield_max = shield_t
	strike_pass_t = STRIKE_PASS
	parry_cd = 0.0                               # 튕겨나오는 즉시 패리 가능
	if kind != "dash":
		dash_cd = 0.0
		pending_kind = ""
	parry_queue = 0.0
	var m: Vector2 = main.aim_offset(position)    # 조준 보조가 아니라 실제 마우스(스틱) 방향으로 좌우 조종
	var steer := 0.0
	if m.length() > AIM_DEADZONE:
		steer = m.normalized().x
	if steer * dir.x > 0.0:                      # 마우스가 아직 표적 쪽이면 그쪽으로는 조종하지 않는다 (먼저 충분히 튕겨 나온다)
		steer = 0.0
	# 튕김: 맞은 표면에서 바깥으로 + 위로 솟는 몫 (표적 아래를 쳤으면 솟지 않고 아래로 떨어져 나온다). 속도는 방향과 상관없이 같다 (× 반작용)
	var out := n if n.length() > 0.1 else -dir
	var bdir := (out.normalized() + Vector2(0, -BOUNCE_LIFT * (1.0 - maxf(out.normalized().y, 0.0)))).normalized()
	if bdir.length() < 0.1:
		bdir = Vector2.UP
	vel = bdir * stats.bounce_up * k + Vector2(steer * BOUNCE_STEER, 0.0)
	bounce_rise = stats.bounce_up * k if shield_t > 0.0 else 0.0


## 폭발에 크게 밀려난다 (반응로: 리버스 드라이브가 꽂힌 직후). 밀려나는 동안 무적
const BLAST_SPEED := 1500.0
const BLAST_SHIELD := 1.4


func blast_back(dir: Vector2) -> void:
	bounce_off(Vector2.UP, "power", true, Vector2.DOWN)
	var d := dir.normalized() if dir.length() > 0.1 else Vector2.DOWN
	vel = d * BLAST_SPEED
	bounce_rise = 0.0
	shield_t = maxf(shield_t, BLAST_SHIELD)
	shield_max = maxf(shield_max, shield_t)


## 튕겨나는 힘 (반작용): 공격이 셀수록 더 크게 튕긴다 — 일반 돌진 < 차지 < 일반 패리 드라이브 < PERFECT·완전 동조
static func _recoil(kind: String, strongest: bool) -> float:
	if strongest:
		return 1.5
	match kind:
		"power":
			return 1.22
		"charge":
			return 1.1
	return 1.0


## 에임 어시스트: 사거리 안에서 조준선이 표적 가장자리 일정 각도(약 24도) 이내면 표적 중심으로 달라붙는다.
## 가장자리에서 멀수록 천천히 풀려(연속) 튀지 않는다. 가장 가까운 표적 하나만 대상.
## v0.48: 요격할 수 있는 공격(intercept 표적)이 조준 범위 안에 있으면 부위·코어보다 먼저 잡는다
func _assisted(a: Vector2, reach: float, extra_r: float, cone_scale := 1.0) -> Vector2:
	var ang := a.angle()
	var best_score := INF
	var best_da := 0.0
	var best_err := 0.0
	var best_cone := stats.assist_cone
	var best_t := {}
	for t in boss.assist_targets(position):
		var d: Vector2 = t["pos"] - position
		var dist := d.length()
		var r: float = float(t["r"]) + RADIUS + extra_r
		var is_int: bool = bool(t.get("intercept", false))
		var cone: float = stats.assist_cone * (1.0 if is_int else cone_scale)
		var rr := UNLIMITED_REACH if is_int else reach    # 요격은 사거리 무제한
		if dist < 1.0 or dist - r > rr + ASSIST_SLACK:
			continue
		var da := wrapf(d.angle() - ang, -PI, PI)
		var err := absf(da) - asin(minf(1.0, r / dist))
		if err > cone:
			continue
		var score := maxf(err, 0.0) * 10.0 + absf(da)
		if not is_int:
			score += 100.0                       # 요격 표적이 하나라도 범위 안에 있으면 그쪽이 이긴다
		if score < best_score:
			best_score = score
			best_da = da
			best_err = err
			best_cone = cone
			best_t = t
	if best_t.is_empty():
		return a
	var s := 1.0 - smoothstep(best_cone * 0.5, best_cone, maxf(best_err, 0.0))     # 가까우면 완전히 붙고, 멀면 풀린다
	if s > 0.5:
		assist_lock = true
		assist_pos = best_t["pos"]
		assist_r = float(best_t["r"])
	return a.rotated(best_da * s)


# ── 그리기 ─────────────────────────────────────────────
const MARK_MATCH := 80.0       # 어시스트 조준점과 이만큼 가까운 표적은 같은 것으로 본다

## 지금 조준점을 띄울 요격 표적 {pos, r, locked}. 차지 완료·패리 조준 중에만, 연타의 대기 중인 타는 뺀다.
## locked = 어시스트가 잡은 표적 (선명한 조준점이 이미 그려진다)
func intercept_marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not (aim_phase or is_charged()):
		return out
	var held := -1
	var near := MARK_MATCH
	for t in boss.assist_targets(position):
		if not t.get("intercept", false) or t.get("queued", false):
			continue
		var at: Vector2 = t["pos"]
		if assist_lock and at.distance_to(assist_pos) < near:
			near = at.distance_to(assist_pos)
			held = out.size()
		out.append({"pos": at, "r": float(t["r"]), "locked": false})
	if held >= 0:
		out[held]["locked"] = true
	return out


## 내 조준점: 표적을 감싼 네모 꺾쇠 넷(숨쉬듯 조였다 풀림) + 안쪽 눈금 넷 + 가운데 십자. 적의 둥근 조준경과 모양으로 구분한다
func _reticle(c: Vector2, r: float, ramp := P.BLOOD, step := 4) -> void:
	c = DotFx.on_grid(self, c)
	var n := roundi((r + 14.0 + 6.0 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.009))) / DotFx.U)
	var arm := maxi(roundi(n * 0.35), 4)
	for grow: int in [1, 0]:                         # 어두운 테두리를 모두 깐 뒤 색을 얹는다
		var col: Color = P.STEEL[0] if grow else ramp[step]
		for k in 4:
			var x := 1 if k % 2 == 0 else -1
			var y := 1 if k < 2 else -1
			var corner: Color = ramp[0] if grow else ramp[step]
			DotFx.cells(self, c, x * (n - arm), y * (n - 1), x * n, y * n, corner, grow)
			DotFx.cells(self, c, x * (n - 1), y * (n - arm), x * n, y * n, corner, grow)
		for d: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
			DotFx.cells(self, c, d.x * (n - 2), d.y * (n - 2), d.x * (n + 2), d.y * (n + 2), col, grow)
			DotFx.cells(self, c, 0, 0, d.x * 2, d.y * 2, col if grow else ramp[mini(step + 2, 6)], grow)


## 사거리 선: 두 도트 굵기의 밝은 줄. 끝에는 작은 고리
func _laser(dir: Vector2, reach: float, ramp: Array) -> void:
	var tip := DotFx.on_grid(self, dir * reach)
	DotFx.line(self, dir * SHIP_NOSE, tip - dir * 5.0 * DotFx.U, ramp[-2], 2.0, 0.0)
	DotFx.arc(self, tip, 4.0 * DotFx.U, ramp[-2], 1.0)
	DotFx.spark(self, tip, 1.5, ramp[-1])


## 기체 그림의 치수 (fx_dots.gd SHIP: 가운데에서 노즐까지 11도트, 기수까지 12도트). 판정 반지름은 그대로다
const NOZZLE_BACK := 11.0 * DotFx.U
const SHIP_NOSE := 14.0 * DotFx.U
const EXHAUST := 120.0                # 분사가 노즐에서 멀어지는 기본 속도
const EXHAUST_LEN := 150.0            # 분사 자취의 최대 길이
const EXHAUST_TICKS := 11             # 분사 자취가 남는 틱 수: 길면 급회전 때 고리처럼 꼬인다
const RETRO_JET := 0.4                # 이보다 세게 낙하를 줄이는 동안은 굵은 역추진 불꽃 (느린 활공은 보통 불꽃)


## 노즐 불꽃의 세기 {power, retro}. 마우스를 위로(활공·역추진) 두고 떨어지는 중이면 낙하를 상쇄하느라 불꽃이 크게 솟는다
func _thrust() -> Vector2:
	var power := 0.35
	var retro := 0.0                    # 역추진 강도 0~1: 위를 향해 낙하 속도를 줄이는 중
	if dash_t > 0.0 or launch_t > 0.0:
		power = 1.5
	elif chasing():                       # 추격: 줄곧 전력으로 뿜는다
		return Vector2(1.25, 0.0)
	elif on_platform:
		power = 0.3
	elif is_hovering_charge():
		power = 0.8
	elif aim.y < 0.0:
		power = 0.35 + 0.65 * -aim.y
		retro = clampf(vel.y / 500.0, 0.0, 1.0) * -aim.y
		power += 0.9 * retro
	else:
		power = 0.35 - 0.2 * aim.y
	if dash_cd > 0.0 and dash_t <= 0.0:   # 돌진 쿨다운 중엔 화염이 약하다
		power *= 0.6
	return Vector2(power, retro)


## 분사 자취를 한 틱 흘려보내고 노즐 자리에 새것을 더한다. 기체가 뒤로 밀리는 중이면 그 속도를 이어받아 늘 꽁무니 뒤로 멀어진다
func _vent(dt: float) -> void:
	for i in exhaust.size():
		exhaust[i] += exhaust_vel[i] * dt
	var back := Vector2.from_angle(facing + PI)
	exhaust.push_front(position + back * NOZZLE_BACK)
	exhaust_vel.push_front(back * (EXHAUST + maxf(0.0, vel.dot(back))))
	if exhaust.size() > EXHAUST_TICKS:
		exhaust.pop_back()
		exhaust_vel.pop_back()


## 꽁무니에서 시작하는 분사 자취. 기체 기준 좌표. 급회전으로 기체 옆이나 앞에 놓인 옛 분사부터는 잇지 않는다
func exhaust_path() -> PackedVector2Array:
	var back := Vector2.from_angle(facing + PI)
	var path := PackedVector2Array([back * NOZZLE_BACK])
	var left := EXHAUST_LEN
	for i in range(1, exhaust.size()):
		var next := exhaust[i] - position
		if next.dot(back) < NOZZLE_BACK * 0.8: break
		var gap := path[-1].distance_to(next)
		if gap < 0.1: continue
		if gap >= left:
			path.append(path[-1].lerp(next, left / gap))
			break
		path.append(next)
		left -= gap
	return path


## 불꽃 길이 (유닛)
func _flame_length(power: float) -> float:
	var t := Time.get_ticks_msec() * 0.001
	return (14.0 + 52.0 * power) * (0.85 + 0.15 * sin(t * 60.0) + 0.08 * sin(t * 37.0))


## 기체: 불꽃 → 무적 테두리 → 몸체 → 달아오른 금. 전투 중에는 맨 앞 층이 대신 그린다 (main.gd ship_view)
func draw_ship(ci: CanvasItem) -> void:
	if flipping and dash_t > 0.0:                        # 플립: 기체의 세로축으로 한 바퀴 (폭이 접혔다 펴진다)
		var roll := cos(TAU * (1.0 - dash_t / FLIP_TIME))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(signf(roll) * maxf(0.18, absf(roll)), 1.0))
		_draw_hull(ci)
		ci.draw_set_transform(Vector2.ZERO)
		return
	_draw_hull(ci)


func _draw_hull(ci: CanvasItem) -> void:
	var turn := DotFx.turn(facing + PI * 0.5)
	if stun <= 0.0 and not frozen and not _attacking():      # 공격 돌진은 꼬리가 불꽃을 대신한다
		var thrust := _thrust()
		var length := _flame_length(thrust.x) / DotFx.U
		var step := 0
		for i in DotFx.Dots.FLAME_LEN.size():
			if absf(DotFx.Dots.FLAME_LEN[i] - length) < absf(DotFx.Dots.FLAME_LEN[step] - length): step = i
		var retro: Array = DotFx.Dots.RETRO[int(Time.get_ticks_msec() / 45) % 2]
		DotFx.put(ci, (retro if thrust.y > RETRO_JET else DotFx.Dots.FLAME[step])[turn], _jitter)
	if is_immune() and not frozen and (_immune_left() > 0.3 or int(Time.get_ticks_msec() / 60) % 2 == 0):
		DotFx.put(ci, DotFx.Dots.EDGE[turn], _jitter)
	DotFx.put(ci, DotFx.Dots.SHIP[turn], _jitter)
	var heat: float = main.heat_level() if main != null else 0.0
	if heat > 0.3:                                 # 달아오른 선체의 금 (HUD 셀의 금과 같은 모양)
		DotFx.put(ci, DotFx.Dots.CRACK[1 if heat >= 0.75 else 0][turn], _jitter)


func _attacking() -> bool:
	return dash_t > 0.0 and (dash_kind == "charge" or dash_kind == "power")


## 기체 뒤로 튀는 불똥과 낙하 속도선
func _draw_thrust() -> void:
	if stun > 0.0 or frozen:
		return
	var thrust := _thrust()
	var back := Vector2.from_angle(facing + PI)      # 기체 뒤쪽 (기수 반대)
	var side := back.orthogonal()
	var t := Time.get_ticks_msec() * 0.001
	if thrust.y > 0.15:                  # 역추진: 불똥이 뒤로 튄다
		var length := _flame_length(thrust.x)
		for k in 6:
			var ph := fmod(t * (3.0 + k * 0.7) + k * 0.37, 1.0)
			var at := back * (NOZZLE_BACK + length * (0.4 + ph * 0.9)) + side * sin(k * 2.3 + t * 8.0) * 5.0 * (1.0 + ph * 2.5)
			DotFx.spark(self, at, 2.0 - 1.2 * ph, P.CYAN[4 if ph < 0.4 else (3 if ph < 0.75 else 2)])
	# 아래로 향해 낙하 중: 몸 주변 속도선
	if aim.y > 0.3 and dash_t <= 0.0 and vel.y > 200.0:
		var vd := vel.normalized()
		for k in [-1.0, 0.0, 1.0]:
			var st: Vector2 = vd.orthogonal() * k * 26.0 - vd * 34.0
			DotFx.line(self, st, st - vd * (26.0 + 14.0 * absf(float(k))), P.CYAN[3 if aim.y > 0.6 else 2], 1.0, 0.0)


## 긴 꼬리: 기체 뒤쪽(기수 반대)으로 길게 늘어지는 불꽃 (완전 동조는 청록 · 리버스 드라이브는 금색). k = 크기 배율
func _draw_long_tail(k: float, ramp: Array) -> void:
	var back := Vector2.from_angle(facing + PI)
	var side := back.orthogonal()
	var t := Time.get_ticks_msec() * 0.001
	var flick := 0.9 + 0.1 * sin(t * 52.0) + 0.05 * sin(t * 29.0)
	var base := back * NOZZLE_BACK
	DotFx.ribbon(self, PackedVector2Array([base, base + back * 145.0 * k * flick]), 26.0 + 12.0 * k, ramp)
	for j in 5:                                     # 뒤로 흩날리는 불똥
		var ph := fmod(t * (1.6 + j * 0.37) + j * 0.31, 1.0)
		var at := base + back * (30.0 + 120.0 * k * ph) + side * sin(j * 2.1 + t * 9.0) * 14.0 * k * (0.4 + ph)
		DotFx.spark(self, at, 2.2 - 1.4 * ph, ramp[ramp.size() - (2 if ph < 0.5 else 3)])


## 공격 돌진의 꼬리: 지나온 길을 따라간다 (돌진 중엔 기수가 진행 방향이라 꽁무니와 일치한다)
func _draw_move_trail(ramp: Array) -> void:
	if trail.size()<2: return
	var path := PackedVector2Array([trail[0]-position])
	var left := 480.0 if perfect_dash else 340.0
	for i in range(1,trail.size()):
		var next := trail[i]-position
		var distance := path[-1].distance_to(next)
		if distance<0.1: continue
		if distance>=left:
			path.append(path[-1].lerp(next,left/distance))
			break
		path.append(next)
		left -= distance
	DotFx.ribbon(self, path, 40.0, ramp)


## 기체 둘레를 도는 갈고리: 호 한 토막 끝에 앞을 가리키는 촉
func _draw_hooks(count: int, r: float, ramp: Array, speed: float) -> void:
	var c := Vector2.ZERO
	for k in count:
		var a := Time.get_ticks_msec() * speed + k * TAU / count
		DotFx.arc(self, c, r, ramp[-2], 2.0, a - 0.75, a)
		DotFx.tip(self, c + Vector2.from_angle(a) * r, a + PI * 0.5, ramp[-2])


## 기체 아래 막대의 한 칸 (x·폭은 도트 수)
func _bar(x: float, y: float, w: float, h: float, col: Color) -> void:
	if w > 0.0:                                       # 폭 0 인 사각형은 도트 판 전체를 안 그려지게 한다
		draw_rect(Rect2(Vector2(x, y) * DotFx.U, Vector2(w, h) * DotFx.U), col)


## 잔탄 누적 표시: 기존 3칸 정보·회복·피격 점멸을 기체 아래 막대로 유지한다.
func _draw_heat_bar() -> void:
	# 실드가 사라진 뒤 원형 게이지가 실드로 오인되지 않게 작은 3칸 막대로 표시한다.
	if heat_vis < HEAT_RING_FADE * 0.5 and int(Time.get_ticks_msec() / 80) % 2 == 0:
		return                                       # 사라지기 직전에는 깜빡인다
	var cells := int(main.HEAT_MAX)
	var full := cells * 6.0 - 1.0
	_bar(-full * 0.5 - 1.0, BAR_ROW - 1.0, full + 2.0, 4.0, P.STEEL[0])
	for k in cells:
		var color: Color = P.STEEL[3]
		if heat_break > 0.0:
			color = P.BLOOD[4 if int(heat_break * 10.0) % 2 else 2]
		elif k < heat_cells:
			color = P.AMBER[6 if k == heat_flash_k and heat_flash > 0.35 else 4]
		_bar(-full * 0.5 + k * 6.0, BAR_ROW, 5.0, 2.0, color)


const BAR_ROW := 21.5                    # 기체 아래 막대가 놓이는 줄 (도트). 돌진 쿨다운 고리 바깥


func _immune_left() -> float:
	var left := maxf(shield_t, invuln)
	if dash_t > 0.0 or aim_phase or launch_t > 0.0:
		left = maxf(left, 1.0)
	return left


func _draw() -> void:
	var now := Time.get_ticks_msec()
	var c := Vector2.ZERO                             # 기체 둘레 고리의 가운데 (제 도트 판의 격자가 기체에 맞춰져 있다)
	if stats.wingman and main != null:                                                                                 # 호위기 코어: 평소에도 곁을 돌고, 강화 중 청록 링 + 종료 직전 점멸
		var wp: Vector2 = main.wingman_pos() - position
		var boosted: bool = main.wingman_t > 0.0
		if boosted and (main.wingman_t > 1.0 or int(main.wingman_t * 10.0) % 2 == 0):
			DotFx.arc(self, wp, 18.0, P.CYAN[4], 2.0)
		DotFx.put(self, DotFx.seq("wingman", fmod(now * (0.01 if boosted else 0.005), 1.0)), wp)
	_jitter = Vector2.ZERO
	if is_hovering_charge():           # 차지 중엔 몸이 떨린다 (완료되면 더)
		var amp := 0.8 if is_charged() else 0.6 + 1.6 * clampf(charge_t / charge_need(), 0.0, 1.0)
		_jitter = Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
	var evade := dash_t > 0.0 and dash_kind == "dash"
	var attack := _attacking()

	# 꼬리: 일반 돌진은 청백(무적·잔상), 차지·패리 돌진은 주황. 돌진패리 리버스 드라이브는 청록
	if attack:
		_draw_move_trail(P.CYAN if power_boost else P.AMBER)
	elif not evade and stun <= 0.0:                # 평소 비행: 분사 자취 (회피는 fx 의 잔상이 대신한다)
		var wake := exhaust_path()
		if wake[-1].distance_to(wake[0]) > _flame_length(_thrust().x):   # 불꽃보다 짧으면 두 불꽃 사이에 어두운 끝만 보인다
			DotFx.ribbon(self, wake, 15.0, P.CYAN.slice(0, 5))

	# 퍼펙트 회피 버프(동조): 다음 공격이 강화됐음을 알리는 청백 고리. 패리 불가 공격을 피해 얻은 강한 버프(완전 동조, 4배)와
	# 리버스 드라이브 중에는 기체 뒤로 긴 꼬리가 늘어진다
	var fade_ok := buff_t > 1.0 or dash_t > 0.0 or int(now / 90) % 2 == 0   # 마지막 1초는 깜빡인다
	if buffed and not buff_strong and fade_ok:
		DotFx.dashes(self, c, 52.0, P.CYAN[3], 6, 0.5, now * 0.002)
		for k in 3:
			DotFx.spark(self, c + Vector2.from_angle(now * 0.006 + k * TAU / 3.0) * 52.0, 2.0, P.CYAN[5])
	if dash_t > 0.0 and dash_kind == "power":
		_draw_long_tail((2.2 if perfect_dash else 0.9) * (1.3 if power_boost else 1.0), P.CYAN if power_boost else P.AMBER)   # 돌진패리 강화는 청록, 일반 패리 드라이브는 금색
	elif sync_charge and dash_t > 0.0:
		_draw_long_tail(2.2, P.CYAN)                   # 완전 동조 차지: 굵은 청록 꼬리
	elif dash_kind == "charge" and buffed and dash_t > 0.0:
		_draw_long_tail(1.5, P.CYAN)                   # 일반 동조 차지: 선명한 청록 꼬리
	elif buffed and buff_strong and fade_ok:
		_draw_long_tail(1.2, P.CYAN)
	if buffed and buff_strong and fade_ok:           # 완전 동조: 맥동 고리 + 도는 갈고리 셋 (요격 성공의 주황 갈고리와 같은 모양, 색으로 구분)
		DotFx.arc(self, c, 66.0 + 8.0 * sin(now * 0.018), P.CYAN[2])
		_draw_hooks(3, 52.0, P.CYAN, 0.014)

	_draw_thrust()
	# 잔탄 긁힘: 기체에서 불똥이 튄다 (쌓일수록 더, 식으면 서서히 사라진다)
	var hl: float = main.heat_level() if main != null else 0.0
	if hl > 0.0:
		var ht := now * 0.001
		for j in 1 + int(5.0 * hl):
			var ph := fmod(ht * (1.6 + j * 0.6) + j * 0.37, 1.0)
			DotFx.spark(self, Vector2(sin(j * 2.3 + ht * 3.0) * 24.0, -14.0 - 58.0 * ph), 2.2 - 1.4 * ph, P.EMBER[7 if ph < 0.35 else (6 if ph < 0.7 else 5)])

	# 원형 실드는 잔탄 피격 단계 전용. 무적은 기체 외곽으로 표시한다.
	if not frozen:
		HexShield.draw_damage(self, c, 52.0, int(main.heat) if main != null else 0, graze_flash, now * 0.001)
	if attack:
		DotFx.dashes(self, c, 55.0, P.CYAN[4] if power_boost else P.AMBER[4], 4, 0.6, facing + PI * 0.25, 2.0)

	# 스턴: 연기
	if stun > 0.0:
		for k in 3:
			DotFx.put(self, DotFx.seq("smoke_7", 0.25 if (int(now * 0.012) + k) % 2 else 0.0), Vector2.from_angle(now * 0.006 + k * TAU / 3.0) * 30.0 + Vector2(0, -8))

	# 조준
	if aim_phase:
		var total: float = stats.aim_time_perfect if aim_perfect else stats.aim_time
		DotFx.arc(self, c, 59.0, P.CYAN[1])
		DotFx.arc(self, c, 59.0, P.CYAN[3] if aim_boost else P.CYAN[4], 2.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(aim_left / total, 0.001, 1.0))   # 돌진패리: 청록
		_laser(aim, aim_line_reach(), P.CYAN)
	elif is_hovering_charge() and is_charged():      # 차지 완료: 몸을 감싼 고리와 공격 사거리 선
		var ramp: Array = P.CYAN if buffed and buff_strong else P.AMBER
		DotFx.dashes(self, c, 52.0 + 4.0 * float(int(now / 100) % 2), ramp[-3], 4, 0.6, aim.angle() + PI * 0.25, 2.0)
		_laser(aim, aim_line_reach(), ramp)
	elif is_hovering_charge():                       # 차지 모으는 중: 회피(청록)와 구분되는 주황 공격 충전 아크
		var ck := clampf(charge_t / maxf(charge_need(), 0.01), 0.05, 1.0)
		var cramp: Array = P.CYAN if buffed and buff_strong else P.AMBER
		DotFx.arc(self, c, 48.0, cramp[1], 1.0)
		DotFx.arc(self, c, 48.0, cramp[4], 2.0, -PI * 0.5, -PI * 0.5 + TAU * ck, 0.0)

	# 요격 표적: 차지·조준 중이면 겨누기 전에도 어두운 조준점으로 노릴 곳을 보여준다
	for m in intercept_marks():
		if not m["locked"]:
			_reticle(m["pos"] - position, m["r"], P.BLOOD, 3)

	# 에임 어시스트: 붙은 표적에 붉은 조준점 (표적은 평소 윤곽선 없이, 겨눌 때만 드러난다)
	if assist_lock and (aim_phase or is_charged()):
		_reticle(assist_pos - position, assist_r)

	# 돌진 쿨다운: 플레이어 주변 얇은 링이 차오른다 (다 차면 다시 돌진)
	if dash_cd > 0.0 and dash_t <= 0.0:
		DotFx.arc(self, c, 66.0, P.STEEL[2])      # 실드·패리 자세 바깥
		DotFx.arc(self, c, 66.0, P.CYAN[4 if charging or pending_kind != "" else 3], 1.0, -PI * 0.5, -PI * 0.5 + TAU * maxf(0.001, 1.0 - dash_cd / stats.dash_cooldown), 0.0)   # 누르고 기다리는 중이면 또렷하게

	# 잔탄 체력 막대: 3칸. 잔탄에 맞으면 깎인 모습이 보이고, 식어서 다 차면 잠시 뒤 사라진다
	if heat_vis > 0.0:
		_draw_heat_bar()

	# 강습 코어: 연쇄 요격 단계만큼 기체 둘레를 도는 주황 불씨 (최대 3, 시간이 지나면 하나씩 꺼진다)
	if chain > 0 and not aim_phase and (chain_t > 1.0 or int(now / 90) % 2 == 0):   # 끝나기 전 깜빡임
		for k in chain:
			var at := c + Vector2.from_angle(now * 0.008 + k * TAU / float(chain)) * 48.0
			DotFx.spark(self, at, 3.5, P.AMBER[0])
			DotFx.spark(self, at, 2.5, P.AMBER[4])

	# 빠른 차지(요격 성공): 기체 둘레를 도는 주황 갈고리 둘 (동조의 청록 갈고리와 구분). 끝나기 전 깜빡임
	if quick_t > 0.0 and (quick_t > 0.8 or int(now / 90) % 2 == 0):
		_draw_hooks(2, 52.0, P.AMBER, 0.012)

	# 차지 쿨다운: 기체 아래의 주황 막대가 차오른다 (다 차야 다음 차지가 완료된다). 잔탄 막대 바로 아래에 따로 둔다
	if charge_cd > 0.0:
		var fill := ceilf(17.0 * (1.0 - charge_cd / stats.charge_cooldown))
		_bar(-9.5, BAR_ROW + 4.0, 19.0, 4.0, P.STEEL[0])
		_bar(-8.5, BAR_ROW + 5.0, 17.0, 2.0, P.STEEL[2])
		_bar(-8.5, BAR_ROW + 5.0, fill, 2.0, P.AMBER[4 if charging else 3])

	# 돌진패리: 돌진하는 동안 패리 자세를 잡으면 청록 고리가 겹쳐 뜬다 (이때 막으면 드라이브 뒤 돌진·차지 쿨다운 회복)
	var guard: float = RADIUS + stats.parry_reach
	if parry_active and is_dash_parry():
		DotFx.dashes(self, c, guard + 5.0 * DotFx.U, P.CYAN[3 if int(now / 60) % 2 else 4], 8, 0.6, 0.0, 2.0)

	# 반사 코어: 리버스 드라이브 중 반사 범위
	if is_reflecting():
		DotFx.dashes(self, c, reflect_radius(), P.CYAN[3], 12, 0.7, now * 0.004, 2.0)

	# 패리 자세
	if parry_active:
		DotFx.arc(self, c, guard, P.AMBER[6] if parry_t <= PERFECT_WINDOW else P.CYAN[3], 2.0)
	if parry_flash > 0.0:
		var k := 1.0 - parry_flash
		DotFx.arc(self, c, 20.0 + k * 50.0, P.CYAN[5 if k < 0.35 else (4 if k < 0.7 else 3)], ceilf(3.0 * parry_flash), 0.0, TAU, 0.0)
	if ship_view == null:                            # 전투 화면이 아니면 스스로 그린다
		draw_ship(self)
