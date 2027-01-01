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
const Dot := preload("res://scripts/dot_art.gd")
const Dots := preload("res://scripts/carrier_dots.gd")
const DotFx := preload("res://scripts/dot_fx.gd")
const P := preload("res://scripts/dot_palette.gd")
const D := Dot.D                             # 도트 한 칸 (월드)

# ── 편대 ───────────────────────────────────────────────
const SQUADS := 3
const PER := 3                               # 편대당 기체 수 (0번 = 편대장)
const SQUAD_KIND := ["gun", "rush", "veil"]
const SQUAD_MODES := {"gun": ["fan", "stream", "snipe"], "rush": ["line", "chain", "lance"], "veil": ["net", "cross", "swarm", "pulse"]}   # 마지막 = 편대장 패턴
const SQUAD_COL := [Color(1.0, 0.8, 0.35), Color(1.0, 0.24, 0.18), Color(0.85, 0.3, 0.75)]   # 금 / 진홍 / 보라 (색 규칙)
const LEADER_HP := 80                        # 편대장 (1막). v0.248: 기존(70) 대비 패리 1회분(+10)만 살짝 상향
const WING_HP := 40                          # 편대원 하나 (35→40)
const FINAL_FLED := 48                       # 결승: 달아났던 편대장 (42→48)
const FINAL_HURT := 32                       # 결승: 모함에 처박혔던 편대장 (28→32)
const ARMOR_HP := SQUADS * (LEADER_HP + (PER - 1) * WING_HP + FINAL_FLED)   # 1막 + 결승 체력 합 (게이지·플레이 기록용)
const CHIP := 1                              # 약한 일격(돌진·차지)은 이만큼만
const WING_R := 50.0                         # 판정 반지름
const LEADER_R := 74.0

# ── 편대의 자리 ────────────────────────────────────────
enum { REAR, FRONT, CRASHING, CRASHED, FLED }   # 편대 상태: 뒤에서 대기 / 앞에서 싸움 / 편대장이 튕겨 나가며 충돌 중 / 전멸(편대장은 모함에 처박힘) / 편대장이 달아남
const ENTER_TIME := 0.9                      # 앞(결승은 포위 자리)으로 나오는 시간. 다 나오기 전에는 맞지 않는다
const FRONT_R := Vector2(860, 660)           # 앞에 나온 편대는 플레이어에서 이만큼 떨어져 {좌우, 위} (v0.232: 560 은 답답하다)
const FRONT_SWING := 62.0                    # 머리 위에서 좌우로 이만큼(도)까지만 옮긴다 (아래쪽 자리는 쓰지 않는다)
# 편대는 플레이어에 매달려 있지 않다 (v0.232): 하늘의 한 곳을 골라 몇 초 떠 있다가 스스로 옮긴다. 플레이어가 너무 다가오거나 멀어지면 조금 뜸을 들인 뒤 새 자리를 고른다
const FRONT_STAY := Vector2(2.0, 3.4)        # 한 자리에 머무는 시간
const FRONT_NEAR := 0.66                     # 플레이어와의 거리가 정한 거리의 이 배보다 가까우면 / FRONT_FAR 배보다 멀면 옮긴다
const FRONT_FAR := 1.45
const VIEW_TOP := 740.0                      # 앞 기체는 화면 위로 이보다 올라가지 않는다
const VIEW_BOTTOM := 540.0                   # 〃 아래로 이보다 내려가지 않는다 (하단 체력바)
const FRONT_REACT := Vector2(0.25, 0.5)      # 〃 알아차리는 데 걸리는 시간
const VIEW_Y := 690.0                        # 화면 가운데에서 위아래로 이만큼 벗어난 자리는 버리고 다시 잡는다 (좌우는 경기장이 화면보다 좁다)
const FRONT_EASE := 2.3                      # 자리를 옮기는 빠르기 (rad/s, 서서히 떠나 서서히 멎는다)
const FRONT_TURN := 1.1                      # 대형이 플레이어 쪽으로 돌아서는 빠르기
const STAND_NEAR := 0.62                     # 공격하는 기체: 한 번 잡은 자리를 지킨다. 이 배보다 가까워지거나 STAND_FAR 배보다 멀어지면 다시 잡는다
const STAND_FAR := 1.45
const STAND_GAP := 340.0                     # 〃 다른 기체가 있거나 가려는 자리와 이만큼 벌린다
const STAND_AGAIN := 0.6                     # 〃 다시 잡는 간격
const VIC := [Vector2(0, -130), Vector2(200, 65), Vector2(-200, 65)]   # 앞 편대의 삼각 대형 {좌우, 플레이어 쪽}: 편대장은 뒤, 편대원 둘은 앞 좌우. 셋의 간격이 늘 같다
const VIC_ROLL := 40.0                       # 대형째 좌우로 이만큼(도) 기울며 난다. 기울면 편대원 하나가 편대장 앞을 가린다 (가리는 때는 넷에 하나쯤)
const VIC_SPEED := 0.8                       # 〃 빠르기 (rad/s)
const VIC_EDGE := 230.0                      # 대형의 가운데는 경기장 끝에서 이만큼 안쪽 (끝에서 뭉개지지 않게)
const REAR_VIC := [Vector2.ZERO, Vector2(-105, 72), Vector2(-105, -72)]   # 뒤 편대: 편대원이 편대장 뒤 좌우로 비스듬히 {진행 방향, 옆}
const SEP_WING := 180.0                      # 같은 층의 기체끼리 지키는 거리: 편대원끼리
const SEP_LEAD := 225.0                      # 〃 편대장과 편대원
const SEP_BOTH := 320.0                      # 〃 편대장끼리
const SEP_PUSH := 2.6                        # 가까워지면 모자란 거리의 이 배만큼 자리를 비킨다
const SEP_YIELD := 5.0                       # 〃 상대가 공격하는 중이면 쉬는 쪽이 크게 비킨다
const REAR_SLOTS := [Vector2(-420, -175), Vector2(820, -185)]   # 뒤에 있는 편대가 도는 하늘 (선체 기준, 등줄기 앞)
const REAR_SCALE := 0.5                      # 뒤에 있는 드론은 작게
const FINAL_LOW := 0.72                      # 〃 아래쪽 반은 이만큼 납작하다 (하단 체력바)
const FINAL_R := Vector2(980, 650)           # 결승 포위 타원 (아래쪽 체력바에 닿지 않게 납작하다)
const FINAL_SPIN := 0.25                     # 〃 회전 (rad/s)
const FINAL_SLACK := 200.0                   # 〃 플레이어가 가운데에서 이만큼 벗어날 때까지는 따라가지 않는다
const FINAL_EASE := 2.5                      # 〃 벗어난 만큼 따라붙는 빠르기
const SPACE := 520.0                         # 돌진하지 않는 기체는 플레이어가 이 안으로 들어오면 미끄러지듯 비켜난다
const SPACE_PUSH := 1.5
const SPACE_MAX := 260.0                     # 〃 한 번에 비키는 거리의 끝 (대형이 뭉개지지 않게)
const SPACE_LEAD := 0.3                      # 〃 플레이어가 이만큼 뒤에 있을 곳을 보고 비켜난다 (초)
const CRASH_LEG := 0.32                      # 튕겨 나간 편대장이 다음 편대원에 부딪히기까지
# 드론은 관성으로 난다 (v0.229): 자리로 끌리는 힘이 속도를 바꾸고, 속도가 위치를 바꾼다 — 출발은 서서히, 도착은 살짝 지나쳤다가 멎는다
const FLY_LEAD := 7.0                        # 편대장이 자리로 끌리는 빠르기 (rad/s, 육중하다)
const FLY_WING := 8.6                        # 〃 편대원 (날렵하다)
const FLY_CALM := 4.2                        # 〃 공격하지 않을 때 (느긋하게)
const FLY_FAR := 5.0                         # 〃 앞뒤로 오가는 동안 (날아가는 길이 보이게)
const FLY_DAMP := 0.85                       # 1 보다 작으면 살짝 지나쳤다가 돌아온다
const FLY_CARRY := 1400.0                    # 돌진이 끝난 뒤 이어지는 속도의 상한
const FLY_LEAN := 0.8                        # 옆으로 날 때 기수를 진행 방향으로 이만큼 튼다 (rad)
const SCALE_K := 4.0                         # 앞뒤로 오가며 커지고 작아지는 빠르기
const TRAIL_N := 16                          # 분사 자취의 길이 (프레임)
const ARENA := Rect2(-1150, -3000, 2300, 2780)

