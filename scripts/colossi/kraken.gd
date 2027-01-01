extends "res://scripts/colossus_base.gd"
## 콜로서스 ③ 크라켄 (차지 강습 + 요격 중심형). 심해를 떠다니는 거대한 기계 오징어. 기다란 외투막(끝에 지느러미)이 비스듬히 기울어 흔들리고,
## 몸통 한가운데에 둥근 외눈 하나. 기계 촉수 6개가 싸우고, 기다란 사냥 촉수 2개(끝이 넓적한 곤봉)는 배경이다.
## 표적은 외투막 한가운데의 외눈(동력 코어) 하나뿐. 촉수에는 노릴 곳이 없다 (돌진은 쉬는 촉수를 그냥 통과한다).
## 핵심: 촉수 공격(근접, 회피 불가)이 위치를 잡고 멈춘 순간을 차지 강습으로 요격하면, 그 촉수(구동부, 2번 요격이면 끊어짐)와 코어에 함께 피해가 들어간다.
## 페이즈: 1) 방어막 — 코어가 방어막에 싸여 있다. 돌진·차지 강습은 튕겨 나오고(피해 없음), 리버스 드라이브·반사탄·요격은 뚫고 코어에 피해.
##            방어막 = 판 여섯 장. 판마다 촉수 하나의 뿌리에서 동력선이 이어져 있어, 그 촉수를 끊으면 판이 꺼져 떨어져 나간다 (처음 한 번만).
##            판이 남아 있을수록 뚫고 들어가는 피해가 적다 (SHIELD_PASS_MIN ~ SHIELD_PASS_MAX, 판 하나에 25%p씩 — 촉수를 끊을 때마다 눈에 띄게 세진다).
##            방어막이 깨진 코어(페이즈 3)는 SHIELD_PASS_MAX 배로 맞는다. 플레이어의 일격은 판을 깎지 못한다.
##            판이 다 떨어지거나, 코어가 CORE_FLOOR 까지 깎이면(피해 누적) 산산조각 난다
##         2) 방어막이 깨지는 연출
##         3) 동력 코어 — 직접 노릴 수 있다
## 촉수 = 부가 목표: 근접공격을 요격하면 촉수에 상처가 쌓이고(요격 2번, 강한 요격은 1번) 끊어지면 그 촉수의 패턴·발사점이 사라진다 (다시 자라지 않는다).
##   한 패턴(연타·조이기 포함)에서 끊기는 촉수는 하나까지. 연타를 모두 요격하면 마지막 타의 촉수는 반드시 끊긴다.
## 사냥 촉수 둘(6·7): 끊기지 않는다. 휩쓸기를 맡고, 다른 촉수가 줄수록 휩쓸기가 더 자주 나온다. 요격하면 코어에 피해만
## v0.50+: 탄막이 중심 (탄막 7 : 근접 3, 쉬는 시간 짧게). 촉수 끝·배경 다리·분사구가 모두 발사점 (barrage.gd).
##   탄막마다 저격 유도탄(시그니처)이 한 발씩 섞여 날아온다 (따로 쏘지 않는다).
## 몸은 DROP 만큼 낮게 걸려 있다 (코어 작게, 튕겨 올라가도 천장에 붙지 않게).
## 공격: 몸통 내려치기 · 압착(촉수 둘) · 추적 감아치기 · 휩쓸기 · 조이기(촉수 2개 이상 잃은 뒤) · 먹물 포(부채 탄막, 가운데 주탄)
##       · 눈알 쓸기(패리 불가, 드물게: 외눈 광선이 한 바퀴 + 동심원 하나, v0.66 — 방전 그물·눈알 동심원을 대신) · 연속 내려치기(combo.gd). 패턴 통합: 내려치기·소용돌이·행진 → 연속 내려치기, 휩쓸기·난타 → 휩쓸기,
##       압착·조이기 → 조이기, 먹물 부채·회전 → 먹물, 촉수 끝·양쪽 줄기 → 촉수 끝 물결
## 근접 패턴의 첫 타는 예고가 느리다 (tentacle.gd LEAD_K).
## 촉수 모양은 척추(마디 N 개)로 그린다: 강철 마디판 + 관절 링 + 유압 피스톤 + 집게 끝. 쉬는 촉수는 크라켄이, 공격 중인 촉수는 그 공격 모듈(attacks/tentacle.gd)이 움직인다.
## 바닥 y=0, 위쪽이 음수. 몸 중심 x=0.

const ArmoredCore := preload("res://scripts/armored_core.gd")
const Hammer := preload("res://scripts/attacks/hammer.gd")
const Chase := preload("res://scripts/attacks/chase.gd")
const Lash := preload("res://scripts/attacks/lash.gd")
const Constrict := preload("res://scripts/attacks/constrict.gd")
const Combo := preload("res://scripts/attacks/combo.gd")
const Fan := preload("res://scripts/attacks/fan.gd")
const Barrage := preload("res://scripts/attacks/barrage.gd")
const Snipe := preload("res://scripts/attacks/snipe.gd")
const Rings := preload("res://scripts/attacks/rings.gd")
const EyeSweep := preload("res://scripts/attacks/eye_sweep.gd")
const PurpleSnipe := preload("res://scripts/attacks/purple_snipe.gd")
const PurpleVolley := preload("res://scripts/attacks/purple_volley.gd")
const Dot := preload("res://scripts/dot_art.gd")
const Dots := preload("res://scripts/kraken_dots.gd")
const Pal := preload("res://scripts/dot_palette.gd")
const Fx := preload("res://scripts/dot_fx.gd")

# ── 구조 ───────────────────────────────────────────────
const DROP := 640.0                          # 몸을 천장에서 이만큼 내려 걸었다 (튕겨 올라가도 천장에 붙지 않게)
const CORE_POS := Vector2(0, -2520.0 + DROP)          # 외눈 = 동력 코어 중심 (외투막 한가운데)
const ARMOR_HP := 470                        # 코어 체력 (v0.96: 클리어 2:05 목표, 초당 3.6쯤) (장갑판 없이 균열로 보인다). 다 깎이면 한 발 더 맞아야 부서진다 (armored_core.gd)
const SHIELD_PASS_MIN := 0.5                 # 방어막이 온전할 때 코어까지 뚫고 들어가는 피해 비율
const SHIELD_PASS_MAX := 2.0                 # 판이 다 떨어지면 (= 깨진 코어): 판 하나에 (MAX - MIN) / 6 = 25%p씩 세진다 (v0.99: 1.0 → 2.0, 끊은 게 체감되게)
const CORE_FLOOR := 100                      # 방어막이 남은 채 코어가 여기까지 깎이면 방어막이 깨진다 (집게 없이 피해 누적으로 여는 길)
const SHIELD_R := 240.0                      # 방어막 반지름
const SHIELD_SHATTER := 1.6                  # 방어막이 깨지는 연출 시간 (페이즈 2)
const CORE_R := 46.0
const EYE_RX := 175.0                        # 눈알(코어 껍질) 반지름 (가로·세로): 완전히 둥근 기계 눈
const EYE_RY := 175.0
const EYE_LOOK := 28.0                       # 광학부가 굴러가는 최대 거리 (광선은 이만큼 떨어진 동공 중심에서 나온다)
const PANELS := 6                            # 방어막 판 수 = 싸우는 촉수 수 (판 j 는 촉수 j 의 동력선에 매달려 있다)
const PANEL_A := [PI * 0.97, PI * 0.03, PI * 1.32, PI * 1.68, PI * 0.68, PI * 0.32]   # 판 방향: 바깥 촉수 = 옆, 가운데 = 위, 안쪽 = 아래
const LEAN := -0.17                          # 외투막이 비스듬히 기운 각도 (눈알을 축으로, 그림만)
const SIPHON := Vector2(0, -2120.0 + DROP)            # 먹물 포 (외투막 아래 분사구)

# ── 촉수 ───────────────────────────────────────────────
const N := 12                                # 척추 마디 수
# 촉수 0~5 (짝수 = 왼쪽, 홀수 = 오른쪽): 뿌리는 모두 목깃 아래 (바깥 → 안쪽)
const ROOTS := [Vector2(-520, -2235.0 + DROP), Vector2(520, -2235.0 + DROP), Vector2(-330, -2185.0 + DROP), Vector2(330, -2185.0 + DROP), Vector2(-120, -2160.0 + DROP), Vector2(120, -2160.0 + DROP), Vector2(-230, -2170.0 + DROP), Vector2(230, -2170.0 + DROP)]   # 0~5 싸우는 촉수, 6·7 사냥 촉수
# 쉬는 자세: 뿌리에서 용암 가까이(IDLE_LOW)까지 길게 늘어졌다가, 남은 끝이 올라와 플레이어 쪽을 겨눈다 (코브라처럼).
# 끝의 자리: 바깥 촉수일수록 넓고 높게 (플레이어를 둘러싼다)
const IDLE_TIPS := [Vector2(-1000, -1750), Vector2(1000, -1750), Vector2(-760, -1380), Vector2(760, -1380), Vector2(-460, -1050), Vector2(460, -1050)]
const IDLE_LOW := [-650.0, -650.0, -480.0, -480.0, -330.0, -330.0]   # 늘어진 가장 낮은 곳 (y)
const AIM_K := 0.14                          # 쉬는 끝이 플레이어 쪽으로 끌리는 정도
const IDLE_SWAY := [Vector2(60, 70), Vector2(60, 70), Vector2(50, 80), Vector2(50, 80), Vector2(60, 60), Vector2(60, 60)]          # 끝이 흔들리는 폭
const HUNTER_ROOTS := [Vector2(-230, -2170.0 + DROP), Vector2(230, -2170.0 + DROP)]     # 사냥 촉수 둘 (6·7, 목깃 아래 안쪽에서)
const HUNTER_TIPS := [Vector2(-1110, -1950), Vector2(1110, -1950)]     # 용암 가까이까지 늘어졌다가 경기장 양옆 높이 치켜든다 (곤봉 끝 = 탄 발사점)
const TENTS := 8                             # 촉수 0~5 = 싸우는 촉수(끊어진다), 6·7 = 사냥 촉수(끊기지 않는다)
const W_ROOT := 124.0                        # 촉수 굵기 (뿌리 → 끝)
const W_TIP := 44.0
const PART_AT := 3                           # 구동부가 달린 척추 마디
const PART_HP := 16                          # 요격 피해(8)가 두 번 쌓이면 끊어진다. 강한 요격(동조 2배·PERFECT 리버스 드라이브)은 한 번에
const PART_R := 52.0
const ZAP_TIME := 0.4                        # 요격 피해가 촉수 뿌리에서 코어로 흐르는 전류 줄기

