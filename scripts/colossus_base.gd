extends Node2D
## 모든 콜로서스의 공통 틀. 몸은 배경이라 판정이 없고, 판정은 두 종류뿐이다:
##  1) 공격 판정 — 지금 진행 중인 공격 모듈(atk)과 탄(shots)이 만든다
##  2) 표적 — 외부 시스템(부위)과 장갑+동력 코어(core). 돌진 중에만 충돌한다
## 공통 진행: 페이즈 1 외부 시스템 파괴 → 페이즈 2 개방 연출 → 페이즈 3 동력 코어.
## 공통으로 맡는 것: 공격 일정(쉬는 시간 → 고르기 → 모듈 진행 → 끝), 외부 시스템 체력·손상 단계·약점 표시,
## 탄, 장갑 파편, 이벤트, 죽음. 콜로서스마다 다른 것(모양·표적 위치·공격 고르기·그림)은 아래 "콜로서스마다 채울 것"을 덮어쓴다.
## 외부 시스템 번호는 짝수 = 왼쪽, 홀수 = 오른쪽 (파편이 튀는 방향).

const Ev := preload("res://scripts/ev.gd")
const CombatArt := preload("res://scripts/combat_art.gd")
const Projectiles := preload("res://scripts/projectiles.gd")

const C_HEART := Color(1.0, 0.42, 0.22)          # 약점(외부 시스템·코어)의 빛
const C_TARGET := Color(1.0, 0.3, 0.24)          # 표적 윤곽선 (차지·패리 조준 중에만. 금빛은 패리할 수 있는 것에만 쓴다)
const C_PLATE_EDGE := Color(0.62, 0.3, 0.14)     # 상시 표적 → 달궈진 가장자리
const C_CAVITY := Color(0.10, 0.03, 0.04)
const BODY_TINT := Color(0.84, 0.86, 0.92, 1.0)       # 비타격 본체·잔해 중경 톤 (위압감·순흑 외곽선 보존, 타격 부위·기체·탄막과 분리)
const BODY_TINT_DARK := Color(0.90, 0.91, 0.95, 1.0)  # 이미 어두운 선체(탄막 요새)용 절제 톤

var phase := 1
var t := 0.0
var frame_dt := 0.0                  # 이번 갱신의 월드 시간 (pattern_scale 을 곱하기 전)
var player_driving := false          # 리버스 드라이브 조준·돌진 중 (연발 저격이 다음 발을 기다린다. main 이 채운다)
var dead := false
var death_t := 0.0
var open_t := 0.0
var open_time := 1.6                 # 가슴(코어)이 열리는 연출 시간
var atk = null                       # 진행 중인 공격 모듈 (attacks/attack.gd) 또는 null
var lingering: Array = []            # 자리를 내준 공격 모듈들: 판정·그림은 남아 끝날 때까지 돌고, 그동안 다음 공격이 시작된다
var _stepping_linger = null          # 지금 진행 중인 lingering 모듈 (그 모듈이 finish_attack 을 부르면 목록에서만 빠진다)
var next_t := 2.5                    # 다음 공격까지 남은 시간
var attack_gap := Vector2(1.0, 1.8)  # 공격 사이 쉬는 시간 (범위)
var hold_attacks := false            # true 인 동안(플레이어가 발판 위) 새 공격을 시작하지 않는다
var bolt_speedup := 0.1              # 외부 시스템 하나 부술 때마다 탄 속도 +10%
var bolt_speedup_core := 0.15        # 최종 페이즈 추가 가속
var level := 0                       # 스테이지 순번 (0부터). 뒤 스테이지일수록 같은 패턴도 조금씩 어려워진다
const LEVEL_SPEEDUP := 0.06          # 스테이지 하나마다 탄 속도 +6%
var core_assist_r := 200.0           # 에임 어시스트가 보는 코어 반지름
var part_hp: Array[int] = []
var part_flash: Array[float] = []
var part_stage: Array[int] = []      # 외부 시스템 손상 단계 0~3 (남은 체력 75/50/25%)
var shots := Projectiles.new()       # 탄
var core = null                      # 장갑 + 동력 코어 (armored_core.gd)
var shards: Array[Dictionary] = []   # 떨어져 나가는 장갑 조각
var events: Array[Dictionary] = []   # main.gd 가 매 프레임 꺼내 처리 (흔들림/사운드)
var strike_glow := false             # 플레이어가 공격 돌진 중 = 타격점이 드러난다
var focus_glow := 0.0                # 방향 지정·차지 중: 노릴 수 있는 표적 강조 (0~1)
var focus_from := Vector2.ZERO       # 강조 기준 위치(플레이어)
var aim_from := Vector2.ZERO         # 플레이어 위치와 조준 방향 (main 이 매 프레임): 겨눈 쪽 표적의 테두리가 조금 더 밝다
var aim_dir := Vector2.UP
const IDLE_LOOK := Vector2(0, -1200)   # 플레이어를 모를 때 바라보는 전장 한가운데
var look_at := IDLE_LOOK       # 플레이어 위치 (그림 전용: 대기 모션이 바라본다. 판정에는 쓰지 않는다)
var drive_aim := false              # 플레이어가 패리 후 리버스 드라이브를 겨누는 중 (main 이 매 프레임). 드라이브로만 열리는 표적이 쓴다 (반응로)
var view_c := Vector2(0, -1500)        # 화면 가운데 (main 이 매 프레임): 멀리 있는 배경 몸체(모함)를 원근으로 그릴 때 쓴다
var hp_seen := -1.0                          # 지난 프레임의 체력 합 (깎였는지 본다, -1 = 아직 모름)
var focus_reach := 0.0               # 이 거리 안의 표적은 더 밝게
# 움찔 (v1.00): 큰 일격(리버스 드라이브급)을 맞으면 몸이 떨리고, 진행 중인 패턴이 잠깐 느려졌다가 원래 속도로 돌아온다 (끊기지는 않는다)
const FLINCH_TIME := 1.0             # 느려지는 시간 (끝으로 갈수록 원래 속도로)
const FLINCH_SLOW := 0.4             # 막 맞았을 때 패턴 속도
const FLINCH_CD := 2.5               # 연달아 움찔하지 않게
const FLINCH_DMG := 8                # 이만큼 이상의 일격이면 움찔
var flinch_t := 0.0
var flinch_cd := 0.0
var flinch_on_hit := true            # false 면 피해로는 움찔하지 않는다 (위성: 결계에 금이 갈 때만)

# 반동: 맞은 쪽으로 몸이 밀렸다 돌아오고 잠깐 밝아진다. 그림만 움직인다 (판정·탄·발사 위치는 상수 좌표라 그대로)
const RECOIL_BACK := 11.0            # 돌아오는 빠르기 (클수록 빨리)
const RECOIL_HEAVY_BACK := 7.2       # 큰 일격(MAX)의 대반동은 육중하게 버티다 돌아온다
const DOT := 1.0 / 0.27              # 도트 한 칸
var recoil := Vector2.ZERO

# 비주얼 피격 리액션 (판정·패턴과 완전히 분리: flinch_on_hit = false 보스도 묵직하게 반응한다)
var react_flash := 0.0               # 0..1 국소 고대비 피격 점멸
var react_tint := Color(1.0, 0.96, 0.9)
var react_jolt := 0.0                # 해방 뒤 잔여 몸체 떨림 (0..1)
var react_jolt_t := 0.0
var react_dir := Vector2.UP
var react_sync := false              # true = 동조 절단(좌우 고주파 경련), false = 패리 분쇄(충격 방향 대반동)
var react_tilt := 0.0                # 시각적 몸체 젖힘 (라디안)
var react_tilt_v := 0.0
var react_vibe := 0.0                # 히트스톱 압축 구간 고주파 진동 진폭(px)
var react_vibe_t := 0.0
var react_knock := Vector2.ZERO      # 히트스톱 해제 순간 터질 대반동
var react_tilt_kick := 0.0