# ── 모함 (배경) ────────────────────────────────────────
const SHIP_ANCHOR := Vector2(-560, -2600)      # 모함이 정박한 곳 (월드). 실제로 그리는 자리는 화면 쪽으로 당겨진다 (원근)
const SHIP_PAR := 0.35                       # 화면 가운데에서 SHIP_ANCHOR 쪽으로 이만큼 (작을수록 멀리 있어 화면에 붙어 있다)
const WRECK_SCALE := 0.5                     # 모함에 처박힌 드론의 그림 크기 (모함과 같은 거리)
const TILT := [0.0, 3.0, 6.0, 10.0]          # 편대가 결판날 때마다 모함이 뱃머리 쪽으로 기운다 (도)
const SINK := [0.0, 40.0, 90.0, 150.0]       # 〃 가라앉는다 (월드)
const DECK_CORE := Vector2(2, 16) * D            # 갑판 속 코어 자리 (선체 기준)
const VIEW_MID := -1500.0                   # 코어가 나오기 전 카메라가 끌리는 높이
const CORE_POS := Vector2(0, -2050)          # 떨어져 나온 코어가 내려와 머무는 곳 (월드, 최후의 발악)
const CORE_R := 60.0
const DOOR_OPEN := 0.3                       # 셔터가 열리는 시간. 다 열리면 편대가 쏟아져 나온다
const DOOR_SHUT := 1.0                       # 다시 닫히기 시작하는 때 (여는 만큼 걸려 닫힌다)
const HANGARS := [Vector2(-178, 16) * D, Vector2(2, 16) * D, Vector2(178, 16) * D]   # 편대마다 격납고 (선체 기준)
const CANNON_BASE := Vector2(338, 120) * D   # 턱 아래 주포의 회전축 (선체 기준)
const CANNON_LEN := 110.0 * D                # 회전축 → 포구 끝
const BARRIER_R := 120.0                     # (open_barrage) 코어 둘레에서 탄이 나오는 반지름의 두 배

# ── 공격 고르기 ────────────────────────────────────────
const GAP := Vector2(0.1, 0.2)               # 차례 사이 (짧게: 화면이 비지 않게, v0.106)
const OVERLAP := {"big_shell": ["gun", "veil"], "cannon": ["gun"]}   # 모함 패턴이 함께 나와도 되는 편대 (위협 두 종류 이하, 보라 둘·근접과 겹침 없음)
const OVERLAP_DELAY := 0.8                   # 함께 나올 때 모함 패턴은 편대 패턴보다 조금 늦게
const LEAD_DUE := 2                          # 편대장 패턴이 이만큼 차례를 건너뛰었으면 다음은 반드시 편대장 패턴 (편대장을 노릴 틈)
const FURY_TEMPO := 0.15                     # 결판난 편대 하나마다 다음 편대의 패턴 속도
const FURY_BOLT := 0.08                      # 〃 탄 속도
const FURY_MAX := 2                          # 결승도 마지막 편대만큼만 사납다
const HARASS_EVERY := Vector2(1.3, 2.3)      # 지원 사격 간격. 화면 끝까지 나오는 1초가 더 든다 (결판난 편대마다 짧아진다)
const HARASS_VEIL := 1.3                     # 결계 편대가 앞에 있으면 지원 사격을 더 성기게
const HARASS_WIND := 0.45                    # 쏘기 전 그 드론이 빛난다
const HARASS_SPEED := 290.0                  # 금탄 (결승의 편대장)
const HARASS_FAR := 380.0                    # 〃 뒤에서 쏠 때 (멀리서 오므로 더 빠르게)
# 지원 사격은 뒤에서 몰래 쏘지 않는다 (v0.230): 쏠 기체가 화면 좌우 끝으로 날아와 모습을 보이고, 포구를 밝힌 뒤 쏘고 돌아간다
const POST_X := 1235.0                       # 쏘는 자리: 화면 가운데에서 좌우로 (벽 바깥, 화면 끝 바로 안쪽)
const POST_Y := [-300.0, -80.0, 140.0, 340.0]   # 〃 화면 가운데에서 위아래로
const POST_FAR := 900.0                      # 〃 플레이어에서 적어도 이만큼 떨어져
const POST_CLEAR := 380.0                    # 〃 앞 편대에서 적어도 이만큼 떨어져
const POST_SCALE := 0.75                     # 〃 그림 크기 (앞 편대와 뒤 편대의 중간)
const POST_FLY := 6.0                        # 〃 로 나는 빠르기
const POST_FASTER := 1.3                     # 〃 가 멀수록 탄을 빠르게 (거리 1000 부터, 이 배까지)
const POST_REST := 0.35                      # 쏘고 나서 잠깐 머문다
const RUSH_CLEAR := 450.0                    # 돌격은 플레이어 둘레 이만큼에 남은 탄이 없을 때만 시작
const RUSH_WAIT := 1.4                       # 돌격이 탄이 비키길 기다리는 최대 시간 (초과 시 주포 연사 대신 돌격 강행)
const COVER_SPEED := 215.0                   # 지원 잔탄(주황)은 느리게
const COVER_SPREAD := 0.34                   # 〃 세 발 사이 각도 (몸이 넉넉히 지나간다)

# ── 색 ─────────────────────────────────────────────────
const C_CORE := Color(1.0, 0.5, 0.25)

var deployed := false                        # 편대가 격납고에서 출격했는가 (스테이지 시작: 플레이어가 날아오르면 출격. 부활 땐 이미 나와 있다)
var door_t := 0.0                            # 격납고 셔터가 열리기 시작한 지 얼마나 (출격 때 한 번만 열린다)
var act := 1                                 # 1 = 차륜전, 2 = 편대장 셋의 결승
var squad_state: Array[int] = [REAR, REAR, REAR]
var squad_order: Array[int] = [0, 1, 2]      # 앞에 나오는 순서
var front := -1                              # 앞에 나온 편대 (-1 = 교대 중·결승)
var enter_t := 0.0                           # 앞(결승 자리)으로 나온 지 얼마나
var front_p := Vector2(0, -2000)             # 앞에 나온 편대의 자리 (월드)
var vic_flip := false                        # 앞 편대원 둘이 좌우를 바꿔 앉았는가 (공격 뒤 가까운 쪽 자리로 돌아와 서로 가로지르지 않는다)
var front_v := Vector2.ZERO                  # 〃 빠르기
var front_goal := Vector2(0, -2000)          # 〃 옮겨 가려는 곳
var front_stay := 0.0                        # 〃 자리를 옮기기까지 남은 시간
var front_dir := Vector2.DOWN                # 대형이 보는 쪽 (플레이어를 천천히 따라 돈다)
var final_c := Vector2(0, -1450)             # 결승 포위의 가운데
var near_p := Vector2.INF                    # 플레이어의 실제 위치 (look_at 은 늦게 따라간다)
var near_v := Vector2.ZERO                   # 〃 빠르기
var dstand: Array[Vector2] = []              # 공격하는 드론이 잡은 자리 (INF = 없음)
var dbusy: Array[bool] = []                  # 이번 프레임에 공격이 부리는 드론
var dstand_t: Array[float] = []              # 〃 잡은 때
var dstood: Array[bool] = []                 # 〃 이번 프레임에도 쓰는가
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
var dheld: Array[bool] = []                  # 이번 프레임에 공격이 위치를 바로 정했나 (돌진·대형)
var dlast: Array[Vector2] = []               # 지난 프레임 위치
var dvel: Array[Vector2] = []                # 속도
var dacc: Array[Vector2] = []                # 가속 (고르게 편 값: 자세 제어 분사)
var dface: Array[float] = []                 # 그려지는 기수 방향 (daim = 겨누는 방향에서 진행 방향으로 튼다)
var dthrust: Array[float] = []               # 추진 (0~1: 불꽃 길이)
var dkick: Array[float] = []                 # 쏜 반동 (1 → 0)
var dtrail: Array[PackedVector2Array] = []   # 지나온 길 (분사 자취)
var active := -1                             # 지금 차례인 편대 (-1 = 모함 차례·쉬는 중)
var last_mode: Array[String] = ["", "", ""]
var lead_skip: Array[int] = [0, 0, 0]        # 편대장 패턴을 건너뛴 차례 수
var veil_debut := 0                          # 결계 편대 초반 2수: 저격 보라 광선(cross)과 보라탄 산개(swarm)를 먼저 한 번씩 보장
var squad_turn := true                       # 다음이 편대 차례인가 (모함 차례와 번갈아)
var last_ship := ""
var ship_want := ""                          # 다음 모함 패턴
var ship_twice := false                      # 대형 포탄이 방금 두 번 이어졌다
var harass_t := 2.5                          # 다음 지원 사격까지
var rush_wait := 0.0                        # 돌격이 탄이 비키길 기다린 시간
var rush_poke_t := 1.2                       # 돌격 편대 대기 중 견제 사격 타이머 (멍하니 떠 있지 않게)
var harass_i := -1                           # 지원 사격을 준비 중인 드론 (-1 = 없음)
var harass_wind := 0.0
var harass_post := Vector2.ZERO              # 쏘는 자리 (화면 가운데 기준, 0 = 제자리에서 쏜다: 결승)
var harass_shot := false                     # 이번 지원 사격을 쏘았는가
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
	for list: Array in [dheld, dlast, dvel, dacc, dface, dthrust, dkick, dtrail]:
		list.clear()
	for i in part_count():
		var h := _hangar_pos(i)
		dpos.append(h)                           # 격납고에서 쏟아져 나온다
		dwant.append(h)
		dcmd.append(false)
		daim.append(PI * 0.5)
		daim_want.append(PI * 0.5)
		dglow.append(0.0)
		dscale.append(0.2)
		dheld.append(false)
		dstand.append(Vector2.INF)
		dstand_t.append(0.0)
		dstood.append(false)
		dlast.append(h)
		dvel.append(Vector2.ZERO)
		dacc.append(Vector2.ZERO)
		dface.append(-PI * 0.5)
		dthrust.append(0.0)
		dkick.append(0.0)
		dtrail.append(PackedVector2Array())
	_reset_front()
	final_c = look_at
	near_p = Vector2.INF
	near_v = Vector2.ZERO
	deployed = false
	door_t = 0.0
	active = -1
	last_mode = ["", "", ""]
	lead_skip = [0, 0, 0]
	veil_debut = 0
	squad_turn = true
	last_ship = ""
	ship_want = ""
	ship_twice = false
	harass_t = 2.5
	rush_wait = 0.0
	rush_poke_t = 1.2
	harass_i = -1
	harass_wind = 0.0
	harass_post = Vector2.ZERO
	harass_shot = false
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


