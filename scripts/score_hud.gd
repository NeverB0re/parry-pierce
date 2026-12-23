extends RefCounted
## 오른쪽 위: 점수 숫자판 · 콤보와 배율 · 방금 얻은 점수. 실제 값은 main 의 것이고 여기는 보이는 움직임만 맡는다.
## 탄보다 아래층에 그린다 (main 의 score_line 층). 쉬는 동안에는 한 단계만 어둡고, 바뀌면 바로 밝아진다 (lit)
## 세기: 보통 = 숫자가 굴러 오름, 큰 행동 = 숫자가 차례로 튐, 배율 상승 = 배율 패가 커지며 불티와 빛 띠

const Ui := preload("res://scripts/pixel_ui.gd")
const P := preload("res://scripts/dot_palette.gd")
const Loc := preload("res://scripts/loc.gd")
const Score := preload("res://scripts/score.gd")

const FEED_MAX := 2
const FEED_T := 1.25                   # 얻은 점수 한 줄이 머무는 시간
const HOP_T := 0.36
const UP_T := 0.5                      # 배율 상승 연출
const LOST_T := 0.5
const LIT_T := 1.6                     # 바뀐 뒤 밝게 보이는 시간
const WIDE := 200.0                    # 화면 오른쪽 끝에서 이 안쪽(도트)에만 그린다
## 배율 단계별 [숫자 윗빛, 숫자, 패 바탕, 패 윗빛]
const TONE := [
	[P.BONE[5], P.BONE[4], P.IRON[3], P.IRON[6]],
	[P.CYAN[4], P.CYAN[3], P.CYAN[1], P.CYAN[2]],
	[P.CYAN[5], P.CYAN[4], P.CYAN[2], P.CYAN[4]],
	[P.AMBER[5], P.AMBER[4], P.AMBER[2], P.AMBER[4]],
	[P.AMBER[6], P.AMBER[5], P.AMBER[3], P.AMBER[5]],
]
## 쉬는 동안의 색: 같은 색의 한 단계 아래
const REST := [
	[P.BONE[4], P.BONE[3], P.IRON[2], P.IRON[5]],
	[P.CYAN[3], P.CYAN[2], P.CYAN[0], P.CYAN[1]],
	[P.CYAN[4], P.CYAN[3], P.CYAN[1], P.CYAN[2]],
	[P.AMBER[4], P.AMBER[3], P.AMBER[1], P.AMBER[3]],
	[P.AMBER[5], P.AMBER[4], P.AMBER[2], P.AMBER[4]],
]
const SPARK := [P.BONE[5], P.BONE[4], P.BONE[2]]                              # 튀는 불티는 뼈색: 금색·주황 조각은 탄처럼 보인다

var shown := 0.0                       # 숫자판에 보이는 값 (실제 점수로 굴러 오른다)
var lit := 0.0                         # 밝기: LIT_T → 0 (0 = 쉬는 상태)
var hop := 0.0                         # 큰 점수: HOP_T → 0
var up := 0.0                          # 배율 상승: UP_T → 0
var lost := 0.0                        # 콤보 끊김: LOST_T → 0
var lost_n := 0
var age := 0.0
var feed: Array[Dictionary] = []       # {text, big, age} 앞이 최신


func clear() -> void:
	shown = 0.0
	lit = 0.0
	hop = 0.0
	up = 0.0
	lost = 0.0
	feed.clear()


func gain(kind: String, n: int) -> void:
	lit = LIT_T
	var big: bool = kind in Score.BIG
	feed.push_front({"text": Loc.t(Score.NAMES[kind]) + "  +" + Score.comma(n), "big": big, "age": 0.0})
	if feed.size() > FEED_MAX: feed.pop_back()
	if big: hop = HOP_T


func mult_up() -> void:
	lit = LIT_T
	up = UP_T
	lost = 0.0


func combo_lost(n: int) -> void:
	up = 0.0
	if Score.mult(n) < 2: return
	lit = LIT_T
	lost = LOST_T
	lost_n = n


