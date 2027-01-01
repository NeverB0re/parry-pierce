extends "res://scripts/attacks/attack.gd"
## 노드 분사 (결계 위성, 잔탄): 아래쪽에 있는 노드들이 바깥 방향으로 잔탄 부채를 몇 차례 뿌린다 (겨누지 않는다, 차례마다 반 칸 어긋남).
## 잔탄 = 패리하면 흡수만 (리버스 드라이브 없음). 닫힌 동안의 기본 압박. 피하기 힘든 만큼 부채마다(고리는 일정 간격마다) 금색 주탄을 하나씩 섞는다
## (PERFECT 패리 → 리버스 드라이브로 결계에 금을 낼 기회)
## boss 에 필요한 것: NODES, CORE_POS, node_pos(i), set_glow(i, v), bolt_mult(), shots

const Projectiles := preload("res://scripts/projectiles.gd")
const WIND := 0.6
const ROUNDS := 3
const GAP := 0.55
const FAN_N := 5
const SPREAD := 0.9
const SPEED := 250.0

var done := 0
var mode := "fan"                    # fan = 아래쪽 노드의 부채 / ring = 외피에서 잔탄 고리 (한 줄 걸러 반 칸씩 어긋남)
const RING_N := 26
const RING_R := 380.0
const RING_SPEED := 220.0
const RING_MAIN_EVERY := 13         # 고리에서 이만큼마다 주탄 하나 (26발 중 2발)


func _init(mode_ := "fan") -> void:
	kind = "spray"
	mode = mode_


func step(_dt: float, _ppos: Vector2) -> void:
	var ids := _lower_nodes()
	if done == 0:
		for i in ids:
			boss.set_glow(i, minf(1.0, t / WIND))
	while done < ROUNDS and t >= WIND + done * GAP:
		var m: float = boss.bolt_mult()
		if mode == "ring":
			var o: Vector2 = boss.CORE_POS
			var ro := (0.5 if done % 2 == 1 else 0.0) * TAU / RING_N
			for k in RING_N:
				var local_a := k * TAU / RING_N
				var d := Vector2.from_angle(ro + local_a)
				var main_k := (k + done * 5) % RING_MAIN_EVERY == 0   # 고리마다 두 방향에만 주탄 (차례마다 자리가 바뀐다)
				var wave := 1.0 if main_k else (1.0 + 0.15 * cos(6.0 * local_a))   # 6노드 육엽 꽃무늬 파형
				boss.shots.spawn(o + d * RING_R, d * RING_SPEED * wave * m, 8.0, 0.0, 0.0, Projectiles.Kind.BOLT if main_k else Projectiles.Kind.SMALL)
			boss.emit(Ev.BOLT, o)
			done += 1
			continue
		var off := (0.5 if done % 2 == 1 else 0.0) * SPREAD / (FAN_N - 1)
		var main_node: int = ids[done % ids.size()] if not ids.is_empty() else -1   # 한 차례에 주탄은 노드 하나에서만
		var half_f := maxf(1.0, (FAN_N - 1) * 0.5)
		for i in ids:
			var o: Vector2 = boss.node_pos(i)
			var base: float = (o - boss.CORE_POS).angle() - SPREAD * 0.5 + off
			for k in FAN_N:
				var a: float = base + k * SPREAD / (FAN_N - 1)
				var main_k := k == FAN_N / 2 and i == main_node        # 부채 가운데 = 금색 주탄 (한 차례에 하나)
				var norm := absf(float(k) - (FAN_N - 1) * 0.5) / half_f
				var spd := SPEED * (1.0 if main_k else lerpf(1.08, 0.88, norm))
				boss.shots.spawn(o, Vector2.from_angle(a) * spd * m, 8.0, 0.0, 0.0, Projectiles.Kind.BOLT if main_k else Projectiles.Kind.SMALL)
			boss.set_glow(i, 1.0)
		boss.emit(Ev.BOLT, boss.CORE_POS)
		done += 1
	if done >= ROUNDS:
		boss.finish_attack()


## 코어보다 아래에 있는 노드들 (위로 쏘면 천장에 닿을 뿐이다)
func _lower_nodes() -> Array[int]:
	var out: Array[int] = []
	for i in boss.NODES:
		if boss.node_pos(i).y > boss.CORE_POS.y + 40.0:
			out.append(i)
	return out