## 편대 교대 연출 중에는 콤보 타이머를 잠시 멈춰 불합리한 콤보 끊김을 막는다
func combo_paused() -> bool:
	return act == 1 and (front < 0 or enter_t < ENTER_TIME)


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


## 공격이 드론을 그 자리로 보낸다 (날아간다)
func want_drone(i: int, p: Vector2) -> void:
	dwant[i] = _in_arena(p)
	dcmd[i] = true


## 공격이 드론을 그 자리에 바로 둔다 (겨누고 멈춤·들이받기·결계 대형)
func hold_drone(i: int, p: Vector2) -> void:
	dpos[i] = _in_arena(p)
	dwant[i] = dpos[i]
	dcmd[i] = true
	dheld[i] = true


func aim_drone(i: int, a: float) -> void:
	daim_want[i] = a


## 드론이 쐈다: 기체가 뒤로 밀리고 포구가 번쩍인다 (그림만)
func kick_drone(i: int) -> void:
	dkick[i] = 1.0


func set_drone_glow(i: int, v: float) -> void:
	dglow[i] = maxf(dglow[i], v)


## 경기장 안으로 당긴 자리 (edge = 끝에서 이만큼 안쪽까지)
func in_arena(p: Vector2, edge := 0.0) -> Vector2:
	var a := ARENA.grow(-edge)
	return Vector2(clampf(p.x, a.position.x, a.end.x), clampf(p.y, a.position.y, a.end.y))


## p 에서 d 쪽으로 경기장 끝까지의 거리
func arena_ray(p: Vector2, d: Vector2) -> float:
	var x := INF if absf(d.x) < 0.001 else ((ARENA.end.x if d.x > 0.0 else ARENA.position.x) - p.x) / d.x
	var y := INF if absf(d.y) < 0.001 else ((ARENA.end.y if d.y > 0.0 else ARENA.position.y) - p.y) / d.y
	return maxf(0.0, minf(x, y))


## 그려지는 기수 방향
func drone_face(i: int) -> Vector2:
	return Vector2.from_angle(dface[i])


## 같은 층(앞/뒤)의 기체 i 가 다른 기체와 너무 가까우면 비켜야 할 만큼
func _apart(i: int) -> Vector2:
	var out := Vector2.ZERO
	var fi := _fore(i)
	for j in part_count():
		if j == i or not part_alive(j) or _fore(j) != fi or squad_state[squad_of(j)] == CRASHED and act == 1:
			continue
		var n := int(is_leader(i)) + int(is_leader(j))
		var need: float = [SEP_WING, SEP_LEAD, SEP_BOTH][n] * (1.0 if fi else REAR_SCALE)
		var v := dpos[i] - dpos[j]
		if v.length() >= need:
			continue
		var d := v.normalized() if v.length() > 1.0 else Vector2.from_angle(i * 2.4)
		if dstand[i].is_finite() and dstand[j].is_finite() and (dstand[i] - dstand[j]).dot(d) < 0.0:      # 서로 엇갈려 갈 길이면 막아서지 않고 같은 쪽으로 돌아 지나친다
			d = (d + d.orthogonal() * 1.6).normalized()
		out += d * (need - v.length()) * (SEP_YIELD if dbusy[j] and not dbusy[i] else SEP_PUSH)
	return out


## 쉬는 기체가 플레이어가 바짝 다가오면 비켜나는 만큼 (공격하는 기체는 잡은 자리를 지킨다). 다가오는 길에서 옆으로 벗어난다 (밀려가지 않게)
func _space(i: int) -> Vector2:
	var p := near_p + near_v * SPACE_LEAD
	var v := dpos[i] - p
	var d := v.length()
	if not near_p.is_finite() or d >= SPACE:
		return Vector2.ZERO
	var out := v / d if d > 1.0 else Vector2.UP
	var sp := near_v.length()
	if sp > 80.0:
		var side := (near_v / sp).orthogonal()
		var g := side.dot(out)
		out = (out + side * (1.0 if g > 0.0 or absf(g) < 0.05 and i % 2 == 0 else -1.0) * minf(1.0, sp / 400.0)).normalized()
	return out * minf((SPACE - d) * SPACE_PUSH, SPACE_MAX)


func _fore(i: int) -> bool:
	var st: int = squad_state[squad_of(i)]
	return act == 2 or st == FRONT or st == CRASHING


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


## 앞에 나온 편대: 삼각 대형을 이룬 채 대형째 좌우로 기울며 난다 (셋의 간격은 늘 같다)
func front_slot(i: int) -> Vector2:
	var c := in_arena(front_p, VIC_EDGE)
	var d := front_dir.rotated(deg_to_rad(VIC_ROLL) * sin(t * VIC_SPEED))
	var k := i % PER
	if k > 0 and vic_flip:
		k = PER - k
	return c + d.orthogonal() * VIC[k].x + d * (VIC[k].y + 12.0 * sin(t * 1.7 + k * 2.1))


## 뒤에 있는 편대: 모함 갑판 위 하늘을 납작한 타원으로 돈다. 편대원은 편대장의 뒤 좌우에 붙어 난다
func rear_slot(i: int) -> Vector2:
	var s := squad_of(i)
	var n := 0                                   # 뒤에 있는 편대들 가운데 몇 번째인가
	for q in s:
		n += 1 if squad_state[q] == REAR or squad_state[q] == FLED else 0
	var way := 1.0 if n % 2 == 0 else -1.0
	var a := (t * 0.95 + s * 2.1) * way
	var h := Vector2(-sin(a) * 330.0, cos(a) * 70.0).normalized() * way      # 나아가는 쪽
	var o: Vector2 = REAR_VIC[i % PER]
	return ship_to_world(REAR_SLOTS[n % REAR_SLOTS.size()] + Vector2(cos(a) * 330.0, sin(a) * 70.0) + h * o.x + h.orthogonal() * o.y)


## 공격하러 나선 기체들이 플레이어 둘레로 벌려 설 순서: 지금 있는 방향 순서대로 -1 ~ 1 (서로 길을 가로지르지 않는다). 혼자면 0
func fan_slots(ids: Array, ppos: Vector2) -> Dictionary:
	var out := {}
	if ids.size() == 1:
		return {ids[0]: 0.0}
	var base := (squad_center(squad_of(ids[0])) - ppos).angle()
	var order := ids.duplicate()
	order.sort_custom(func(a, b): return angle_difference(base, (dpos[a] - ppos).angle()) < angle_difference(base, (dpos[b] - ppos).angle()))
	for k in order.size():
		out[order[k]] = k - (order.size() - 1) * 0.5
	return out


## 〃 slot 번째 자리의 방향 (플레이어에서 본 쪽). 가운데는 편대가 떠 있는 쪽이고, step 도씩 벌린다. 벌린 끝이 플레이어 아래로 내려가지 않게 가운데를 위로 당긴다
func fan_dir(s: int, slot: float, step: float, ppos: Vector2) -> Vector2:
	if act == 2:
		return upper_dir(dpos[leader_of(s)] - ppos)
	var a := angle_difference(-PI * 0.5, (front_p - ppos).angle())
	if ppos.y > ARENA.position.y + 520.0:
		var top := maxf(0.0, deg_to_rad(75.0 - step))
		a = clampf(a, -top, top)
	return Vector2.from_angle(-PI * 0.5 + a + deg_to_rad(step) * slot)


## 결승: 편대장 셋이 플레이어를 가운데 둔 납작한 타원 위를 돈다
func final_slot(s: int) -> Vector2:
	var a := final_a + s * TAU / SQUADS
	var r := FINAL_R * (1.0 + 0.06 * sin(t * 0.9 + s))
	return final_c + Vector2(cos(a) * r.x, sin(a) * r.y * (FINAL_LOW if sin(a) > 0.0 else 1.0))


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


func _reset_front() -> void:
	front_goal = in_arena(look_at + Vector2(0, -FRONT_R.y), VIC_EDGE)
	front_p = front_goal
	front_v = Vector2.ZERO
	front_dir = Vector2.DOWN
	front_stay = randf_range(FRONT_STAY.x, FRONT_STAY.y)


## 앞에 나온 편대가 다음에 떠 있을 곳: 플레이어 위쪽 부채꼴에서, 너무 가깝지 않고 지금 자리에서 적당히 떨어진 곳
func _pick_front() -> Vector2:
	var best := front_goal
	var bs := -INF
	for k in 10:
		var a := deg_to_rad(randf_range(-FRONT_SWING, FRONT_SWING))
		var q := in_arena(look_at + Vector2(sin(a) * FRONT_R.x, -cos(a) * FRONT_R.y), VIC_EDGE)
		var room := minf(0.0, q.distance_to(look_at) - FRONT_R.y * 0.95)      # 경기장 끝에 밀려 가까워진 자리는 피한다
		var v := room * 3.0 - absf(q.distance_to(front_p) - 420.0)
		if v > bs:
			bs = v
			best = q
	return best


