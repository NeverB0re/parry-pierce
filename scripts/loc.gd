extends RefCounted
## 번역. 소스 문자열은 한국어(기본)이고, 영어는 EN 표에서 한국어 원문으로 찾는다 (표에 없으면 원문 그대로).
## 쓰는 법: Loc.t("한국어 원문") — 서식 문자열이면 번역한 뒤에 % 를 적용한다.  언어는 user://settings.cfg 에 저장된다.
## 상수 표(Stages·Upgrades)의 이름·설명은 쓰는 곳에서 Loc.t() 로 감싼다 (const 안에서는 함수를 못 부른다).

const PATH := "user://settings.cfg"

static var lang := "ko"              # "ko" | "en"
static var persist := true           # 헤드리스(테스트)에서는 읽고 쓰지 않는다
static var _listeners: Array[Callable] = []


## 시작할 때 한 번: 저장된 언어, 없으면 OS 언어(한국어면 ko, 아니면 en)
static func init() -> void:
	persist = DisplayServer.get_name() != "headless"
	if not persist:
		lang = "ko"
		return
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		var l := str(cf.get_value("general", "language", ""))
		if l == "ko" or l == "en":
			lang = l
			return
	lang = "ko" if OS.get_locale_language() == "ko" else "en"


static func t(s: String) -> String:
	if lang == "ko":
		return s
	return EN.get(s, s)


static func set_lang(l: String) -> void:
	if l != "ko" and l != "en":
		return
	lang = l
	if persist:
		var cf := ConfigFile.new()
		cf.load(PATH)
		cf.set_value("general", "language", l)
		cf.save(PATH)
	for cb in _listeners.duplicate():
		if cb.is_valid():
			cb.call()
		else:
			_listeners.erase(cb)


## 언어가 바뀌면 불릴 함수를 등록한다 (메뉴가 글자를 다시 만든다)
static func on_change(cb: Callable) -> void:
	_listeners.append(cb)