var ink: CanvasItem = self           # 공격 예고·탄을 그릴 판. 전투에서는 main 이 도트 판을 넣어 준다 (시험에서는 보스 몸 위)


## 지금 퍼지는 투명한 왜곡 고리 (최대 2개): 가운데 x, y, 반지름, 미는 도트 수. 약점이 열려 있음을 알린다 (공격이 아니다)
func warp_rings() -> Array[Vector4]:
	return []


func draw_front(on: CanvasItem) -> void:
	for a in active_attacks():
		a.draw()
	shots.draw_tails(on)
	if on == self: shots.draw_bodies(self)


func draw_shots(on: CanvasItem) -> void:
	shots.draw_bodies(on)


func reset() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST      # 탄·광선·손상 도트가 카메라 축소에서도 번지지 않게
	phase = 1
	open_t = 0.0
	dead = false
	death_t = 0.0
	atk = null
	lingering.clear()
	next_t = 2.5
	flinch_t = 0.0
	flinch_cd = 0.0
	recoil = Vector2.ZERO
	react_flash = 0.0
	react_tint = Color(1.0, 0.96, 0.9)
	react_jolt = 0.0
	react_jolt_t = 0.0
	react_dir = Vector2.UP
	react_sync = false
	react_tilt = 0.0
	react_tilt_v = 0.0
	react_vibe = 0.0
	react_vibe_t = 0.0
	react_knock = Vector2.ZERO
	react_tilt_kick = 0.0
	position = Vector2.ZERO
	rotation = 0.0
	self_modulate = Color.WHITE
	part_hp.clear()
	part_flash.clear()
	part_stage.clear()
	for i in part_count():
		part_hp.append(part_max_hp(i))
		part_flash.append(0.0)
		part_stage.append(0)
	shots.clear()
	shards.clear()
	events.clear()
	if core != null:
		core.reset()
	hp_seen = -1.0
	p_hurt_t = 0.0
	p_sync = false
	dry_t = 0.0
	camp_at = Vector2.INF
	camp_t = 0.0
	pick_note = ""
	queue_redraw()


func emit(type: int, pos: Vector2, extra := {}) -> void:
	var ev := {"type": type, "pos": pos}
	ev.merge(extra)
	events.append(ev)


# ── 패턴 고르기 공통 도구 ──────────────────────────────
# 원칙: 탄막은 플레이어를 겨누지 않고 정해진 방향·공간을 채운다 (방향은 정해진 선택지 중 플레이어 쪽).
#       근접은 날아오는 탄이 걷힌 뒤에만. 패턴은 플레이어가 있는 구역에 맞는 것이 자주 나온다 (zone 가중치).
const DIRS_DOWN := [PI * 0.5, PI * 0.5 - 0.7, PI * 0.5 + 0.7, 0.15, PI - 0.15]   # 아래 · 오른아래 · 왼아래 · 오른쪽 · 왼쪽
const CLEAR_R := 900.0               # 근접은 플레이어 이 거리 안으로 다가오는 탄이 없을 때만


## 정해진 방향(dirs) 중 from → to 에 가장 가까운 것
static func nearest_dir(from: Vector2, to: Vector2, dirs: Array) -> float:
	var want := (to - from).angle()
	var best: float = dirs[0]
	for d in dirs:
		if absf(angle_difference(float(d), want)) < absf(angle_difference(best, want)):
			best = d
	return best


## 플레이어 가까이(CLEAR_R) 다가오는 적 탄이 없고, 패리 불가 고리도 퍼지고 있지 않은가 (근접을 시작해도 되는가)
func shots_clear(ppos: Vector2) -> bool:
	if is_lingering("rings"):
		return false
	for k in shots.size():
		if shots.mine[k] == 1 or shots.grp[k] == Projectiles.STRAY:   # 견제 사격 한 발은 근접을 막지 않는다 (막으면 견제가 이어지는 동안 근접이 영영 못 나온다)
			continue
		var d: Vector2 = ppos - shots.pos[k]
		if d.length() < CLEAR_R and d.dot(shots.vel[k]) > 0.0:
			return false
	return true


## 플레이어 둘레 r 안에 있는 적 탄 수 (화면이 탄으로 꽉 찼는지)
func shots_near(ppos: Vector2, r: float) -> int:
	var n := 0
	for k in shots.size():
		if shots.mine[k] != 1 and ppos.distance_to(shots.pos[k]) < r:
			n += 1
	return n


## 가중치 뽑기 {종류: 가중치}. avoid(직전 패턴)는 가중치를 크게 줄인다
static func weighted_pick(w: Dictionary, avoid := "") -> String:
	var total := 0.0
	for k in w:
		total += float(w[k]) * (0.15 if k == avoid else 1.0)
	var r := randf() * total
	for k in w:
		r -= float(w[k]) * (0.15 if k == avoid else 1.0)
		if r <= 0.0:
			return k
	return w.keys()[0]


# ── 플레이어 읽기 (docs/DESIGN_pattern_framework.md 4·5장): 위치 구역 하나 + 상황 하나로 패턴 가중치를 고른다 ──
const DEFAULT_ARENA_HALF := 1450.0   # 표준 전장 반폭 (가로 2900px, 기존 2300px 대비 +26%)
const WALL_X := DEFAULT_ARENA_HALF   # 경기장 양옆 벽 기본값 (보스별은 arena_half() 사용)


## 이 스테이지의 좌우 전장 반폭 (px). 천장 샤프트형 보스(지핵 굴착기)는 1150으로 덮어쓴다
func arena_half() -> float:
	return DEFAULT_ARENA_HALF
const ZONE_WALL := 300.0             # 양옆 벽 이 거리 안 = 구석
const ZONE_FLOOR := 400.0            # 용암 위 이 거리 안 = 구석
const ZONE_NEAR := 950.0             # 가장 가까운 표적까지 차지 강습 한 번 거리 = 가까움
const CROWD_DIST := 1300.0
const CROWD_SHOTS := 30                  # 둘레에 적 탄이 이보다 많다 = 탄 많음
const HURT_REST := 1.5               # 크게 맞은 뒤 이 동안 = 방금 맞음
const DRY_TIME := 10.0               # 보스 체력이 이만큼 그대로 = 딜이 막힘
const CAMP_R := 300.0
const CAMP_TIME := 4.0               # CAMP_R 안에 이만큼 머묾 = 한자리
const ANSWER_GAP := 0.6              # 서로 다른 답(패리 ↔ 회피)을 요구하는 순간 사이의 최소 간격
var p_hurt_t := 0.0                  # 플레이어가 방금 크게 맞음 (main 이 HURT_REST 로 채운다)
var p_sync := false                  # 동조가 차 있음 (main 이 매 프레임)
var dry_t := 0.0                     # 보스 체력이 줄지 않은 시간
var camp_at := Vector2.INF
var camp_t := 0.0
var pick_note := ""                  # 방금 고른 수가 맡은 자리 (플레이 기록용)


func _read_player(dt: float, ppos: Vector2) -> void:
	p_hurt_t = maxf(0.0, p_hurt_t - dt)
	dry_t += dt
	camp_t += dt
	if camp_at.distance_to(ppos) > CAMP_R:
		camp_at = ppos
		camp_t = 0.0