## 앞에 나온 편대의 자리: 하늘의 한 곳에 떠 있다가 스스로 옮긴다. 플레이어의 움직임을 그대로 따라가지 않는다
func _step_front(dt: float) -> void:
	front_stay -= dt
	var d := front_goal.distance_to(look_at)
	if d < FRONT_R.y * FRONT_NEAR or d > FRONT_R.x * FRONT_FAR or absf(front_goal.y - view_c.y) > VIEW_Y - 70.0:
		front_stay = minf(front_stay, randf_range(FRONT_REACT.x, FRONT_REACT.y))
	if front_stay <= 0.0:
		front_goal = _pick_front()
		front_stay = randf_range(FRONT_STAY.x, FRONT_STAY.y)
	var h := minf(dt, 0.05)
	front_v += ((front_goal - front_p) * FRONT_EASE * FRONT_EASE - front_v * 2.0 * FRONT_EASE) * h
	front_p += front_v * h
	var to := (look_at - front_p).normalized()
	if to.length() > 0.1:
		front_dir = Vector2.from_angle(lerp_angle(front_dir.angle(), to.angle(), 1.0 - exp(-FRONT_TURN * dt)))


## 공격하러 나선 드론이 설 자리: goal 을 한 번 잡으면 플레이어가 움직여도 그 자리를 지킨다 (r = 떨어질 거리). 거리가 크게 틀어졌을 때만 다시 잡는다
func stand_drone(i: int, goal: Vector2, ppos: Vector2, r: float) -> Vector2:
	var d := dstand[i].distance_to(ppos)
	if not dstand[i].is_finite() or (t - dstand_t[i] >= STAND_AGAIN and (d < r * STAND_NEAR or d > r * STAND_FAR or absf(dstand[i].y - view_c.y) > VIEW_Y)):
		dstand[i] = _free_spot(i, _roomy(goal, ppos, r), ppos, r)
		dstand_t[i] = t
	dstood[i] = true
	want_drone(i, dstand[i])
	return dstand[i]


## p 둘레에서 화면 안이고, 다른 기체의 자리·플레이어와 겹치지 않는 가장 가까운 곳
func _free_spot(i: int, p: Vector2, ppos: Vector2, r: float) -> Vector2:
	var top := maxf(ARENA.position.y, view_c.y - VIEW_Y + 40.0)
	var best := p
	var bs := INF
	for ring in 5:
		for k in (1 if ring == 0 else 12):
			var q := p + Vector2.from_angle(k * TAU / 12.0) * ring * 110.0
			q = _in_arena(Vector2(clampf(q.x, ARENA.position.x + VIC_EDGE, ARENA.end.x - VIC_EDGE), maxf(q.y, top)))   # 옆에 편대원이 설 틈
			var cost := q.distance_to(p) + maxf(0.0, r * 0.85 - q.distance_to(ppos)) * 3.0
			if act == 1:
				cost += maxf(0.0, q.y - ppos.y + r * 0.2) * 2.0      # 1막은 플레이어 아래쪽에 서지 않는다
			for j in part_count():
				if j == i or not part_alive(j) or not _fore(j):
					continue
				var o := dstand[j] if dstand[j].is_finite() else dwant[j]
				cost += maxf(0.0, STAND_GAP - q.distance_to(o)) * 4.0
			if cost < bs:
				bs = cost
				best = q
	return best


## 경기장 끝에 밀려 플레이어와 가까워진 자리는 위로 비켜 r 만큼 벌린다 (위가 막히면 반대쪽 옆)
func _roomy(p: Vector2, ppos: Vector2, r: float) -> Vector2:
	var q := _in_arena(p)
	if q.distance_to(ppos) >= r * 0.9:
		return q
	var dx := clampf(q.x - ppos.x, -r * 0.95, r * 0.95)
	var up := Vector2(ppos.x + dx, ppos.y - sqrt(r * r - dx * dx))
	if up.y >= ARENA.position.y:
		return up
	return _in_arena(Vector2(ppos.x + r * (-1.0 if ppos.x > 0.0 else 1.0), q.y))


## 앞 편대가 공격에 나가 있는 동안, 편대원 둘이 지금 있는 쪽에 맞춰 돌아올 자리를 정해 둔다
func _step_flip() -> void:
	if front < 0 or act == 2:
		return
	var a := front * PER + 1
	var b := a + 1
	if not part_alive(a) or not part_alive(b) or not (dcmd[a] or dcmd[b]):
		return
	var keep := dpos[a].distance_to(front_slot(a)) + dpos[b].distance_to(front_slot(b))
	vic_flip = not vic_flip
	if dpos[a].distance_to(front_slot(a)) + dpos[b].distance_to(front_slot(b)) > keep - 60.0:
		vic_flip = not vic_flip


## 편대장 패턴 동안 편대원 i 의 자리: 앞으로 나선 편대장의 좌우 조금 뒤 (자리를 내주고 붙어 따라간다)
const ESCORT_SIDE := 225.0
const ESCORT_BACK := 70.0


func escort_slot(i: int) -> Vector2:
	var l := dpos[leader_of(squad_of(i))]
	var d := (look_at - l).normalized()
	if d.length() < 0.1:
		d = Vector2.DOWN
	var sd := 1.0 if (i % PER == 1) != (vic_flip and squad_of(i) == front) else -1.0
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
	_reset_front()


## 부서진 드론 i 가 꽂힐 자리 (선체 기준)
func _hull_slot(i: int) -> Vector2:
	return Vector2(lerpf(-1150.0, 1200.0, float(i) / (part_count() - 1)) + sin(i * 2.3) * 80.0, 20.0 + cos(i * 1.7) * 90.0)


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
	return _ship_origin() + Vector2(local.x, local.y + roundf(tan(tilt) * local.x / D) * D)   # 기울기 = 열마다 한 칸씩 어긋남 (_sag)


func _ship_origin() -> Vector2:
	return view_c + (SHIP_ANCHOR - view_c) * SHIP_PAR + Vector2(0, ship_drop + 8.0 * sin(t * 0.6))


## 주포 포구 (월드). cannon_aim 은 월드 각도다 (포는 기운 선체와 따로 돈다)
func cannon_world() -> Vector2:
	return ship_to_world(CANNON_BASE) + Vector2.from_angle(cannon_aim) * CANNON_LEN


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
	return [p, lerpf(1.0, WRECK_SCALE, u)]


func _step_effects(dt: float) -> void:
	hull_shake = maxf(0.0, hull_shake - dt * 2.5)
	shield_flash = maxf(0.0, shield_flash - dt * 3.0)
	cannon_glow = maxf(0.0, cannon_glow - dt * 1.5)
	cannon_recoil = maxf(0.0, cannon_recoil - dt * 2.5)
	if phase == 2:                                # 선체가 갈라지는 동안 계속 흔들린다
		hull_shake = maxf(hull_shake, 0.7)
	for i in dglow.size():
		dglow[i] = move_toward(dglow[i], 0.0, dt * 2.0)
		dkick[i] = move_toward(dkick[i], 0.0, dt * 6.0)
	for b in burns:
		b["t"] = float(b["t"]) + dt
	for f in flung.duplicate():
		f["t"] = float(f["t"]) + dt
		if float(f["t"]) >= FLING_KNOCK + FLING_FLY:   # 선체에 꽂혔다: 불이 붙고 모함이 휘청
			flung.erase(f)
			burns.append({"pos": f["to"], "t": 0.0})
			hull_shake = 1.0
			emit(Ev.CORE_STAGE, ship_to_world(f["to"]), {"stage": burns.size(), "fell": 1})


func step(dt: float, ppos: Vector2) -> void:
	if dt > 0.0:
		var v := (ppos - near_p) / dt if near_p.is_finite() else Vector2.ZERO
		near_v = near_v.lerp(v.limit_length(900.0), 1.0 - exp(-8.0 * dt))
		near_p = ppos
	super(dt, ppos)


