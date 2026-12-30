extends RefCounted
## 동력 코어 (docs/PLAN_upgrade.md): 콜로서스를 처음 처리할 때마다 그 동력 코어를 얻는다. 작동하는 것은 장착한 코어뿐 (장착 칸 1개, 5스테이지를 깨면 2개, profile.gd).
## 코어 그림은 ui_dots.gd 의 core_<id> (깎은 보석 구체).
## 효과 = {수치 이름(player_stats.gd): ["set", 값] 또는 ["mul", 배율]}. 기본 수치에 얻은 순서대로 적용한다.

const CORES := {
	"breakthrough": {"name": "돌파 코어", "from": "observer",
		"desc": "돌진패리에 성공하면 리버스 드라이브 사거리가 무제한이 되고, 막아낸 탄이 표적으로 되돌아간다",
		"mods": {"breakthrough": ["set", true]}},
	"reflect": {"name": "반사 코어", "from": "fortress",
		"desc": "리버스 드라이브로 돌진하는 동안 둘레의 탄을 표적으로 되돌린다. PERFECT 드라이브는 범위와 개수가 늘어난다",
		"mods": {"reflect": ["set", true]}},
	"assault": {"name": "강습 코어", "from": "kraken",
		"desc": "차지 강습과 요격이 적중하면 짧은 충격파가 한 번 더 터진다. 요격을 연달아 성공할수록 피해도 커진다",
		"mods": {"assault": ["set", true]}},
	"sync": {"name": "동조 코어", "from": "satellite",
		"desc": "퍼펙트 회피에 성공하면 기체 둘레의 적 탄이 사라지고, 동조가 더 오래 유지된다",
		"mods": {"sync_clear": ["set", true], "sync_time": ["set", 6.0]}},
	"wingman": {"name": "호위기 코어", "from": "carrier",
		"desc": "호위기가 늘 기체 곁을 돌며 전투 중 표적을 지원 사격한다. PERFECT 패리에 성공하면 잠시 강화 사격을 퍼붓는다",
		"mods": {"wingman": ["set", true]}},
	"thermal": {"name": "축열 코어", "from": "reactor",
		"desc": "실드가 가득한 상태에서 잔류 에너지가 가득 차면, 다음 차지 강습이나 리버스 드라이브가 열파 폭발을 일으켜 주변 잔탄을 태우고 추가 피해를 준다",
		"mods": {"thermal": ["set", true]}},
	"gale": {"name": "질풍 코어", "from": "bird",
		"desc": "차지 강습이나 리버스 드라이브, 요격이 적중해 튕겨 나올 때 바람 파동으로 주변 잔탄을 밀어낸다. 드라이브·요격 뒤에는 다음 차지가 빠르게 모인다",
		"mods": {"gale": ["set", true]}},
}


## 기본 수치(base)에 장착한 코어를 적용한 새 수치
static func build(base: Resource, cores: Array) -> Resource:
	var st: Resource = base.duplicate()
	for id in cores:
		if CORES.has(id):
			_apply(st, CORES[id]["mods"])
	return st


static func _apply(st: Resource, mods: Dictionary) -> void:
	for key in mods:
		var op: Array = mods[key]
		match op[0]:
			"set":
				st.set(key, op[1])
			"mul":
				st.set(key, st.get(key) * op[1])
