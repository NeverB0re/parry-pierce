extends "res://scripts/colossus_base.gd"
## 강철 새 (docs/DESIGN_steel_bird.md): 줄곧 떠서 싸우는 거대 비행체.
## 어깨 포대 2개는 부숴도 되고 안 부숴도 되는 표적: 저격과 다연장 미사일이 거기서 나온다.
## 1페이즈 = 하단 동력셀 2개, 2페이즈 = 열린 가슴 코어(피해 누적), 추격 = 항적을 두 번 따라가 등의 셀 → 등의 코어.
## 몸의 자리는 at 하나로 정해지고 표적·포구·그림이 모두 따라간다. 급강하와 추격은 공격 모듈이 at 을 직접 옮긴다 (steered).

const ArmoredCore := preload("res://scripts/armored_core.gd")
const Dots := preload("res://scripts/bird_dots.gd")
const DotArt := preload("res://scripts/dot_art.gd")
const Snipe := preload("res://scripts/attacks/snipe.gd")
const Volley := preload("res://scripts/attacks/bird_volley.gd")
const Cut := preload("res://scripts/attacks/bird_cut.gd")
const Feathers := preload("res://scripts/attacks/bird_feathers.gd")
const Gust := preload("res://scripts/attacks/bird_gust.gd")
const Dive := preload("res://scripts/attacks/bird_dive.gd")
const Rotary := preload("res://scripts/attacks/bird_rotary.gd")
const Missile := preload("res://scripts/attacks/bird_missile.gd")
const Cross := preload("res://scripts/attacks/bird_cross.gd")
const Chase := preload("res://scripts/attacks/bird_chase.gd")
const ChaseSky := preload("res://scripts/colossi/bird_sky.gd")
const D := DotArt.D

const HOME := Vector2(0, -1420)          # 떠 있는 자리 (몸 가운데)
const ROAM := Vector2(95, 42)            # 제자리에서 맴도는 폭
const CLEAR_WAIT := 1.2                  # 급강하 전에 앞 탄막이 지나가기를 기다리는 한도 (템포 압축)
const PERCH := Rect2(-260, -1560, 520, 270)   # 공격마다 옮겨 앉는 자리의 범위 (몸 가운데)
const FLAP := 2.0                        # 날갯짓 한 번 (초). 서두르면 빨라진다
const FLAP_UP := 0.56                    # 그중 치켜드는 동안
const FLAP_POSE := Vector2(-0.44, 0.32)  # 가장 치켜든 자세, 가장 내리친 자세
const HEAD := Vector2(0, -95)            # 고개를 돌리는 축 (도트)
const CORE_R := 105.0
const CORE_AT := Vector2(0, -6) * D      # 가슴 코어
const BACK_CORE := Vector2(0, -80) * D   # 등의 셀·코어 (추격)
const CELL_AT := Vector2(61, 85) * D
const CELL_R := 122.0
const CELL_HP := 90
const ARMOR_HP := 100
const GUN_N := 7                         # 한 날개의 포구 수
const SHOULDER := Vector2(64, -92) * D   # 어깨 포대 (발사통 묶음의 한가운데)
const SHOULDER_R := 100.0
const SHOULDER_HP := 45
const SHOULDER_BREAK_DMG := 25           # 어깨 포대 파괴 시 남은 동력셀·가슴 코어에 주는 고정 충격 피해 (마지막 1은 남긴다)
const FLASH_TIME := 0.13                 # 발사 불꽃이 남는 시간
const LIGHT := Color("bfefff")           # 새의 빛 (공격 색과 겹치지 않는 청백)
const CHASE_ZOOM := 0.85
const RAIL_Y := -700.0                   # 추격 때 기체가 달리는 높이
const RAIL_VIEW := 0.24                  # 기체가 화면 가운데보다 이만큼(화면 높이 비율) 아래에 온다

var at := HOME
var steered := false                     # 공격 모듈이 몸을 옮기는 중
var pose := [0.0, 0.0]                   # 날개 자세 (0 왼쪽, 1 오른쪽). 음수 = 치켜듦
var pose_want := [INF, INF]              # INF = 스스로 날갯짓
var fold := [0.0, 0.0]                   # 깃을 접은 정도 0~1
var fold_want := [INF, INF]              # INF = 날갯짓을 따른다
var flap_t := 0.0                        # 날갯짓의 어디인가 0~1
var perch := HOME                        # 지금 맴도는 자리
var calm := false                        # 조준하는 동안: 자리를 지키고 날갯짓을 줄인다
var fly_v := Vector2.ZERO
var was_at := HOME
var seen_v := Vector2.ZERO               # 실제로 움직인 빠르기 (잔상용)
var lean := 0.0                          # 몸의 기울기 (라디안, 양수 = 오른쪽으로)
var tilt_i := 2                          # 그 기울기의 그림 번호
var jolt := 0.0                          # 쏠 때마다 몸이 밀려 오르는 정도
var look := 0.0                          # 고개가 향한 쪽 -1~1
var hit_roll := 0.0                      # 피격 시 날개·몸체 비주얼 젖힘 (라디안, 판정 무관)
var hit_roll_v := 0.0
var hit_roll_pending := 0.0
var hit_head_snap := Vector2.ZERO        # 피격 시 고개가 젖혀지는 오프셋 (도트 단위)
var sky := ChaseSky.new()
var glow: Array[float] = []              # 포구 14 + 어깨 2 의 달아오름
var flash: Array[float] = []             # 방금 쏜 포구의 불꽃 1 → 0
var cool: Array[float] = [0.0, 0.0]      # 방금 쏜 날개의 식는 시간
var chest := 0.0                         # 가슴이 열린 정도
var chest_hurt := 0.0                    # 맞을 때마다 닫히려 든다
var wind := Vector2.ZERO                 # 기체를 미는 바람 (초당)
var beat := 0                            # 리듬에서 지금 몇째 박
var p1_step := 0                         # 1페이즈 확정 순환 인덱스
var p2_step := 0                         # 2페이즈 확정 순환 인덱스
var p2_opened := false                   # 2페이즈 진입기(연속 급강하) 발동 여부
var shoulder_alt := 0                    # 어깨 포대 교대 (저격 ↔ 미사일)
var last_mid := ""
var mid_next := ""
var clear_t := 0.0
var seen_p := Vector2(0, -600)
var side_next := 0
# 추격
var run := 0                             # 0 = 아님, 1 = 등의 셀, 2 = 등의 코어
var chase_k := 0.0                       # 카메라·배경이 추격으로 넘어간 정도
var back_view := false
var bank := 0.0                          # 기울기 -0.14 ~ 0.14
var stall := 0.0                         # 추진이 꺼진 정도 (거대탄을 모을 때)
var view_h := 1960.0