func _step_phase(dt: float) -> void:
	tilt = lerpf(tilt, deg_to_rad(TILT[squads_lost()]), 1.0 - exp(-1.4 * dt))
	ship_drop = lerpf(ship_drop, SINK[squads_lost()], 1.0 - exp(-1.4 * dt))
	if phase == 3 and not core.broken:           # 코어가 드러났다: 껍질 없이 한 방이면 터진다
		core.armor_hp = 0
		core.broken = true
		core.guard = 0.0
	if not deployed:                             # 출격 전: 격납고에 숨어 있다가 플레이어가 날아오르면 쏟아져 나온다
		if not hold_attacks:
			door_t += dt
		if door_t < DOOR_OPEN:
			for i in part_count():
				dpos[i] = _hangar_pos(i)
				dwant[i] = dpos[i]
				dlast[i] = dpos[i]
			return
		deployed = true
		squad_t0 = t
	elif door_t < DOOR_SHUT + DOOR_OPEN:
		door_t += dt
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
	_step_flip()
	final_a += FINAL_SPIN * dt
	var drift := (near_p if near_p.is_finite() else look_at) - final_c
	if act == 1:
		final_c = look_at
	elif drift.length() > FINAL_SLACK:
		final_c += drift.normalized() * (drift.length() - FINAL_SLACK) * (1.0 - exp(-FINAL_EASE * dt))
	var lead_cmd: Array[bool] = []               # 편대장이 공격에 불려 나갔는가 (편대장 패턴): 편대원이 좌우로 비켜 따라붙는다
	for s in SQUADS:
		var l := leader_of(s)
		lead_cmd.append(part_alive(l) and dcmd[l])
	dbusy = dcmd.duplicate()
	for i in part_count():
		if not part_alive(i):
			continue
		var s := squad_of(i)
		if squad_state[s] == CRASHING and is_leader(i):   # 튕겨 나가는 중 (_step_crash 가 옮긴다)
			dcmd[i] = false
			dheld[i] = false
			dlast[i] = dpos[i]
			continue
		var fore := _fore(i)
		if not dcmd[i]:
			dwant[i] = _in_arena(escort_slot(i)) if not is_leader(i) and lead_cmd[s] else home_slot(i)
			if _posted(i):
				dwant[i] = view_c + harass_post
			daim_want[i] = (look_at - dpos[i]).angle()
		var near := fore and (enter_t >= ENTER_TIME or dcmd[i])
		if squad_state[s] == CRASHED and act == 1:
			dpos[i] = dwant[i]
			dvel[i] = Vector2.ZERO
			dlast[i] = dpos[i]
			dtrail[i] = PackedVector2Array()
		else:
			if not dheld[i]:
				dwant[i] += _apart(i) + (_space(i) if fore and not dbusy[i] else Vector2.ZERO)
				if fore:
					dwant[i].y = clampf(dwant[i].y, view_c.y - VIEW_TOP, view_c.y + VIEW_BOTTOM)
			_fly(i, dt, ((FLY_LEAD if is_leader(i) else FLY_WING) if dcmd[i] or lead_cmd[s] else FLY_CALM) if near else (POST_FLY if _posted(i) else FLY_FAR))
		daim[i] = lerp_angle(daim[i], daim_want[i], 1.0 - exp(-8.0 * dt))
		dscale[i] = lerpf(dscale[i], 1.0 if fore else (POST_SCALE if _posted(i) else REAR_SCALE), 1.0 - exp(-SCALE_K * dt))
		_steer(i, dt, near)
		if not dstood[i]:
			dstand[i] = Vector2.INF
		dstood[i] = false
		dcmd[i] = false
		dheld[i] = false
	if phase == 1 and not hold_attacks:
		_harass(dt)
		_rush_poke(dt)


## 드론 i 가 dwant 로 난다. 공격이 위치를 바로 정한 프레임에는 그 움직임에서 속도를 재고, 풀리면 그 속도를 이어받는다
func _fly(i: int, dt: float, w: float) -> void:
	if dt <= 0.0:
		return
	var before := dvel[i]
	if dheld[i]:
		dvel[i] = ((dpos[i] - dlast[i]) / dt).limit_length(FLY_CARRY)
	else:
		var n := ceili(dt / 0.02)
		var h := dt / n
		for k in n:
			dvel[i] += ((dwant[i] - dpos[i]) * w * w - dvel[i] * 2.0 * FLY_DAMP * w) * h
			dpos[i] += dvel[i] * h
	dlast[i] = dpos[i]
	dacc[i] = dacc[i].lerp((dvel[i] - before) / dt, 1.0 - exp(-10.0 * dt))


## 기수·추진·자취 (그림만). 멀리 오가는 동안은 나는 쪽을 보고, 앞에서는 겨누는 쪽에서 진행 방향으로 조금 튼다. 쏘거나 돌진할 때는 똑바로 겨눈다
func _steer(i: int, dt: float, near: bool) -> void:
	var v := dvel[i].length()
	var goal := daim[i]
	var rate := 18.0 if dheld[i] else 10.0
	if not near and dglow[i] <= 0.05 and v > 60.0:
		goal = dvel[i].angle()
		rate = 7.0
	elif not dheld[i] and dglow[i] <= 0.05:
		goal += FLY_LEAN * (0.5 if dcmd[i] else 1.0) * sin(angle_difference(goal, dvel[i].angle())) * minf(1.0, v / 260.0)
	dface[i] = lerp_angle(dface[i], goal, 1.0 - exp(-rate * dt))
	var f := Vector2.from_angle(dface[i])
	var power := clampf(0.2 + maxf(0.0, dvel[i].dot(f)) / 1000.0 + maxf(0.0, dacc[i].dot(f)) / 4500.0, 0.0, 1.0)
	dthrust[i] = lerpf(dthrust[i], power, 1.0 - exp(-14.0 * dt))
	var tr := dtrail[i]
	tr.insert(0, dpos[i] - f * (20.0 if is_leader(i) else 10.0) * D * dscale[i])
	var keep := TRAIL_N if _fore(i) else 6          # 뒤 기체의 긴 자취는 경고선처럼 보인다: 짧게
	if tr.size() > keep:
		tr.resize(keep)
	dtrail[i] = tr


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


## 지원 사격을 하러 화면 끝으로 나선 기체인가 (1막)
func _posted(i: int) -> bool:
	return i == harass_i and harass_post != Vector2.ZERO


## 쏘는 자리 고르기: 화면 좌우 끝 가운데 플레이어와 앞 편대에서 떨어진 곳. 없으면 플레이어에서 가장 먼 곳
func _pick_post() -> Vector2:
	var ok: Array[Vector2] = []
	var best := Vector2.ZERO
	var far := -1.0
	for x in [-POST_X, POST_X]:
		for y in POST_Y:
			var q := Vector2(x, y)
			var d := (view_c + q).distance_to(look_at)
			if d > far:
				far = d
				best = q
			if d >= POST_FAR and (front < 0 or range(front * PER, front * PER + PER).all(func(j): return dpos[j].distance_to(view_c + q) >= POST_CLEAR)):
				ok.append(q)
	if ok.is_empty():
		return best
	ok.sort_custom(func(a, b): return (view_c + a).distance_to(look_at) < (view_c + b).distance_to(look_at))
	return ok[randi() % mini(4, ok.size())]          # 가까운 넷 가운데 (너무 멀면 탄이 한참 뒤에 온다)


## 지원 사격: 뒤에 있는 드론 하나가 화면 끝으로 나와, 잠깐 빛난 뒤 플레이어 쪽으로 성긴 주황 잔탄 셋 ↔ 금색 탄 한 발. 결승의 편대장은 제자리에서.
## 돌격 편대 앞과 결승에서는 금탄만. 근접 예고·돌진·저격 중과, 편대 패턴에 모함 패턴이 겹친 동안에는 쉰다 (동시에 둘까지)
func _harass(dt: float) -> void:
	var quiet := melee_warning() or attack_kind() == "squad_rush" or is_lingering("snipe") or (active >= 0 and _ship_firing()) or enter_t < ENTER_TIME
	if harass_i >= 0:
		if quiet or not support_ids().has(harass_i):
			harass_i = -1
			return
		if _posted(harass_i) and harass_wind <= 0.0 and dpos[harass_i].distance_to(view_c + harass_post) > 110.0:
			return                                   # 아직 나오는 중
		if _posted(harass_i) and harass_wind <= 0.0 and dpos[harass_i].distance_to(look_at) < POST_FAR:
			harass_post = _pick_post()               # 나오는 사이 플레이어가 다가왔다: 다른 자리로
			if dpos[harass_i].distance_to(view_c + harass_post) > 110.0:
				return
		harass_wind += dt
		daim_want[harass_i] = (look_at - dpos[harass_i]).angle()
		if harass_shot:
			if harass_wind >= HARASS_WIND + POST_REST:
				harass_i = -1
			return
		set_drone_glow(harass_i, harass_wind / HARASS_WIND)
		if harass_wind >= HARASS_WIND:
			var o := dpos[harass_i]
			var d := (look_at - o).normalized()
			var fast := bolt_mult() * (clampf(o.distance_to(look_at) / 1000.0, 1.0, POST_FASTER) if act == 1 else 1.0)
			if harass_gold or _front_kind() == "" or _front_kind() == "rush":   # 교대 중이거나 돌격 편대 앞이면 잔탄을 깔지 않는다 (돌격과 겹친다)
				shots.spawn(o + d * 50.0, d * (HARASS_SPEED if act == 2 else HARASS_FAR) * fast, 6.0, 0.0, 0.0, Projectiles.Kind.BOLT, Projectiles.STRAY)
			else:
				for k in 3:
					var e := d.rotated((k - 1) * COVER_SPREAD)
					shots.spawn(o + e * 50.0, e * COVER_SPEED * fast, 8.0, 0.0, 0.0, Projectiles.Kind.SMALL)
			kick_drone(harass_i)
			emit(Ev.BOLT, o)
			harass_shot = true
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
	harass_shot = false
	harass_post = _pick_post() if act == 1 else Vector2.ZERO