# ── 공격 고르기 ────────────────────────────────────────
const GAP := Vector2(0.28, 0.50)              # 3스테이지 근접 뒤 쉬는 시간 (중반 난이도 커브)
const GAP_CORE := Vector2(0.18, 0.34)
const GAP_FIRE := Vector2(0.18, 0.34)        # 탄막 뒤 (멍때릴 틈을 주지 않는다)
const RANGED_KINDS := ["ink", "fan", "tips", "ring"]
const ROTATION := 2                          # 탄막 → 근접 을 되풀이한다 (근접 차례에 쓸 촉수가 없으면 다음 차례로 미룬다)
const CLEAR_WAIT := 1.2                      # 그래도 이 시간이 지나면 시작한다 (눈알 광선 뒤 11초 공백 해소)
const CROWD_R := 1300.0                      # 플레이어 둘레 이 안에
const CROWD_CAP := 42                        # 적 탄이 이보다 많으면 다음 공격을 미룬다 (확장 전장 기준)
const SPECIAL_EVERY := 4                    # 눈알 쓸기(패리 불가)는 공격 이만큼마다 (드물게)
const COMBO_HITS := 3                        # 연타 타수
const SWEEPERS := [6, 7]                     # 휩쓸기는 사냥 촉수 둘이 맡는다, 항상 바깥 → 안쪽으로 (방향을 가늠하기 쉽게)
const SNIPER_PAIRS := [[0, 1], [6, 7]]       # 저격 발사점: 치켜든 두 촉수, 못 쓰면 사냥 촉수
const SNIPE_LEAD := Snipe.TRACK + Snipe.CONTACT_AT   # 저격을 시작하고 탄이 닿기까지
const CROWD_WAIT := 0.8                      # 탄이 많아도 이만큼만 기다린다 (탄막 차례였으면 근접으로 바꾼다)
const EYE_SHOT_AT := 1.5                     # 눈알 쓸기: 광선이 이만큼 돈 뒤부터 저격이 끼어들 수 있다

# ── 색 ─────────────────────────────────────────────────

var spines: Array[PackedVector2Array] = []
var busy: Array = [null, null, null, null, null, null, null, null]   # 촉수를 붙잡은 공격 모듈
var grown: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]   # 1 = 붙어 있음, 0 = 끊겨 뿌리만 (다시 자라지 않는다)
var hit_dir := Vector2.ZERO                  # 마지막으로 요격당한 방향 (부서진 촉수가 그쪽으로 날아간다)
var hit_dir_t := -99.0
var siphon_glow := 0.0
var debris: Array[Dictionary] = []           # 떨어져 나간 촉수 조각
var last := ""
var want := ""                               # 탄이 걷히길 기다리는 근접 패턴
var want_t := 0.0
var eye_charge := 0.0                         # 코어 단계: 눈알이 패리 불가 동심원을 모으는 정도 (보라)
var emit_glow: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   # 발사점 발광 (0~5 촉수 끝, 6·7 배경 다리)
var _ppos := Vector2(0, -400)
var since_special := 0
var p2_debut := false                        # 코어 페이즈 첫 패턴: 외눈 3박자 저격 보라 광선 보장 (캠페인 최초 등장)
var p2_purple_bag: Array[String] = []        # 코어 페이즈 보라 셔플 백 (저격 광선 · 촉수 유도탄 · 눈알 쓸기)
var last_was_purple := false                 # 보라 패턴 2연속 방지
var shot_due := false                        # 이번 탄막·눈알 쓸기의 저격(금색 한 발)을 아직 안 쐈다
var crowd_t := 0.0                           # 탄이 걷히길 기다린 시간
var last_fire := ""
var last_melee := ""
var snipe_turn := 0                          # 저격 발사점을 번갈아
var zaps: Array[Dictionary] = []             # 코어로 흐르는 전류 줄기 {from, t}
var shield_flash := 0.0                      # 방어막에 무언가 부딪힘 (번쩍)
var shield_hit_n := Vector2.UP               # 부딪힌 쪽
var cracks: Array[PackedVector2Array] = []   # 코어 균열선 (피해가 쌓일수록 앞에서부터 더 많이 그린다)
var panel_gone: Array[bool] = [false, false, false, false, false, false]   # 떨어져 나간 방어막 판
var pierce := 0.0                            # 방금 방어막을 뚫은 일격 연출 (1 → 0)
var pierce_k := 0.0                          # 그 일격이 뚫고 들어간 비율 (얼마나 깊이 들어갔나)
var pierce_n := Vector2.DOWN
var rot_k := 0                               # 탄막·근접 순서
var first_melee := true                      # 첫 근접은 연속 내려치기 (연속 요격 튜토리얼이 이때 뜬다)
var eye_look := Vector2.ZERO                 # 광선을 쏘는 동안 광학부가 바라보는 곳 (eye_look_t 가 최근일 때만)
var eye_look_t := -99.0
var gaze := Vector2.ZERO                     # 홍채가 밀린 자리 (도트 칸, 그림만): 플레이어를 조금 늦게 따라간다


func _init() -> void:
	open_time = SHIELD_SHATTER
	attack_gap = GAP
	core_assist_r = 170.0


func _ready() -> void:
	var outline := []
	for k in 20:
		var a := k * TAU / 20.0
		outline.append(Vector2(cos(a) * EYE_RX, sin(a) * EYE_RY))
	core = ArmoredCore.new(self, CORE_POS, outline, ARMOR_HP, Rect2(), 0, 37)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for k in 10:                                         # 균열: 동공 가장자리에서 바깥으로 갈라지는 번개 모양
		var a := k * TAU / 10.0 + rng.randf_range(-0.25, 0.25)
		var p := Vector2.from_angle(a) * CORE_R * 0.8
		var line := PackedVector2Array([p])
		var d := Vector2.from_angle(a)
		for s in 4:
			d = d.rotated(rng.randf_range(-0.6, 0.6))
			p += d * rng.randf_range(24.0, 38.0)
			p = Vector2(clampf(p.x, -EYE_RX * 0.9, EYE_RX * 0.9), clampf(p.y, -EYE_RY * 0.88, EYE_RY * 0.88))
			line.append(p)
		cracks.append(line)
	reset()


func reset() -> void:
	spines.clear()
	for i in TENTS:
		spines.append(PackedVector2Array())
		busy[i] = null
		grown[i] = 1.0
	super()
	first_melee = true
	for i in TENTS:
		spines[i] = _idle_spine(i)
	hit_dir_t = -99.0
	siphon_glow = 0.0
	debris.clear()
	last = ""
	want = ""
	for k in 8:
		emit_glow[k] = 0.0
	since_special = 0
	p2_debut = false
	p2_purple_bag.clear()
	last_was_purple = false
	shot_due = false
	crowd_t = 0.0
	last_fire = ""
	last_melee = ""
	snipe_turn = 0
	zaps.clear()
	shield_flash = 0.0
	for j in PANELS:
		panel_gone[j] = false
	pierce = 0.0
	rot_k = 0


# ── 방어막 · 외눈 코어 ─────────────────────────────────
## 표적은 코어 하나. 페이즈 1은 방어막 원({kind:"shield"}), 그 뒤는 눈알 껍질(core.hit). 촉수에는 표적이 없다
func strike_hit(p: Vector2, r: float) -> Dictionary:
	if dead:
		return {}
	if phase == 1:
		var d := p - CORE_POS
		if d.length() < r + SHIELD_R:
			return {"kind": "shield", "n": d.normalized() if d.length() > 0.1 else Vector2.DOWN}
		return {}
	return core.hit(p, r)


func assist_targets(from := Vector2.ZERO) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if dead:
		return out
	out.append({"pos": CORE_POS, "r": SHIELD_R if phase == 1 else core_assist_r})
	for a in active_attacks():
		a.assist_targets(from, out)
	return out


func target_pos(_from: Vector2) -> Vector2:
	return CORE_POS


## 방어막을 뚫은 피해 (리버스 드라이브·반사탄·완전 동조 차지). 돌진·차지 강습은 main.gd 가 먼저 막는다
func damage(hit: Dictionary, dmg: int) -> bool:
	if hit["kind"] == "shield":
		shield_flash = 1.0
		shield_hit_n = hit["n"]
		if dmg >= FLINCH_DMG:
			flinch()
		_feed_core(dmg)
		return false
	if phase == 3 and dmg > 0:                       # 방어막이 깨진 코어: 가장 약하다 (판이 줄 때마다 세지던 흐름이 끊기지 않게)
		dmg = int(round(dmg * SHIELD_PASS_MAX))
	return super(hit, dmg)


## 방어막이 남은 비율 (1 = 판 여섯 장 그대로)
func shield_frac() -> float:
	var left := 0
	for j in PANELS:
		if not panel_gone[j]:
			left += 1
	return float(left) / PANELS


## 지금 방어막을 뚫고 코어까지 들어가는 피해 비율: 판이 떨어져 나갈수록 커진다
func shield_pass() -> float:
	return lerpf(SHIELD_PASS_MAX, SHIELD_PASS_MIN, shield_frac())


