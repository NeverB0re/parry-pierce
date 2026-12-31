extends RefCounted
## 점수 & 3대 지표 직관 등급 (v0.247):
## 전투 점수 = 성공한 행동마다 기본점 × 콤보 배율. 처리하면 시간·실드·무피격 보너스를 더해 총점을 기록한다.
## 최종 등급(S/A/B/C)은 '생존(피격) · 속도(클리어 타임) · 기교(초당 전투 점수)' 3축을 투명하게 평가해 정한다.
## 빨리 깼다고 타수가 적어 손해 보지 않으며, 한 대도 안 맞고 깔끔히 깼으면 확실히 S를 받는다.

const POINTS := {
	"dash": 50, "charge": 200, "sync": 400, "drive": 400, "drive_perfect": 800, "sync_full": 1000,
	"intercept": 400, "parry": 200, "parry_perfect": 500, "evade": 200, "evade_strong": 400,
}
const NAMES := {
	"dash": "돌진", "charge": "차지 강습", "sync": "동조 드라이브", "drive": "리버스 드라이브", "drive_perfect": "PERFECT 드라이브",
	"sync_full": "완전 동조", "intercept": "요격", "parry": "패리", "parry_perfect": "PERFECT 패리",
	"evade": "퍼펙트 회피", "evade_strong": "퍼펙트 회피",
}
const BIG := ["drive_perfect", "sync_full", "parry_perfect"]
const GUARD := ["parry", "parry_perfect", "evade", "evade_strong"]
const GUARD_MAX := 3                                   # 공격 없이 이어서 받을 수 있는 방어 점수 한도
const STEPS := [0, 5, 10, 20, 30]                      # 콤보 배율 ×1 ~ ×5
const TIME_LIMIT := 150.0                              # 이보다 빨리 끝낸 1초마다 TIME_POINT
const TIME_POINT := 400
const SHIELD_POINT := 5000                             # 남은 실드 셀 하나
const NO_HIT := 20000                                  # 무피격 보너스
# 호환용 단일 점수 랭크 기준 (구 코드/단위 테스트 호환)
const RANK_S := {"observer": 110000, "fortress": 150000, "kraken": 140000, "satellite": 140000, "carrier": 130000}
const RANK_S_BASE := 120000

# 3대 지표 기준: 보스별 S 목표 시간(초) · 초당 기교 점수 기준
const PAR_TIME := {
	"observer": 75.0, "fortress": 85.0, "kraken": 105.0,
	"satellite": 115.0, "carrier": 120.0, "reactor": 115.0, "bird": 110.0,
}
const PAR_TIME_BASE := 105.0
const STYLE_S := 700.0                                 # 초당 전투 점수 (입문 관측자는 0.8배)
const STYLE_A := 450.0
const STYLE_B := 250.0
const GRADE_NAMES := ["C", "B", "A", "S"]


static func mult(combo: int) -> int:
	var m := 0
	for s in STEPS:
		if combo >= s: m += 1
	return m


## 처리 보너스. hits_taken >= 0 이면 실제 무피격(0회) 기준, 생략(-1)이면 풀실드 여부로 판정
static func bonus(time: float, lives: int, cells: int, hits_taken := -1) -> Dictionary:
	var safe := (hits_taken == 0) if hits_taken >= 0 else (lives >= cells)
	return {"time": int(maxf(0.0, TIME_LIMIT - time) * 10.0) * int(TIME_POINT * 0.1),
		"shield": lives * SHIELD_POINT, "no_hit": NO_HIT if safe else 0}


## 3대 지표 직관 평가: 생존(피격) · 속도(시간) · 기교(초당 전투 점수) → 각각 0(C)~3(S), 합 7+ = S / 5+ = A / 3+ = B / 그 외 C
## - 무피격(3) + 무난한 속도(2) + 무난한 기교(2) = 7 → 확정 S!
## - 1피격(2)이어도 빠르고(3) 기교가 화려하면(3) = 8 → S 가능!
static func evaluate(stage_id: String, combat_score: int, time: float, lives: int, cells: int, hits_taken := -1) -> Dictionary:
	var hits := hits_taken if hits_taken >= 0 else maxi(0, cells - lives)
	var surv := 3 if hits == 0 else (2 if hits == 1 or lives >= cells else (1 if hits == 2 or lives > 0 else 0))
	var par: float = float(PAR_TIME.get(stage_id, PAR_TIME_BASE))
	var spd := 3 if time <= par else (2 if time <= par * 1.35 else (1 if time <= par * 1.75 else 0))
	var scale := 0.8 if stage_id == "observer" else 1.0
	var rate := float(combat_score) / maxf(time, 25.0)
	var sty := 3 if rate >= STYLE_S * scale else (2 if rate >= STYLE_A * scale else (1 if rate >= STYLE_B * scale else 0))
	var sum := surv + spd + sty
	var final_rank := "S" if sum >= 7 else ("A" if sum >= 5 else ("B" if sum >= 3 else "C"))
	return {
		"rank": final_rank,
		"survival": GRADE_NAMES[surv],
		"speed": GRADE_NAMES[spd],
		"style": GRADE_NAMES[sty],
	}


## 호환용 단일 총점 기준 등급
static func rank(stage_id: String, total: int) -> String:
	var k := total / float(RANK_S.get(stage_id, RANK_S_BASE))
	return "S" if k >= 1.0 else "A" if k >= 0.75 else "B" if k >= 0.5 else "C"


## 세 자리마다 쉼표
static func comma(n: int) -> String:
	var s := str(n)
	for i in range(s.length() - 3, 0, -3): s = s.insert(i, ",")
	return s