## 플레이어가 있는 구역: corner(벽·용암 곁) / near(표적이 차지 강습 거리 안) / far
func zone(ppos: Vector2) -> String:
	if absf(ppos.x) > arena_half() - ZONE_WALL or ppos.y > -ZONE_FLOOR:
		return "corner"
	return "near" if target_pos(ppos).distance_to(ppos) <= ZONE_NEAR else "far"


## 지금 상황 하나 (위에 있는 것이 먼저): crowd 탄 많음 / hurt 방금 맞음 / sync 동조 / dry 딜이 막힘 / camp 한자리 / "" 보통
func situation(ppos: Vector2) -> String:
	if shots_near(ppos, CROWD_DIST) > CROWD_SHOTS:
		return "crowd"
	if p_hurt_t > 0.0:
		return "hurt"
	if p_sync:
		return "sync"
	if dry_t >= DRY_TIME:
		return "dry"
	return "camp" if camp_t >= CAMP_TIME else ""


## 후보 {종류: {ok, w, zone: {구역: 배수}, sit: {상황: 배수}}} 중 하나. ok 가 false 면 빠지고(공정함은 배수로 풀지 않는다),
## 배수는 구역 0.3~1.5, 상황 0.5~2 안이라 0 이 되는 후보가 없다. 남은 후보가 없으면 ""
func pick_move(moves: Dictionary, ppos: Vector2, avoid := "") -> String:
	var z := zone(ppos)
	var s := situation(ppos)
	var w := {}
	for k in moves:
		var m: Dictionary = moves[k]
		if not m.get("ok", true):
			continue
		w[k] = float(m.get("w", 1.0)) * clampf(float(m.get("zone", {}).get(z, 1.0)), 0.3, 1.5) \
			* clampf(float(m.get("sit", {}).get(s, 1.0)), 0.5, 2.0)
	return "" if w.is_empty() else weighted_pick(w, avoid)


## lead 초 뒤에 답을 요구하는 공격을 지금 시작해도 되는가: 이미 다가오는 공격의 답과 ANSWER_GAP 이상 떨어져야 한다
func answer_clear(lead: float, ppos: Vector2) -> bool:
	for a in active_attacks():
		for at in a.answer_times(ppos):
			if absf(float(at) - lead) < ANSWER_GAP:
				return false
	return true


## 지금 공격 종류 ("" = 쉬는 중). 튜토리얼·HUD·디버그가 읽는다
func attack_kind() -> String:
	return "" if atk == null else atk.kind


func start_attack(a) -> void:
	a.boss = self
	atk = a


## 공격이 끝나면 쉬는 시간을 정한다. (자리를 내준 모듈이 끝나면 목록에서 빠지기만 한다)
func finish_attack() -> void:
	if _stepping_linger != null:
		lingering.erase(_stepping_linger)
		return
	atk = null
	_on_attack_finished()
	next_t = randf_range(attack_gap.x, attack_gap.y)


## 지금 공격이 판정은 남긴 채 자리를 내준다 (퍼져 나가는 고리, 올라가는 프레스 등). 쉬는 시간 뒤 다음 공격이 시작된다
func detach_attack() -> void:
	if atk == null:
		return
	lingering.append(atk)
	finish_attack()


## 다른 공격과 겹쳐 도는 보조 공격을 시작한다 (자리를 차지하지 않는다. 끝나면 스스로 빠진다)
func start_side(a) -> void:
	a.boss = self
	lingering.append(a)


## 자리를 내준 공격 중 kind 가 남아 있는가
func is_lingering(kind: String) -> bool:
	for a in lingering:
		if a.kind == kind:
			return true
	return false


## 진행 중·자리를 내준 공격 모듈 모두 (판정·그리기용)
func active_attacks() -> Array:
	var out := lingering.duplicate()
	if atk != null:
		out.append(atk)
	return out


## 저격 끊기: PERFECT 리버스 드라이브 이상의 일격이 저격을 준비하던 시스템에 꽂히면 그 저격을 접는다 (연발은 남은 발까지).
## 끊었으면 포구 자리, 아니면 Vector2.INF (main.gd 가 부른다)
func jam_snipe(hit: Dictionary) -> Vector2:
	for a in active_attacks():
		if a.kind != "snipe" or not a.jammed_by(hit):
			continue
		set_glow(a.part, 0.0)
		if a == atk:
			finish_attack()
		else:
			lingering.erase(a)
		return a.origin
	return Vector2.INF


## 발사점의 충전 빛 (보스마다 그린다)
func set_glow(_c: int, _v: float) -> void:
	pass


## 이 일격이 저격을 쏘는 시스템(part)에 맞았는가
func hits_sniper(hit: Dictionary, part: int) -> bool:
	return hit.get("kind", "") == "part" and int(hit["idx"]) == part


# ── 진행 ───────────────────────────────────────────────
func step(dt: float, ppos: Vector2) -> void:
	t += dt
	frame_dt = dt                              # 패턴 속도를 따르지 않아야 하는 박자(저격)가 읽는다
	look_at = look_at.lerp(IDLE_LOOK if hold_attacks else ppos, 1.0 - exp(-2.0 * dt))   # 발판 위에서 대기 중인 플레이어는 아직 알아채지 못한다
	if core != null:
		core.step(dt)
	_step_shards(dt)
	_watch_hp()
	_read_player(dt, ppos)
	for i in part_flash.size():
		part_flash[i] = maxf(0.0, part_flash[i] - dt * 4.0)
	_step_effects(dt)
	react_flash = move_toward(react_flash, 0.0, dt * 5.2)
	if react_jolt > 0.0:
		react_jolt = move_toward(react_jolt, 0.0, dt * 2.8)
		react_jolt_t += dt
	else:
		react_jolt_t = 0.0
	if absf(react_tilt) > 0.0004 or absf(react_tilt_v) > 0.001:
		react_tilt_v += (-140.0 * react_tilt - 14.0 * react_tilt_v) * dt
		react_tilt += react_tilt_v * dt
		if absf(react_tilt) < 0.0004 and absf(react_tilt_v) < 0.004:
			react_tilt = 0.0
			react_tilt_v = 0.0
	var back_rate := lerpf(RECOIL_BACK, RECOIL_HEAVY_BACK, clampf(recoil.length() / 90.0, 0.0, 1.0))
	recoil *= exp(-back_rate * dt)
	if recoil.length() < DOT * 0.5:
		recoil = Vector2.ZERO
	_apply_recoil()
	if dead:
		death_t += dt
		queue_redraw()
		return
	if phase == 2:
		open_t += dt
		if open_t >= open_time:
			phase = 3
			emit(Ev.CORE_READY, core.center)
	_step_phase(dt)
	for p in shots.step(dt, ppos, target_pos(ppos)):
		emit(Ev.BOLT_POP, p)
	for h in shots.take_hits(self):              # 반사된 탄이 표적에 닿음 → main 이 피해를 준다
		emit(Ev.REFLECT_HIT, h["pos"], h)
	var adt := dt * pattern_scale()              # 패턴 진행 (움찔하면 잠깐 느려진다). 날아가는 탄은 그대로
	flinch_t = maxf(0.0, flinch_t - dt)
	flinch_cd = maxf(0.0, flinch_cd - dt)
	var fk := flinch_t / FLINCH_TIME             # 몸 떨림 (그림만: 판정은 상수 좌표라 그대로)
	position += Vector2(sin(t * 71.0), cos(t * 53.0)) * 9.0 * fk * fk
	for a in lingering.duplicate():
		_stepping_linger = a
		a.t += adt
		a.step(adt, ppos)
	_stepping_linger = null
	if atk == null:
		if hold_attacks:
			next_t = maxf(next_t, 1.2)         # 날아오른 뒤 잠시 여유를 준다
		next_t -= adt
		if next_t <= 0.0 and lingering.size() >= 2:    # 동시에 도는 패턴은 둘까지 (docs/RULES.md 5장): 자리를 내준 패턴이 둘이면 하나가 끝날 때까지 기다린다
			next_t = 0.1
		elif next_t <= 0.0:
			_choose(ppos)
	else:
		atk.t += adt
		atk.step(adt, ppos)
	queue_redraw()