## 방어막 너머 코어에 피해를 준다 (페이즈 1): 뚫는 비율만큼 코어에만 (방어막은 그대로).
## 코어가 CORE_FLOOR 까지 깎이면 방어막이 깨진다. 페이즈 3이면 그대로 코어에
func _feed_core(dmg: int) -> void:
	if phase != 1:
		core.damage(int(round(dmg * SHIELD_PASS_MAX)) if phase == 3 else dmg)
		return
	var k := shield_pass()
	pierce = 1.0
	pierce_k = k
	pierce_n = shield_hit_n
	var d := mini(maxi(1, int(round(dmg * k))), core.armor_hp - CORE_FLOOR)
	if d > 0:
		core.damage(d)
	else:
		core.flash = 1.0
	if core.armor_hp <= CORE_FLOOR:
		_shatter()






func panel_angle(j: int) -> float:
	return PANEL_A[j]


## 촉수 i 가 끊겼다: 그 동력선에 매달린 판이 꺼지며 떨어져 나간다 (페이즈 1, 처음 한 번만). 다 떨어지면 방어막이 깨진다
func _drop_panel(i: int) -> void:
	if phase != 1 or panel_gone[i]:
		return
	panel_gone[i] = true
	shield_flash = 1.0
	shield_hit_n = Vector2.from_angle(panel_angle(i))
	var pa := panel_angle(i)
	for k in 5:
		_spawn_shard(CORE_POS + Vector2.from_angle(pa + randf_range(-0.35, 0.35)) * SHIELD_R, randf_range(16.0, 28.0), Vector2.from_angle(pa) * randf_range(500.0, 800.0) + Vector2(0, -250))
	emit(Ev.CORE_STAGE, CORE_POS + Vector2.from_angle(pa) * SHIELD_R, {"stage": PANELS - int(round(shield_frac() * PANELS)), "fell": 1})
	if shield_frac() <= 0.0:
		_shatter()


## 방어막이 산산조각 난다 → 페이즈 2(연출) → 3(코어 노출)
func _shatter() -> void:
	phase = 2
	open_t = 0.0
	atk = null
	lingering.clear()
	want = ""
	next_t = open_time + 1.0
	emit(Ev.CORE_OPEN, core.center)
	shield_flash = 1.0
	for k in 14:
		var a := k * TAU / 14.0 + randf_range(-0.1, 0.1)
		var at := CORE_POS + Vector2.from_angle(a) * SHIELD_R
		_spawn_shard(at, randf_range(18.0, 30.0), Vector2.from_angle(a) * randf_range(500.0, 900.0) + Vector2(0, -300))


## 촉수 요격 (main.gd _clash, 방어막 단계): 촉수에 상처가 쌓이고(PART_HP) 다 차면 끊어진다. 요격 피해는 방어막 너머 코어에도 (전류 줄기).
## 사냥 촉수(6·7)는 끊기지 않고 코어에 피해만
func damage_part(i: int, dmg: int) -> bool:
	if not part_alive(i):
		return false
	zaps.append({"from": i, "t": 0.0})
	_feed_core(dmg)
	if i >= PANELS:
		return false
	return _wound(i, dmg)


## 코어 단계: 촉수를 요격 → 상처가 쌓이고 코어에 바로 피해. 부서지면 true (승리)
func intercept_core(i: int, dmg: int) -> bool:
	if i < PANELS and part_alive(i):
		_wound(i, dmg)
	zaps.append({"from": i, "t": 0.0})
	return damage_core(dmg)


## 사냥 촉수는 늘 살아 있다 (요격 판정이 "part" 로 들어오게)
func part_alive(i: int) -> bool:
	if i >= PANELS:
		return not dead
	return super(i)


## 촉수에 상처: 다 차면 끊어 true. 아니면 금이 가고 불꽃이 튄다.
## 한 패턴(그 촉수를 붙잡은 공격, 연타면 연타 전체)에서 끊기는 촉수는 하나까지 — 이미 하나 끊겼으면 상처만 (1 남김).
## 연타의 모든 타를 요격했다면 마지막 타의 촉수는 상처와 상관없이 끊긴다
func _wound(i: int, dmg: int) -> bool:
	var pos := part_pos(i)
	var mod = busy[i]
	var grp = null
	if mod != null:
		var combo_ref: WeakRef = mod.get("combo_ref")
		grp = combo_ref.get_ref() if combo_ref != null else null
		if grp == null:
			grp = mod
		elif not grp.hit_mods.has(mod):
			grp.hit_mods.append(mod)
	var kids = grp.get("kids") if grp != null else null
	var all_hit: bool = kids != null and kids.size() >= 2 and grp.hit_mods.size() >= kids.size() and mod == kids[kids.size() - 1]
	part_flash[i] = 1.0
	if grp != null and grp.cut_done:
		part_hp[i] = maxi(1, part_hp[i] - dmg)
	else:
		part_hp[i] -= dmg
		if all_hit:
			part_hp[i] = 0
	if part_hp[i] > 0:
		part_stage[i] = 2
		emit(Ev.PART_STAGE, pos)
		return false
	if grp != null:
		grp.cut_done = true
	_cut(i)
	emit(Ev.PART_BREAK, pos)
	return true


## 촉수를 끊는다: 조각이 날아가고, 그 촉수의 방어막 판이 떨어지고, 그 촉수를 쓰던 공격은 끊긴다 (다시 자라지 않는다)
func _cut(i: int) -> void:
	part_flash[i] = 1.0
	_on_part_broken(i)
	_drop_panel(i)
	part_hp[i] = 0
	if atk != null and atk.part == i:
		finish_attack()


# ── 외부 시스템 ────────────────────────────────────────
func part_count() -> int:
	return 6


func part_max_hp(_i: int) -> int:
	return PART_HP


func part_radius(_i: int) -> float:
	return PART_R


func part_pos(i: int) -> Vector2:
	if spines.size() <= i or spines[i].is_empty():
		return ROOTS[i]
	return spines[i][PART_AT]


## 구동부가 부서지면 촉수가 뿌리째 떨어져 나가 세 토막으로 빠르게 멀리 날아간다 (방금 요격당했다면 부딪힌 방향으로).
## 그 촉수를 쓰던 공격(보조 공격 포함)은 끊긴다
func _on_part_broken(i: int) -> void:
	var sp := spines[i]
	var dir := hit_dir if t - hit_dir_t < 0.6 else Vector2(signf(ROOTS[i].x), -0.7).normalized()   # 요격이 아니면 바깥 위로
	for c in 3:
		var a := c * 4
		var b := mini(a + 4, N - 1)
		var cen := (sp[a] + sp[b]) * 0.5
		var pts := PackedVector2Array()
		var ws := PackedFloat32Array()
		for q in range(a, b + 1):
			pts.append(sp[q] - cen)
			ws.append(width_at(q))
		var v := dir.rotated(randf_range(-0.45, 0.45)) * randf_range(1000.0, 1300.0) * (1.0 + 0.3 * c) + Vector2(0, -520.0)
		debris.append({"pos": cen, "pts": pts, "ws": ws, "vel": v, "rot": 0.0, "rotv": randf_range(6.0, 11.0) * (1.0 if randf() < 0.5 else -1.0), "splash": false, "link": a, "side": "r" if i % 2 else "l"})
	grown[i] = 0.0
	spines[i] = _idle_spine(i)
	for m in lingering.duplicate():
		if m.has_method("uses") and m.uses(i):
			lingering.erase(m)
	if atk != null and atk.has_method("uses") and atk.uses(i) and atk.part != i:
		finish_attack()


func _part_highlight(i: int) -> bool:
	var m = busy[i]
	return m != null and m.has_method("is_staggered") and m.is_staggered(i)


## 이 촉수로 지금 공격할 수 있는가
func tent_ready(i: int) -> bool:
	return busy[i] == null and phase != 2 and part_alive(i) and grown[i] >= 1.0


## 공격할 수 있는 싸우는 촉수 (0~5)
func fighters_ready() -> Array[int]:
	var out: Array[int] = []
	for i in PANELS:
		if tent_ready(i):
			out.append(i)
	return out


## 코어가 상할수록 예고가 짧아진다 (공격 모듈이 곱한다). 촉수를 끊는 건 손해가 아니다
func tempo() -> float:
	return 1.0 - 0.22 * core.frac()


## 패턴 속도: 코어가 상할수록 탄막 패턴도 빨라진다 (촉수 근접은 tempo() 가 따로 당긴다, v0.124)
func pattern_scale() -> float:
	return super() * (1.0 + 0.12 * core.frac())


## 탄 속도: 코어가 상할수록 빨라진다 (촉수 수와는 무관) × 스테이지 난이도
func bolt_mult() -> float:
	return (1.0 + 0.3 * core.frac()) * (1.0 + LEVEL_SPEEDUP * level)


# ── 척추 ───────────────────────────────────────────────
func width_at(k: float) -> float:
	return lerpf(W_ROOT, W_TIP, k / (N - 1))


## 판정 선분들 [[a, b, 반폭]] (k0 번째 마디부터 끝까지). half >= 0 이면 반폭을 그 값으로 고정
func tent_segs(i: int, k0: int, half := -1.0) -> Array:
	var sp := spines[i]
	var out := []
	for k in range(k0, N - 1):
		out.append([sp[k], sp[k + 1], half if half >= 0.0 else (width_at(k) + width_at(k + 1)) * 0.25])
	return out


static func _bezier_spine(root: Vector2, tip: Vector2, bend: float, n: int) -> PackedVector2Array:
	var d := tip - root
	var perp := d.orthogonal().normalized()
	var c1 := root + d * 0.33 + perp * bend
	var c2 := root + d * 0.66 - perp * bend * 0.8
	var sp := PackedVector2Array()
	for q in n:
		sp.append(root.bezier_interpolate(c1, c2, tip, float(q) / (n - 1)))
	return sp