func _init() -> void:
	open_time = 2.0
	attack_gap = Vector2(0.08, 0.20)
	core_assist_r = 180.0
	bolt_speedup = 0.07
	bolt_speedup_core = 0.1
	flinch_on_hit = false


func _ready() -> void:
	var outline := PackedVector2Array()
	for i in 12:
		outline.append(Vector2.from_angle(TAU * i / 12.0) * CORE_R)
	core = ArmoredCore.new(self, core_at(), outline, ARMOR_HP, Rect2(), 0, 6)
	reset()


func reset() -> void:
	super()
	at = HOME
	steered = false
	pose = [0.0, 0.0]
	pose_want = [INF, INF]
	fold = [0.0, 0.0]
	fold_want = [INF, INF]
	flap_t = 0.0
	perch = HOME
	calm = false
	fly_v = Vector2.ZERO
	was_at = HOME
	seen_v = Vector2.ZERO
	lean = 0.0
	tilt_i = 2
	jolt = 0.0
	look = 0.0
	sky.reset()
	glow.resize(GUN_N * 2 + 2)
	glow.fill(0.0)
	flash.resize(GUN_N * 2 + 2)
	flash.fill(0.0)
	cool = [0.0, 0.0]
	chest = 0.0
	chest_hurt = 0.0
	wind = Vector2.ZERO
	beat = 0
	p1_step = 0
	p2_step = 0
	p2_opened = false
	shoulder_alt = 0
	last_mid = ""
	mid_next = ""
	clear_t = 0.0
	side_next = randi() % 2
	run = 0
	chase_k = 0.0
	back_view = false
	bank = 0.0
	stall = 0.0
	hit_roll = 0.0
	hit_roll_v = 0.0
	hit_roll_pending = 0.0
	hit_head_snap = Vector2.ZERO
	core_assist_r = 180.0
	next_t = 1.6
	_place_core()


func core_at() -> Vector2:
	return at + (BACK_CORE if back_view else turn(CORE_AT))


func _place_core() -> void:
	var to := core_at()
	for j in core.shell_poly.size():
		core.shell_poly[j] += to - core.center
	core.center = to


# ── 표적 ───────────────────────────────────────────────
## 부위 번호: 0·1 하단 동력셀 (부숴야 코어가 열린다), 2·3 어깨 포대 (왼쪽, 오른쪽)
func part_count() -> int:
	return 4


func part_max_hp(i: int) -> int:
	return CELL_HP if i < 2 else SHOULDER_HP


func part_pos(i: int) -> Vector2:
	if i >= 2:
		return cannon_origin(GUN_N * 2 + i - 2)
	return at + turn(Vector2(CELL_AT.x * (-1.0 if i == 0 else 1.0), CELL_AT.y))


func part_radius(i: int) -> float:
	return CELL_R if i < 2 else SHOULDER_R


func part_targetable(i: int) -> bool:
	return part_alive(i) and run == 0 and not back_view


func _should_open() -> bool:
	return phase == 1 and cell_dead(0) and cell_dead(1)


func bolt_mult() -> float:                   # 어깨 포대를 부순다고 탄이 빨라지지는 않는다
	var cells := int(cell_dead(0)) + int(cell_dead(1))
	return (1.0 + bolt_speedup * cells + (bolt_speedup_core if phase == 3 else 0.0)) * (1.0 + LEVEL_SPEEDUP * level)


func damage_part(i: int, dmg: int) -> bool:
	if i >= 2:
		dry_t = 0.0
	return super(i, dmg)


## 화살표와 반사탄은 꼭 부숴야 하는 것만 가리킨다
func target_pos(from: Vector2) -> Vector2:
	if phase >= 2 or (cell_dead(0) and cell_dead(1)):
		return core.center
	if cell_dead(0) or cell_dead(1):
		return part_pos(1 if cell_dead(0) else 0)
	return part_pos(0 if part_pos(0).distance_to(from) <= part_pos(1).distance_to(from) else 1)


