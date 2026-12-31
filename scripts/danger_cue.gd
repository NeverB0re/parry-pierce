extends RefCounted
## 위험 예고음("삐빅")을 언제 울릴지 정한다. 그림의 예고가 시작되는 순간과 같다.
## 대상 = 패리로 막을 수 없는 공격: 보라 줄기·벽·파동, 진홍 근접. 금색·주황 탄에는 울리지 않는다.
## 연속 저격은 제 박자의 차지음(sniper_warn)을 쓴다.
## 예고 하나 = 키 하나. main 이 앞 프레임에 없던 키가 생기면 울린다 → 앞 예고와 겹쳐 이어지는 예고도 놓치지 않는다.

## 보라 공격의 예고 단계 (kind → phase). 단계가 없는 공격은 아래 _add 에서 따로 센다.
const PURPLE := {
	"wall": "wind", "orbit": "wind", "burst": "wind", "eye_beam": "wind",
	"divide": "warn", "cannon": "aim", "bird_cut": "track", "bird_cross": "wind", "bird_feathers": "wind",
}

## 발사 전까지 이어지는 보스별 차지음 (kind → {단계들, 큐}). 예고가 끊기면 소리도 끊는다.
const CHARGES := {
	"big_gun": {"phases": ["open", "aim"], "cue": "fortress_charge"},
	"cannon": {"phases": ["aim"], "cue": "carrier_charge"},
}


## 지금 예고 중인 위험 공격 (키 → true)
static func warnings(boss) -> Dictionary:
	var out := {}
	if boss.dead:
		return out
	for a in boss.active_attacks():
		_add(a, out)
	return out


static func _add(a, out: Dictionary) -> void:
	var id: int = a.get_instance_id()
	if PURPLE.has(a.kind):
		if a.phase == PURPLE[a.kind]:
			out[[id, 0]] = true
		return
	match a.kind:
		"rings":
			if a.t < a.wind:
				out[[id, 0]] = true
		"lattice":                                  # 차례마다 새 선이 나타난다
			for r in a.ROUNDS:
				if a.t >= r * a.STEP_T and a.t < r * a.STEP_T + a.WARN:
					out[[id, r]] = true
		"bird_chase":                               # 미로의 방마다 광선이 두 번 지나고, 통로 구간에는 2연발 저격 보라 광선이 온다
			if a.warning():
				out[[id, a.beam_i * 2 + a.leg]] = true
			if a.snipe_phase == "track":
				out[[id, 100 + a.snipe_i * 4 + a.snipe_shot]] = true
		"squad_veil":
			_add_veil(a, id, out)
		"squad_rush":
			for k in a.runs.size():
				if a.runs[k]["phase"] == "warn":
					out[[id, k]] = true
		"purple_snipe":                             # 3박자 저격 보라 광선: 발사마다 1박 전 예고
			if a.phase == "track":
				out[[id, a.shot_idx]] = true
		"purple_volley":                            # 보라 유도탄 산개: 첫 파 예고
			if a.fired == 0 and a.t < a.wind:
				out[[id, 0]] = true
		_:
			# 연계 묶음(kids)은 빼고, 안에 든 공격이 각자 울린다.
			if not ("kids" in a) and a.melee_warning():
				out[[id, 0]] = true


static func _add_veil(a, id: int, out: Dictionary) -> void:
	match a.mode:
		"cross":
			for k in a.lances.size():
				if a.lances[k]["phase"] == "aim" or a.lances[k]["phase"] == "lock":
					out[[id, k]] = true
		"pulse":
			# 다음 파동을 모으기 시작했다 (모으는 시간 PULSE_WIND). 편대장이 떨어지면 더 쏘지 않는다.
			if a.pulse_n < a.pulse_max and a.t >= a.pulse_n * a.pulse_gap and a.boss.part_alive(a.boss.leader_of(a.squad)):
				out[[id, a.pulse_n]] = true
		_:
			if a.phase == "form":
				out[[id, 0]] = true


## 지금 울리고 있어야 하는 차지음 [큐, 공격 id] (없으면 빈 배열)
static func charge(boss) -> Array:
	if boss.dead:
		return []
	for a in boss.active_attacks():
		if CHARGES.has(a.kind) and CHARGES[a.kind]["phases"].has(a.phase):
			return [CHARGES[a.kind]["cue"], a.get_instance_id()]
	return []