## 돌격 편대가 모함 차례 동안 멍하니 떠 있지 않고 가벼운 견제 사격을 한다 (가운데 1발은 패리 연료 금탄, 양옆은 잔탄. STRAY 라 돌진을 막지 않는다)
func _rush_poke(dt: float) -> void:
	if act != 1 or _front_kind() != "rush" or enter_t < ENTER_TIME or attack_kind() == "squad_rush" or melee_warning():
		rush_poke_t = minf(rush_poke_t, 0.9)
		return
	rush_poke_t -= dt
	if rush_poke_t > 0.0:
		return
	rush_poke_t = 1.45
	var alive := squad_alive(front)
	if alive.is_empty():
		return
	var shooter: int = alive[int(t * 10.0) % alive.size()]
	var o := dpos[shooter]
	var d := (look_at - o).normalized()
	if d.length() < 0.1:
		return
	var spd := 275.0 * bolt_mult()
	for k: int in [-1, 0, 1]:
		var e := d.rotated(k * 0.22)
		var kind_s := Projectiles.Kind.BOLT if k == 0 else Projectiles.Kind.SMALL
		shots.spawn(o + e * 45.0, e * (spd if k == 0 else spd * 0.9), 4.2, 0.0, 0.0, kind_s, Projectiles.STRAY)
	kick_drone(shooter)
	emit(Ev.BOLT, o)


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
		rush_wait += 0.1
		if rush_wait < RUSH_WAIT:
			next_t = 0.1
			return
		# 오래 안 비켜도 주포를 연사해 돌격을 밀어내지 않고 바로 돌격 차례를 진행한다
	rush_wait = 0.0
	squad_turn = false
	last_mode[front] = mode
	var lead_mode: String = SQUAD_MODES[k][-1]
	lead_skip[front] = 0 if mode == lead_mode else lead_skip[front] + 1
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
		_start_squad(s, SQUAD_MODES[k][-1])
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


## 편대 s 가 지금 쓸 수 있는 패턴:
## - 돌격 편대(rush): 1막 편대원 생존 시 일렬 동시(line)와 3방향 포위 순차(chain) 2종에 집중. lance 는 2막 결승·편대장 단독 전용.
## - 탄막·결계 편대: 편대원이 있으면 편대 패턴들 + 편대장 패턴(마지막 요소). 편대장 혼자면 편대장 패턴만.
func squad_modes(s: int) -> Array:
	var kind_s: String = SQUAD_KIND[s]
	var all: Array = SQUAD_MODES[kind_s]
	var n := squad_alive(s).size()
	var lead := part_alive(leader_of(s))
	var out := []
	if n - (1 if lead else 0) > 0:
		for m in all.slice(0, all.size() - 1):
			if m == "net" and n < 2:                 # 그물은 두 기 이상이 줄을 이어야 한다
				continue
			out.append(m)
		if kind_s == "rush" and act == 1:            # 1막 돌격 편대는 line / chain 두 가지에만 집중
			return out
	if lead:
		out.append(all[-1])
	return out


## 편대장 혼자 남았는가 (편대장 패턴 강화)
func squad_solo(s: int) -> bool:
	return part_alive(leader_of(s)) and squad_alive(s).size() == 1


## 편대 s 의 패턴: 직전 패턴은 피하고, 편대장 패턴이 LEAD_DUE 차례 안 나왔으면 편대장 패턴
func _pick_mode(s: int) -> String:
	var modes := squad_modes(s)
	if SQUAD_KIND[s] == "veil" and act == 1 and veil_debut < 2:
		var want_m := "cross" if veil_debut == 0 else "swarm"
		if modes.has(want_m):
			veil_debut += 1
			return want_m
	var lead: String = SQUAD_MODES[SQUAD_KIND[s]][-1]
	if lead_skip[s] >= LEAD_DUE and modes.has(lead):
		return lead
	if modes.size() > 1 and not lingering.is_empty():       # 저격은 도는 모함 패턴이 없을 때만 (다른 모드가 있으면 그쪽으로)
		modes.erase("snipe")
	if modes.size() > 1:
		modes.erase(last_mode[s])
	return modes[randi() % modes.size()]


# ── 그리기 ─────────────────────────────────────────────
## 그림판: art/pixel/carrier.png (tools/art/pixel/export_carrier.js). 모든 도트가 같은 크기(D)이고, 부위와 효과의 어긋남도 한 칸 단위다
const SHIP_TINT := Color(0.52, 0.57, 0.72)    # 모함은 멀리 있다: 어둡고 푸르게 (앞 편대·탄막이 선명하게 도드라지도록 깊이감 보강)
const FIRE_TINT := Color(1.0, 0.92, 0.9)     # 불은 스스로 빛난다
const REAR_TINT := Color(0.52, 0.57, 0.70)   # 뒤에 있는 드론 (모함과 같은 거리)
const WRECK_TINT := Color(0.42, 0.42, 0.5)
const TAIL_X := -268                         # 이보다 뒤(꼬리)는 헤엄치듯 휜다 (도트)
const SWIM := 3.5                            # 〃 폭 (도트)
const SPLIT_L := -72                         # 갈라진 가운데 덩어리의 왼쪽·오른쪽 끝 (도트)
const SPLIT_R := 76
const SPLIT_GAP := 34.0                      # 다 벌어졌을 때 반쪽이 물러난 거리 (도트)
const RAMP := [P.AMBER, P.BLOOD, P.VIOLET]   # 편대 색 (금 / 진홍 / 보라)
# 노즐과 포구 (기수가 아래일 때 [옆, 앞], 도트). 첫 줄 = 편대장, 둘째 줄 = 편대원
const NOZZLES := [[[Vector2(6, -21), Vector2(-6, -21)], [Vector2(0, -21)], [Vector2(5, -17), Vector2(-5, -17)]],
	[[Vector2(0, -11)], [Vector2(0, -11)], [Vector2(0, -10)]]]
const MUZZLES := [[[Vector2(-25, 31), Vector2(25, 31)], [Vector2(0, 38)], [Vector2(-29, 45), Vector2(29, 45)]],
	[[Vector2(-14, 15), Vector2(14, 15)], [Vector2(0, 19)], [Vector2(-17, 15), Vector2(17, 15)]]]

var _band_x := PackedInt32Array()            # 선체를 세로로 나눈 띠: 기운 만큼 한 칸씩 어긋난다 (도트를 돌리지 않는다)
var _band_y := PackedInt32Array()
var _band_key := Vector3i(9999, 0, 0)
var _ship_o := Vector2.ZERO                  # 이번 프레임 선체 원점 (월드)


func _draw() -> void:
	_draw_ship()
	_draw_drones(false)
	for f in flung:
		_draw_fling_trail(f)
		var st := fling_state(f)
		_draw_drone(st[0], int(f["i"]), float(st[1]), Color.WHITE, float(f["t"]) * 14.0)
		_draw_burning(st[0], float(st[1]))
	_draw_drones(true)
	_draw_part_marks()
	_draw_shards()
	if ink == self:
		draw_front(self)


## 그림판의 한 장을 월드 자리 at 에 찍는다
func _put(f: Array, at: Vector2, col := Color.WHITE) -> void:
	Dot.put(self, Dots.SHEET, f, at / D, col)


## 부서져 날아가는 드론의 꼬리: 지나온 길을 따라 불덩이 → 검은 연기 (모함에 꽂히는 길이 눈에 보이게)
func _draw_fling_trail(f: Dictionary) -> void:
	var tt := float(f["t"])
	for k in range(17, 0, -1):                                         # 꼬리 끝(연기)부터 그려서 불길이 위에 오게
		var back := k * 0.042
		if tt - back < 0.0:
			continue
		var st := fling_state(f, tt - back)
		var at := Vector2(st[0]) + Vector2(sin(k * 2.3), cos(k * 1.7)) * 1.6 * k
		var u := k / 17.0
		if u > 0.35:
			_put(Dots.SEQ["smoke"][clampi(int(lerpf(3.0, 8.9, (u - 0.35) / 0.65)), 0, 8)], at)
		else:
			var r := lerpf(9.0, 5.0, u / 0.35) * maxf(0.5, float(st[1]))
			DotFx.disc(self, at, roundi(r), P.EMBER[4])
			DotFx.disc(self, at, roundi(r * 0.7), P.EMBER[6])
			DotFx.disc(self, at, roundi(r * 0.35), P.AMBER[5])


## 드론 몸에 붙은 불길 (늘 위로 탄다)
func _draw_burning(p: Vector2, sc: float) -> void:
	for k in (3 if sc > 0.6 else 1):
		_fire(p + Vector2(roundf((k - (1 if sc > 0.6 else 0)) * 9.0), 6.0 - absf(k - 1.0) * 3.0) * D, k)


func _fire(at: Vector2, seed_i: int, col := Color.WHITE) -> void:
	_put(Dots.SEQ["fire"][posmod(int(t * 11.0) + seed_i * 2, 6)], at, col)


## 피어오르는 연기: 커졌다가 작아지며 위로. n = 덩이 수, high = 오르는 높이 (도트)
func _smoke(at: Vector2, n: int, high: float, seed_f: float, rate := 0.4) -> void:
	for k in n:
		var life := fposmod(t * rate + float(k) / n + seed_f, 1.0)
		var off := Vector2(sin(life * 4.0 + seed_f * 9.0 + k) * 5.0 + life * 10.0, -life * high)
		_put(Dots.SEQ["smoke"][mini(8, int(life * 9.0))], at + off.round() * D, SHIP_TINT)


