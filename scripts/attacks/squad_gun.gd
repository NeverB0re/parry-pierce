extends "res://scripts/attacks/attack.gd"
## 탄막 편대 (모함, 금): 플레이어를 노려 쏜다. 차례가 오면 편대가 포위 고리에서 플레이어 쪽으로 다가서고(STAND), 지금 플레이어 자리를 겨눈다.
## 모드 — 편대 패턴 둘 + 편대장 패턴 하나
##   fan      : 셋이 동시에 플레이어 쪽으로 잔탄 부채 (가운데 한 발은 금색 주탄 → 패리 → 리버스 드라이브) × 3
##   stream   : 한 기씩 차례로 플레이어를 따라가며 연사 (세 발마다 금색 주탄)
##   snipe    : 편대장만 나서서 저격 한 발 (snipe.gd: 따라오는 조준 → 세 박자 → 패리. 편대원은 고리를 지킨다). 저격이 끝나야 이 공격도 끝난다 (2026-12-02 유도탄을 대체)
## boss 에 필요한 것: squad_alive(s), leader_of(s), want_drone(i, pos), upper_dir(v), fan_slots, fan_dir, drone_pos(i), is_leader(i), set_drone_glow(i, v), aim_drone(i, a), shots, bolt_mult()

const Projectiles := preload("res://scripts/projectiles.gd")
const Snipe := preload("res://scripts/attacks/snipe.gd")
const WIND := 0.45
const STAND := 700.0                 # 쏘는 자리 = 플레이어에서 이만큼. 한 번 잡으면 그 자리를 지킨다 (stand_drone)
const FAN := 26.0                    # 셋이 플레이어 둘레로 이만큼(도)씩 벌려 선다 (한자리에 뭉치지 않게)
const FAN_ROUNDS := 3
const FAN_GAP := 0.65
const FAN_N := 5
const FAN_SPREAD := 0.55
const STREAM_SHOTS := 6
const STREAM_EVERY := 0.11
const STREAM_SLOT := 0.95            # 한 기가 연사하는 차례 길이
const SPEED := 270.0
const MAIN_SPEED := 320.0
const LIFE := 6.0

var squad := 0
var mode := "fan"
var slots := {}                      # 기체 → 벌려 선 자리 (-1, 0, 1)
var fired := 0                       # 지금까지 쏜 차례 수 (모드마다 뜻이 다르다)
var shot                             # snipe 모드: 편대장이 쏘는 저격 (보조 공격으로 돈다)


func _init(s: int, m := "fan") -> void:
	kind = "squad_gun"
	phase = "wind"
	squad = s
	mode = m


func _shooters() -> Array:
	if mode == "snipe":
		var l: int = boss.leader_of(squad)
		return [l] if boss.part_alive(l) else []
	return boss.squad_alive(squad)


func step(_dt: float, ppos: Vector2) -> void:
	var ids := _shooters()
	if ids.is_empty():                                  # 편대장이 부서졌다: 쏘던 저격도 접는다
		if shot != null:
			boss.lingering.erase(shot)
		boss.finish_attack()
		return
	if slots.is_empty():
		slots = boss.fan_slots(ids, ppos)
	for i in ids:                                       # 플레이어 쪽으로 다가서서 플레이어를 겨눈다
		var d: Vector2 = boss.upper_dir(boss.drone_pos(i) - ppos) if mode == "snipe" else boss.fan_dir(squad, slots.get(i, 0.0), FAN, ppos)
		boss.stand_drone(i, ppos + d * STAND, ppos, STAND)
		boss.aim_drone(i, (ppos - boss.drone_pos(i)).angle())
	match phase:
		"wind":
			for i in ids:
				boss.set_drone_glow(i, minf(1.0, t / WIND))
			if t >= WIND:
				set_phase("fire")
		"fire":
			match mode:
				"fan":
					while fired < FAN_ROUNDS and t >= fired * FAN_GAP:
						for i in ids:
							_fan(i, ppos)
						fired += 1
						boss.emit(Ev.BOLT, ppos)
					if fired >= FAN_ROUNDS and t >= FAN_ROUNDS * FAN_GAP:
						boss.finish_attack()
				"stream":
					var order := ids.duplicate()
					order.reverse()                                   # 편대원 먼저, 편대장 마지막
					var total := order.size() * STREAM_SHOTS
					while fired < total and t >= _stream_time(fired):
						var k := fired / STREAM_SHOTS
						var i: int = order[k]
						_shot(i, ppos, fired % 3 == 2)
						boss.set_drone_glow(i, 1.0)
						boss.kick_drone(i)
						fired += 1
					if fired >= total and t >= _stream_time(total - 1) + 0.5:
						boss.finish_attack()
				"snipe":
					if shot == null:
						shot = Snipe.new(ids[0], 2)                   # 편대장 시그니처: 2연발 금탄 저격 (1막·2막 공통)
						boss.start_side(shot)
						shot.start(ppos)
					elif not boss.lingering.has(shot):                # 저격이 끝났다 (패리 범위에 닿은 뒤)
						boss.finish_attack()


func _stream_time(n: int) -> float:
	return (n / STREAM_SHOTS) * STREAM_SLOT + (n % STREAM_SHOTS) * STREAM_EVERY


## 부채: 지금 플레이어 자리를 가운데로 (편대장은 가운데 한 발이 늘 금색, 편대원은 번갈아)
func _fan(i: int, ppos: Vector2) -> void:
	var o: Vector2 = boss.drone_pos(i)
	var base := (ppos - o).angle()
	var m: float = boss.bolt_mult()
	for k in FAN_N:
		var d := Vector2.from_angle(base - FAN_SPREAD * 0.5 + FAN_SPREAD * k / (FAN_N - 1))
		if k == FAN_N / 2 and (boss.is_leader(i) or fired % 2 == 0):
			boss.shots.spawn(o + d * 50.0, d * MAIN_SPEED * m, LIFE)
		else:
			boss.shots.spawn(o + d * 50.0, d * SPEED * m, LIFE, 0.0, 0.0, Projectiles.Kind.SMALL)
	boss.set_drone_glow(i, 1.0)
	boss.kick_drone(i)


func _shot(i: int, ppos: Vector2, gold: bool) -> void:
	var o: Vector2 = boss.drone_pos(i)
	var d := (ppos - o).normalized()
	var m: float = boss.bolt_mult()
	if gold:
		boss.shots.spawn(o + d * 50.0, d * MAIN_SPEED * m, LIFE)
	else:
		boss.shots.spawn(o + d * 50.0, d * SPEED * 1.25 * m, LIFE, 0.0, 0.0, Projectiles.Kind.SMALL)
	boss.emit(Ev.BOLT, o)
