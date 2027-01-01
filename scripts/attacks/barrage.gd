extends "res://scripts/attacks/attack.gd"
## 크라켄 탄막 (사방에서 쏜다): 촉수 끝·배경 다리·분사구가 모두 발사점이다.
## 원칙: 탄막은 플레이어를 겨누지 않고 정해진 공간을 채운다 (빠져나갈 길을 미리 정해 두고 쏜다). 겨누는 사격은 저격(snipe.gd) 하나뿐이고 kraken.gd 가 곁들인다.
##  tips  = 촉수 끝 물결 — 발사점이 왼쪽 → 오른쪽(다음 바퀴는 반대) 차례로 경기장 가운데 쪽으로 넓은 부채를 쏜다. 바퀴마다 반 칸 어긋난다.
##          한 바퀴에 발사점을 하나 걸러 쏜다 (다음 바퀴는 나머지) — 화면이 탄으로 꽉 차지 않게
##  ring  = 분사구에서 동심 고리 — 한 줄 걸러 반 칸씩 어긋난다 (고리 사이로 빠져나간다)
## 탄은 모두 패리할 수 있다 (주탄 = 리버스 드라이브).
## 스테이지(boss.level)가 뒤일수록 탄 수가 조금씩 는다.
## boss 에 필요한 것: emitters() → [[번호, 위치], ...], emitter_pos(번호) (못 쓰면 Vector2.INF), set_glow(c, v), bolt_mult()

const Projectiles := preload("res://scripts/projectiles.gd")
const WIND := 0.8
const SMALL_SPEED := 290.0
const MAIN_SPEED := 350.0
const C_WARN := Color(1.0, 0.3, 0.25)

# tips
const TIPS_GAP := 0.2                # 발사점 사이 간격
const TIPS_ROUNDS := 2
const TIPS_N := 7                    # 부채 하나의 탄 수 (+ 스테이지 순번), 가운데 = 주탄
const TIPS_SPREAD := PI * 0.8        # 부채 폭: 발사점에서 경기장 가운데(ARENA_C) 쪽을 가운데로
const ARENA_C := Vector2(0, -1000)   # 고정 겨눔점 (플레이어가 아니라 경기장 가운데)
# ring
const RING_N := 16                   # + 스테이지 순번 × 2
const RING_COUNT := 3                # + 1 (2스테이지부터)
const RING_GAP := 0.7
const RING_SPEED := 240.0

var mode := "tips"
var hard := false
var em: Array = []
var set_up := false
var tips_rounds := TIPS_ROUNDS
var tips_n := TIPS_N
var ring_n := RING_N
var ring_count := RING_COUNT
var ids: Array[int] = []             # tips: 왼쪽 → 오른쪽 발사점
var seq: Array[int] = []             # tips: 쏘는 차례 (바퀴마다 발사점 하나 걸러)
var seq_round: Array[int] = []       # tips: 그 차례의 바퀴 번호
var done := 0                        # 쏜 횟수
var spin := 1.0


func _init(m: String, emitters_: Array, _ppos: Vector2, hard_ := false) -> void:
	kind = m
	mode = m
	hard = hard_
	em = emitters_
	spin = 1.0 if randf() < 0.5 else -1.0


## 첫 step 에서 (boss 가 채워진 뒤) 스테이지에 맞춰 양을 정하고 발사점을 고른다
func _setup() -> void:
	set_up = true
	var lv: int = boss.level
	ring_n = RING_N + 2 * lv + (2 if hard else 0)
	ring_count = RING_COUNT + (1 if lv >= 1 else 0)
	tips_n = TIPS_N + lv + (2 if hard else 0)
	match mode:
		"tips":
			var tips := em.filter(func(e): return int(e[0]) >= 0)
			tips.sort_custom(func(a, b): return (a[1] as Vector2).x < (b[1] as Vector2).x)
			for e in tips:
				ids.append(int(e[0]))
			for r in tips_rounds:
				var row: Array[int] = []
				for k in ids.size():
					if k % 2 == r % 2:
						row.append(ids[k])
				if r % 2 == 1:                               # 다음 바퀴는 오른쪽 → 왼쪽
					row.reverse()
				for id in row:
					seq.append(id)
					seq_round.append(r)
	if ids.is_empty() and mode != "ring":
		kind = "ring"
		mode = "ring"