## 맞은 쪽(dir)으로 몸을 amount 만큼 민다. 바로 밀린 자리에 서서, 멈춤이 풀리면 돌아온다
func knock(dir: Vector2, amount: float) -> void:
	if amount > recoil.length():
		recoil = dir.normalized() * amount
	_apply_recoil()


## 타격 비주얼 리액션 진입. deferred = true 면 히트스톱 동안 제자리 압축 떨림·점멸을 유지하다 release_hitstop 에서 해방한다
func on_hit_react(dir: Vector2, tier: int, sync: bool, deferred: bool, knock_amount: float) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.01 else Vector2.UP
	react_dir = d
	react_sync = sync
	react_tint = Color(0.55, 1.0, 1.0) if sync else Color(1.0, 0.95, 0.85)
	var fl: float = [0.22, 0.45, 0.82, 1.0][clampi(tier, 0, 3)]
	var jl: float = [0.10, 0.24, 0.65, 1.0][clampi(tier, 0, 3)]
	react_flash = maxf(react_flash, fl)
	react_jolt = maxf(react_jolt, jl)
	react_jolt_t = 0.0
	var tilt_sign := signf(d.x) if absf(d.x) > 0.18 else (1.0 if int(t * 60.0) % 2 == 0 else -1.0)
	var tilt_mag: float = float([0.0, 0.10, 0.24, 0.36][clampi(tier, 0, 3)]) * tilt_sign
	if deferred:
		react_vibe = maxf(react_vibe, 13.0 if tier >= 3 else 7.5)
		react_vibe_t = 0.0
		knock(d, knock_amount * 0.34)
		if knock_amount > react_knock.length():
			react_knock = d * knock_amount
		react_tilt_kick = tilt_mag
	else:
		react_tilt_v += tilt_mag
		knock(d, knock_amount)
	_apply_recoil()
	queue_redraw()


## 히트스톱 압축 구간: 보스 본체가 제자리에서 팽팽히 진동하며 고대비 점멸을 유지한다
func step_hitstop(delta: float) -> void:
	if react_vibe <= 0.0 and react_flash <= 0.0:
		return
	react_vibe_t += delta
	react_flash = maxf(0.72 if react_vibe >= 10.0 else 0.5, react_flash - delta * 1.4)
	_apply_recoil()
	queue_redraw()


## 히트스톱 해제 순간: 눌려 있던 대반동·몸체 젖힘이 한꺼번에 터져 나간다
func release_hitstop() -> void:
	react_vibe = 0.0
	if react_knock != Vector2.ZERO:
		knock(react_knock, react_knock.length())
		react_knock = Vector2.ZERO
	if absf(react_tilt_kick) > 0.0:
		react_tilt_v += react_tilt_kick
		react_tilt_kick = 0.0
	_apply_recoil()
	queue_redraw()


## 바닥에 선 거대 보스만 피격 시 밑동 기준으로 살짝 젖혀진다 (관측자·요새·크라켄이 1.0 반환)
func _hit_tilt_gain() -> float:
	return 0.0


## 연출·교대 등 공격할 대상이 없는 구간에는 콤보 타이머를 일시 정지한다 (모함 편대 교대 등)
func combo_paused() -> bool:
	return false


## 대기 중 몸 전체의 느린 흔들림. 부위의 느린 움직임은 도트 한 칸씩 넘어가 초당 몇 번만 바뀌므로 끊겨 보인다.
## 부위끼리는 칸을 맞춘 채 몸의 자리만 매끄럽게 옮기면 매 프레임 바뀐다 (tests/measure/boss_motion.gd 로 잰다)
func sway() -> Vector2:
	return Vector2.ZERO


## 바닥에 선 보스의 흔들림: 용암으로 살짝 가라앉았다 돌아온다. 위로는 뜨지 않아 발밑에 틈이 생기지 않는다
func sink(depth: float, speed: float) -> Vector2:
	return Vector2(0.0, depth * 0.5 * (1.0 - cos(t * speed)))


func _apply_recoil() -> void:
	var vibe := Vector2.ZERO
	if react_vibe > 0.0:
		var side := react_dir.orthogonal()
		if react_sync:
			vibe = side * sin(react_vibe_t * 175.0) * react_vibe
		else:
			vibe = react_dir * (sin(react_vibe_t * 160.0) * 0.65 + 0.35) * react_vibe + side * cos(react_vibe_t * 131.0) * react_vibe * 0.55
	var jolt_off := Vector2.ZERO
	if react_jolt > 0.0 and react_vibe <= 0.0:
		var jk := react_jolt * react_jolt
		if react_sync:
			jolt_off = react_dir.orthogonal() * sin(react_jolt_t * 118.0) * 18.0 * jk
		else:
			jolt_off = Vector2(sin(react_jolt_t * 83.0), cos(react_jolt_t * 67.0)) * 14.0 * jk
	position = recoil + (Vector2.ZERO if dead else sway()) + vibe + jolt_off
	rotation = clampf(react_tilt * _hit_tilt_gain(), -0.042, 0.042)
	var boost := recoil.length() / 95.0 + react_flash * 1.45
	var tint := Color.WHITE.lerp(react_tint, clampf(react_flash, 0.0, 1.0))
	self_modulate = Color(tint.r * (1.0 + boost), tint.g * (1.0 + boost), tint.b * (1.0 + boost), 1.0)


## 움찔: 몸이 떨리고 패턴이 잠깐 느려진다 (FLINCH_CD 안에는 다시 안 함, force = 쿨다운 무시)
func flinch(force := false) -> void:
	if dead or (flinch_cd > 0.0 and not force):
		return
	flinch_t = FLINCH_TIME
	flinch_cd = FLINCH_CD


## 지금 패턴이 흘러가는 속도 (1 = 평소, 움찔 직후 FLINCH_SLOW 에서 1 로)
func pattern_scale() -> float:
	return lerpf(1.0, FLINCH_SLOW, flinch_t / FLINCH_TIME)


## 게이지 값 (남은 체력, 전체, 보호 몫이 끝나는 지점). 기본 = 외부 시스템 합 + 코어 장갑, 외부 시스템이 다 부서지면 코어가 열린다
func gauge_values() -> Vector3:
	if core == null:
		return Vector3.ZERO
	var hp := 0.0
	var full := 0.0
	for i in part_count():
		hp += maxf(0.0, float(part_hp[i])) if i < part_hp.size() else 0.0
		full += part_max_hp(i)
	return Vector3(hp + core.armor_hp, full + core.armor_max, core.armor_max)


## 체력이 깎인 순간 "피해 없이 지난 시간"을 되돌린다
func _watch_hp() -> void:
	if core == null:
		return
	var hp := gauge_values().x
	if hp < hp_seen - 0.01:
		dry_t = 0.0
	hp_seen = hp


func _step_shards(dt: float) -> void:
	for sd in shards.duplicate():
		var v: Vector2 = sd["vel"]
		v.y += 1400.0 * dt
		sd["vel"] = v
		var sp: Vector2 = sd["pos"] + v * dt
		sd["pos"] = sp
		sd["rot"] = float(sd["rot"]) + float(sd["rotv"]) * dt
		if sp.y > 40.0:                        # 용암에 떨어져 사라진다
			shards.erase(sd)


func die() -> void:
	dead = true
	death_t = 0.0
	atk = null
	lingering.clear()
	shots.clear()


