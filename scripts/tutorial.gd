extends CanvasLayer
## 튜토리얼 팝업: 새 메커니즘이 처음 나올 때 게임을 멈추고 반복 재생 애니메이션 + 설명을 보여 준다.
## 애니메이션은 코드로 그린 짧은 루프(움짤)다 (tutorial_stage.gd). 한 번 본 장은 다시 자동으로 뜨지 않고(user://tutorial.cfg),
## ESC 메뉴의 '조작법'에서 언제든 다시 볼 수 있다.
const Loc := preload("res://scripts/loc.gd")
const Ui := preload("res://scripts/pixel_ui.gd")
const Stage := preload("res://scripts/tutorial_stage.gd")
const P := preload("res://scripts/dot_palette.gd")
const PLATE := Rect2(36, 8, 568, 344)        # 판 (도트, 640×360 화면)
const ROW := 16                              # 글 한 줄 높이 (도트)

const ORDER := ["dodge", "charge", "parry", "unparry", "intercept", "barrage", "dashparry", "purple_bolt", "tentacle", "purple_snipe"]   # 처음 보여 주는 순서: ① 돌진·차지·패리·패리 불가·요격 ② 잔탄·돌진패리·보라 유도탄 ③ 연속 요격·보라 저격 광선
const SAVE_PATH := "user://tutorial.cfg"

var enabled := true                  # false: 자동 팝업·저장 없음 (테스트·헤드리스)
var seen := {}
var queue: Array = []
var current := ""
var was_paused := false
var was_mouse := Input.MOUSE_MODE_VISIBLE

var root: Control                    # 640×360 도트 화면 (가운데에 맞춘다)
var plate: Control
var stage: Control
var btn: Button
var title := ""
var body: Array = []                 # 항목마다 Ui.flow 의 [줄, x, 글, 색] 조각들
var page_text := ""
var view := Vector2.ZERO             # 마지막으로 맞춘 화면 크기


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_load_seen()
	_build_ui()