# ── 모함 ───────────────────────────────────────────────
## 선체의 x 열이 내려간 칸 수: 기울기 + 꼬리의 헤엄 + 갈라진 뒤 양 끝이 처짐
func _sag(x: float, swim: float, open: float) -> int:
	var y := tan(tilt) * x + open * 0.05 * absf(x)
	if x < TAIL_X:
		y += swim * pow((TAIL_X - x) / 208.0, 1.4)
	return roundi(y)


func _split_open() -> float:
	return clampf((split_k() - SPLIT_OPEN) / (1.0 - SPLIT_OPEN), 0.0, 1.0)


func _swim() -> float:
	return SWIM * sin(t * 1.5) if phase < 2 else 0.0


func _make_bands() -> void:
	var swim := roundf(_swim() * 4.0) / 4.0
	var open := _split_open()
	var key := Vector3i(roundi(tilt * 3000.0), roundi(swim * 4.0), roundi(open * 200.0))
	if key == _band_key:
		return
	_band_key = key
	_band_x.clear()
	_band_y.clear()
	for x in range(-482, 473):
		var y := _sag(x, swim, open)
		if _band_y.is_empty() or _band_y[-1] != y:
			_band_x.append(x)
			_band_y.append(y)
	_band_x.append(473)


## 선체 그림(과 그 위의 덧그림)을 띠마다 기울여 찍는다. from..to = 쓸 열, dx = 갈라져 물러난 칸
func _hull(f: Array, from := -999, to := 999, dx := 0) -> void:
	var x0 := maxi(int(f[4]), from)
	var x1 := mini(int(f[4]) + int(f[2]), to)
	for n in _band_y.size():
		var a := maxi(x0, _band_x[n])
		var b := mini(x1, _band_x[n + 1])
		if b > a:
			draw_texture_rect_region(Dots.SHEET, Rect2(_ship_o + Vector2(a + dx, int(f[5]) + _band_y[n]) * D, Vector2(b - a, f[3]) * D),
				Rect2(int(f[0]) + a - int(f[4]), f[1], b - a, f[3]), SHIP_TINT)


## 선체의 한 자리(도트) → 지금 그려지는 월드 자리 (갈라져 물러난 만큼까지)
func _on_hull(q: Vector2) -> Vector2:
	var open := _split_open()
	var gap := roundf(SPLIT_GAP * open) * (-1.0 if q.x < 0.0 else 1.0)
	return _ship_o + Vector2(roundf(q.x) + gap, roundf(q.y) + _sag(roundf(q.x), _swim(), open)) * D


## 강철 고래 모함: 선체 + 꼬리 불꽃 + 터진 격납고 + 주포 + 순찰 편대. 마지막 편대가 부서지면 금이 번지고 가운데가 갈라진다
func on_hit_react(dir: Vector2, tier: int, sync: bool, deferred: bool, knock_amount: float) -> void:
	super(dir, tier, sync, deferred, knock_amount)
	if tier >= 2:
		hull_shake = maxf(hull_shake, 1.0 if tier >= 3 else 0.72)


func _draw_ship() -> void:
	_ship_o = _ship_origin() + Vector2(sin(t * 47.0), cos(t * 39.0)) * 3.0 * hull_shake * hull_shake * D
	_make_bands()
	var open := _split_open()
	_draw_traffic(0)
	if open > 0.0:
		_draw_split_ship(roundi(SPLIT_GAP * open))
	else:
		_hull(Dots.ONE["ship"])
		var door := minf(door_t, DOOR_SHUT + DOOR_OPEN - door_t) / DOOR_OPEN   # 출격할 때만 열리는 셔터
		if door_t > 0.0 and door > 0.0:
			_hull(Dots.SEQ["bay"][clampi(int(door * 3.0), 0, 2)])
		if phase < 2 and not (squads_lost() >= 2 and sin(t * 9.0) + sin(t * 5.3) > 1.1):   # 많이 부서지면 추진이 끊긴다
			_hull(Dots.SEQ["tail"][int(t * 14.0) % 4])
		if squads_lost() >= SQUADS and (phase >= 2 or sin(t * 23.0) + sin(t * 3.1) < 1.2):   # 결승: 창의 불이 꺼져 가며 깜빡인다
			_hull(Dots.ONE["dark"])
		for s in SQUADS:
			if squad_state[s] >= CRASHING:
				_hull(Dots.SEQ["hole"][s])
		if split_k() > 0.0:
			_hull(Dots.SEQ["crack"][mini(4, int(split_k() / SPLIT_OPEN * 5.0))])
	if cannon_glow > 0.12 and phase < 2:                               # 주포를 모으면 눈이 번뜩인다
		_hull(Dots.ONE["eye"])
	for s in SQUADS:                                                   # 터진 격납고의 불길
		if squad_state[s] >= CRASHING and not (s == 1 and open > 0.0):
			var h := Vector2(HANGARS[s]) / D
			for k in 3:
				_fire(_on_hull(h + Vector2((k - 1) * 30.0, 24.0 - absf(k - 1.0) * 5.0)), k + s, FIRE_TINT)
			_smoke(_on_hull(h + Vector2(0, -24)), 4, 105.0, s * 0.13)
	_draw_main_gun()
	for b in burns:                                                    # 꽂힌 드론이 타는 자리
		var at := _on_hull(Vector2(b["pos"]) / D)
		_smoke(at, 3, 75.0, Vector2(b["pos"]).x * 0.001, 0.5)
		_fire(at + Vector2(0, 3.0 * D), int(absf(Vector2(b["pos"]).x)) % 6, FIRE_TINT)
	_draw_traffic(1)
	_draw_core_drop()


func _draw_split_ship(gap: int) -> void:
	_put(Dots.ONE["guts"], _ship_o, SHIP_TINT)
	var beat := 0.5 + 0.5 * sin(t * 14.0)
	if split_k() < SPLIT_EMERGE + 0.25:                                # 틈 안에서 달아오르는 코어
		DotFx.disc(self, _ship_o + DECK_CORE, roundi(15.0 + 3.0 * beat), P.EMBER[4])
	for half in [[-999, SPLIT_L, -gap, "split_l", 0], [SPLIT_R, 999, gap, "split_r", 2]]:
		_hull(Dots.ONE["ship"], half[0], half[1], half[2])
		_hull(Dots.ONE["dark"], half[0], half[1], half[2])
		_hull(Dots.SEQ["hole"][half[4]], half[0], half[1], half[2])
		_hull(Dots.ONE[half[3]], -999, 999, half[2])
	for k in 4:                                                        # 찢어진 가장자리의 불
		var q := Vector2([-34.0, 32.0, -28.0, 38.0][k], [-30.0, -8.0, 62.0, 74.0][k])
		_fire(_on_hull(q), k, FIRE_TINT)
	_smoke(_on_hull(Vector2(-40, -90)), 4, 90.0, 0.2)
	_smoke(_on_hull(Vector2(40, -90)), 4, 90.0, 0.7)


## 갈라진 틈에서 나와 내려오는 코어와, 모함과 이어진 동력선
func _draw_core_drop() -> void:
	if phase >= 2 and not dead:
		var cp := core_draw_pos()
		if split_k() > SPLIT_EMERGE:
			DotFx.line(self, _ship_o + DECK_CORE, cp, P.EMBER[5], 1.0)
		if phase == 3:
			_draw_exposed_core(CORE_POS, CORE_R, C_CORE)
		elif split_k() > SPLIT_EMERGE:
			var k := clampf((split_k() - SPLIT_EMERGE) / (1.0 - SPLIT_EMERGE), 0.0, 1.0)
			var r := CORE_R / D * lerpf(0.5, 1.0, k)
			DotFx.disc(self, cp, roundi(r * 1.25), P.EMBER[4])
			DotFx.disc(self, cp, roundi(r), P.EMBER[6])
			DotFx.disc(self, cp, roundi(r * 0.6), P.AMBER[5])
		if shield_flash > 0.0:                                          # 약한 일격이 튕김
			DotFx.arc(self, CORE_POS, CORE_R * 1.8, DotFx.fade(P.IRON[8], shield_flash), 2.0)
	if dead:
		var kk := minf(1.0, death_t / 1.4)
		if kk < 1.0:
			DotFx.arc(self, CORE_POS, CORE_R + kk * 500.0, DotFx.fade(P.EMBER[6], 1.0 - kk), 3.0)
			DotFx.arc(self, CORE_POS, CORE_R + kk * 900.0, DotFx.fade(P.AMBER[5], 1.0 - kk), 2.0)


## 드론은 기체 외곽을 따라 윤곽선을 그린다 (_draw_drone)
func _rim_part(_i: int) -> bool:
	return true


## 모함 둘레의 작은 기체들 (그림만): 순찰 편대가 선체 앞뒤로 지나간다. layer 0 = 모함 뒤, 1 = 앞
func _draw_traffic(layer: int) -> void:
	for f in 4:
		if f % 2 != layer:
			continue
		var dir := 1.0 if f < 2 else -1.0
		var y: float = [-520.0, -430.0, -700.0, -330.0][f]            # 모두 갑판 위 (경기장으로 내려와 적처럼 보이지 않게)
		var x := fposmod(t * 170.0 * (1.0 + f * 0.15) * dir + f * 900.0, 4600.0) - 2300.0
		for k in 3:                                                    # 세 대씩 V 자
			var side := [0.0, 1.0, -1.0][k] as float
			_tiny(_ship_o + Vector2(x - dir * absf(side) * 48.0, y + side * 34.0 + sin(t * 1.3 + f) * 20.0), Vector2(dir, cos(t * 1.3 + f) * 0.15))