func assist_targets(from := Vector2.ZERO) -> Array[Dictionary]:
	var out := super(from)
	if phase >= 2 and not dead:
		for i in [2, 3]:
			if part_targetable(i):
				out.append({"pos": part_pos(i), "r": SHOULDER_R})
	return out


func _rim_part(_i: int) -> bool:
	return true


func _part_highlight(_i: int) -> bool:
	return false


func _draw_part_damage(_i: int, _p: Vector2, _r: float, _pulse: float) -> void:
	pass


func cell_dead(i: int) -> bool:
	return part_hp.size() > i and part_hp[i] <= 0


func shoulder_dead(side: int) -> bool:
	return part_hp.size() > side + 2 and part_hp[side + 2] <= 0


## 살아 있는 어깨 포대의 포구 번호 (14 왼쪽, 15 오른쪽)
func live_shoulders() -> Array[int]:
	var out: Array[int] = []
	for s in 2:
		if not shoulder_dead(s):
			out.append(GUN_N * 2 + s)
	return out


func _on_part_broken(i: int) -> void:
	if i >= 2:                               # 어깨 포대: 고정 충격 피해(25) + 이 포대가 맡던 몫이 사라진다
		shots.clear_near(part_pos(i), 450.0)
		for k in 4:
			_spawn_shard(part_pos(i) + Vector2(randf_range(-50, 50), randf_range(-50, 50)), randf_range(14, 26), Vector2((-1.0 if i == 2 else 1.0) * randf_range(60, 460), randf_range(-560, -80)))
		glow[GUN_N * 2 + i - 2] = 0.0
		var side := i - 2
		if phase == 1:
			var cell := side if part_alive(side) else (1 - side if part_alive(1 - side) else -1)
			if cell >= 0 and part_hp[cell] > 1:
				damage_part(cell, mini(SHOULDER_BREAK_DMG, part_hp[cell] - 1))
		elif run == 0 and not core_sealed() and core.armor_hp > 1:
			core.damage(mini(SHOULDER_BREAK_DMG, int(core.armor_hp) - 1))
			chest_hurt = 0.32
		if shoulder_dead(3 - i) and atk != null and (atk.kind == "snipe" or atk.kind == "bird_missile"):
			_drop_attack()
		return
	shots.clear_near(part_pos(i), 750.0)
	for k in 5:
		_spawn_shard(part_pos(i) + Vector2(randf_range(-70, 70), randf_range(-60, 60)), randf_range(18, 34), Vector2(randf_range(-420, 420), randf_range(-520, 60)))
	if atk != null:
		_drop_attack()


## 하던 공격을 거두고 몸을 되찾는다
func _drop_attack() -> void:
	release()
	finish_attack()
	lingering.clear()
	next_t = 1.4


## 공격 모듈이 쥐고 있던 것(몸·날개·바람·포구 불빛)을 모두 놓는다
func release() -> void:
	steered = false
	calm = false
	pose_want = [INF, INF]
	fold_want = [INF, INF]
	wind = Vector2.ZERO
	glow.fill(0.0)


func core_sealed() -> bool:
	if run > 0:
		return not (atk is Chase and atk.exposed)
	return super()


func damage_core(dmg: int) -> bool:
	if phase == 1 or core_sealed():
		return false
	if run == 1:                             # 등의 마지막 셀: 드라이브 한 번에 부서지고 코어가 드러난다
		core.armor_hp = 1
		core.damage(maxi(1, dmg))
		atk.struck()
		return false
	if run == 2:                             # 드러난 코어: 다음 드라이브가 꿰뚫는다
		core.broken = true
		return true
	chest_hurt = 0.32
	core.damage(dmg)
	if core.broken:
		_flee()
	return false


## 급강하를 요격: 1페이즈는 셀(part)로, 2페이즈는 여기로 온다
func intercept_core(_i: int, dmg: int) -> bool:
	return damage_core(dmg)


## 가슴 코어가 더 버티지 못한다: 가슴을 닫고 위로 달아난다. 여기서부터 끝까지 추격 모듈 하나가 맡는다
func _flee() -> void:
	release()
	shots.clear()
	lingering.clear()
	atk = null
	phase = 3
	run = 1
	core.reset()
	core_assist_r = 420.0
	start_attack(Chase.new())


func gauge_values() -> Vector3:
	if run > 0:
		return Vector3(ARMOR_HP * (1.0 if run == 1 else 0.5), ARMOR_HP, ARMOR_HP)
	if core == null:
		return Vector3.ZERO
	var hp := 0.0                            # 어깨 포대는 체력바에 넣지 않는다 (부수지 않아도 이긴다)
	for i in 2:
		hp += maxf(0.0, float(part_hp[i])) if i < part_hp.size() else 0.0
	return Vector3(hp + core.armor_hp, CELL_HP * 2.0 + core.armor_max, core.armor_max)


func strike_hit(p: Vector2, r: float) -> Dictionary:
	if run == 0:
		for i in part_count():
			if part_hp[i] > 0:
				var d := p - part_pos(i)
				if d.length() <= part_radius(i) + r:
					return {"kind": "part", "idx": i, "n": _down(d)}
	if phase == 1 or core_sealed():             # 셀이 남은 동안 가슴은 닫혀 있다
		return {}
	var c: Vector2 = p - core.center
	if c.length() > CORE_R + (50.0 if run > 0 else 0.0) + r:
		return {}
	return {"kind": "core", "idx": 0, "n": _down(c)}