# ── 내용 ───────────────────────────────────────────────
func _pages() -> Dictionary:
	var dash := Loc.t("좌클릭")
	return {
		"dodge": {
			"title": Loc.t("회피"),
			"lines": [
				Loc.t("마우스 방향으로 이동하며(위쪽으로 활공), %s(짧게)으로 돌진합니다. 돌진 직후 짧은 무적으로 탄을 통과합니다.") % dash,
				Loc.t("돌진으로 표적에 부딪히면 피해를 주고 튕겨 오릅니다."),
			],
		},
		"parry": {
			"title": Loc.t("패리"),
			"lines": [
				Loc.t("저격은 조준경이 같은 간격으로 두 번 번쩍입니다. 세 번째 박자, 발사음이 '빵!' 하고 울릴 때 우클릭을 꾹 누르면 막습니다."),
				Loc.t("막으면 시간이 느려집니다. 방향을 정하고 버튼을 떼면 리버스 드라이브 — 받아낸 힘으로 돌진하는 강력한 일격입니다."),
			],
		},
		"dashparry": {
			"title": Loc.t("돌진패리"),
			"lines": [
				Loc.t("탄을 향해 돌진하며 패리하면 리버스 드라이브가 더 강해집니다."),
				Loc.t("드라이브를 발사하면 돌진 쿨다운이 초기화됩니다."),
				Loc.t("돌진 초반의 무적으로 주탄을 둘러싼 잔탄 고리를 뚫고 들어갈 수 있습니다."),
			],
		},
		"charge": {
			"title": Loc.t("차지 강습"),
			"lines": [
				Loc.t("좌클릭을 꾹 눌러 모았다 떼면 차지 강습 — 일반 돌진보다 훨씬 강한 일격입니다."),
				Loc.t("차지 중에는 무적이 없고 표적을 향해 날아갑니다. 회피는 짧게 클릭해 돌진하세요."),
			],
		},
		"intercept": {
			"title": Loc.t("요격"),
			"lines": [
				Loc.t("근접공격이 자세를 잡고 붉게 점멸할 때 차지 강습으로 부딪히면 요격! 공격을 끊고 큰 피해를 줍니다."),
				Loc.t("근접공격은 돌진으로 통과할 수 없습니다. 요격하거나 범위 밖으로 피하세요."),
			],
		},
		"barrage": {
			"title": Loc.t("잔탄"),
			"lines": [
				Loc.t("잔탄은 패리하면 흡수만 됩니다. 리버스 드라이브는 나가지 않습니다."),
				Loc.t("잔탄에 맞으면 과열이 한 칸 쌓이고, 세 칸이 차면 실드 셀 하나가 깨집니다. 리버스 드라이브나 동조 드라이브로 적을 맞히면 과열이 한 칸 내려갑니다."),
			],
		},
		"tentacle": {
			"title": Loc.t("연속 요격"),
			"lines": [
				Loc.t("근접공격이 여러 번 이어지면 한 타씩 차례로 요격하세요. 요격에 성공하면 차지가 바로 다시 모여 다음 타도 요격할 수 있습니다."),
				Loc.t("끝까지 모두 요격하면 마지막 일격에 촉수가 끊어지고 방어막이 약해집니다."),
			],
		},
		"unparry": {
			"title": Loc.t("패리 불가"),
			"lines": [
				Loc.t("보라색 공격은 패리할 수 없습니다. 돌진의 무적으로 통과하세요."),
				Loc.t("돌진을 시작한 직후 스치듯 피하면 완전 동조 — 다음 차지 강습이 매우 강해집니다."),
			],
		},
		"purple_bolt": {
			"title": Loc.t("보라 유도탄"),
			"lines": [
				Loc.t("보라 유도탄은 패리할 수 없으며, 기체를 향해 휘어져 날아옵니다."),
				Loc.t("돌진 초반의 무적으로 스치듯 피하면 동조 — 탄을 흡수하고 다음 차지 강습이 강해집니다."),
			],
		},
		"purple_snipe": {
			"title": Loc.t("보라 저격 광선"),
			"lines": [
				Loc.t("보라 저격 광선은 발사 직전까지 조준이 따라옵니다. 단순 이동으로는 피할 수 없습니다."),
				Loc.t("조준경이 두 번 번쩍인 뒤 세 번째 박자에 맞춰 돌진하면 퍼펙트 회피 — 광선을 흡수하고 완전 동조를 얻습니다."),
			],
		},
	}


# ── 색 규칙 (게임과 같다): 금 = 패리할 수 있는 탄, 보라 = 패리 불가, 진홍 = 근접, 주황 = 잔탄, 파랑 = 이로운 효과 ──
const C_GOLD: Color = P.AMBER[4]
const C_PURPLE: Color = P.VIOLET[4]
const C_RED: Color = P.BLOOD[4]
const C_ORANGE: Color = P.BLOOD[5]
const C_BLUE: Color = P.CYAN[3]
const TERMS := {
	"ko": [["금색 탄", C_GOLD], ["주탄", C_GOLD], ["유도탄", C_GOLD], ["보라 유도탄", C_PURPLE], ["보라 저격 광선", C_PURPLE], ["보라색 공격", C_PURPLE], ["근접공격", C_RED], ["근접 공격", C_RED],
		["잔탄", C_ORANGE], ["무적", C_BLUE], ["완전 동조", C_BLUE], ["퍼펙트 회피", C_BLUE], ["동조", C_BLUE], ["탄을 흡수하고", C_BLUE], ["광선을 흡수하고", C_BLUE], ["쿨다운이 초기화", C_BLUE], ["바로 다시 모여", C_BLUE], ["한 칸 내려갑니다", C_BLUE]],
	"en": [["gold bullets", C_GOLD], ["Gold bullets", C_GOLD], ["main shot", C_GOLD], ["homing missiles", C_GOLD], ["Purple homing bullets", C_PURPLE], ["purple snipe beam", C_PURPLE], ["Purple attacks", C_PURPLE],
		["melee attack", C_RED], ["Melee attack", C_RED], ["melee blows", C_RED], ["melee", C_RED], ["small bullets", C_ORANGE], ["small bullet", C_ORANGE],
		["Small bullet", C_ORANGE], ["invincible", C_BLUE], ["Full Sync", C_BLUE], ["Perfect Evade", C_BLUE], ["Sync", C_BLUE], ["hits harder", C_BLUE], ["refills your charge", C_BLUE], ["removes one heat", C_BLUE]],
}


