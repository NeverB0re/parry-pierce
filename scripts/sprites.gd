extends RefCounted
## 아군은 자체 B 기체·효과, 공용 폭발은 Space Rage. 출처는 art/CREDITS.md.

const BASE := "res://art/SpaceRage/SpaceRage/"
const PLAYER_BASE := "res://art/original/player/"
const PLAYER_EFFECTS := ["shield", "parry", "flash", "spark", "aura", "hook", "charge", "tail", "smoke_0", "smoke_1"]
const SHIP_FRAMES := ["l2", "l1", "m", "r1", "r2"]       # 왼쪽으로 많이 기울임 → 가운데 → 오른쪽으로 많이 기울임
const EXPLOSION_FRAMES := {1: 11, 2: 9, 3: 9}            # 폭발 1(주황 불꽃) / 2(주황 링) / 3(청록 링)

static var _cache := {}
static var _outlines := {}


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


## 시인성용 외곽은 시작 시 한 번만 생성한다. 평상·공격은 알파가 같아 공유한다.
static func outline(bank: float, outer: bool) -> Texture2D:
	var i := clampi(int(round(bank * 2.0)) + 2, 0, 4)
	return _outlines["%d_%s" % [i, outer]]


static func draw_immune_edge(ci: CanvasItem, rect: Rect2, bank: float, opacity: float) -> void:
	var i := clampi(int(round(bank * 2.0)) + 2, 0, 4)
	ci.draw_texture_rect(_outlines["%d_aura" % i], rect, false, Color(0.01, 0.04, 0.09, opacity))
	ci.draw_texture_rect(outline(bank, true), rect, false, Color(0.12, 0.7, 1.0, opacity))
	ci.draw_texture_rect(outline(bank, false), rect, false, Color(0.7, 0.97, 1.0, opacity))


static func _warm_outlines() -> void:
	if not _outlines.is_empty():
		return
	for i in 5:
		var source := ship("b", (i - 2) * 0.5).get_image()
		for radius in [2, 4, 6]:
			var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
			for y in 64:
				for x in 64:
					if source.get_pixel(x, y).a < 0.5:
						continue
					for dy in range(-radius, radius + 1):
						for dx in range(-radius, radius + 1):
							if dx * dx + dy * dy <= radius * radius and x + dx >= 0 and x + dx < 64 and y + dy >= 0 and y + dy < 64:
								image.set_pixel(x + dx, y + dy, Color.WHITE)
			var key := "%d_aura" % i if radius == 6 else "%d_%s" % [i, radius == 4]
			_outlines[key] = ImageTexture.create_from_image(image)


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
	_warm_outlines()


## 이전 1~5 호출도 새 화염을 사용한다.
static func exhaust(frame: int) -> Texture2D:
	return flame(1, clampi(frame, 1, 5) - 1)


## 폭발 애니메이션 프레임 (kind 1~3, 0부터)
static func explosion(kind: int, frame: int) -> Texture2D:
	var n: int = EXPLOSION_FRAMES[kind]
	return _load("Explosions/explosion_%d_%02d.png" % [kind, clampi(frame, 0, n - 1) + 1])


static func explosion_frames(kind: int) -> int:
	return EXPLOSION_FRAMES[kind]