## 몸에 박힌 표적이라 늘 아래쪽으로 튕겨 나온다
func _down(d: Vector2) -> Vector2:
	var n := d.normalized()
	return Vector2(n.x, maxf(n.y, 0.7)).normalized()


func drive_clears_terrain() -> bool:
	return true


# ── 자세 ───────────────────────────────────────────────
## 몸 기준의 점을 지금 그림의 기울기만큼 돌린다
func turn(v: Vector2) -> Vector2:
	return v.rotated(Dots.TILT[tilt_i]) if tilt_i != 2 else v


## 기울면 어깨가 옮겨 간다: 날개 그림을 통째로 옮길 도트
func wing_shift(side: int) -> Vector2:
	var pv := Vector2(Dots.PIVOT.x * (-1.0 if side == 0 else 1.0), Dots.PIVOT.y)
	return (turn(pv) - pv).round()


# ── 포구 ───────────────────────────────────────────────
## 포구 번호: 0~6 왼쪽 날개(위→아래), 7~13 오른쪽 날개, 14·15 어깨 포대
func cannon_origin(c: int) -> Vector2:
	if c >= GUN_N * 2:
		return at + turn(Vector2(SHOULDER.x * (-1.0 if c == GUN_N * 2 else 1.0), SHOULDER.y))
	var g: Array = Dots.GUNS[pose_frame(c / GUN_N)][c % GUN_N]
	return at + (Vector2(g[0] * (-1.0 if c < GUN_N else 1.0), g[1]) + wing_shift(c / GUN_N)) * D


func gun_angle(c: int) -> float:
	if c >= GUN_N * 2:
		return PI * 0.5
	var a: float = Dots.GUNS[pose_frame(c / GUN_N)][c % GUN_N][2]
	return a if c >= GUN_N else PI - a


## 포신이 돌 수 있는 만큼만(limit) to 쪽으로 돌린 각도
func gun_toward(c: int, to: Vector2, limit: float) -> float:
	var a := gun_angle(c)
	return a + clampf(angle_difference(a, (to - cannon_origin(c)).angle()), -limit, limit)


## 이 날개에서 살아 있는 포구 (바깥 → 안). 셀이 부서진 쪽은 절반이 꺼지고, 2페이즈에는 과부하로 모두 켜진다
func live_guns(side: int) -> Array[int]:
	var out: Array[int] = []
	for g in GUN_N:
		if phase == 1 and cell_dead(side) and g % 2 == 1:
			continue
		out.append(side * GUN_N + g)
	return out


func aim_cannon(c: int, _angle: float, _weight := 1.0) -> Vector2:
	return cannon_origin(c)


## 저격 모듈이 부른다. 1.0 = 방금 쏘았다
func set_glow(c: int, v: float) -> void:
	if v >= 1.0:
		fired(c)
	else:
		glow[c] = v


## 이 포구가 left 초 뒤에 쏜다: 마지막 span 초 동안 달아올라 탄이 나오는 바로 그 순간 가장 밝다.
## 쏠 때까지 프레임마다 부른다 → 불빛이 먼저 꺼져 탄과 끊기는 일이 없다
func arm(c: int, left: float, span := 0.5) -> void:
	glow[c] = clampf(1.0 - left / span, 0.0, 0.99)


## 쏘았다: 달아오른 빛이 그대로 발사 불꽃으로 터진다
func fired(c: int, power := 1.0) -> void:
	glow[c] = 0.0
	flash[c] = 1.0
	if c < GUN_N * 2:
		kick_back(c / GUN_N, power)
	else:
		jolt = minf(26.0, jolt + 5.0 * power)


func glow_of(c: int) -> float:
	return glow[c]


## 저격은 어깨 포대가 맡는다. 부서졌으면 남은 쪽이 대신한다
func sniper_port(side: int) -> int:
	return sniper_muzzle(GUN_N * 2 + side)


func sniper_muzzle(c: int) -> int:
	var side := c - GUN_N * 2
	return GUN_N * 2 + 1 - side if shoulder_dead(side) and not shoulder_dead(1 - side) else c


func sniper_next(c: int) -> int:
	return sniper_muzzle(GUN_N * 2 + 1 - (c - GUN_N * 2))


func hits_sniper(hit: Dictionary, part: int) -> bool:
	return hit.get("kind", "") == "part" and int(hit["idx"]) == part - GUN_N * 2 + 2


## 지금 날개의 그림 번호 (자세 × 접힘). 몸이 기운 만큼 날개도 함께 돈다
func pose_frame(side: int) -> int:
	var want: float = pose[side] + Dots.TILT[tilt_i] * (-1.0 if side == 0 else 1.0)
	return _near(Dots.FOLDS, fold[side]) * Dots.POSE.size() + _near(Dots.POSE, want)


static func _near(list: Array, v: float) -> int:
	var best := 0
	for i in list.size():
		if absf(list[i] - v) < absf(list[best] - v):
			best = i
	return best


## 한 발 쏠 때마다: 날개가 튀고 몸이 밀려 오른다
func kick_back(side: int, power := 1.0) -> void:
	cool[side] = 0.6
	pose[side] -= 0.05 * power
	jolt = minf(26.0, jolt + 7.0 * power)


# ── 진행 ───────────────────────────────────────────────
func step(dt: float, ppos: Vector2) -> void:
	seen_p = ppos
	if not dead:
		_fly(dt)
	super(dt, ppos)