# ── 외부 시스템 ────────────────────────────────────────
func part_alive(i: int) -> bool:
	return part_hp[i] > 0


## 지금 노리고 칠 수 있는 부위인가 (살아 있고 전장에 나와 있다). 모함은 출격 전 격납고의 드론을 빼낸다
func part_targetable(i: int) -> bool:
	return part_alive(i)


func parts_left() -> int:
	var n := 0
	for hp in part_hp:
		if hp > 0:
			n += 1
	return n


## 외부 시스템 피해. 손상 단계가 오르면 조각이 튀고, 부서지면 떨어져 나가며(그 부위를 쓰던 공격은 끊김),
## 다 부서지면 가슴(코어)이 열린다. 부서지면 true
func damage_part(i: int, dmg: int) -> bool:
	if not part_alive(i):
		return false
	part_flash[i] = 1.0
	if part_hp[i] - dmg > 0:
		part_hp[i] -= dmg
		var st := _part_stage_of(i)
		if st > part_stage[i]:
			part_stage[i] = st
			emit(Ev.PART_STAGE, part_pos(i), {"stage": st})
			if st == 3:
				_spawn_shard(part_pos(i), 26.0, Vector2((1.0 if i % 2 == 1 else -1.0) * 240.0, -320.0))
		return false
	var pos := part_pos(i)
	_on_part_broken(i)
	if atk != null and atk.part == i and not atk.outlives_part:   # 이 부위를 쓰던 공격은 끊긴다
		finish_attack()
	part_hp[i] = 0
	emit(Ev.PART_BREAK, pos)
	if _should_open():
		phase = 2
		open_t = 0.0
		atk = null
		lingering.clear()
		next_t = open_time + 1.0
		emit(Ev.CORE_OPEN, core.center)
	return true


## 외부 시스템이 이만큼 부서지면 코어가 열린다 (기본: 전부. 탄막 요새는 대구경 포대 하나)
func _should_open() -> bool:
	return parts_left() == 0


func _part_stage_of(i: int) -> int:
	var f := float(part_hp[i]) / part_max_hp(i)
	if f <= 0.25:
		return 3
	if f <= 0.5:
		return 2
	if f <= 0.75:
		return 1
	return 0


func _spawn_shard(pos: Vector2, size: float, v: Vector2) -> void:
	var pts := PackedVector2Array([Vector2(-size, -size * 0.6), Vector2(size * 0.8, -size * 0.8), Vector2(size, size * 0.5), Vector2(-size * 0.5, size)])
	shards.append({"pos": pos, "vel": v, "rot": 0.0, "rotv": randf_range(-5.0, 5.0), "pts": pts})


## 탄 속도 배율: 외부 시스템을 부술수록, 최종 페이즈일수록 빨라진다
func bolt_mult() -> float:
	return (1.0 + bolt_speedup * (part_count() - parts_left()) + (bolt_speedup_core if phase == 3 else 0.0)) * (1.0 + LEVEL_SPEEDUP * level)


## HUD 화살표가 가리킬 다음 표적 (반사된 탄도 이곳을 향한다)
func target_pos(from: Vector2) -> Vector2:
	if phase >= 2:
		return core.center
	var best: Vector2 = core.center
	var best_d := INF
	for i in part_count():
		if part_targetable(i) and part_pos(i).distance_to(from) < best_d:
			best_d = part_pos(i).distance_to(from)
			best = part_pos(i)
	return best


# ── 플레이어 공격 판정 ─────────────────────────────────
## 원(p, r)이 닿은 표적. 페이즈 1은 외부 시스템, 페이즈 2(열리는 중)·3은 동력 코어(장갑). {kind, idx?, n}
## v0.47: 열리는 중에도 코어가 보이므로 맞는다 (전에는 돌진이 그대로 통과했다)
func strike_hit(p: Vector2, r: float) -> Dictionary:
	if dead:
		return {}
	if phase == 1:
		var best := {}
		var best_d := INF
		for i in part_count():
			if not part_targetable(i):
				continue
			var d := p.distance_to(part_pos(i))
			if d < r + part_radius(i) and d < best_d:
				best_d = d
				var n := p - part_pos(i)
				best = {"kind": "part", "idx": i, "n": n.normalized() if n.length() > 0.1 else Vector2.UP}
		return best
	return core.hit(p, r)


## 에임 어시스트용 표적 목록 (중심, 반지름). 요격할 수 있는 공격(프레스 등)은 임시 표적을 더한다 (from = 플레이어 위치)
func assist_targets(from := Vector2.ZERO) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if dead:
		return out
	if phase == 1:
		for i in part_count():
			if part_targetable(i):
				out.append({"pos": part_pos(i), "r": part_radius(i)})
	else:
		out.append({"pos": core.center, "r": core_assist_r})
	for a in active_attacks():
		a.assist_targets(from, out)
	return out