func step(dt: float, score: int) -> void:
	age += dt
	lit = maxf(0.0, lit - dt)
	hop = maxf(0.0, hop - dt)
	up = maxf(0.0, up - dt)
	lost = maxf(0.0, lost - dt)
	shown = minf(score, shown + maxf(400.0, (score - shown) * 9.0) * dt)
	for i in range(feed.size() - 1, -1, -1):
		feed[i]["age"] += dt
		if feed[i]["age"] >= FEED_T: feed.remove_at(i)


## right = 화면 오른쪽 끝 (도트), top = 위 여백, pop = 콤보 숫자가 커진 정도 (hud.combo_pop)
func draw(ci: CanvasItem, right: float, top: float, score: int, combo: int, left_k: float, pop: float) -> void:
	var tone: Array = (TONE if lit > 0.0 else REST)[Score.mult(combo) - 1]
	var calm: Array = (TONE if lit > 0.0 else REST)[0]
	digits(ci, int(shown), right - 10.0, top + 5.0, P.AMBER[5] if shown < score else calm[0], P.AMBER[4] if shown < score else calm[1], hop)
	var y := top + 37.0
	if combo >= 2: _combo(ci, right, y, combo, left_k, pop, tone)
	elif lost > 0.0: _lost(ci, right, y)
	var fy := y + (39.0 if combo >= 2 or lost > 0.0 else -2.0)
	for f in feed:
		var a: float = f["age"]
		var slide := roundf(26.0 * pow(1.0 - minf(a / 0.12, 1.0), 2.0))              # 오른쪽에서 밀려 들어온다
		var fade := int(clampf((a - FEED_T + 0.36) / 0.12, 0.0, 2.0))               # 사라지기 전 두 번 어두워진다
		var col: Color = [P.BONE[5], P.IRON[7], P.IRON[5]][fade]
		if f["big"]: col = P.AMBER[6 if a < 0.1 else [5, 3, 2][fade]]
		Ui.write(ci, f["text"], right - 12.0 + slide, fy, col, f["big"], 1.0, P.IRON[0])
		fy += 14.0


func _combo(ci: CanvasItem, right: float, y: float, combo: int, left_k: float, pop: float, tone: Array) -> void:
	var word := Loc.t("콤보")
	var m := Score.mult(combo)
	var n := str(combo)
	var edge := right - 18.0 - Ui.width(word, true)                               # 콤보 숫자의 오른쪽 끝
	if up > 0.0:                                                                  # 배율이 오른 순간 뒤로 지나가는 빛 띠: 굵고 밝게 시작해 가늘고 어둡게
		var k := up / UP_T
		var h := int(roundf(22.0 * k * k)) + 1
		var w := roundf(190.0 * (1.0 - pow(k, 4.0)))
		Ui.band(ci, right - w, y + 11.0 - floorf(h * 0.5), w + 8.0, h, tone[2] if k > 0.45 else P.IRON[3], tone[3], P.IRON[1])
	if pop > 0.5: big(ci, n, edge, y + 26.0, tone[0])
	else: Ui.head(ci, n, edge, y, tone[0], 1.0, true, tone[1])
	Ui.write(ci, word, edge + 6.0, y + 10.0, P.BONE[5 if lit > 0.0 else 4], true, 0.0, P.IRON[0])
	if m > 1:
		var cx := edge - Ui.head_width(n, true) - 36.0
		if pop > 0.5: cx -= Ui.width(n, true)
		_chip(ci, cx, y, m, tone)
	var hot := left_k < 0.3                                                       # 곧 끊긴다
	var bar := roundf(86.0 * clampf(left_k, 0.0, 1.0))
	Ui.box(ci, right - 100, y + 28, 88, 6, P.IRON[0])
	Ui.box(ci, right - 99, y + 29, 86, 4, P.IRON[2])
	Ui.box(ci, right - 99, y + 29, bar, 4, P.BLOOD[3] if hot else tone[1])
	Ui.box(ci, right - 99, y + 29, bar, 1, P.BLOOD[5] if hot else tone[0])