func _fly(dt: float) -> void:
	if dt <= 0.0:
		return
	var aiming: bool = calm or (atk != null and atk.kind == "snipe")
	# 날갯짓: 깃을 접으며 천천히 치켜들고, 펴서 빠르게 내리친다. 서둘러 옮길수록 잦다
	flap_t = fposmod(flap_t + dt / FLAP * (1.0 + minf(0.7, fly_v.length() / 700.0)), 1.0)
	var up := flap_t < FLAP_UP
	var u := flap_t / FLAP_UP if up else (flap_t - FLAP_UP) / (1.0 - FLAP_UP)
	var beat_k := smoothstep(0.0, 1.0, u)
	var size := 0.4 if aiming else 1.0
	var flap := lerpf(FLAP_POSE.y, FLAP_POSE.x, beat_k if up else 1.0 - beat_k) * size
	var tuck := sin(PI * u) * 0.8 * size if up else 0.0
	jolt = lerpf(jolt, 0.0, 1.0 - exp(-9.0 * dt))
	if not steered:
		var to := perch
		if not aiming:
			to += Vector2(sin(t * 0.8) * ROAM.x, sin(t * 1.6) * ROAM.y)
		if phase == 2:                       # 셀을 모두 잃은 순간: 날개가 처지며 내려앉았다가 활짝 펴며 되살아난다
			var k := clampf(open_t / open_time, 0.0, 1.0)
			to = Vector2(at.x, HOME.y + 230.0 * sin(PI * minf(1.0, k * 1.15)))
			pose_want = [0.44, 0.44] if k < 0.5 else [-0.6, -0.6]
			fold_want = [1.0, 1.0] if k < 0.5 else [0.0, 0.0]
			if k >= 0.95:
				pose_want = [INF, INF]
				fold_want = [INF, INF]
		fly_v += ((to - at) * 7.5 - fly_v * 4.6) * dt
		at += fly_v * dt
		if pose_want[0] == INF and pose_want[1] == INF:      # 내리치면 떠오르고 치켜들면 가라앉는다
			at.y += (1.0 if up else -1.27) * 62.0 * size * dt
		at.y -= jolt * 5.0 * dt
	else:
		fly_v = Vector2.ZERO
	for s in 2:
		var side := -1.0 if s == 0 else 1.0
		var w: float = pose_want[s]
		var f: float = fold_want[s]
		if w == INF:
			w = flap - side * lean * 0.6
		if f == INF:
			f = tuck if pose_want[s] == INF else 0.0
		pose[s] = lerpf(pose[s], w, 1.0 - exp(-11.0 * dt))
		fold[s] = lerpf(fold[s], f, 1.0 - exp(-11.0 * dt))
		cool[s] = maxf(0.0, cool[s] - dt)
	var want := 0.0 if back_view or run > 0 else clampf(fly_v.x / 330.0, -1.0, 1.0) * 0.16 + sin(t * 0.9) * 0.045 * size
	lean = lerpf(lean, clampf(want, -0.17, 0.17), 1.0 - exp(-5.0 * dt))
	tilt_i = _near(Dots.TILT, lean) if absf(lean - Dots.TILT[tilt_i]) > 0.05 else tilt_i     # 경계에서 떨지 않게
	look = lerpf(look, clampf((seen_p.x - at.x) / 700.0, -1.0, 1.0), 1.0 - exp(-4.0 * dt))
	seen_v = (at - was_at) / dt
	was_at = at
	_place_core()


## 다음 공격을 펼칠 자리로 옮겨 앉는다. 기체가 있는 쪽을 따라가되 늘 조금 비껴 앉는다
func _move_perch(ppos: Vector2) -> void:
	var x := clampf(ppos.x * 0.3 + randf_range(-190.0, 190.0), PERCH.position.x, PERCH.end.x)
	if absf(x - at.x) < 130.0:
		x = clampf(at.x + (190.0 if at.x < 0.0 else -190.0), PERCH.position.x, PERCH.end.x)
	perch = Vector2(x, randf_range(PERCH.position.y, PERCH.end.y))


## 조준·돌풍: 지금 자리(또는 x)에 멈춰 선다
func settle(x := INF) -> void:
	calm = true
	perch = Vector2(at.x if x == INF else x, clampf(at.y, PERCH.position.y, PERCH.end.y))


func _step_effects(dt: float) -> void:
	var open := 0.0
	if run == 0 and (phase == 3 or (phase == 2 and open_t > 0.5)):
		open = 1.0
	for c in flash.size():
		flash[c] = maxf(0.0, flash[c] - dt / FLASH_TIME)
	chest_hurt = maxf(0.0, chest_hurt - dt)
	if chest_hurt > 0.0:
		open = minf(open, 0.45)
	chest = move_toward(chest, open, dt * (5.0 if chest_hurt > 0.0 else 1.6))
	if absf(hit_roll) > 0.0005 or absf(hit_roll_v) > 0.001:
		hit_roll_v += (-150.0 * hit_roll - 14.0 * hit_roll_v) * dt
		hit_roll += hit_roll_v * dt
		if absf(hit_roll) < 0.0005 and absf(hit_roll_v) < 0.005:
			hit_roll = 0.0
			hit_roll_v = 0.0
	hit_head_snap = hit_head_snap.lerp(Vector2.ZERO, 1.0 - exp(-9.5 * dt))
	if chase_k > 0.0:
		sky.step(dt, chase_k, at.x, seen_p.x)
	if dead and back_view:                   # 꿰뚫린 뒤: 기울며 떨어진다
		at += Vector2(120.0, 160.0 + death_t * 700.0) * dt
		bank = move_toward(bank, 0.14, dt * 0.2)
		stall = 1.0