# ── 적 공격 판정 ───────────────────────────────────────
## 플레이어(ppos) 근처의 활성 공격 판정들. push = 플레이어가 밀려나는 방향
func hitboxes(ppos: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if dead:
		return out
	for a in active_attacks():
		a.hitboxes(ppos, out)
	shots.hitboxes_near(ppos, 200.0, out)
	return out


## 차지 강습으로 요격할 수 있는 공격 판정 ({} = 없음). 여러 공격이 동시에 요격 가능하면(크라켄 촉수 둘) 플레이어에 닿은 것을 먼저
func clash_box(ppos: Vector2) -> Dictionary:
	if dead:
		return {}
	var first := {}
	var gap := INF                                       # 가장 가까운 판정까지 남은 거리 (모든 판정이 알려 줄 때만 남긴다)
	for a in active_attacks():
		var hb: Dictionary = a.clash_box(ppos)
		if hb.is_empty():
			continue
		if overlaps(hb, ppos, 12.0):
			return hb
		gap = minf(gap, float(hb.get("gap", 0.0)))
		if first.is_empty():
			first = hb
	if first.has("gap"):
		first["gap"] = gap
	return first


## 지형이 된 공격(불타는 항적)에 닿았는가 → 밀려날 방향, 아니면 ZERO
func wall_hit(p: Vector2, r: float) -> Vector2:
	if not dead:
		for a in active_attacks():
			var push: Vector2 = a.wall_hit(p, r)
			if push != Vector2.ZERO:
				return push
	return Vector2.ZERO


## 패리 불가 공격(레이저 등) 판정 → 밀려날 방향, 안 맞으면 ZERO
func beam_hit(p: Vector2, r: float) -> Vector2:
	if dead:
		return Vector2.ZERO
	for a in active_attacks():
		if a.dodged:
			continue
		var push: Vector2 = a.beam_hit(p, r)
		if push != Vector2.ZERO:
			return push
	return Vector2.ZERO


## p 에 닿은 보라 줄기 중 퍼펙트 회피로 흡수할 수 있는(가는) 것이 있는가 — 두꺼운 줄기는 완전 동조가 안 된다 (attack.absorbable)
func beam_absorbable(p: Vector2, r: float) -> bool:
	for a in active_attacks():
		if not a.dodged and a.absorbable() and a.beam_hit(p, r) != Vector2.ZERO:
			return true
	return false


## 패리 불가 판정을 p 에서 퍼펙트 회피했다(완전 동조): 닿은 공격의 에너지를 빨아들여 사라진다 (여러 줄기 공격은 그 줄기만)
## 돌려주는 값 = 빨아들인 줄기 위의 점들 (플레이어 둘레 ABSORB_REACH 안). 빨아들이기 전·후 판정을 비교해 그 줄기에만 있던 점을 고른다
func mark_beam_dodged(p: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for a in active_attacks():
		if not a.dodged and a.absorbable() and a.beam_hit(p, r) != Vector2.ZERO:
			var before := _strand_points(a, p)
			a.mark_dodged(p, r)
			for q in before:
				if a.dodged or a.beam_hit(q, ABSORB_PROBE) == Vector2.ZERO:
					out.append(q)
	out = _merge_close(out, ABSORB_GRID * 1.15)  # 선 양쪽에 두 줄로 잡힌 점을 하나로 (줄기 한가운데로)
	if out.size() > ABSORB_MAX:                  # 너무 많으면 고르게 솎는다
		var thin := PackedVector2Array()
		var k := float(out.size()) / ABSORB_MAX
		for j in ABSORB_MAX:
			thin.append(out[int(j * k)])
		out = thin
	return out


const ABSORB_REACH := 720.0
const ABSORB_GRID := 40.0
const ABSORB_PROBE := 26.0
const ABSORB_MAX := 80


## 가까운 점끼리 평균내어 하나로
static func _merge_close(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	var sums: Array[Vector2] = []
	var cnt: Array[int] = []
	for q in pts:
		var hit := -1
		for j in sums.size():
			if (sums[j] / cnt[j]).distance_to(q) < d:
				hit = j
				break
		if hit < 0:
			sums.append(q)
			cnt.append(1)
		else:
			sums[hit] += q
			cnt[hit] += 1
	var out := PackedVector2Array()
	for j in sums.size():
		out.append(sums[j] / cnt[j])
	return out


## 공격 a 의 보라 판정이 지나는 점들 (p 둘레를 격자로 훑는다. 흡수 순간에 한 번만 부른다)
func _strand_points(a, p: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := int(ABSORB_REACH / ABSORB_GRID)
	for gx in range(-n, n + 1):
		for gy in range(-n, n + 1):
			var q := p + Vector2(gx, gy) * ABSORB_GRID
			if q.distance_squared_to(p) <= ABSORB_REACH * ABSORB_REACH and a.beam_hit(q, ABSORB_PROBE) != Vector2.ZERO:
				out.append(q)
	return out


## 이 판정은 이미 회피 무적으로 통과한 것인가 (탄 하나 / 공격 모듈)
func hb_dodged(hb: Dictionary) -> bool:
	if hb.has("idx"):
		var i: int = hb["idx"]
		return i < shots.dodged.size() and shots.dodged[i] == 1
	var src = hb.get("src", null)
	return src != null and src.dodged


func mark_hb_dodged(hb: Dictionary) -> void:
	if hb.has("idx"):
		var i: int = hb["idx"]
		if i < shots.dodged.size():
			shots.dodged[i] = 1
	elif hb.get("src", null) != null:
		hb["src"].dodged = true


## 패리 / 요격당함: 탄은 사라지고, 공격 판정은 그 모듈(src, 없으면 지금 공격)이 처리한다 (팔은 밀려난다)
func on_parried(hb: Dictionary) -> void:
	if hb["id"] == "bolt":
		var g: int = shots.lead_group(int(hb["idx"]))   # 주포 탄을 막으면 호위탄 고리도 사라진다 (호위탄 하나를 막으면 그것만)
		shots.remove(int(hb["idx"]))
		shots.remove_group(g)
		return
	var src = hb.get("src", atk)
	if src != null:
		src.on_parried(hb)


func on_hit_player(hb: Dictionary) -> void:
	if hb["id"] == "bolt":
		shots.remove(int(hb["idx"]))


## 패리 불가 공격이 다가오는 지점들 (HUD 가 화면 밖이면 가장자리에 보라 ⚠ + 화살표로 알린다)
func unparry_points(ppos: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if dead:
		return out
	for a in active_attacks():
		if a.dodged:
			continue
		var q: Vector2 = a.unparry_point(ppos)
		if q.is_finite():
			out.append(q)
	return out


## 지금 근접공격을 예고하는 중인가 (HUD 경고 띠)
func melee_warning() -> bool:
	if dead:
		return false
	for a in active_attacks():
		if a.melee_warning():
			return true
	return false


## 리버스 드라이브가 끝나면 패리로 밀려난 공격(팔)을 바로 풀어 준다
func release_stagger() -> void:
	for a in active_attacks():
		a.release_stagger()


func overlaps(hb: Dictionary, p: Vector2, r: float) -> bool:
	if hb.has("segs"):
		for sg in hb["segs"]:
			if seg_closest(p, sg[0], sg[1]).distance_to(p) < r + float(sg[2]):
				return true
		return false
	if hb.has("rect"):
		return not _rect_hit(p, r, hb["rect"]).is_empty()
	var hp: Vector2 = hb["pos"]
	return hp.distance_to(p) < r + float(hb["r"])


static func seg_closest(p: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var ab := b - a
	if ab.length_squared() < 0.0001:
		return a
	return a + ab * clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)


static func _rect_hit(p: Vector2, r: float, rc: Rect2) -> Dictionary:
	var q := Vector2(clampf(p.x, rc.position.x, rc.end.x), clampf(p.y, rc.position.y, rc.end.y))
	var d := p - q
	var l := d.length()
	if l > 0.0001:
		if l >= r:
			return {}
		return {"n": d / l, "depth": r - l}
	var m := minf(minf(p.x - rc.position.x, rc.end.x - p.x), minf(p.y - rc.position.y, rc.end.y - p.y))
	return {"n": Vector2.UP, "depth": m + r}


# ── 표적 피해 ──────────────────────────────────────────
## 돌진이 표적(strike_hit 결과)에 적중. 동력 코어가 부서지면 true (= 승리)
## 부드러운 빛무리: 반지름을 줄여 가며 옅은 원을 겹쳐 가운데가 밝고 가장자리가 사라지게 (후광·열기)
func _soft_glow(c: Vector2, r: float, col: Color, peak: float) -> void:
	for k in 8:
		draw_circle(c, r * (1.0 - k * 0.11), Color(col, peak / 8.0))


## 껍질이 다 벗겨져 드러난 코어 (한 대면 터진다): 작고 하얗게 달아올라 떨리고, 표면이 갈라지고, 전기가 튀고,
## 경보처럼 고리가 거듭 퍼진다. 주변 근육·반응로는 콜로서스가 검게 그을려 그린다 (눈이 코어에만 가게)
func _draw_exposed_core(c: Vector2, r: float, col: Color) -> void:
	var jit := Vector2(sin(t * 53.0), cos(t * 47.0)) * 3.0
	var p := c + jit
	var beat := 0.5 + 0.5 * sin(t * 18.0)
	_soft_glow(p, r * 2.4, col, 0.45 + 0.2 * beat)
	for k in 2:                                                      # 경보 고리: 바깥으로 거듭 퍼진다
		var u := fmod(t * 1.6 + k * 0.5, 1.0)
		draw_arc(p, r * (1.2 + 2.6 * u), 0.0, TAU, 40, Color(1.0, 0.95, 0.75, 0.7 * (1.0 - u)), 4.0 * (1.0 - u) + 1.0)
	for k in 6:                                                      # 튀는 전기
		if int(t * 20.0 + k * 3.0) % 3 == 0:
			continue
		var a := k * TAU / 6.0 + sin(t * 3.0 + k) * 0.6
		var q := p
		var pts := PackedVector2Array([q])
		for s in 4:
			q += Vector2.from_angle(a + sin(t * 41.0 + k * 7.0 + s * 2.3) * 0.9) * r * 0.45
			pts.append(q)
		draw_polyline(pts, Color(1.0, 0.9, 0.6, 0.85), 2.5)
	var rr := r * (0.78 + 0.08 * beat)
	draw_circle(p, rr * 1.25, Color(col, 0.9))
	draw_circle(p, rr, Color(1.0, 0.93, 0.8))
	for k in 5:                                                      # 표면 균열 (안쪽 빛보다 어둡게)
		var a := k * TAU / 5.0 + 0.4
		draw_polyline(PackedVector2Array([p + Vector2.from_angle(a) * rr * 0.15, p + Vector2.from_angle(a + 0.35) * rr * 0.55, p + Vector2.from_angle(a + 0.1) * rr * 0.98]), Color(col.darkened(0.3), 0.9), 3.0)
	draw_circle(p + Vector2(-rr * 0.3, -rr * 0.3), rr * 0.25, Color(1, 1, 1))


## 방어막·결계({kind:"shield"})에 닿은 돌진이 튕겨 나오는가 (피해 없음). 기본(크라켄) = 리버스 드라이브와 완전 동조 차지만 뚫는다
func blocks_strike(hit: Dictionary, kind: String, _perfect: bool, strong: bool) -> bool:
	return hit.get("kind", "") == "shield" and kind != "power" and not (kind == "charge" and strong)


## 튕겨 나올 때의 소리 (기본 = 그냥 패리의 둔탁한 금속음)
func block_sound() -> String:
	return "deflect"


## 반사탄이 닫힌 방어에 막히는가 (막히면 타격 연출 없이 튕기는 연출만)
func reflect_blocked(_hit: Dictionary) -> bool:
	return false


func damage(hit: Dictionary, dmg: int) -> bool:
	if hit["kind"] == "core" and core_sealed():
		return false
	if flinch_on_hit and dmg >= FLINCH_DMG:
		flinch()
	if hit["kind"] == "core":
		return damage_core(dmg)
	damage_part(int(hit["idx"]), dmg)
	return false


## 반사탄이 이 표적에 피해를 주는가: 장갑이 다 벗겨진 맨 코어(마지막 한 방)는 직접 때려야(돌진·리버스 드라이브) 터진다 — 모든 보스
## 지금 코어에 피해를 넣을 수 있는가 (플레이 기록의 "딜 가능 시간" 측정용). 기본 = 늘
func core_damageable() -> bool:
	return true


func takes_reflect(hit: Dictionary) -> bool:
	if hit.get("kind", "") == "core" and core_sealed():
		return false
	return not (hit.get("kind", "") == "core" and core != null and core.broken)


## 호위기 코어가 지금 표적을 쏠 수 있는가 (발판 대기·추격·닫힌 방어막·봉인 코어 제외)
func wingman_can_fire(from: Vector2) -> bool:
	if dead or hold_attacks or chase_on():
		return false
	var target := target_pos(from)
	var probe := strike_hit(target, 24.0)
	if probe.is_empty() or probe.get("kind", "") == "shield" or reflect_blocked(probe) or not takes_reflect(probe):
		return false
	return true


## 리버스 드라이브가 지나간 길의 지형 탄을 지우는가 (새 탄막 구조의 보스, RULES 7장. 기본 = 아니다)
func drive_clears_terrain() -> bool:
	return false


# ── 카메라 규칙 (docs/RULES.md "카메라") ────────────────
# 줌은 그대로 두고 높이만 정한다. 뒤에 적은 것이 앞의 것을 이긴다:
# ① 플레이어를 따라간다 ② 보스가 제 쪽으로 조금 끌어당긴다 ③ 보스의 중심을 화면에 담는다
# ④ 플레이어의 위아래에 움직일 공간을 남긴다 ⑤ 전장 밖은 보이지 않는다
const VIEW_PULL := 0.4                       # 보스까지 거리의 이만큼 당겨진다
const VIEW_PULL_MAX := 0.15                  # 당기는 한도 (화면 높이의 몫)
const VIEW_BOSS_R := 240.0                   # 보스 중심에서 이만큼은 화면 안에
const VIEW_ROOM := 0.2                       # 플레이어 위아래에 남기는 공간 (화면 높이의 몫)
const VIEW_CEIL := -3250.0                   # 화면이 올라갈 수 있는 끝
const VIEW_LAVA_EDGE := 90.0                 # 플레이어가 용암에 붙어도 이만큼 아래까지는 늘 보인다

## 카메라가 끌리는 보스의 중심 높이
func view_focus() -> float:
	return core.center.y


## 카메라 가운데의 높이. y = 플레이어 높이 + 앞서 보기(속도·조준), p = 플레이어, view_h = 화면에 보이는 높이
func view_y(y: float, p: Vector2, view_h: float) -> float:
	var half := view_h * 0.5
	var f := view_focus()
	var c := y + clampf((f - p.y) * VIEW_PULL, -view_h * VIEW_PULL_MAX, view_h * VIEW_PULL_MAX)
	c = clampf(c, f + VIEW_BOSS_R - half, f - VIEW_BOSS_R + half)
	var room := view_h * VIEW_ROOM
	c = clampf(c, minf(p.y + room, VIEW_LAVA_EDGE) - half, maxf(p.y - room, VIEW_CEIL) + half)
	return clampf(c, VIEW_CEIL + half, float(view_floor()) - half)


## 화면이 내려갈 수 있는 바닥 (용암 표면 = 0)
func view_floor() -> int:
	return 300


## 플레이어가 지나갈 수 없는 벽 (보스가 정한다. 기본 = 없음). 반응로의 에너지 방벽(위)·압착판(양옆)
func wall_x_min() -> float:
	return -INF


func wall_x_max() -> float:
	return INF


func wall_y_min() -> float:
	return -INF


## 추격 중인가: 기체는 정해진 높이(chase_y)에서 좌우로만 움직이고 돌진 대신 플립한다 (강철 새)
func chase_on() -> bool:
	return false


func chase_y() -> float:
	return -700.0


## 추격 중 맞았을 때 밀려날 자리의 x (길의 가운데)
func chase_x(p: Vector2) -> float:
	return p.x


## 맞아도 실드 셀이 깨지지 않는 공격 (밀려나기만 한다)
func soft_hit(_hb: Dictionary) -> bool:
	return false


## 이 보스가 원하는 화면 배율 (1 = 평소, 작을수록 멀리)
func view_zoom() -> float:
	return 1.0


## 플레이어를 끌거나 밀어내는 빠르기 (초당. 기본 = 없음). 돌진 중에는 듣지 않는다. 마지막 보스의 흡입 굴착·배기
func player_drag(_p: Vector2) -> Vector2:
	return Vector2.ZERO


## 플레이어를 강제로 붙잡아 두는 자리 (INF = 없음)와 그리로 끄는 빠르기. 붙잡힌 동안에는 요격 돌진만 나간다. 마지막 보스의 흡입 굴착
func player_hold(_p: Vector2) -> Vector2:
	return Vector2.INF


func player_hold_speed(_p: Vector2) -> float:
	return 0.0


## 단단한 몸: v 로 움직이는 기체(p, r)가 부딪혔으면 바깥 방향 (ZERO = 아님). 돌진이 팅 하고 튕겨 나온다. 마지막 보스
func hull_hit(_p: Vector2, _r: float, _v: Vector2) -> Vector2:
	return Vector2.ZERO


## 코어가 드러나는 연출(페이즈 2) 동안 코어는 무적이다: 날아오던 반사탄·보조탄이나 지나가던 돌진에 혼자 깨지지 않게 (v0.125, 모든 보스)
func core_sealed() -> bool:
	return phase == 2


func damage_core(dmg: int) -> bool:
	return core.damage(dmg)


# ── 그리기 (공통 부분) ─────────────────────────────────
func _cap(a: Vector2, b: Vector2, w: float, c: Color) -> void:
	draw_line(a, b, c, w)
	draw_circle(a, w * 0.5, c)
	draw_circle(b, w * 0.5, c)


func _draw_shards() -> void:
	for sd in shards:
		var pts: PackedVector2Array = sd["pts"]
		draw_set_transform(sd["pos"], float(sd["rot"]))
		var col: Color = sd.get("col", core.C_STEEL)        # 파편 색 (기본 강철, 관측자 보석 면은 붉은 결정)
		draw_colored_polygon(pts, col)
		var ol := pts.duplicate()
		ol.append(pts[0])
		draw_polyline(ol, col.darkened(0.4), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0)


## 페이즈 1 표적: 평소엔 아무 표시 없이 손상 단계(체력바 대신)만. 차지·패리 조준 중(focus_glow)에만 노릴 수 있는 표적이 붉은 윤곽선으로 빛난다 (v0.112).
## 윤곽선은 부위 그림의 외곽을 따라 그린다 (_rim_part 인 부위는 그 그림이 직접 rim_color 로, 아니면 여기서 가는 원)
## 차지 중·패리 후 조준 중(focus_glow)에만 노릴 수 있는 표적을 빛과 테두리로 강조한다 (사거리 안이면 더 밝게). v0.48: 모든 콜로서스
func _draw_part_marks() -> void:
	if phase != 1 or dead:
		return
	var pulse := 0.5 + 0.5 * sin(t * 5.0)
	for i in part_count():
		if not part_targetable(i):
			continue
		var p := part_pos(i)
		var r := part_radius(i)
		if focus_glow > 0.0:
			var in_reach := p.distance_to(focus_from) <= focus_reach
			_soft_glow(p, r * 1.5, C_HEART, focus_glow * (0.22 if in_reach else 0.07) * (0.7 + 0.3 * pulse))   # 노릴 수 있는 표적이 옅게 빛난다 (겨눈 표적엔 플레이어가 붉은 조준점)
			if _part_highlight(i):              # 요격으로 멈춘 팔 등: 크게 빛난다
				draw_circle(p, r * 1.3 + 8.0 * pulse, Color(1.0, 0.75, 0.4, 0.35 * focus_glow))
		if not _rim_part(i):                        # 외곽을 따로 그리지 않는 부위: 가는 붉은 원 (차지·조준 중, 맞은 순간)
			var rc := rim_color(i)
			if rc.a > 0.0:
				draw_arc(p, r + 6.0, 0.0, TAU, 40, Color(rc, rc.a * 0.22), 12.0)
				draw_arc(p, r + 6.0, 0.0, TAU, 40, rc, 3.5)
		_draw_part_damage(i, p, r, pulse)


## 표적 윤곽선 색: 차지·패리 조준 중(focus_glow)에 붉게 (사거리 안이면 밝게, 숨쉬듯). 평소엔 투명하고, 맞은 순간에만 잠깐 붉게 번쩍 (part_flash)
func rim_color(i: int) -> Color:
	var fl: float = part_flash[i] if i < part_flash.size() else 0.0
	if focus_glow <= 0.0:                        # 평소: 맞은 순간에만 잠깐 (무엇을 때렸는지)
		return Color(C_TARGET, fl)
	var p := part_pos(i)
	var reach := 1.0 if p.distance_to(focus_from) <= focus_reach else 0.35
	var breathe := 0.5 + 0.5 * sin(t * 6.0 + i * 1.3)
	return Color(C_TARGET, maxf(fl, focus_glow * reach * (0.75 + 0.25 * breathe))).lerp(Color.WHITE, fl * 0.5)


## 표적 윤곽선 한 줄 (닫힌 다각형): 바깥 번짐 + 선
func rim_poly(pts: PackedVector2Array, col: Color, w: float) -> void:
	if col.a <= 0.0:
		return
	var ol := pts.duplicate()
	ol.append(pts[0])
	draw_polyline(ol, Color(col, col.a * 0.22), w * 3.5)
	draw_polyline(ol, col, w)


## 외부 시스템 손상: 1 긁힘 → 2 빛나는 균열 + 불꽃 → 3 떨어져 나간 자리 + 연기
func _draw_part_damage(i: int, p: Vector2, r: float, pulse: float) -> void:
	var st: int = part_stage[i]
	if st <= 0:
		return
	var base := i * 1.7
	for k in 3:
		var a := base + k * 2.1
		var c0 := p + Vector2.from_angle(a) * r * 0.55
		draw_line(c0, c0 + Vector2.from_angle(a + 1.9) * r * 0.5, Color(0.75, 0.78, 0.84, 0.6), 2.5)
	if st >= 2:
		for k in 3:
			var a := base + 0.6 + k * 2.1
			var q0 := p + Vector2.from_angle(a) * r * 0.3
			var q1 := q0 + Vector2.from_angle(a + 0.4) * r * 0.4
			var q2 := q1 + Vector2.from_angle(a - 0.3) * r * 0.4
			draw_polyline(PackedVector2Array([q0, q1, q2]), Color(1.0, 0.55, 0.25, 0.6 + 0.35 * pulse), 3.0)
		if fmod(t * 3.0 + i * 0.37, 1.0) < 0.25:
			for k in 3:
				var sa := t * 11.0 + k * 2.0 + i
				draw_circle(p + Vector2.from_angle(sa) * r * (0.6 + 0.4 * fmod(t * 4.0 + k, 1.0)), 2.5, Color(1.0, 0.85, 0.5))
	if st >= 3:
		var nc := p + Vector2.from_angle(base + 2.5) * r * 0.85
		draw_circle(nc, r * 0.35, C_CAVITY)
		draw_circle(nc, r * 0.18, Color(C_HEART, 0.35 + 0.3 * pulse))
		for k in 4:
			var life := fmod(t * 0.6 + k * 0.25 + i * 0.13, 1.0)
			var sp := p + Vector2(sin(t + k * 1.7) * 14.0 + (k - 1.5) * 10.0, -r * 0.5 - life * 160.0)
			CombatArt.DotFx.put(self, CombatArt.DotFx.seq("smoke_7" if life < 0.5 else "smoke_11", life), sp)


# ── 콜로서스마다 채울 것 ───────────────────────────────
func part_count() -> int:
	return 0


func part_max_hp(_i: int) -> int:
	return 24


func part_pos(_i: int) -> Vector2:
	return Vector2.ZERO


## 표적 강조 정도: 1 = 보통, 1 보다 작으면 흐리게 (지금은 잘 안 들어가는 곳), 1 보다 크면 드러난 약점 (크게 맥동)
func part_emphasis(_i: int) -> float:
	return 1.0


func part_radius(_i: int) -> float:
	return 60.0


## 부위가 부서지는 순간 (떨어져 나가는 잔해 등)
func _on_part_broken(_i: int) -> void:
	pass


## 표적 윤곽선을 부위 그림의 외곽을 따라 직접 그리는 부위인가 (true 면 _draw_part_marks 는 원을 그리지 않는다)
func _rim_part(_i: int) -> bool:
	return false


## 약점 표시를 크게 빛낼 부위인가 (예: 요격으로 멈춘 팔의 관절)
func _part_highlight(_i: int) -> bool:
	return false


## 쉬는 시간이 끝나면 다음 공격을 고른다 (start_attack 으로 시작)
func _choose(_ppos: Vector2) -> void:
	pass


## 공격이 끝났을 때 자세 정리 등
func _on_attack_finished() -> void:
	pass


## 매 프레임 (죽은 뒤에도) 도는 연출 값 감쇠·잔해 등
func _step_effects(_dt: float) -> void:
	pass


## 살아 있을 때만 도는 발광 감쇠 등 (개방 진행 다음)
func _step_phase(_dt: float) -> void:
	pass