## 쉬는 자세: 뿌리에서 용암 가까이까지 길게 늘어졌다가(J 자) 끝이 올라와 플레이어 쪽을 겨눈다. 끝은 천천히 흔들리고 플레이어를 따라 조금 끌린다.
## 바깥 촉수(0·1)는 가끔 움찔하며 뒤로 젖혔다 튕기듯 돌아온다 (위협). 자란 정도(grown)만큼만 뿌리에서 뻗는다 (떨어져 나간 촉수는 뿌리에 모인다)
func _idle_spine(i: int) -> PackedVector2Array:
	if i >= PANELS:
		var k := i - PANELS
		return _hunter_spine(k, HUNTER_TIPS[k] + Vector2(sin(t * 0.4 + k) * 40.0, sin(t * 0.6 + k) * 70.0))
	var root: Vector2 = ROOTS[i]
	var ph := t + i * 1.7
	var sw: Vector2 = IDLE_SWAY[i]
	var slot: Vector2 = IDLE_TIPS[i]
	var tip: Vector2 = slot + Vector2(sin(ph * 0.9) * sw.x, cos(ph * 0.7) * sw.y)
	tip += Vector2(clampf((_ppos.x - slot.x) * AIM_K, -160.0, 160.0), clampf((_ppos.y - slot.y) * AIM_K, -140.0, 140.0))
	if i < 2:                                            # 위협: 주기적으로 뒤로 젖혔다가 앞으로 튕기듯 돌아온다
		var cyc := fmod(ph * 0.35, 1.0)
		var rear := smoothstep(0.0, 0.25, cyc) * (1.0 - smoothstep(0.25, 0.4, cyc))
		tip += Vector2(signf(root.x) * 110.0, -90.0) * rear
	var low: float = IDLE_LOW[i] + sin(ph * 0.6) * 40.0
	var aim := (_ppos - tip).normalized() if _ppos.distance_to(tip) > 1.0 else Vector2.UP
	aim.y = minf(aim.y, 0.35)                                   # 끝마디가 플레이어를 겨눈다 (아래로 너무 꺾이지 않게)
	var c1 := Vector2(root.x + (slot.x - root.x) * 0.3, low + 160.0) + Vector2(sin(ph * 0.9 - 1.2), 0.0) * sw.x * 0.6
	var c2 := tip - aim.normalized() * 520.0 + Vector2(0, 260.0) + Vector2(sin(ph * 0.9 - 0.6), 0.0) * sw.x * 0.8
	var sp := PackedVector2Array()
	for q in N:
		sp.append(root.bezier_interpolate(c1, c2, tip, float(q) / (N - 1)))
	var g := grown[i]
	if g < 1.0:
		var e := g * g * (3.0 - 2.0 * g)
		for q in N:
			sp[q] = root + (sp[q] - root) * e
	return sp


## 사냥 촉수: 목깃 아래에서 용암 가까이까지 늘어졌다가 경기장 양옆으로 높이 치켜든다 (천천히 흔들린다)
func _hunter_spine(k: int, tip: Vector2) -> PackedVector2Array:
	var root: Vector2 = HUNTER_ROOTS[k]
	var low := -180.0 + sin(t * 0.45 + k * 2.0) * 50.0
	var c1 := Vector2(root.x * 1.6, low + 80.0)
	var c2 := Vector2(tip.x * 0.95, low)
	var sp := PackedVector2Array()
	for q in N:
		sp.append(root.bezier_interpolate(c1, c2, tip, float(q) / (N - 1)))
	return sp


# ── 진행 ───────────────────────────────────────────────
## 매 프레임: 쉬는 촉수는 제자리 자세로 천천히 돌아간다 (끝난 공격이 붙잡던 촉수도 여기서 놓인다)
func _step_effects(dt: float) -> void:
	var live := active_attacks()
	for i in TENTS:
		if busy[i] != null and not live.has(busy[i]):
			busy[i] = null
		if busy[i] == null:
			var to := _idle_spine(i)
			if grown[i] < 1.0:                      # 떨어져 나감: 뿌리만
				spines[i] = to
				continue
			var sp := spines[i]
			for q in N:
				sp[q] = sp[q].lerp(to[q], 1.0 - exp(-lerpf(9.0, 5.0, float(q) / (N - 1)) * dt))   # 뿌리가 먼저 돌아가고 끝이 따라온다
			spines[i] = sp
	gaze = gaze.lerp(_gaze_target(), 1.0 - exp(-(24.0 if t - eye_look_t < 0.1 else 7.0) * dt))
	_step_debris(dt)


func step(dt: float, ppos: Vector2) -> void:
	_ppos = ppos
	super(dt, ppos)


func _on_attack_finished() -> void:
	if RANGED_KINDS.has(last):
		attack_gap = GAP_FIRE
	else:
		attack_gap = GAP_CORE if phase == 3 else GAP


func _step_phase(dt: float) -> void:
	for k in 8:
		emit_glow[k] = move_toward(emit_glow[k], 0.0, dt * 2.5)
	eye_charge = move_toward(eye_charge, 0.0, dt * 1.5)
	shield_flash = maxf(0.0, shield_flash - dt * 3.0)
	for z in zaps.duplicate():
		z["t"] = float(z["t"]) + dt
		if z["t"] >= ZAP_TIME:
			zaps.erase(z)
	siphon_glow = move_toward(siphon_glow, 0.0, dt * 2.0)
	if shot_due and atk != null and atk.kind == "eye_beam" and atk.phase == "fire" and atk.t >= EYE_SHOT_AT and atk.t < atk.active - SNIPE_LEAD - Snipe.AFTER:
		_golden_shot(_ppos)
	pierce = maxf(0.0, pierce - dt * 2.5)


## 탄을 쏠 수 있는 발사점 [[번호, 위치], ...]: 분사구(-1) · 놀고 있는 촉수 끝(0~5) · 사냥 촉수 곤봉(6·7)
func emitters() -> Array:
	var out := [[-1, SIPHON]]
	for i in TENTS:
		if tent_ready(i) and not spines[i].is_empty():
			out.append([i, spines[i][N - 1]])
	return out


## 발사점 위치 (지금 쓸 수 없으면 Vector2.INF)
func emitter_pos(id: int) -> Vector2:
	if id < 0:
		return SIPHON
	if tent_ready(id) and not spines[id].is_empty():
		return spines[id][N - 1]
	return Vector2.INF


func emit_glow_set(id: int, v: float) -> void:
	if id == -4:
		eye_charge = v
	elif id < 0:
		siphon_glow = v
	else:
		emit_glow[id] = v


func _choose(ppos: Vector2) -> void:
	var hard := phase == 3
	var ready := fighters_ready()
	if hard and not p2_debut:                                 # 코어 페이즈 진입 첫 패턴: 외눈 3박자 저격 보라 광선 1발 확정
		if is_lingering("snipe"):                             # 금탄 저격과 보라 저격 동시 겹침 방지
			next_t = 0.2
			return
		p2_debut = true
		want = ""
		since_special = 0
		rot_k += 1
		_start("purple_snipe", ready, ppos, true)
		return
	if want != "":                                           # 근접 패턴이 탄이 걷히길 기다리는 중
		want_t += 0.2
		if is_lingering("snipe") or (not _shots_clear(ppos) and want_t < CLEAR_WAIT):
			if want_t < CLEAR_WAIT:
				_golden_shot(ppos)
			next_t = 0.2
			return
		var w := want
		want = ""
		if w == "eye_beam" or _melee_ok(w, ready):
			_start(w, ready, ppos, hard)
			return
	var melee_turn := rot_k % ROTATION == ROTATION - 1
	var crowded := shots_near(ppos, CROWD_R) > CROWD_CAP
	if crowded and crowd_t < CROWD_WAIT:                      # 앞 탄막이 아직 화면에 많으면 잠깐 미룬다 (쉴 공간). 그사이 저격 한 발이 묻는다
		crowd_t += 0.2
		_golden_shot(ppos)
		next_t = 0.2
		return
	var melee := "" if crowded and not melee_turn and is_lingering("snipe") else _pick_melee(ready, ppos)
	if crowded and not melee_turn and melee == "":            # 탄막 차례인데 탄이 안 걷히고 쓸 근접도 없다: 더 기다린다
		next_t = 0.2
		return
	crowd_t = 0.0
	since_special += 1
	var kind := ""
	var spec_every := 2 if hard else SPECIAL_EVERY
	if crowded and not melee_turn:                            # 탄막을 더 얹지 않고 근접으로 바꾼다 (차례는 그대로: 다음이 다시 근접 차례가 되지 않게)
		kind = melee
	elif not melee_turn and not last_was_purple and not is_lingering("snipe") and since_special >= spec_every and (since_special >= spec_every + 2 or randf() < 0.55):    # 보라 패턴: 1P 눈알 쓸기, 코어 페이즈는 셔플 백(보라 2연속·저격 동시 겹침 금지)
		since_special = 0
		rot_k += 1
		kind = _draw_p2_purple() if hard else "eye_beam"
	elif melee_turn and melee != "":
		rot_k += 1
		kind = melee
	else:
		if not melee_turn:                                    # 근접 차례인데 쓸 촉수가 없으면 다음에도 근접 차례
			rot_k += 1
		kind = _pick_fire(ppos)
	var is_purple := kind == "eye" or kind == "eye_beam" or kind == "purple_snipe" or kind == "purple_tent"
	if not RANGED_KINDS.has(kind) and not is_purple and not _shots_clear(ppos):   # 근접·그물: 날아오는 탄이 걷힐 때까지 기다린다 (요격하려면 멈춰야 하므로)
		want = kind
		want_t = 0.0
		next_t = 0.2
		return
	_start(kind, ready, ppos, hard)


func _draw_p2_purple() -> String:
	if p2_purple_bag.is_empty():
		p2_purple_bag = ["purple_snipe", "purple_tent", "eye_beam"]
		p2_purple_bag.shuffle()
	return p2_purple_bag.pop_back()