## 페이즈별 확정 순환:
## - 1페이즈 전반 (셀 2개 생존): 깃 포격(보라 탄 혼합) → 어깨(저격↔미사일, 어깨 없으면 급강하) → 교차 광선(1회) → 돌풍
## - 1페이즈 후반 (셀 1개 파괴): 깃 포격 → 보라 깃털(2파, 해금) → 어깨(저격↔미사일, 어깨 없으면 급강하) → 돌풍↔교차 광선
## - 2페이즈 진입기 (가슴 코어 개방 직후 첫 수): 연속 급강하(요격) 확정 1회
## - 2페이즈 본편 (가슴 코어): 쌍둥이 나선 → 저격형 보라 광선(3발, 해금) → 연속 급강하(3회) → 보라 깃털(3파) → 어깨(3연발 저격↔미사일, 어깨 없으면 나선) → 교차 광선(왕복)
func _choose(ppos: Vector2) -> void:
	if phase == 2 or run > 0:
		next_t = 0.2
		return
	var hot := phase == 3
	if mid_next == "":
		mid_next = _next_pattern(hot)
	if mid_next in ["dive", "dives"] and clear_t < CLEAR_WAIT and not shots_clear(ppos):   # 급강하는 앞 탄막이 지나간 뒤에
		clear_t += 0.1
		next_t = 0.1
		return
	clear_t = 0.0
	_move_perch(ppos)
	var pick := mid_next
	mid_next = ""
	if pick in ["snipe", "missile"] and live_shoulders().is_empty():
		pick = "rotary" if hot else "dive"     # 기다리는 사이에 어깨 포대가 부서졌다
	if hot and not p2_opened:
		p2_opened = true
		p2_step = 0
		pick = "dives"
	else:
		if hot:
			p2_step += 1
		else:
			p1_step += 1
		if pick in ["snipe", "missile"]:
			shoulder_alt += 1
	last_mid = pick
	_start_pattern(pick, ppos, hot)
	beat += 1


func _next_pattern(hot: bool) -> String:
	if hot:
		if not p2_opened:
			return "dives"
		match p2_step % 6:
			0: return "rotary"
			1: return "cut"
			2: return "dives"
			3: return "feathers"
			4: return _shoulder_pick() if not live_shoulders().is_empty() else "rotary"
			_: return "cross"
	var damaged := cell_dead(0) or cell_dead(1)
	if not damaged:
		match p1_step % 4:
			0: return "volley"
			1: return _shoulder_pick() if not live_shoulders().is_empty() else "dive"
			2: return "cross"
			_: return "gust"
	match p1_step % 4:
		0: return "volley"
		1: return "feathers"
		2: return _shoulder_pick() if not live_shoulders().is_empty() else "dive"
		_: return "gust" if (p1_step / 4) % 2 == 0 else "cross"


func _shoulder_pick() -> String:
	return "snipe" if shoulder_alt % 2 == 0 else "missile"


## 테스트 호환용: 현재 페이즈에서 어깨 포대가 없을 때 저격·미사일을 고르지 않음을 확인한다
func _pick_mid(hot: bool, _after_cross: bool) -> String:
	var k := _next_pattern(hot)
	if k in ["snipe", "missile"] and live_shoulders().is_empty():
		return "rotary" if hot else "dive"
	return k


func _start_pattern(k: String, ppos: Vector2, hot: bool) -> void:
	match k:
		"volley": start_attack(Volley.new())
		"gust": start_attack(Gust.new())
		"rotary": start_attack(Rotary.new())
		"dives": start_attack(Dive.new(3))
		_: _start_mid(k, ppos, hot)


func _start_mid(k: String, ppos: Vector2, hot: bool) -> void:
	match k:
		"snipe":
			var s = Snipe.new(sniper_port(0 if ppos.x < at.x else 1), 3 if hot else 2)
			start_attack(s)
			s.start(ppos)
		"missile":
			start_attack(Missile.new(4 if hot else 3))
		"cut":
			side_next = 1 - side_next
			start_attack(Cut.new(side_next, 3 if hot else 2))
		"feathers":
			start_attack(Feathers.new(3 if hot else 2))
		"cross":
			start_attack(Cross.new(2 if hot else 1))
		"dive":
			start_attack(Dive.new(2))


## 검사·연습용: 이름으로 공격 하나를 바로 시작한다
func force_attack(k: String, ppos: Vector2) -> void:
	release()
	match k:
		"volley": start_attack(Volley.new())
		"gust": start_attack(Gust.new())
		"rotary": start_attack(Rotary.new())
		"dives": start_attack(Dive.new(3))
		"chase": _flee()
		_: _start_mid(k, ppos, phase == 3)


func player_drag(_p: Vector2) -> Vector2:
	return wind


# ── 추격 (조작·카메라) ─────────────────────────────────
func chase_on() -> bool:
	return run > 0


## 조작 안내를 띄울 때: 첫 구간에 들어서서 미로가 내려올 때까지
func chase_hint() -> bool:
	return run == 1 and not dead and atk is Chase and not atk.again and (atk.phase == "enter" or (atk.phase == "maze" and atk.clock < 2.6))