## 설명 글을 [글, 색] 조각으로 나눈다: 개념어만 색을 입힌다 (긴 말부터, 한 번 칠한 곳은 다시 칠하지 않는다)
static func _colorize(s: String) -> Array:
	var terms: Array = TERMS.get(Loc.lang, TERMS["ko"]).duplicate()
	terms.sort_custom(func(a, b): return String(a[0]).length() > String(b[0]).length())
	var marks := []                                    # [시작, 끝, 색]
	for tc in terms:
		var term: String = tc[0]
		var i := s.find(term)
		while i >= 0:
			var end := i + term.length()
			if marks.all(func(m): return i >= int(m[1]) or end <= int(m[0])): marks.append([i, end, tc[1]])
			i = s.find(term, end)
	marks.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
	var out := []
	var at := 0
	for m in marks:
		if m[0] > at: out.append([s.substr(at, m[0] - at), P.BONE[5]])
		out.append([s.substr(m[0], m[1] - m[0]), m[2]])
		at = m[1]
	if at < s.length(): out.append([s.substr(at), P.BONE[5]])
	return out


## 장 제목 (ESC 메뉴·타이틀의 조작법 목록용)
func page_title(id: String) -> String:
	return String(_pages()[id]["title"])


# ── 저장 ───────────────────────────────────────────────
func _load_seen() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) == OK:
		for id in ORDER:
			seen[id] = bool(cf.get_value("seen", id, false))


func _save_seen() -> void:
	if not enabled:
		return
	var cf := ConfigFile.new()
	for id in ORDER:
		cf.set_value("seen", id, bool(seen.get(id, false)))
	cf.save(SAVE_PATH)


## 처음부터 시작(진행 초기화) 시 본 튜토리얼 기록도 함께 초기화해 첫 보스 안내가 다시 뜨게 한다
func reset_seen() -> void:
	seen.clear()
	queue.clear()
	_save_seen()


# ── 표시 ───────────────────────────────────────────────
func is_open() -> bool:
	return visible


## 처음 보는 장만 골라 연속으로 띄운다 (자동 트리거용). 이미 열려 있으면 뒤에 붙인다
func request(ids: Array) -> void:
	if not enabled:
		return
	var fresh: Array = []
	for id in ids:
		if not seen.get(id, false) and not fresh.has(id) and not queue.has(id) and current != id:
			fresh.append(id)
	if fresh.is_empty():
		return
	for id in fresh:
		seen[id] = true
	_save_seen()
	queue.append_array(fresh)
	if not visible:
		_open_next(true)


## 다시 보기 (ESC 메뉴): 본 적 있어도 띄우고, 저장은 건드리지 않는다
func replay(id: String) -> void:
	queue.clear()
	queue.append(id)
	_open_next(true)


func _open_next(first: bool) -> void:
	if queue.is_empty():
		_close()
		return
	if first and not visible:
		was_paused = get_tree().paused
		was_mouse = Input.mouse_mode
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	current = queue.pop_front()
	var pg: Dictionary = _pages()[current]
	title = pg["title"]
	body = pg["lines"].map(func(l: String) -> Array: return Ui.flow(_colorize(l), PLATE.size.x - 54.0))
	page_text = "" if queue.is_empty() else Loc.t("다음 장 %d개 남음") % queue.size()
	btn.text = Loc.t("다음 (Enter)") if not queue.is_empty() else Loc.t("계속하기 (Enter)")
	_layout()
	stage.set("kind", current)
	stage.set("t", 0.0)
	stage.set_process(true)
	visible = true
	btn.grab_focus()


