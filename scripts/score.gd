extends RefCounted
## 점수 (docs/RULES.md 1): 표시와 기록만 하고 전투에는 영향을 주지 않는다.
## 전투 점수 = 성공한 행동마다 기본점 × 콤보 배율. 처리하면 시간·실드·무피격 보너스를 더한다.
## 기준은 플레이 기록 20판에 대입해 정했다: 평소 실력이 7만~13만, 맞지 않고 끝내면 S

const POINTS := {
	"dash": 50, "charge": 200, "sync": 400, "drive": 400, "drive_perfect": 800, "sync_full": 1000,
	"intercept": 400, "parry": 200, "parry_perfect": 500, "evade": 200, "evade_strong": 400,
}
const NAMES := {
	"dash": "돌진", "charge": "차지 강습", "sync": "동조 드라이브", "drive": "리버스 드라이브", "drive_perfect": "PERFECT 드라이브",
	"sync_full": "완전 동조", "intercept": "요격", "parry": "패리", "parry_perfect": "PERFECT 패리",
	"evade": "퍼펙트 회피", "evade_strong": "퍼펙트 회피",
}
const BIG := ["drive_perfect", "sync_full", "parry_perfect"]              # 크게 알리는 행동
const GUARD := ["parry", "parry_perfect", "evade", "evade_strong"]        # 막고 피하는 행동
const GUARD_MAX := 3                                   # 공격을 맞히지 않고 이어서 받을 수 있는 방어 점수 (때리지 않고 버티며 벌기 방지)
const STEPS := [0, 5, 10, 20, 30]                      # 콤보가 여기에 닿을 때마다 배율 ×1 ~ ×5
const TIME_LIMIT := 150.0                              # 이보다 빨리 끝낸 1초마다 TIME_POINT
const TIME_POINT := 400
const SHIELD_POINT := 5000                             # 남은 실드 셀 하나
const NO_HIT := 20000                                  # 실드를 하나도 잃지 않음
const RANK_S := {"observer": 110000, "fortress": 150000, "kraken": 140000, "satellite": 140000, "carrier": 130000}
const RANK_S_BASE := 120000


static func mult(combo: int) -> int:
	var m := 0
	for s in STEPS:
		if combo >= s: m += 1
	return m


## 처리 보너스. 반환: {time, shield, no_hit}
static func bonus(time: float, lives: int, cells: int) -> Dictionary:
	return {"time": int(maxf(0.0, TIME_LIMIT - time) * 10.0) * int(TIME_POINT * 0.1),
		"shield": lives * SHIELD_POINT, "no_hit": NO_HIT if lives >= cells else 0}


## 등급: S 기준의 100% · 75% · 50% · 그 아래
static func rank(stage_id: String, total: int) -> String:
	var k := total / float(RANK_S.get(stage_id, RANK_S_BASE))
	return "S" if k >= 1.0 else "A" if k >= 0.75 else "B" if k >= 0.5 else "C"


## 세 자리마다 쉼표
static func comma(n: int) -> String:
	var s := str(n)
	for i in range(s.length() - 3, 0, -3): s = s.insert(i, ",")
	return s