func chase_y() -> float:
	return RAIL_Y


## 맞았을 때 밀려날 쪽: 길의 가운데
func chase_x(p: Vector2) -> float:
	return atk.path_x(p) if atk is Chase else p.x


func soft_hit(hb: Dictionary) -> bool:
	return run > 0 and str(hb.get("id", "")) == "bolt" and not hb.get("small", false)


func view_zoom() -> float:
	return lerpf(1.0, CHASE_ZOOM * (1.0 - 0.07 * smoothstep(0.0, 1.0, sky.surge)), smoothstep(0.0, 1.0, chase_k))   # 치고 나갈 때 잠깐 더 빠진다


## 카메라가 끌리는 높이 = 어깨 포대 (저격과 미사일이 나오는 곳이라 화면에 있어야 한다). 맴도는 몸을 쫓지 않고 한 곳에 고정한다
func view_focus() -> float:
	return HOME.y + SHOULDER.y


func view_y(y: float, p: Vector2, vh: float) -> float:
	view_h = vh
	var normal := super(y, p, vh)
	return lerpf(normal, chase_cam_y(), smoothstep(0.0, 1.0, chase_k))


func chase_cam_y() -> float:
	return RAIL_Y - view_h * RAIL_VIEW


func view_top() -> float:
	return chase_cam_y() - view_h * 0.5


func wall_y_min() -> float:
	return view_top() + 60.0 if run > 0 else super()


# ── 그림 ───────────────────────────────────────────────
func _put(n: String, i: int, o: Vector2, col := Color.WHITE) -> void:
	var seq: Array = Dots.SEQ[n]
	DotArt.put(self, Dots.SHEET, seq[clampi(i, 0, seq.size() - 1)], o, col)


func _draw() -> void:
	if chase_k > 0.01:
		var k := smoothstep(0.0, 1.0, chase_k)
		sky.draw(self, k, chase_cam_y() - view_h * 0.75, view_h * 1.6)
		if atk is Chase:
			atk.draw_fire(self)
		if back_view:
			sky.draw_bird_trail(self, at.y, k * (1.0 - stall))
			if not dead:
				sky.draw_ship_trail(self, seen_p, k)
	if not back_view and seen_v.length() > 1100.0:     # 빠르게 가를 때의 잔상
		for i in range(2, 0, -1):
			draw_set_transform(at - seen_v * 0.02 * i)
			_draw_ghost(Color(0.45, 0.8, 0.95, 0.3 / i))
	draw_set_transform(at, clampf(hit_roll, -0.09, 0.09))   # 부위끼리는 도트 격자를 지키고, 몸 전체 이동·피격 젖힘만 매끄럽게
	if back_view:
		_draw_back()
	else:
		_draw_front()
	draw_set_transform(Vector2.ZERO)
	if not back_view and run == 0:
		_draw_part_marks()
		if phase == 3 and focus_glow > 0.0:
			for i in [2, 3]:
				if part_alive(i):
					_soft_glow(part_pos(i), SHOULDER_R * 1.5, C_HEART, focus_glow * (0.2 if part_pos(i).distance_to(focus_from) <= focus_reach else 0.07))
	_draw_shards()
	if ink == self:
		draw_front(self)


func draw_front(on: CanvasItem) -> void:
	if not back_view and not dead:
		_draw_muzzles(on)
	super(on)


## 포구의 불꽃: 쏠 방향으로 뻗는 불길이 길어지다가 발사 순간 활짝 터진다. 둥근 탄과 헷갈리지 않게 언제나 뾰족하다
func _draw_muzzles(on: CanvasItem) -> void:
	const FX := CombatArt.DotFx
	for c in glow.size():
		var v := glow[c]
		var f := flash[c]
		if v <= 0.04 and f <= 0.0:
			continue
		var o := cannon_origin(c)
		var a := gun_angle(c) if c < GUN_N * 2 else (seen_p - o).angle()
		var dir := Vector2.from_angle(a)
		if f > 0.0:
			for k in [-0.62, 0.62, 0.0]:
				var long := (30.0 if k == 0.0 else 17.0) * (0.45 + 0.55 * f) * D
				FX.taper(on, o, o + dir.rotated(k) * long, (7.0 * f + 1.0) * D, 0.0, CombatArt.P.AMBER[5 if k == 0.0 else 4])
			FX.taper(on, o, o + dir * 16.0 * f * D, 4.0 * f * D, 0.0, CombatArt.P.AMBER[6])
		if v > 0.04:
			var lick := 1.0 + 0.16 * sin(t * 40.0 + c * 2.1)
			FX.taper(on, o - dir * 3.0 * D, o + dir * (3.0 + 15.0 * v * lick) * D, (2.0 + 5.0 * v) * D, 0.0, CombatArt.P.AMBER[3])
			FX.taper(on, o - dir * 2.0 * D, o + dir * (1.0 + 9.0 * v * lick) * D, (1.0 + 3.0 * v) * D, 0.0, CombatArt.P.AMBER[5])


func _draw_ghost(col: Color) -> void:
	for s in 2:
		_put("wing_l" if s == 0 else "wing_r", pose_frame(s), wing_shift(s), col)
	_put("body", tilt_i, Vector2.ZERO, col)


