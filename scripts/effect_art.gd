extends RefCounted
## 공용 결과 이펙트 52셀. 고정 원점·프레임을 시작할 때 캐시한다.
const BASE := "res://art/original/effects/"
const FAMILIES := {"hit":4,"parry":4,"intercept":4,"deflect":4,"fire":6,"shock":6,"sync":6,"charge":4,"pickup":4,"smoke":4,"fire_cyan":6}
const MARKS := {"impact":"hit","parry":"parry","intercept":"intercept","deflect":"deflect","energy":"pickup","smoke":"smoke"}
static var cache := {}

static func warm() -> void:
	for family in FAMILIES:
		for frame in FAMILIES[family]: texture(family,frame)

static func texture(family: String, frame: int) -> Texture2D:
	var name := "%s_%d"%[family,clampi(frame,0,FAMILIES[family]-1)]
	if not cache.has(name): cache[name] = load(BASE+name+".png")
	return cache[name]

## 접촉 첫 프레임을 짧게, 갈라져 걷히는 중간을 충분히 보여 준다.
static func frame_at(progress: float, count: int) -> int:
	var u := clampf(progress,0.0,1.0)
	if count == 4:
		if u < 0.16: return 0
		if u < 0.44: return 1
		if u < 0.76: return 2
		return 3
	return mini(count-1,int(u*count))

static func mark_texture(name: String, progress: float) -> Texture2D:
	var family: String = MARKS[name]
	return texture(family,frame_at(progress,FAMILIES[family]))

## 이전 11/9/9 호출과 시간·역재생 규약을 유지한다.
static func explosion(kind: int, frame: int, cyan_fire := false) -> Texture2D:
	var last := 10 if kind == 1 else 8
	var u := clampi(frame,0,last)/float(last)
	var family: String = "fire_cyan" if kind == 1 and cyan_fire else ["fire","shock","sync"][kind-1]
	return texture(family,mini(5,int(u*6)))