func _tiny(at: Vector2, d: Vector2) -> void:
	_put(Dots.SEQ["tiny"][posmod(roundi(d.angle() / TAU * 16.0), 16)], at, SHIP_TINT)


## 턱 아래 주포: 겨누는 방향의 그림을 고른다. 모을수록 포구에 빛이 뭉치고, 쏘면 포 전체가 뒤로 밀렸다 돌아온다
func _draw_main_gun() -> void:
	var a := wrapf(cannon_aim, -PI * 0.5, PI * 1.5)
	var dir := Vector2.from_angle(cannon_aim)
	var base := _on_hull(CANNON_BASE / D) - (dir * 7.0 * cannon_recoil).round() * D
	_put(Dots.SEQ["gun"][clampi(roundi(a / TAU * 96.0), 0, 48)], base, SHIP_TINT)
	if cannon_glow <= 0.05 or phase >= 2:
		return
	var ramp: Array = P.VIOLET if last_ship == "cannon" else P.EMBER
	var at := base + dir * CANNON_LEN
	var r := cannon_glow * (10.0 + 1.5 * sin(t * 40.0))
	DotFx.disc(self, at, roundi(r) + 1, ramp[2])
	DotFx.disc(self, at, roundi(r * 0.75), ramp[4])
	DotFx.disc(self, at, roundi(r * 0.4), ramp[6])
	for k in 5:                                                        # 빨려드는 불티
		var u := fposmod(t * 2.2 + k * 0.37, 1.0)
		DotFx.pip(self, at + Vector2.from_angle(cannon_aim + (k - 2) * 0.55) * (1.0 - u) * 130.0, 1, ramp[5])


# ── 드론 ───────────────────────────────────────────────
## 드론들. fore = 앞에 나온 편대·결승의 편대장 (차례가 아닌 편대는 조금 어둡게), 아니면 뒤에 있는 편대 (작고 어둡게, 앞의 것들보다 먼저 그린다)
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
			_draw_drone(dpos[i], i, 1.0, Color.WHITE, t * 14.0)
			_draw_burning(dpos[i], 1.0)
			continue
		if st == CRASHED and act == 1:                                     # 모함에 처박힌 편대장 (날아가는 동안은 flung 이 그린다)
			if not flung.any(func(f): return int(f["i"]) == i):
				_draw_drone(_on_hull(wreck[s] / D), i, WRECK_SCALE, WRECK_TINT, 2.4 - dface[i])
				_fire(_on_hull(wreck[s] / D) + Vector2(4, 3) * D, i, FIRE_TINT)
			continue
		var tint := REAR_TINT.lerp(Color.WHITE, clampf((dscale[i] - REAR_SCALE) / (POST_SCALE - REAR_SCALE), 0.0, 1.0))   # 지원하러 나선 기체도 또렷하게
		if fore and active >= 0 and s != active:
			tint = tint.lerp(REAR_TINT, 0.35)
		_draw_drone(dpos[i], i, dscale[i], tint, 0.0, fore, true)


## 기수 기준 자리(옆, 앞) → 화면 어긋남 (도트에 맞춘다)
static func _at_nose(q: Vector2, a: float) -> Vector2:
	var f := Vector2.from_angle(a)
	return (f * q.y + Vector2(f.y, -f.x) * q.x).round() * D


## target = 살아 있는 드론: 차지·조준 중이거나 막 맞았으면 기체 외곽이 붉게 빛난다.
## flying = 제 힘으로 난다: 분사 자취·불꽃·자세 제어 분사·포구 빛을 함께 그린다.
## 편대 색은 조종석 창·불꽃·포구에만 — 윤곽선으로 편대를 칠하지 않는다 (v0.113)
func _draw_drone(p: Vector2, i: int, scale_k: float, tint: Color, spin: float, target := false, flying := false) -> void:
	var s := squad_of(i)
	var lead := is_leader(i)
	var hurt := lead and (squad_state[s] == CRASHING or squad_state[s] == CRASHED)
	var size := "" if scale_k > 0.87 else ("m" if scale_k > 0.62 else "s")
	var z: float = {"": 1.0, "m": 0.75, "s": 0.5}[size]
	var kind := ("X" if hurt else "L") if lead else "W"
	var d := DotFx.turn(dface[i] + spin)
	var a := d * TAU / 32.0
	var fl: float = part_flash[i] if i < part_flash.size() else 0.0
	if flying:
		_draw_trail(i, z, tint)
		if hurt and fl <= 0.0:                                          # 반파된 편대장은 연기를 흘리며 난다
			var tr := dtrail[i]
			for k in [15, 10, 5]:
				if k < tr.size():
					_put(Dots.SEQ["smoke"][[2, 1, 0][k / 5 - 1] if k < 15 else 0], tr[k] + Vector2(0, -k * 1.6 * D).round(), tint)
		p -= Vector2.from_angle(a) * 5.0 * dkick[i] * z * D     # 쏜 반동
		p += Vector2(sin(t * 97.0), cos(t * 83.0)) * 2.0 * fl * D   # 맞은 떨림
		_draw_jets(p, i, d, a, z, tint)
	if target:
		var rc := rim_color(i)
		if rc.a > 0.3 and size == "":
			_put(Dots.SEQ["e%s%d" % [kind, s]][d], p, Color(rc, 1.0))
	var body := tint * (1.0 + 0.9 * fl)
	body.a = 1.0
	_put(Dots.SEQ["%s%d%s" % [kind, s, size]][d], p, body)
	if flying:
		_draw_muzzles(p, i, a, z, hurt)


## 지나온 길에 남는 분사 자취: 빠를수록 굵고, 멈추면 사라진다
func _draw_trail(i: int, z: float, tint: Color) -> void:
	var v := dvel[i].length()
	var w := (6.5 if is_leader(i) else 4.0) * D * z * clampf((v - 160.0) / 700.0, 0.0, 1.0) * dthrust[i]
	if w < D or dtrail[i].size() < 3:
		return
	var ramp := []
	for c in RAMP[squad_of(i)].slice(0, 5):
		ramp.append(c * tint)
	DotFx.ribbon(self, dtrail[i], w, ramp)


## 불꽃: 뒤 노즐은 추진만큼 길어지고, 옆·앞으로 밀 때는 반대쪽 자세 제어 노즐이 짧게 뿜는다
func _draw_jets(p: Vector2, i: int, d: int, a: float, z: float, tint: Color) -> void:
	var s := squad_of(i)
	var lead := is_leader(i)
	var flick := 0.45 * sin(t * 61.0 + i * 2.0) + 0.3 * sin(t * 37.0 + i)
	var n := clampi(int(dthrust[i] * 4.6 + flick + 0.35), 0, 4)
	var name := ("F1b" if lead and s == 1 else "F%d" % s) if lead and z > 0.9 else (("F%d" if z > 0.9 or lead else "f%d") % s)
	for q: Vector2 in NOZZLES[0 if lead else 1][s]:
		_put(Dots.SEQ[name][n * 32 + d], p + _at_nose(q * z, a), tint)
	var push := dacc[i].length()
	if push < 420.0 or int(t * 28.0 + i) % 4 == 0:
		return
	var off := absf(angle_difference(a, dacc[i].angle()))
	if off < 0.9:                                                       # 앞으로 밀 때는 뒤 노즐이 한다
		return
	var to := DotFx.turn(dacc[i].angle())
	var out := -Vector2.from_angle(to * TAU / 32.0) * (17.0 if lead else 9.0) * z
	_put(Dots.SEQ["f%d" % s][clampi(int((push - 420.0) / 700.0), 0, 2 if z > 0.6 else 1) * 32 + to], p + out.round() * D, tint)


## 포구: 쏘기 전에 편대 색 빛이 뭉치고, 쏜 순간 번쩍인다
func _draw_muzzles(p: Vector2, i: int, a: float, z: float, hurt: bool) -> void:
	var g := dglow[i]
	if g <= 0.05 and dkick[i] <= 0.05:
		return
	var s := squad_of(i)
	var ramp: Array = RAMP[s]
	for q: Vector2 in MUZZLES[0 if is_leader(i) else 1][s]:
		if hurt and q.x > 0.0:                                          # 반파된 쪽의 포는 없다
			continue
		var at := p + _at_nose(q * z, a)
		var zs := 0.6 + 0.4 * z
		if dkick[i] > 0.05:                                             # 쏜 순간: 총구 방향으로 짧게 뻗는 불꽃
			var f := Vector2.from_angle(a)
			var l := (5.0 + 13.0 * dkick[i]) * zs * D
			DotFx.taper(self, at - f * D, at + f * l, (3.0 + 4.0 * dkick[i]) * zs, 1.0, ramp[3])
			DotFx.taper(self, at, at + f * l * 0.6, (1.0 + 3.0 * dkick[i]) * zs, 1.0, ramp[5])
		if g > 0.05:
			var r := maxi(1, roundi((1.0 + 2.2 * g) * zs))
			DotFx.disc(self, at, r + 1, ramp[2])
			DotFx.disc(self, at, r, ramp[4])
			if r > 1:
				DotFx.disc(self, at, r - 1, ramp[5])