func _draw_front() -> void:
	var both := cell_dead(0) and cell_dead(1)
	var tick := tilt_i * 3 + int(t * 12.0) % 3
	var ring := tilt_i * 4 + int(t * 8.0) % 4
	if both:
		_put("gone_b", tilt_i, Vector2.ZERO, BODY_TINT)
		_put("jet_low", tick, Vector2.ZERO, Color(0.92, 0.95, 0.98, 1.0))
	else:
		_put("ring_b", ring, Vector2.ZERO, BODY_TINT)
		_put("jet", tick, Vector2.ZERO, Color(0.92, 0.95, 0.98, 1.0))
	_put("wing_l", pose_frame(0), wing_shift(0), BODY_TINT)
	_put("wing_r", pose_frame(1), wing_shift(1), BODY_TINT)
	_draw_guns()
	_put("body", tilt_i, Vector2.ZERO, BODY_TINT)
	_draw_head()
	if chest > 0.05:
		_put("lit", tilt_i, Vector2.ZERO, Color(1, 1, 1, chest))
		var shift := ((turn(CORE_AT) - CORE_AT) / D).round()
		_put("core", int(ceil(chest * 5.0)) - 1, shift)
		if core.flash > 0.0:
			_put("core", int(ceil(chest * 5.0)) - 1, shift, Color(2.0, 2.0, 2.0, core.flash * 0.7))
	for i in 2:
		var sd := shoulder_dead(i)
		_put(("shod%d" if sd else "sho%d") % i, tilt_i, Vector2.ZERO, BODY_TINT if sd else Color.WHITE)
		if part_flash[i + 2] > 0.0 and not sd:
			_put("sho%d" % i, tilt_i, Vector2.ZERO, Color(2.2, 2.2, 2.2, part_flash[i + 2] * 0.7))
	for i in 2:
		var cd := cell_dead(i)
		_put(("dead%d" if cd else "cell%d") % i, tilt_i, Vector2.ZERO, BODY_TINT if cd else Color.WHITE)
		if not cd and part_flash[i] > 0.0:
			_put("cell%d" % i, tilt_i, Vector2.ZERO, Color(2.2, 2.2, 2.2, part_flash[i] * 0.7))
	if both:
		_put("gone_f", tilt_i, Vector2.ZERO, BODY_TINT)
	else:
		_put("ring_f", ring, Vector2.ZERO, BODY_TINT)


## 머리는 몸과 따로 돈다: 늘 기체 쪽을 내려다본다 (눈빛 위압감 유지)
func _draw_head() -> void:
	var i := clampi(tilt_i - int(roundf(look * 1.4)), 0, Dots.TILT.size() - 1)
	var at_neck := turn(HEAD) - HEAD.rotated(Dots.TILT[i])
	var nod := clampf((seen_p.y - at.y) / 1400.0, 0.0, 1.0) * 2.0 + jolt * 0.1
	_put("head", i, (at_neck + Vector2(look * 3.0, nod) + hit_head_snap).round(), Color(0.92, 0.94, 0.98, 1.0))


func on_hit_react(dir: Vector2, tier: int, sync: bool, deferred: bool, knock_amount: float) -> void:
	super(dir, tier, sync, deferred, knock_amount)
	var d := dir.normalized() if dir.length_squared() > 0.01 else Vector2.UP
	var s := signf(d.x) if absf(d.x) > 0.18 else (1.0 if int(t * 60.0) % 2 == 0 else -1.0)
	var roll_kick: float = float([0.0, 0.25, 0.65, 1.05][clampi(tier, 0, 3)]) * s
	var snap_mag: float = [0.0, 1.2, 2.8, 4.5][clampi(tier, 0, 3)]
	if deferred:
		hit_roll_pending = roll_kick
		hit_head_snap = d * snap_mag * 0.45
	else:
		hit_roll_v += roll_kick
		hit_head_snap = d * snap_mag


func release_hitstop() -> void:
	if absf(hit_roll_pending) > 0.0:
		hit_roll_v += hit_roll_pending
		hit_head_snap = react_dir * 4.5
		hit_roll_pending = 0.0
	super()


## 달아오르는 포신: 띠를 따라 빛이 차오른다 (식는 중에는 붉게 남는다)
func _draw_guns() -> void:
	for s in 2:
		var row: Array = Dots.GUNS[pose_frame(s)]
		var sx := -1.0 if s == 0 else 1.0
		var o := wing_shift(s) * D
		for g in GUN_N:
			var v: float = glow[s * GUN_N + g]
			var a := Vector2(row[g][3] * sx, row[g][4]) * D + o
			var b := Vector2(row[g][5] * sx, row[g][6]) * D + o
			if v > 0.02:
				draw_line(a, a.lerp(b, minf(1.0, v)), Color(1.0, 0.83, 0.42, minf(1.0, v + 0.3)), D * 2.0)
			elif cool[s] > 0.0:
				draw_line(a, b, Color(0.85, 0.36, 0.2, minf(0.7, cool[s])), D * 2.0)


func _draw_back() -> void:
	var b := clampi(int(round((bank + 0.14) / 0.07)), 0, 4)
	var name := "back1" if run == 2 or core.broken else "back0"
	if stall < 0.5:
		var fb := clampi(int(round((bank + 0.14) / 0.14)), 0, 2)
		_put("burn1" if name == "back1" else "burn0", fb * 2 + int(t * 14.0) % 2, Vector2.ZERO)
	_put(name, b, Vector2.ZERO)
	if core.flash > 0.0:
		_put(name, b, Vector2.ZERO, Color(2.0, 2.0, 2.0, core.flash * 0.5))