func _purple_tent_origins(_wave: int, _ppos: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for id: int in [0, 1, 6, 7, 2, 3]:
		var p := emitter_pos(id)
		if p != Vector2.INF:
			out.append(p)
			if out.size() >= 4:
				break
	if out.is_empty():
		out.append(CORE_POS + Vector2(-260.0, 120.0))
		out.append(CORE_POS + Vector2(260.0, 120.0))
	return out


## 탄막 하나: 자리(_zone_w) × 상황. 직전 탄막은 피한다
func _pick_fire(ppos: Vector2) -> String:
	return pick_move({
		"ink": {"w": _zone_w("ink", ppos), "sit": {"hurt": 1.3}},
		"tips": {"w": _zone_w("tips", ppos), "sit": {"camp": 1.5, "hurt": 0.6}},
		"ring": {"w": _zone_w("ring", ppos)},
	}, ppos, last_fire)


## 근접 하나 (쓸 촉수가 없으면 ""). 시그니처는 연속 내려치기·조이기: 동조가 차 있거나 딜이 막혔으면 연속 요격 기회를, 한자리에 머물면 쫓거나 감는 쪽을 자주
func _pick_melee(ready: Array[int], ppos: Vector2) -> String:
	if first_melee and _melee_ok("pound", ready):             # 첫 근접은 연속 내려치기 (연속 요격을 처음 배우는 장면)
		return "pound"
	return pick_move({
		"pound": {"ok": _melee_ok("pound", ready), "w": 2.0 * _zone_w("pound", ppos), "sit": {"sync": 2.0, "dry": 1.5, "hurt": 0.6}},
		"chase": {"ok": _melee_ok("chase", ready), "w": _zone_w("chase", ppos), "sit": {"camp": 2.0}},
		"sweep": {"ok": _melee_ok("sweep", ready), "w": _zone_w("sweep", ppos), "sit": {"hurt": 1.3}},
		"constrict": {"ok": _melee_ok("constrict", ready), "w": 2.0 * _zone_w("constrict", ppos), "sit": {"camp": 1.5, "hurt": 0.5}},
	}, ppos, last_melee)


## 다음 질문까지 빈 시간에 금색 저격 한 발 (탄막·눈알 쓸기마다 하나). 광선·고리가 닿는 순간과 겹치면 미룬다
func _golden_shot(ppos: Vector2) -> void:
	if shot_due and not is_lingering("snipe") and answer_clear(SNIPE_LEAD, ppos):
		shot_due = false
		_start_sniper(ppos)


## 이 근접 패턴을 지금 쓸 수 있는가
func _melee_ok(m: String, ready: Array[int]) -> bool:
	match m:
		"sweep":
			return tent_ready(SWEEPERS[0]) or tent_ready(SWEEPERS[1])
		"pound", "chase":
			return not ready.is_empty()
		"constrict":
			return ready.size() >= 2 and (phase == 3 or core.frac() > 0.15)
	return ready.size() >= 2


## 플레이어 가까이(CLEAR_R) 날아오는 적 탄이 없고, 저격도 끝났는가
func _shots_clear(ppos: Vector2) -> bool:
	return shots_clear(ppos) and not is_lingering("snipe")


## 구역 가중치: 플레이어가 그 패턴이 덮는 곳에 있으면 자주, 아니면 드물게 (y 아래 = +)
func _zone_w(kind: String, p: Vector2) -> float:
	var below_body := p.y > SIPHON.y - 100.0
	var low := p.y > ROOTS[4].y + 150.0                      # 늘어진 촉수 뿌리보다 아래 = 하단
	match kind:
		"ink":
			return 1.0 if below_body else 0.15
		"tips":
			return 1.0 if absf(p.x) < 750.0 and p.y > -1900.0 else 0.4
		"sweep":
			return 1.4 if low else 0.05
		"ring":
			return 0.8
		"eye":
			return 0.5
	return 1.0


func _start(kind: String, ready: Array[int], ppos: Vector2, hard: bool) -> void:
	var fires := RANGED_KINDS.has(kind)
	last_was_purple = kind == "eye_beam" or kind == "purple_snipe" or kind == "purple_tent" or kind == "eye"
	pick_note = "barrage" if fires else ("eye" if last_was_purple else "melee")
	shot_due = fires or kind == "eye_beam"
	if fires:
		last_fire = kind
	elif pick_note == "melee":
		last_melee = kind
	match kind:
		"eye_beam":                                          # 패리 불가: 외눈 광선이 한 바퀴 돌며 동심원 하나
			_pick("eye_beam", EyeSweep.new(CORE_POS))
		"purple_snipe":                                      # 코어 페이즈 시그니처: 외눈 3박자 저격 보라 광선 1발
			_pick("purple_snipe", PurpleSnipe.new(func(_i: int) -> Vector2: return CORE_POS, 1, func(_i: int, v: float) -> void: eye_charge = maxf(eye_charge, v)))
		"purple_tent":                                       # 코어 페이즈 촉수 끝 보라 유도탄 산개 (2파)
			_pick("purple_tent", PurpleVolley.new(_purple_tent_origins, 2, 340.0, 1, 0.45))
		"pound":
			first_melee = false
			_pick("pound", _pound(ready, ppos))
		"chase":
			_grab_start("chase", Chase.new(_nearest(ready, ppos.x)))
		"sweep":                                             # 사냥 촉수 둘이 함께 바깥에서 안으로 하단을 쓴다 (고정)
			var sw: Array[int] = []
			for i in SWEEPERS:
				if tent_ready(i):
					sw.append(i)
			if sw.size() == 2:
				_pick("sweep", Combo.new("sweep", [func(): return Lash.new(sw[0], true), func(): return Lash.new(sw[1], true)], 0.0, true))
			else:
				_grab_start("sweep", Lash.new(sw[0], true))
		"eye":                                               # 눈알이 보라 고리를 모았다가 동심원 셋을 내보낸다
			var r = Rings.new(CORE_POS)
			r.count = 3
			r.wind = 1.5
			_pick("eye", r)
		"constrict":
			var lr := _outer_pair(ready)
			_grab_start("constrict", Constrict.new(lr[0], lr[1]))
		_:                                                   # 고정 탄막. 다 쏘고 탄이 걷히는 동안 그 사이로 저격 한 발 (_golden_shot)
			_pick(kind, _fire(kind, ppos, hard))


## 저격 (유일하게 겨누는 사격, snipe.gd): 치켜든 두 촉수가 번갈아 한 발
func _start_sniper(ppos: Vector2) -> void:
	var muzzles := sniper_muzzles()
	var shot := Snipe.new(muzzles[snipe_turn % muzzles.size()])
	snipe_turn += 1
	start_side(shot)
	shot.start(ppos)


## 지금 저격할 수 있는 발사점: 치켜든 두 촉수 → 사냥 촉수 → 분사구
func sniper_muzzles() -> Array[int]:
	var out: Array[int] = []
	for pair in SNIPER_PAIRS:
		for id in pair:
			if emitter_pos(id) != Vector2.INF:
				out.append(id)
		if not out.is_empty():
			return out
	out.append(-1)
	return out


## 크라켄은 부술 수 있는 시스템이 없다: 저격은 끊을 수 없고 패리나 돌진 무적으로만 받는다
func hits_sniper(_hit: Dictionary, _part: int) -> bool:
	return false


## 몸 전체가 물에 뜬 듯 천천히 떠다닌다. 부위끼리는 도트 칸을 맞춘 채 자리만 매끄럽게 옮겨, 느린 움직임이 끊겨 보이지 않는다
func sway() -> Vector2:
	return Vector2(9.0 * sin(t * 0.8), 14.0 * sin(t * 1.65))


func _hit_tilt_gain() -> float:
	return 1.0


## 쓰던 발사점이 그대로면 그 번호, 못 쓰게 됐으면 이어받을 번호 (snipe.gd)
func sniper_muzzle(id: int) -> int:
	return id if emitter_pos(id) != Vector2.INF else sniper_muzzles()[0]


func cannon_origin(id: int) -> Vector2:
	return emitter_pos(id)


## 탄막 모듈
func _fire(kind: String, ppos: Vector2, hard: bool):
	match kind:
		"ink":                                               # 고정 방향(플레이어 쪽 선택지)으로 부채, 부채마다 반 칸 어긋난다
			var f = Fan.new(-1, SIPHON, SIPHON + Vector2(0, 1000), hard)
			f.fixed = true
			f.aim = nearest_dir(SIPHON, ppos, DIRS_DOWN)
			return f
	return Barrage.new(kind, emitters(), ppos, hard)


## 연속 내려치기 (관측자 때의 행진·소용돌이·단발 내려치기를 하나로): 서로 다른 촉수가 처음부터 함께 올라와 차례로 내려친다.
## 첫 타는 플레이어를 따라가 겨누고, 다음 타들은 그 첫 타 자리 위에 겹겹이 들려 있다가 같은 자리에 차례로 떨어진다. 다음에 칠 타만 예고가 보인다.
## 촉수가 하나뿐이면 단발 (플레이어를 따라감)
func _pound(ready: Array[int], ppos: Vector2) -> Combo:
	var ls: Array[int] = []
	var rs: Array[int] = []
	for i in ready:
		(ls if ROOTS[i].x < 0.0 else rs).append(i)
	var order: Array[int] = []
	var side := 0 if ppos.x >= 0.0 else 1                    # 플레이어 반대쪽 촉수부터
	while order.size() < COMBO_HITS and not (ls.is_empty() and rs.is_empty()):
		var src := ls if side == 0 else rs
		if src.is_empty():
			src = rs if side == 0 else ls
		order.append(src.pop_front())
		side = 1 - side
	var makers := []
	var first := []
	for k in order.size():
		var i: int = order[k]
		if k == 0:
			makers.append(func():
				var h = Hammer.new(i, true)
				first.append(h)
				return h)
		else:
			makers.append(func():
				var h = Hammer.new(i, true)
				h.follow = first[0] if not first.is_empty() else null
				h.stack = k
				return h)
	return Combo.new("pound", makers, 0.1)


func _pick(kind: String, a) -> void:
	last = kind
	start_attack(a)


func _grab_start(kind: String, a) -> void:
	_pick(kind, a)
	a.claim()


## 가장 왼쪽 촉수(왼쪽 몫)와 가장 오른쪽 촉수(오른쪽 몫)
static func _outer_pair(ts: Array[int]) -> Array[int]:
	var l := ts[0]
	var r := ts[ts.size() - 1]
	for i in ts:
		if ROOTS[i].x < ROOTS[l].x:
			l = i
		if ROOTS[i].x > ROOTS[r].x:
			r = i
	return [l, r]


## 플레이어 x 에 가장 가까운 촉수 (쉬는 자세의 끝 기준)
static func _nearest(ts: Array[int], x: float) -> int:
	var best := ts[0]
	for i in ts:
		if absf(IDLE_TIPS[i].x - x) < absf(IDLE_TIPS[best].x - x):
			best = i
	return best


## 휩쓸 촉수: 플레이어 쪽에 달린 것 중 닿는 것, 없으면 가장 가까운 것
## 휩쓸 촉수: 아래 두 촉수(SWEEPERS) 중 플레이어 쪽에 달린 것, 쓸 수 없으면 다른 하나
func _sweeper(ts: Array[int], ppos: Vector2) -> int:
	var near: int = SWEEPERS[1] if ppos.x >= 0.0 else SWEEPERS[0]
	var far: int = SWEEPERS[0] if near == SWEEPERS[1] else SWEEPERS[1]
	return near if ts.has(near) else far


## 먹물 포 발광 (Fan 이 부른다. 발사점은 분사구 하나뿐)
func set_glow(c: int, v: float) -> void:
	emit_glow_set(c, v)


func glow_of(c: int) -> float:
	return siphon_glow if c < 0 else emit_glow[c]


## 떨어져 나간 촉수 토막: 빠르게 돌며 날아가다 벽에 튕기고, 융해 지대에 빠지면 물보라와 함께 사라진다
func _step_debris(dt: float) -> void:
	for d in debris.duplicate():
		var v: Vector2 = d["vel"]
		v.y += 1500.0 * dt
		var p: Vector2 = d["pos"] + v * dt
		var aw := arena_half()
		if absf(p.x) > aw:
			p.x = signf(p.x) * aw
			v.x = -v.x * 0.45
		d["vel"] = v
		d["pos"] = p
		d["rot"] = float(d["rot"]) + float(d["rotv"]) * dt
		if p.y > -20.0 and not d["splash"]:
			d["splash"] = true
			emit(Ev.DEBRIS_LAND, Vector2(p.x, 0))
		if p.y > 400.0:
			debris.erase(d)


# ── 그리기: 도트 그림 (tools/art/pixel/export_kraken.js 가 그린 부위를 격자에 맞춰 찍는다) ───────
const EYE := Vector2(0, -508)                # 눈알 가운데 (도트 칸, 보스 원점 기준)
const GAZE := 14.0                           # 홍채가 눈알 위에서 구르는 최대 도트 수
const GAZE_PUPIL := 0.25                     # 동공은 홍채보다 이만큼 더 간다 (깊이감)
const BEND_FROM := -560.0                    # 외투막은 이 높이 위로만 휘어 흔들린다 (눈·목깃은 제자리)
const FIN_Y := [-800.0, -750.0, -701.0]      # 지느러미 칼날 뿌리 높이
const HUNTER_RODS := 19                      # 사냥 촉수의 막대 수
const SOCKET := 17.0                         # 어깨 원판(반지름 24칸)이 가려 줄 수 있는 깊이 (칸)


func _draw() -> void:
	for i in range(PANELS, TENTS):                       # 사냥 촉수는 몸 뒤에서
		_draw_arm(i)
	_draw_mantle()
	_draw_core()
	_draw_cables()
	for i in PANELS:
		_draw_arm(i)
	_draw_emit_glow()
	_draw_shield()
	_draw_zaps()
	_draw_debris()
	_draw_shards()
	if ink == self:
		draw_front(self)


## 부품 한 장. o = 기준 칸, v = 여러 장짜리 그림의 단계
func _put(id: String, o := Vector2.ZERO, v := 0.0, col := Color.WHITE) -> void:
	Dot.put(self, Dots.SHEET, Dots.ONE[id] if Dots.ONE.has(id) else Dot.frame(Dots.SEQ[id], v), o, col)


## 방향 a 로 돌린 부품 (각도마다 따로 그린 한 장)
func _turn(id: String, p: Vector2, a: float, col := Color.WHITE) -> void:
	var step: float = Dots.SEQ[id]["step"]
	_put(id, Dot.corner(p), fposmod(rad_to_deg(a) + step * 0.5, 360.0) - step * 0.5, col)


## 작은 불티 (2×2 칸)
func _spark(p: Vector2, col: Color = Pal.AMBER[5]) -> void:
	draw_rect(Rect2(Dot.cell(p) * Dot.D, Vector2(2, 2) * Dot.D), col)


## 탄을 쏘기 전 촉수 끝·배경 다리 끝이 달아오른다
func _draw_emit_glow() -> void:
	for id in 8:
		if emit_glow[id] > 0.02 and id < TENTS and not spines[id].is_empty():
			CombatArt.charge(self, Fx.snap(spines[id][N - 1]), emit_glow[id], Pal.AMBER)
	if siphon_glow > 0.02:
		CombatArt.charge(self, Fx.snap(SIPHON), siphon_glow, Pal.AMBER)


# ── 촉수 ──
## 척추 마디 사이를 부드러운 곡선으로 잇는다 (마디 자리는 그대로 지난다). ripple = 가운데가 물결치는 폭 (쉬는 촉수만, 그림만)
func _smooth(sp: PackedVector2Array, ripple: float, ph: float) -> PackedVector2Array:
	var m := PackedVector2Array()
	for q in sp.size():
		var a := sp[q] - sp[maxi(0, q - 1)]
		var b := sp[mini(sp.size() - 1, q + 1)] - sp[q]
		var da := a.length()
		var db := b.length()
		if da < 0.01 or db < 0.01:
			m.append((a + b).normalized())
		else:
			m.append((a / da * db + b / db * da) / (da + db))
	var out := PackedVector2Array()
	for q in sp.size() - 1:
		var gap := sp[q].distance_to(sp[q + 1])
		for e in 4:
			var u := e * 0.25
			var p := sp[q].bezier_interpolate(sp[q] + m[q] * gap / 3.0, sp[q + 1] - m[q + 1] * gap / 3.0, sp[q + 1], u)
			var f := (q + u) / (sp.size() - 1)
			out.append(p + m[q].orthogonal() * ripple * sin(f * PI) * sin(f * 7.0 - ph))
	out.append(sp[-1])
	return out


## 꺾인 곳을 둥글린다: 고른 간격으로 다시 찍은 뒤 앞뒤 reach 유닛을 두 번 평균한다. 곧은 구간과 양 끝은 그대로다
static func _round(path: PackedVector2Array, reach: float) -> PackedVector2Array:
	const STEP := 45.0
	var total := 0.0
	for q in range(1, path.size()):
		total += path[q - 1].distance_to(path[q])
	var n := ceili(total / STEP)
	if n < 4:
		return path
	var out := PackedVector2Array([path[0]])
	var q := 1
	var at := 0.0                                        # path[q - 1] 까지의 길이
	for i in range(1, n):
		var s := total * i / n
		while q < path.size() - 1 and at + path[q - 1].distance_to(path[q]) < s:
			at += path[q - 1].distance_to(path[q])
			q += 1
		out.append(path[q - 1].move_toward(path[q], s - at))
	out.append(path[-1])
	var w := int(reach / STEP)
	for pass_i in 2:
		var sum := PackedVector2Array([Vector2.ZERO])
		for p in out:
			sum.append(sum[-1] + p)
		for i in out.size():
			var h := mini(w, mini(i, out.size() - 1 - i))
			out[i] = (sum[i + h + 1] - sum[i - h]) / (2 * h + 1)
	return out


## 화면에 보이는 촉수의 곡선 (그림·경고선 공용). 판정은 척추 그대로다
func arm_path(i: int) -> PackedVector2Array:
	var m = busy[i]
	var calm: bool = m == null and grown[i] >= 1.0 and not dead
	var path := _smooth(spines[i], 26.0 if calm else 0.0, t * 1.9 + i * 1.3)
	return path if m is Constrict else _round(path, 300.0 if calm else 190.0)      # 조이는 고리는 이미 둥글고, 줄어드는 동안 판정보다 작아 보이면 안 된다


## 꺾은선 path 위에 길이 lens 인 마디들을 늘어놓은 관절 자리 (도트가 아니라 유닛).
## 길이가 남으면 고르게 벌어지고(마디 속대가 빠져나온다), 모자라면 끝부터 제 길이대로 놓여 뿌리 쪽 마디가 소켓 속으로 들어간다
static func _fit(path: PackedVector2Array, lens: Array) -> PackedVector2Array:
	var at := PackedFloat32Array([0.0])
	for q in range(1, path.size()):
		at.append(at[q - 1] + path[q - 1].distance_to(path[q]))
	var total := at[at.size() - 1]
	var want_len := 0.0
	for l in lens:
		want_len += l * Dot.D
	var k := maxf(1.0, total / want_len)
	var d := total - want_len * k
	var out := PackedVector2Array()
	var q := 1
	for j in lens.size() + 1:
		var s := clampf(d, 0.0, total)
		while q < path.size() - 1 and at[q] < s:
			q += 1
		var seg := at[q] - at[q - 1]
		out.append(path[q - 1].lerp(path[q], (s - at[q - 1]) / seg) if seg > 0.01 else path[q])
		if j < lens.size():
			d += lens[j] * Dot.D * k
	return out


## 마디 사슬의 관절 자리 [from 번째 마디부터 count 개]
static func _joints(path: PackedVector2Array, from: int, count: int) -> PackedVector2Array:
	var total := 0.0
	for q in range(1, path.size()):
		total += path[q - 1].distance_to(path[q])
	var lens := []
	var want := 0.0
	for j in range(from, from + count):
		want += Dots.LINK_LEN[j] * Dot.D
	var times := maxi(1, ceili(total / want - 0.6))        # 아주 길게 뻗으면 같은 마디를 거듭 이어 붙인다
	for j in range(from, from + count):
		for e in times:
			lens.append(Dots.LINK_LEN[j])
	return _fit(path, lens)


## 마디 사슬. 끝에서 뿌리 순으로 그려 뿌리 쪽 껍데기가 위에 덮인다
func _chain(path: PackedVector2Array, from: int, count: int, side: String, hot: bool) -> void:
	var c := _joints(path, from, count)
	var times := (c.size() - 1) / count
	for n in range(c.size() - 2, -1, -1):
		var a := c[n]
		var b := c[n + 1]
		var gap := a.distance_to(b)
		if gap < 1.0:
			continue
		var j := from + n / times
		var dir := (b - a) / gap
		var over: float = gap - Dots.LINK_LEN[j] * Dot.D
		if over < -SOCKET * Dot.D:                           # 뿌리로 거의 다 들어간 마디: 더 밀어 넣으면 어깨 원판 위로 삐져나온다. 다음 마디가 원판 밑에서 바로 시작한다
			continue
		if absf(over) > 4.0:                                 # 늘어나면 한 장 더 겹쳐 이어 주고, 줄어들면 어깨 원판 밑으로 들어간다
			_turn("link_%s%d" % [side, j], a + dir * over, dir.angle(), BODY_TINT)
		if over > -4.0:
			_turn("link_%s%d" % [side, j], a, dir.angle(), BODY_TINT)
		var before := c[n - 1].distance_to(a) if n > 0 else 0.0      # 바로 앞 마디가 원판 밑으로 사라졌으면 이 마디를 그 밑까지 이어 틈을 막는다
		if before >= 1.0 and before < (Dots.LINK_LEN[from + (n - 1) / times] - SOCKET) * Dot.D:
			_turn("link_%s%d" % [side, j], a - dir * minf(before, 12.0 * Dot.D), dir.angle(), BODY_TINT)
		_put(("joint_hot_%d" if hot else "joint_%d") % j, Dot.corner(b), 0.0, BODY_TINT)


func _draw_arm(i: int) -> void:
	var hunter := i >= PANELS
	var root := Dot.corner(ROOTS[i])
	if grown[i] <= 0.02:                                  # 떨어져 나간 자리: 뜯긴 소켓 + 끊긴 케이블 + 튀는 불꽃
		if not hunter:
			_put("stump_%d" % i, Vector2.ZERO, 0.0, BODY_TINT)
			var u := fmod(t * 1.7 + i * 0.37, 1.0)
			if u < 0.4:
				_spark(ROOTS[i] + Vector2(sin(floorf(t * 1.7 + i * 0.37) * 9.0) * 60.0 * u, 60.0 + 420.0 * u * u))
		return
	var sp := spines[i]
	var path := arm_path(i)
	var tip_a := (sp[N - 1] - sp[N - 2]).angle() if sp[N - 1].distance_to(sp[N - 2]) > 1.0 else PI * 0.5
	if hunter:                                            # 사냥 촉수: 가는 막대와 마디 구슬, 끝은 갈라진 창날
		var lens := []
		lens.resize(HUNTER_RODS)
		lens.fill(Dots.ROD_LEN)
		var c := _fit(path, lens)
		for n in range(HUNTER_RODS - 1, -1, -1):
			var gap := c[n].distance_to(c[n + 1])
			if gap < 1.0:
				continue
			var dir := (c[n + 1] - c[n]) / gap
			for piece in maxi(1, ceili(gap / (Dots.ROD_LEN * Dot.D) - 0.1)):
				_turn("rod", c[n] + dir * minf(piece * Dots.ROD_LEN * Dot.D, gap - Dots.ROD_LEN * Dot.D), dir.angle(), BODY_TINT)   # 짧아진 막대는 몸 뒤로 들어간다
			_put("knob", Dot.corner(c[n + 1]), 0.0, BODY_TINT)
		_turn("club", sp[N - 1], tip_a, BODY_TINT)
		return
	var hot := phase >= 2 and not dead                   # 코어 페이즈에 되살아난 촉수: 관절이 붉게 달아오른다
	_chain(path, 0, Dots.LINK_LEN.size(), "r" if i % 2 else "l", hot)
	var hurt: bool = phase == 1 and part_stage[i] >= 2    # 한 번 요격당한 촉수: 어깨 불이 깜빡이고 불꽃이 튄다 (다음 요격이면 끊어진다)
	var out_light := dead or (hurt and int(t * 12.0 + i) % 3 == 0)
	_put("boss_off" if out_light else ("boss_hot" if hot or hurt else "boss"), root, 0.0, BODY_TINT)
	if hurt:
		for k in 2:
			var u := fmod(t * 2.3 + k * 0.5 + i * 0.21, 1.0)
			if u < 0.45:
				_spark(sp[PART_AT] + Vector2(sin(floorf(t * 2.3 + k * 0.5 + i * 0.21) * 7.0 + k * 3.0) * 260.0 * u, -160.0 * u + 700.0 * u * u))
	_turn("tip", sp[N - 1], tip_a, BODY_TINT)


# ── 몸통 ──
## 높이 y(칸)에서 외투막이 옆으로 밀린 칸 수
func _bend(y: float) -> int:
	return roundi(_sway() * pow(clampf((BEND_FROM - y) / 350.0, 0.0, 1.0), 1.5))


## 외투막 끝이 흔들리는 폭 (칸): 느린 두 물결을 겹쳐 되풀이가 눈에 띄지 않게
func _sway() -> float:
	return 0.0 if dead else 7.0 * sin(t * 0.55) + 2.5 * sin(t * 0.93 + 1.0)


## 숨쉬기 0~1: 천천히 부풀고 짧게 내쉰다
func _breath() -> float:
	if dead:
		return 0.0
	var u := fmod(t / 3.8, 1.0)
	return smoothstep(0.0, 0.62, u) * (1.0 - smoothstep(0.68, 1.0, u))


## 휘는 그림: 가로 띠로 나눠 칸 단위로 옆으로 민다 (돌리지 않으므로 도트가 뭉개지지 않는다)
func _put_bent(id: String, rise: int) -> void:
	var f: Array = Dots.ONE[id]
	var y: int = f[5]
	var end: int = f[5] + f[3]
	while y < end:
		var s := _bend(y)
		var h := 1
		while y + h < end and _bend(y + h) == s:
			h += 1
		Dot.put(self, Dots.SHEET, [f[0], f[1] + y - f[5], f[2], h, f[4], y], Vector2(s, -rise), BODY_TINT)
		y += h


## 지느러미 칼날: 뿌리에서 멀수록 크게 위아래로 민다 (세로 띠). 세 장이 시간차를 두고 물결친다
func _put_fin(n: int, sd: int, rise: int) -> void:
	var f: Array = Dots.ONE["fin_%s%d" % ["l" if sd < 0 else "r", n]]
	var amp := 0.0 if dead else 11.0 * sin(t * 1.5 - n * 0.75 + (0.0 if sd < 0 else 0.45))
	var o := Vector2(_bend(FIN_Y[n]), -rise)
	var x := 0
	while x < f[2]:
		var s := _flap(f[4] + x, n, amp)
		var w := 1
		while x + w < f[2] and _flap(f[4] + x + w, n, amp) == s:
			w += 1
		Dot.put(self, Dots.SHEET, [f[0] + x, f[1], w, f[3], f[4] + x, f[5]], o + Vector2(0, s), BODY_TINT)
		x += w


static func _flap(x: float, n: int, amp: float) -> int:
	return roundi(amp * pow(clampf((absf(x) - Dots.FIN_X[n]) / 200.0, 0.0, 1.0), 1.3))


## 몸통 (강철 오징어): 눈알 위로 비스듬히 솟은 장갑 외투막 세 토막 + 칼날 지느러미 여섯 + 촉수가 모이는 목깃. 판정 없음 (그림만)
func _draw_mantle() -> void:
	var b := _breath()
	var top := roundi(4.0 * b)
	for sd in [-1, 1]:
		for n in 3:
			_put_fin(n, sd, roundi(3.0 * b))
		_put_bent("spar_l" if sd < 0 else "spar_r", roundi(3.0 * b))
	_put_bent("tail", top)
	_put_bent("plate_0", 0)
	_put_bent("plate_1", roundi(2.0 * b))
	_put_bent("plate_2", top)
	if not dead:                                          # 붉은 틈 창: 아래에서 위로 불빛이 물결친다 (살아 있는 느낌)
		for w in Dots.WINDOWS:
			if sin(t * 3.0 + w[2] * 0.016) > 0.55:
				draw_rect(Rect2((Vector2(w[1] + _bend(w[2]) - 2, w[2] - roundi(2.0 * w[0] * b) - 1)) * Dot.D, Vector2(5, 3) * Dot.D), Pal.BLOOD[5])
	_put("collar", Vector2.ZERO, 0.0, BODY_TINT)
	var u := fmod(t / 3.8, 1.0)                            # 내쉴 때 분사구에서 김이 샌다
	if not dead and u > 0.7:
		Fx.put(self, Fx.seq("smoke_7", (u - 0.7) / 0.3), SIPHON + Vector2(0, 40.0 + 260.0 * (u - 0.7)))


## 동력선: 촉수 뿌리마다 자기 방어막 판으로 빛나는 선이 이어진다 (페이즈 1). 상처 입은 촉수의 선은 깜빡이고, 끊긴 선은 사라져 뿌리에서 불꽃만 튄다
func _draw_cables() -> void:
	if phase != 1 or dead:
		return
	for i in PANELS:
		if panel_gone[i]:
			continue
		var on: bool = part_hp[i] >= PART_HP or int(t * 12.0 + i) % 3 != 0
		_put("cable_%d" % i, Vector2.ZERO, 0.0, BODY_TINT if on else Pal.IRON[5])
		if on:                                               # 판으로 흘러가는 빛 알갱이
			var line: Array = Dots.CABLES[i]
			var u := fmod(t * 0.8 + i * 0.17, 1.0) * (line.size() - 1)
			var k := mini(int(u), line.size() - 2)
			var p: Vector2 = (line[k] as Vector2).lerp(line[k + 1], u - k)
			draw_rect(Rect2((p.floor() - Vector2.ONE) * Dot.D, Vector2(3, 3) * Dot.D), Pal.CYAN[5])


# ── 눈 ──
## 시선이 향할 자리 (칸). 광선을 쏘는 동안은 동공이 광선이 나오는 곳(EYE_LOOK)에 정확히 놓인다
func _gaze_target() -> Vector2:
	if dead:
		return Vector2(0, 5)
	if t - eye_look_t < 0.1:
		return (eye_look - CORE_POS).normalized() * (EYE_LOOK / Dot.D / (1.0 + GAZE_PUPIL))
	var to := _ppos - CORE_POS
	var k := floorf(t * 1.1)                                # 이따금 눈동자가 살짝 튄다
	return to.normalized() * minf(to.length() * 0.012, GAZE) + Vector2(sin(k * 12.9), cos(k * 7.7)) * 1.2


## 외눈 = 동력 코어: 강철 받침 속 눈알이 플레이어를 따라 구른다. 체력바 대신 쌓인 피해가 그대로 보인다:
## 균열이 늘어나고(피해 비율만큼 cracks 를 앞에서부터), 눈빛이 끊기고, 연기가 오른다
func _draw_core() -> void:
	var hc := Fx.snap(CORE_POS)
	var f: float = core.frac()
	_put("eye")
	var g := gaze.round()
	var at := EYE + g
	var off: bool = dead
	if core.broken:
		off = off or int(t * 14.0) % 3 == 0
	elif f > 0.55:                                          # 많이 상함: 눈빛이 깜빡인다
		off = off or int(t * (8.0 + f * 10.0)) % 9 == 0
	if off:
		_put("iris_off", at)
	else:
		var hue := "_v" if eye_charge > 0.05 else ""          # 패리할 수 없는 공격을 모으는 동안 = 보라
		var flash: Color = Color.WHITE * (1.0 + 1.5 * core.flash)
		_put("iris" + hue, at, float(int(t * 5.0) % 6), flash)
		var beat := fmod(t * (0.8 + f * 0.9), 1.0)            # 심장처럼 두 번 뛴다
		var r := 1.0 + (1.0 if beat < 0.12 or (beat > 0.22 and beat < 0.32) else 0.0) + 3.0 * eye_charge
		if _ppos.distance_to(CORE_POS) < 900.0:               # 가까이 오면 동공이 좁아진다
			r -= 1.0
		_put("pupil" + hue, EYE + (gaze * (1.0 + GAZE_PUPIL)).round(), r, flash)
	_put("shine", EYE + (gaze * 0.85).round() + Vector2(-10, -11))
	if dead:
		var k := minf(1.0, death_t / 1.2)
		if k < 1.0:
			for n in 2:
				Fx.arc(self, hc, CORE_R + k * (450.0 - 160.0 * n), Pal.BLOOD[7 if n == 0 else 5], ceilf(4.0 * (1.0 - k)))
		return
	var n := int(ceil(f * cracks.size()))                     # 균열: 쌓인 피해만큼
	var hot: Color = Pal.BLOOD[6 if sin(t * (4.2 + f * 5.0)) > 0.0 else 5]
	for k in n:
		var pts := PackedVector2Array()
		for q in cracks[k]:
			pts.append(Fx.snap(CORE_POS + q))
		Fx.path(self, pts, hot)
	for k in int(f * 6.0):
		var life := fmod(t * 0.5 + k * 0.17, 1.0)
		Fx.put(self, Fx.seq("smoke_11", life), hc + Vector2(sin(k * 2.3 + t * 0.8) * 120.0, -110.0 - life * 190.0))
	if f > 0.3 and fmod(t * 2.0, 1.0) < 0.3:                   # 균열에서 튀는 불꽃
		for k in 3:
			var cr: PackedVector2Array = cracks[(int(t * 2.0) + k * 3) % maxi(1, n)]
			_spark(hc + cr[cr.size() - 1] + Vector2(sin(t * 31.0 + k) * 10.0, -fmod(t * 300.0, 40.0)))
	if core.broken:
		Fx.arc(self, hc, CORE_R + 22.0 + 6.0 * sin(t * 9.0), Pal.BLOOD[7], 1.0)
	if eye_charge > 0.0:                                     # 동심원을 모은다: 보라 빛이 눈알로 빨려 든다
		Fx.arc(self, hc, EYE_RX * (0.7 + 1.6 * (1.0 - eye_charge)), Pal.VIOLET[5 if eye_charge > 0.5 else 4], 2.0)
	if focus_glow > 0.0 and phase == 3:
		var in_reach := hc.distance_to(focus_from) <= focus_reach + 200.0
		Fx.arc(self, hc, EYE_RX + 40.0, Pal.BLOOD[6 if in_reach else 4], 1.0)


## 방어막: 페이즈 1 = 청록 판 여섯 장 (판마다 촉수 하나의 동력선, 그 촉수가 상처 입으면 깜빡이고 끊기면 떨어져 나간다. 부딪힌 쪽이 번쩍), 페이즈 2 = 금이 가며 사라진다 (파편은 damage_part 가 뿌린다)
func _draw_shield() -> void:
	if dead or phase == 3:
		return
	var k := 1.0 if phase == 1 else 1.0 - clampf(open_t / SHIELD_SHATTER * 3.0, 0.0, 1.0)
	if k <= 0.0:
		return
	var hc := Fx.snap(CORE_POS)
	for j in PANELS:                                          # 떨어져 나간 자리는 점선만 남는다
		if panel_gone[j]:
			_put("gone_%d" % j)
			continue
		if part_alive(j) and part_hp[j] < PART_HP and int(t * 12.0 + j) % 3 == 0:   # 상처 입은 촉수의 판: 꺼질 듯 깜빡인다
			continue
		if phase == 2 and int(t * 20.0 + j) % 3 == 0:
			continue
		_put("panel_%d" % j)
		var near := absf(angle_difference(panel_angle(j), shield_hit_n.angle())) < 0.9
		if shield_flash > (0.25 if near else 0.75):               # 부딪힌 쪽 판이 하얗게
			_put("panel_lit_%d" % j, Vector2.ZERO, 0.0, Pal.CYAN[5 if shield_flash > 0.6 else 4])
	if pierce > 0.0 and phase == 1:                           # 방금 뚫은 일격: 방어막이 약할수록 창이 코어 깊이까지 들어간다
		var from := hc + pierce_n * (SHIELD_R + 30.0)
		var depth := lerpf(0.25, 1.0, (pierce_k - SHIELD_PASS_MIN) / (SHIELD_PASS_MAX - SHIELD_PASS_MIN))
		var to := Fx.snap(from.lerp(hc, depth))
		Fx.line(self, Fx.snap(from), to, Pal.CYAN[3], ceilf((3.0 + 6.0 * pierce_k) * pierce))
		Fx.line(self, Fx.snap(from), to, Pal.CYAN[5], ceilf((1.0 + 2.0 * pierce_k) * pierce), 0.0)
		CombatArt.glow(self, to, (5.0 + 16.0 * pierce_k) * pierce, Pal.CYAN)
	if shield_flash > 0.0:                                    # 부딪힌 쪽 물결
		var a := shield_hit_n.angle()
		Fx.arc(self, hc, SHIELD_R + 8.0 + 26.0 * (1.0 - shield_flash), Pal.CYAN[4 if shield_flash > 0.4 else 2], ceilf(2.0 * shield_flash), a - 0.6, a + 0.6)
	if phase == 2:                                            # 깨지는 중: 금
		for j in 8:
			var a := j * TAU / 8.0 + 0.2
			var p0 := hc + Vector2.from_angle(a) * SHIELD_R
			Fx.path(self, PackedVector2Array([Fx.snap(p0), Fx.snap(p0 + Vector2.from_angle(a + 2.6) * 60.0), Fx.snap(p0 + Vector2.from_angle(a + 2.2) * 110.0)]), Pal.CYAN[5], 1.0, 0.0)


## 체력 게이지 (colossus_base.gd): 코어 체력만 (빨강). 방어막은 게이지 없이 남은 판·뚫는 빛줄기로만 보여 준다
func gauge_values() -> Vector3:
	return Vector3(core.armor_hp, ARMOR_HP, ARMOR_HP)


## 요격 피해가 촉수 뿌리에서 코어로 흐르는 전류 줄기 (지그재그, 금빛 → 사라짐)
func _draw_zaps() -> void:
	for z in zaps:
		var u := float(z["t"]) / ZAP_TIME
		var from: Vector2 = ROOTS[int(z["from"])]
		var pts := PackedVector2Array()
		var dd := (CORE_POS - from).orthogonal().normalized()
		for q in 9:
			var j := 0.0 if q == 0 or q == 8 else sin(q * 7.3 + t * 40.0) * 26.0
			pts.append(Fx.snap(from.lerp(CORE_POS, q / 8.0) + dd * j))
		var head := mini(8, int(u * 3.0 * 8.0) + 1)             # 앞쪽으로 뻗어 나가다 닿으면 전체가 빛나고 사라진다
		var w := 3.0 if u < 0.5 else (2.0 if u < 0.75 else 1.0)
		Fx.path(self, pts.slice(0, head + 1), Pal.AMBER[4 if u < 0.6 else 3], w)
		if u < 0.6:
			Fx.path(self, pts.slice(0, head + 1), Pal.AMBER[6], 1.0, 0.0)


## 떨어져 나간 촉수 토막: 마디 서너 개가 통째로 돌며 날아간다. 끊긴 쪽은 달아오른 관절
func _draw_debris() -> void:
	for d in debris:
		var pts := PackedVector2Array()
		for q in d["pts"]:
			pts.append(d["pos"] + (q as Vector2).rotated(float(d["rot"])))
		var from: int = d["link"]
		var count := mini(4, Dots.LINK_LEN.size() - from)
		_chain(pts, from, count, d["side"], false)
		_put("joint_hot_%d" % from, Dot.corner(pts[0]))
		if from + count == Dots.LINK_LEN.size():
			_turn("tip", pts[-1], (pts[-1] - pts[-2]).angle())