# ── 영어 표 (소스의 한글 문자열을 모아 만든 표. 새 문자열을 추가하면 여기에도 영어를 넣는다) ──
const EN := {
	"진행을 저장하지 못했습니다. 종료하면 변경 사항을 잃을 수 있습니다.": "Could not save progress. You may lose changes if you quit.",
	"장갑": "ARMOR",
	"주포": "MAIN GUN",
	"코어 노출": "CORE EXPOSED",
	"콤보": "COMBO",
	"동조 드라이브": "Sync Drive",
	"리버스 드라이브": "Reverse Drive",
	"PERFECT 드라이브": "PERFECT Drive",
	"완전 동조": "Full Sync",
	"PERFECT 패리": "PERFECT Parry",
	"퍼펙트 회피": "Perfect Evade",
	"전투 점수": "Battle score",
	"최대 콤보 %d": "Max combo %d",
	"무피격": "No damage",
	"새 최고 점수": "New high score",
	"최고 점수 %s": "High score %s",
	"개방 중": "OPENING",
	"실드 셀": "SHIELD CELLS",
	"좌클릭": "Left-click",
	"마우스": "Mouse",
	"좌우 이동": "steer left / right",
	"뒤집어 피하기": "flip to dodge",
	"다음 장 %d개 남음": "%d more page(s)",
	"다음 (Enter)": "Next (Enter)",
	"계속하기 (Enter)": "Continue (Enter)",
	"① 돌진 초반의 무적으로 탄을 통과": "① Pass through bullets at the start of a dash",
	"좌클릭!": "Left-click!",
	"우클릭 꾹 → 막으면 슬로우 → 방향 정하고 떼면 리버스 드라이브": "Hold right-click → block → slow-mo → aim and release for Reverse Drive",
	"막았다!": "Blocked!",
	"방향 지정 (슬로우)": "Aim (slow-mo)",
	"꾹": "Hold",
	"뗀다": "Release",
	"① 다가오는 탄막을 보고 스스로 돌진하며 패리를 누른다": "① See an incoming barrage, dash into it and press parry",
	"돌진 + 패리!": "Dash + Parry!",
	"돌진패리!": "Dash-Parry!",
	"멈춘 근접 공격에 차지 강습으로 부딪히면 요격!": "Ram a stopped melee attack with a Charge Strike to intercept!",
	"자세 고정 · 붉게 점멸 = 지금!": "Locked · flashing red = NOW!",
	"보라색 = 패리 불가 → 돌진으로 통과": "Purple = unparryable → dash through",
	"돌진!": "Dash!",
	"완전 동조!": "Full Sync!",
	"돌진": "Dash",
	"메뉴": "Menu",
	"%s — 콜로서스 「%s」": "%s — Colossus \"%s\"",
	"코어 에너지 확보": "Core Energy Secured",
	"클릭": "Click",
	"항로도로": "Route map",
	"다시": "Retry",
	"바로": "Now",
	"잠시 후 재시작": "Restarting shortly",
	"시간": "Time",
	"남은 실드": "Shields left",
	"얻은 코어": "New core",
	"최단 기록": "Best time",
	"새 최단 기록": "New best time",
	"이전 기록": "Previous best",
	"기체 손실": "Ship Lost",
	"일시정지": "Paused",
	"계속하기": "Resume",
	"처음부터 다시": "Restart",
	"항로도 (스테이지 선택)": "Route Map (stage select)",
	"조작법": "How to Play",
	"타이틀 화면": "Title Screen",
	"종료": "Quit",
	"뒤로": "Back",
	"소리": "Sound",
	"옵션": "Options",
	"전체 음량": "Master",
	"음악": "Music",
	"효과음": "Effects",
	"결계 위성": "Barrier Satellite",
	"퇴각 항로 4구간 — 궤도": "Retreat Route — Leg 4 (Orbit)",
	"동조 코어": "Sync Core",
	"퍼펙트 회피에 성공하면 기체 둘레의 적 탄이 사라지고, 동조가 더 오래 유지된다": "Perfect Evade clears nearby enemy bullets and Sync lasts longer.",
	"FTL 도약": "FTL JUMP",
	"시작": "Start",
	"처음부터 시작 (진행 초기화)": "New Game (erase progress)",
	"정말 초기화하고 시작합니다 — 한 번 더 누르세요": "This will erase your progress — click again to start",
	"이어하기": "Continue",
	"스테이지 선택 (항로도)": "Stage Select (route map)",
	"전체 화면": "Fullscreen",
	"관측자": "Observer",
	"퇴각 항로 1구간": "Retreat Route — Leg 1",
	"탄막 요새": "Barrage Fortress",
	"퇴각 항로 2구간": "Retreat Route — Leg 2",
	"크라켄": "Kraken",
	"퇴각 항로 3구간": "Retreat Route — Leg 3",
	"목적지": "Destination",
	"돌파 코어": "Breakthrough Core",
	"반격 코어": "Counter Core",
	"반사 코어": "Reflect Core",
	"강습 코어": "Assault Core",
	"축열 코어": "Thermal Core",
	"질풍 코어": "Gale Core",
	"적중!": "Hit!",
	"모으면 더 강하다 — 일반 돌진보다": "Charged hits harder than a normal dash",
	"약한 일격": "Weak hit",
	"강한 일격": "Strong hit",
	"다음 차지 크게 강화 · 무적": "Next charge greatly boosted · invulnerable",
	"돌진패리에 성공하면 리버스 드라이브 사거리가 무제한이 되고, 막아낸 탄이 표적으로 되돌아간다": "A Dash-Parry grants unlimited Reverse Drive range and sends the parried shot back.",
	"리버스 드라이브로 돌진하는 동안 둘레의 탄을 표적으로 되돌린다. PERFECT 드라이브는 범위와 개수가 늘어난다": "Reverse Drive sends nearby bullets back. PERFECT Drive widens range and limit.",
	"차지 강습과 요격이 적중하면 짧은 충격파가 한 번 더 터진다. 요격을 연달아 성공할수록 피해도 커진다": "Charge Strikes and intercepts trigger a follow-up shockwave. Chained intercepts deal more.",
	"마우스 방향으로 이동하며(위쪽으로 활공), %s(짧게)으로 돌진합니다. 돌진 직후 짧은 무적으로 탄을 통과합니다.": "Move toward the mouse (aim up to glide) and tap %s to dash. Brief invulnerability at the start lets you pass through bullets.",
	"%s(짧게)으로 돌진합니다. 돌진 직후 짧은 무적으로 탄을 통과합니다.": "Tap %s to dash. Brief invulnerability at the start lets you pass through bullets.",
	"돌진으로 표적에 부딪히면 피해를 주고 튕겨 오릅니다.": "Dash into a target to damage it and bounce off.",
	"저격은 조준경이 같은 간격으로 두 번 번쩍입니다. 세 번째 박자, 발사음이 '빵!' 하고 울릴 때 우클릭을 꾹 누르면 막습니다.": "The sniper's reticle flashes twice at an even pace. On the third beat, the moment you hear the shot, hold right-click to parry.",
	"막으면 시간이 느려집니다. 방향을 정하고 버튼을 떼면 리버스 드라이브 — 받아낸 힘으로 돌진하는 강력한 일격입니다.": "Time slows when you block. Aim and release for a Reverse Drive — a powerful strike with the energy you caught.",
	"근접공격이 자세를 잡고 붉게 점멸할 때 차지 강습으로 부딪히면 요격! 공격을 끊고 큰 피해를 줍니다.": "When a melee attack locks in place and flashes red, ram it with a Charge Strike to intercept — it is cut off and takes heavy damage.",
	"근접공격은 돌진으로 통과할 수 없습니다. 요격하거나 범위 밖으로 피하세요.": "Dashing does not pass through melee attacks. Intercept them or get out of range.",
	"보라색 공격은 패리할 수 없습니다. 돌진의 무적으로 통과하세요.": "Purple attacks cannot be parried. Pass through them with a dash.",
	"돌진을 시작한 직후 스치듯 피하면 완전 동조 — 다음 차지 강습이 매우 강해집니다.": "Graze one right after starting a dash for Full Sync — your next Charge Strike becomes much stronger.",
	"요격!": "Intercept!",
	"좌클릭을 꾹 눌러 모았다 떼면 차지 강습 — 일반 돌진보다 훨씬 강한 일격입니다.": "Hold left-click, then release for a Charge Strike — much stronger than a normal dash.",
	"차지 중에는 무적이 없고 표적을 향해 날아갑니다. 회피는 짧게 클릭해 돌진하세요.": "Charging has no invulnerability and launches toward targets. Tap briefly to dash-evade.",
	"잔탄은 패리하면 흡수만 됩니다. 리버스 드라이브는 나가지 않습니다.": "Parrying a small bullet only absorbs it. No Reverse Drive.",
	"잔탄에 맞으면 과열이 한 칸 쌓이고, 세 칸이 차면 실드 셀 하나가 깨집니다. 리버스 드라이브나 동조 드라이브로 적을 맞히면 과열이 한 칸 내려갑니다.": "Each small-bullet hit adds one heat; three heat breaks a shield cell. Hitting an enemy with a Reverse Drive or Sync Drive removes one heat.",
	"탄을 향해 돌진하며 패리하면 리버스 드라이브가 더 강해집니다.": "Parry while dashing into a shot for a stronger Reverse Drive.",
	"드라이브를 발사하면 돌진 쿨다운이 초기화됩니다.": "Launching the Drive resets the Dash cooldown.",
	"돌진 초반의 무적으로 주탄을 둘러싼 잔탄 고리를 뚫고 들어갈 수 있습니다.": "Use the start of the dash to pass through the shell's ring of pellets.",
	"② 금탄을 막고 방향을 정한다": "② Parry the gold bullet, then aim",
	"③ 버튼을 떼면 리버스 드라이브": "③ Release to launch Reverse Drive",
	"돌진 쿨다운 초기화": "Dash cooldown reset",
	"① 잔탄은 패리하면 흡수만 — 리버스 드라이브는 없다": "① Parrying small bullets only absorbs them — no Reverse Drive",
	"흡수": "Absorbed",
	"과열 -1": "Heat -1",
	"근접공격이 여러 번 이어지면 한 타씩 차례로 요격하세요. 요격에 성공하면 차지가 바로 다시 모여 다음 타도 요격할 수 있습니다.": "When melee blows come one after another, intercept them in turn. A successful intercept refills your charge at once, so you can intercept the next blow too.",
	"끝까지 모두 요격하면 마지막 일격에 촉수가 끊어지고 방어막이 약해집니다.": "Intercept every blow and the last one cuts the tentacle, weakening the shield.",
	"요격! 차지 즉시 회복": "Intercept! Charge refilled",
	"② 끝까지 요격 → 촉수가 끊어지고 방어막이 약해진다": "② Intercept them all → the tentacle is cut and the shield weakens",
	"① 이어지는 내려치기를 한 타씩 차지 강습으로 요격": "① Intercept each slam in turn with a Charge Strike",
	"② 돌진으로 표적에 부딪히면 피해 + 튕겨 오른다": "② Dash into a target: damage + bounce off",
	"② 맞을 때마다 과열이 한 칸씩 차오르고, 가득 차면 실드 셀 하나가 깨진다": "② Each hit fills one heat cell; when full, a shield cell breaks",
	"실드 셀 깨짐": "Shield cell lost",
	"③ 리버스 드라이브·동조 드라이브로 적을 맞히면 과열이 한 칸 빠진다": "③ Hit an enemy with a Reverse or Sync Drive: one heat cell drains",
	"회피": "Evade",
	"패리": "Parry",
	"돌진패리": "Dash Parry",
	"차지 강습": "Charge Strike",
	"요격": "Intercept",
	"잔탄": "Small Bullets",
	"연속 요격": "Chain Intercept",
	"패리 불가": "Unparryable",
	"동력 코어 장착": "Equip Cores",
	"항로도": "Route Map",
	"퇴각 항로": "Retreat",
	"도약지 %d": "Destination %d",
	"동력 코어": "Cores",
	"최단 기록 없음": "No record yet",
	"장착 칸이 비어 있습니다": "No core equipped",
	"콜로서스를 처리하면 그 동력 코어를 얻습니다. 코어를 눌러 장착하세요 — 장착한 코어만 작동합니다.": "Defeat a Colossus to take its power core. Click a core to equip it — only equipped cores work.",
	"콜로서스 「%s」를 처리하면 얻습니다": "Obtained by defeating Colossus \"%s\"",
	"최단 %s": "Best %s",
	"장착 칸 %d / %d": "Slots %d / %d",
	"잠김": "Locked",
	"빈 칸": "Empty",
	"누르면 장착": "Click to equip",
	"누르면 해제": "Click to unequip",
	"연습 다시 보기": "Replay a lesson",
	"모함": "Carrier",
	"퇴각 항로 5구간 — 정박지": "Retreat Route — Leg 5 (Anchorage)",
	"퇴각 항로 6구간 — 발전 구역": "Retreat Route — Leg 6 (Power Grid)",
	"강철 새": "Steel Bird",
	"퇴각 항로 7구간 — 폭풍권": "Retreat Route — Leg 7 (Storm Belt)",
	"지핵 굴착기": "Core Driller",
	"반응로": "Reactor",
	"방열 코어": "Radiator Core",
	"잔탄에 긁혀 쌓인 과열이 두 배 빨리 식는다": "Overheat from grazing small bullets cools down twice as fast",
	"호위기 코어": "Wingman Core",
	"호위기가 늘 기체 곁을 돌며 전투 중 표적을 지원 사격한다. PERFECT 패리에 성공하면 잠시 강화 사격을 퍼붓는다": "A wingman orbits you and fires support shots in combat. PERFECT Parry empowers it.",
	"실드가 가득한 상태에서 잔류 에너지가 가득 차면, 다음 차지 강습이나 리버스 드라이브가 열파 폭발을 일으켜 주변 잔탄을 태우고 추가 피해를 준다": "At full shields and max residue, your next Charge or Drive blasts small bullets and adds damage.",
	"차지 강습이나 리버스 드라이브, 요격이 적중해 튕겨 나올 때 바람 파동으로 주변 잔탄을 밀어낸다. 드라이브·요격 뒤에는 다음 차지가 빠르게 모인다": "Heavy hits push nearby small bullets away. Drives and intercepts speed up your next Charge.",
	"보라 유도탄": "Purple Homing",
	"보라 유도탄은 패리할 수 없으며, 기체를 향해 휘어져 날아옵니다.": "Purple homing bullets cannot be parried and curve toward your ship.",
	"돌진 초반의 무적으로 스치듯 피하면 동조 — 탄을 흡수하고 다음 차지 강습이 강해집니다.": "Graze one at the start of a dash for Sync — it absorbs the shot and boosts your next Charge Strike.",
	"동조!": "Sync!",
	"탄 흡수 · 다음 차지 강화": "Shot absorbed · next charge boosted",
	"보라 유도탄 = 패리 불가 → 돌진으로 스쳐 흡수": "Purple homing = unparryable → graze with a dash to absorb",
	"보라 저격 광선": "Purple Snipe",
	"보라 저격 광선은 발사 직전까지 조준이 따라옵니다. 단순 이동으로는 피할 수 없습니다.": "A purple snipe beam tracks you until it fires. Simple movement cannot dodge it.",
	"조준경이 두 번 번쩍인 뒤 세 번째 박자에 맞춰 돌진하면 퍼펙트 회피 — 광선을 흡수하고 완전 동조를 얻습니다.": "After two flashes, dash on the third beat for a Perfect Evade — absorbing the beam for Full Sync.",
	"광선 흡수 · 다음 차지 크게 강화": "Beam absorbed · next charge greatly boosted",
	"1박 · 2박 → 3박에 맞춰 돌진하면 퍼펙트 회피!": "Beat 1 · Beat 2 → Dash on Beat 3 for a Perfect Evade!",
	"웹 데모 (1~2스테이지 · 전체 7보스는 Windows판)": "Web Demo (Stages 1-2 · Full 7 bosses on Windows)",
	"웹 데모: 1~2스테이지 (전체 7보스는 Windows판)": "Web Demo: Stages 1-2 (Full 7 on Windows)",
	"웹 데모 클리어! 전체 7보스와 쾌적한 60fps는 Windows판에서 즐겨보세요.": "Web Demo Clear! Download Windows for all 7 Colossi & 60fps.",
	"현재 구현된 7종 콜로서스를 모두 격파했습니다!": "All 7 currently implemented Colossi defeated!",
}