## 글 줄 수에 맞춰 그림 높이를 정한다 (글이 길면 그림이 낮아진다)
func _layout() -> void:
	view = root.get_viewport_rect().size
	Ui.fit(root)
	var rows := 0
	for item in body: rows += int(item[-1][0]) + 1
	var high := clampf(PLATE.size.y - 96.0 - rows * ROW - 4.0 * body.size(), 112.0, 184.0)
	Ui.place(stage, PLATE.position.x + 20.0, PLATE.position.y + 48.0, PLATE.size.x - 40.0, floorf(high * 0.5) * 2.0)
	var wide := maxf(104.0, btn.need())
	Ui.place(btn, PLATE.get_center().x - floorf(wide * 0.5), PLATE.end.y - 29.0, wide, 22.0)
	plate.queue_redraw()
	btn.queue_redraw()


func _process(_dt: float) -> void:
	if visible and root.get_viewport_rect().size != view: _layout()


func _paint(c: Control) -> void:
	if current == "": return
	var x := PLATE.position.x
	var y := PLATE.position.y
	var w := PLATE.size.x
	Ui.plate(c, x, y, w, PLATE.size.y)
	Ui.head(c, title, x + 20, y + 10)
	Ui.write(c, page_text, x + w - 20, y + 20, P.IRON[7], false, 1.0)
	Ui.box(c, x + 16, y + 41, w - 32, 1, P.IRON[0])
	Ui.box(c, x + 16, y + 42, w - 32, 1, P.IRON[4])
	var pic := Rect2(stage.position / Ui.U, stage.size / Ui.U)
	for edge in [[2.0, P.IRON[0]], [1.0, P.IRON[4]]]:
		var r := pic.grow(edge[0])
		Ui.box(c, r.position.x, r.position.y, r.size.x, r.size.y, edge[1])
	var at := pic.end.y + 11.0
	for item in body:
		for i in range(-2, 3): Ui.box(c, x + 21 + absi(i), at + 6 + i, 5 - absi(i) * 2, 1, P.CYAN[3])
		for q in item: Ui.write(c, q[2], x + 34 + q[1], at + q[0] * ROW, q[3])
		at += (int(item[-1][0]) + 1) * ROW + 4


func _close() -> void:
	visible = false
	stage.set_process(false)                  # 닫혀 있는 동안은 애니메이션을 돌리지 않는다
	current = ""
	queue.clear()
	get_tree().paused = was_paused
	Input.mouse_mode = was_mouse


func _input(e: InputEvent) -> void:
	if not visible:
		return
	var accept := false
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER or e.keycode == KEY_SPACE or e.keycode == KEY_ESCAPE:
			accept = true
		get_viewport().set_input_as_handled()
	if accept:
		_open_next(false)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	plate = Ui.Canvas.new(_paint)
	root.add_child(plate)
	stage = Stage.new()
	stage.process_mode = Node.PROCESS_MODE_ALWAYS
	stage.clip_contents = true
	stage.set_process(false)
	root.add_child(stage)
	btn = NextButton.new()
	btn.pressed.connect(func() -> void: _open_next(false))
	root.add_child(btn)


## 청록 띠의 '다음 / 계속하기' 단추. 누를 키를 옆에 그린다
class NextButton extends Ui.DotButton:
	func _key() -> String:
		return "Enter" if text.contains("(Enter)") else ""

	func need() -> float:
		return Ui.width(label(), true) + 32.0 + (Ui.width(_key()) + 16.0 if _key() != "" else 0.0)

	func _draw() -> void:
		var w := size.x / Ui.U
		var tw := Ui.width(label(), true)
		var x := floorf((w - need()) * 0.5) + 18.0
		Ui.band(self, 0, 0, w, int(size.y / Ui.U), P.CYAN[3] if is_pressed() else P.CYAN[2], P.CYAN[4], P.CYAN[1])
		Ui.write(self, label(), x, 5, P.BONE[5], true, 0.0, P.CYAN[0])
		if _key() != "": Ui.key(self, x + tw + 8.0, 3, _key())