## 배율 패 (x = 가운데). 오른 순간에는 크게 튀고 불티가 난다. ×5 는 계속 불씨가 오른다
func _chip(ci: CanvasItem, x: float, y: float, m: int, tone: Array) -> void:
	var s := "×%d" % m
	var k := up / UP_T
	var grow := roundf(5.0 * maxf(0.0, k - 0.6) / 0.4)
	if up > 0.0: sparks(ci, Vector2(x, y + 11), 1.0 - k, 6 + m * 2, SPARK)
	if m == 5:
		for i in 5:
			var t := fposmod(age * 1.5 + i * 0.37, 1.0)
			Ui.box(ci, x - 14 + (i * 13) % 27 + roundf(sin(t * 6.0 + i) * 1.5), y - roundf(t * 12.0) + 2, 1, 2 if t < 0.5 else 1, P.BONE[5 if t < 0.35 else 3 if t < 0.7 else 2])
	Ui.band(ci, x - 26 - grow, y - grow, 50 + grow * 2, 23 + int(grow) * 2, tone[3] if k > 0.8 else tone[2], P.BONE[5] if k > 0.8 else tone[3], P.IRON[1])
	if k > 0.6: big(ci, s, x + roundf(Ui.width(s, true) * 1.5), y + 26.0, P.BONE[5])
	else: Ui.head(ci, s, x + 1, y, P.BONE[5 if lit > 0.0 else 4], 0.5, true, P.BONE[5 if lit > 0.0 else 4])


## 끊긴 콤보: 붉게 식으며 떨어진다
func _lost(ci: CanvasItem, right: float, y: float) -> void:
	var k := 1.0 - lost / LOST_T
	var col: Color = P.BLOOD[4 if k < 0.35 else 3 if k < 0.7 else 2]
	Ui.head(ci, str(lost_n), right - 18.0 - Ui.width(Loc.t("콤보"), true), y + roundf(22.0 * k * k), col, 1.0, true, P.BLOOD[3 if k < 0.35 else 2])


## 점수 숫자판: 자리마다 폭이 같다. x = 오른쪽 끝, hop_t 가 남아 있으면 왼쪽 자리부터 차례로 튄다
static func digits(ci: CanvasItem, n: int, x: float, y: float, hi: Color, col: Color, hop_t := 0.0) -> void:
	var s := Score.comma(n)
	var wide := Ui.head_width("0", true)
	var at := x
	for i in range(s.length() - 1, -1, -1):
		var w := 8.0 if s[i] == "," else wide
		var t := (HOP_T - hop_t) * 1.0 - i * 0.025
		var lift := roundf(5.0 * sin(PI * t / 0.16)) if hop_t > 0.0 and t > 0.0 and t < 0.16 else 0.0
		Ui.head(ci, s[i], at - floorf(w * 0.5), y - lift, hi, 0.5, true, col)
		at -= w


static func digits_width(n: int) -> float:
	var s := Score.comma(n)
	var commas := s.count(",")
	return (s.length() - commas) * Ui.head_width("0", true) + commas * 8.0


## 도트를 n 배로 키운 글자 (튀는 순간, 등급). x = 오른쪽 끝, base = 바탕선
static func big(ci: CanvasItem, s: String, x: float, base: float, col: Color, n := 3) -> void:
	var f := Ui.font(true)
	var at := Vector2(x + 1.0 - Ui.width(s, true) * n, base) * Ui.U
	for o in [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1), Vector2(0, 2)]:
		ci.draw_string(f, at + o * Ui.U, s, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.FONT_SIZE * n, P.IRON[0])
	ci.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.FONT_SIZE * n, col)


## 사방으로 튀는 네모 불티. k = 0 → 1
static func sparks(ci: CanvasItem, c: Vector2, k: float, n: int, tone: Array) -> void:
	for i in n:
		var d := Vector2.from_angle(TAU * i / n + 0.4 + 0.5 * sin(i * 7.0))
		var far := (1.0 - pow(1.0 - k, 3.0)) * (30.0 + 14.0 * absf(sin(i * 3.7)))
		var q := (c + d * Vector2(1.5, 0.8) * far + Vector2(0, 16.0 * k * k)).round()
		var big := 3 if k < 0.3 else 2 if k < 0.65 else 1
		Ui.box(ci, q.x, q.y, big, big, P.BONE[5] if k < 0.2 else tone[0] if k < 0.5 else tone[1] if k < 0.8 else tone[2])