func step(_dt: float, _ppos: Vector2) -> void:
	if not set_up:
		_setup()
	match mode:
		"tips":
			_tips()
		_:
			_ring()


## 물결: 바퀴마다 방향을 바꿔 차례로 아래쪽 반원 부채
func _tips() -> void:
	var total := seq.size()
	var m: float = boss.bolt_mult()
	for j in 3:                                           # 예고: 다음에 쏠 발사점이 달아오른다
		var at := _tip_at(done + j) if done + j < total else INF
		if at < INF:
			boss.set_glow(_tip_id(done + j), clampf((t - (at - 0.5)) / 0.5, 0.0, 1.0))
	while done < total and t >= _tip_at(done):
		var id := _tip_id(done)
		var o: Vector2 = boss.emitter_pos(id)
		if o != Vector2.INF:
			var round_ := seq_round[done]
			var step_a := TIPS_SPREAD / (tips_n - 1)
			var off := step_a * 0.5 if round_ % 2 == 1 else 0.0
			var half := tips_n / 2
			var base := (ARENA_C - o).angle() - TIPS_SPREAD * 0.5
			var half_f := maxf(1.0, (tips_n - 1) * 0.5)
			for k in tips_n:
				var a := base + off + k * step_a
				if k == half:
					boss.shots.spawn(o, Vector2.from_angle(a) * MAIN_SPEED * m, 10.0)
				else:
					var norm := absf(float(k) - (tips_n - 1) * 0.5) / half_f
					var spd := SMALL_SPEED * lerpf(1.10, 0.86, norm)
					boss.shots.spawn(o, Vector2.from_angle(a) * spd * m, 10.0, 0.0, 0.0, Projectiles.Kind.SMALL)
			boss.emit(Ev.BOLT, o)
			boss.set_glow(id, 1.0)
		done += 1
	if done >= total:
		boss.finish_attack()


func _tip_at(n: int) -> float:
	return WIND + n * TIPS_GAP + seq_round[n] * 0.5


func _tip_id(n: int) -> int:
	return seq[n]


func _ring() -> void:
	var o: Vector2 = boss.emitter_pos(-1)
	boss.set_glow(-1, minf(1.0, t / WIND))
	var m: float = boss.bolt_mult()
	while done < ring_count and t >= WIND + done * RING_GAP:
		var lobes := maxi(3, ring_n / 5)                   # 스테이지 3(20발) = 4엽 해성 초승달(금탄 4발이 화살촉 선두)
		var per_lobe := maxi(3, ring_n / lobes)
		var off := (0.5 if done % 2 == 1 else 0.0) * TAU / float(lobes) + spin * 0.18 * done
		var arc := (TAU / float(lobes)) * 0.44             # 호 폭을 44%로 모아 56%의 넓은 통로와 또렷한 호 형태를 만든다
		var mid := per_lobe / 2
		var half_f := maxf(1.0, (per_lobe - 1) * 0.5)
		for p in lobes:
			var ca := off + p * TAU / float(lobes)
			for j in per_lobe:
				var u := (float(j) / maxf(1.0, float(per_lobe - 1))) - 0.5
				var a := ca + u * arc
				if j == mid:
					boss.shots.spawn(o, Vector2.from_angle(a) * RING_SPEED * 1.22 * m, 10.0)
				else:
					var norm := absf(float(j) - (per_lobe - 1) * 0.5) / half_f
					var spd := RING_SPEED * lerpf(1.12, 0.84, norm)
					boss.shots.spawn(o, Vector2.from_angle(a) * spd * m, 10.0, 0.0, 0.0, Projectiles.Kind.SMALL)
		boss.emit(Ev.BOLT, o)
		done += 1
	if done >= ring_count:
		boss.finish_attack()


func draw() -> void:
	var c: CanvasItem = boss.ink
	if mode == "ring" and t < WIND + 0.2:
		var o: Vector2 = boss.emitter_pos(-1)
		var k := clampf(t / WIND, 0.0, 1.0)
		CombatArt.DotFx.arc(c, o, 120.0 + 80.0 * k, CombatArt.DotFx.fade(C_WARN, 0.15 + 0.35 * k), 1.0, 0.0, TAU, 0.0)
