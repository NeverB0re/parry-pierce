extends RefCounted
## 아군은 자체 B 기체·효과, 공용 폭발은 Space Rage. 출처는 art/CREDITS.md.

const BASE := "res://art/SpaceRage/SpaceRage/"
const PLAYER_BASE := "res://art/original/player/"
const PLAYER_EFFECTS := ["shield", "parry", "flash", "spark", "aura", "hook", "charge", "tail", "smoke_0", "smoke_1"]
const SHIP_FRAMES := ["l2", "l1", "m", "r1", "r2"]       # 왼쪽으로 많이 기울임 → 가운데 → 오른쪽으로 많이 기울임
const EXPLOSION_FRAMES := {1: 11, 2: 9, 3: 9}            # 폭발 1(주황 불꽃) / 2(주황 링) / 3(청록 링)

static var _cache := {}


static func _load(rel: String) -> Texture2D:
	var t = _cache.get(rel)
	if t == null:
		t = load(rel if rel.begins_with("res://") else BASE + rel)
		_cache[rel] = t
	return t


## 기존 호출 규약 유지: "b"=평상, "r"=공격 발광. bank -1..1.
static func ship(color: String, bank: float) -> Texture2D:
	var i := clampi(int(round(bank * 2.0)) + 2, 0, 4)
	return player_tex("player_b_%s_%s" % ["attack" if color == "r" else "idle", SHIP_FRAMES[i]])


static func player_tex(name: String) -> Texture2D:
	return _load(PLAYER_BASE + name + ".png")


static func flame(strength: int, frame: int) -> Texture2D:
	return player_tex("exhaust_%d_%d" % [clampi(strength, 0, 2), posmod(frame, 4)])


static func damage(bank: float, severe: bool) -> Texture2D:
	var i := clampi(int(round(bank * 2.0)) + 2, 0, 4)
	return player_tex("crack_%s_%s" % ["high" if severe else "low", SHIP_FRAMES[i]])


## 플레이 전에 한 번만 읽어 첫 패리·과열 때 파일 접근을 피한다.
static func warm_player() -> void:
	for bank in SHIP_FRAMES:
		for state in ["idle", "attack"]:
			player_tex("player_b_%s_%s" % [state, bank])
		for level in ["low", "high"]:
			player_tex("crack_%s_%s" % [level, bank])
	for name in PLAYER_EFFECTS:
		player_tex(name)
	for i in 4:
		player_tex("wingman_%d" % i)
		for strength in 3:
			flame(strength, i)


## 이전 1~5 호출도 새 화염을 사용한다.
static func exhaust(frame: int) -> Texture2D:
	return flame(1, clampi(frame, 1, 5) - 1)


## 폭발 애니메이션 프레임 (kind 1~3, 0부터)
static func explosion(kind: int, frame: int) -> Texture2D:
	var n: int = EXPLOSION_FRAMES[kind]
	return _load("Explosions/explosion_%d_%02d.png" % [kind, clampi(frame, 0, n - 1) + 1])


static func explosion_frames(kind: int) -> int:
	return EXPLOSION_FRAMES[kind]
