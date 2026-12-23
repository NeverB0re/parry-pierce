extends RefCounted
## 화면 맨 위 오른쪽의 작은 한 줄: 방금 얻은 점수 · 배율과 콤보 · 총점. 실제 값은 main 의 것이고 여기는 보이는 움직임만 맡는다.
## 탄막을 가리지 않는 것이 먼저다: 작은 숫자 한 줄, 판을 깔지 않고, 탄보다 아래층에 그린다 (main 의 score_line 층)
## 평소에는 어둡게 가라앉아 있다가 점수나 콤보가 바뀔 때만 잠깐 밝아진다 (lit)
## 세기: 보통 = 숫자가 굴러 오름, 큰 행동 = 숫자가 차례로 튐, 배율 상승 = 배율이 커졌다 돌아오고 화면 위 끝을 빛줄기가 지나감

const Ui := preload("res://scripts/pixel_ui.gd")
const P := preload("res://scripts/dot_palette.gd")
const Score := preload("res://scripts/score.gd")

const FEED_T := 0.9                    # 얻은 점수가 머무는 시간
const FEED_HOLD := 0.45                # 큰 행동은 이만큼은 작은 점수에 밀리지 않는다
const HOP_T := 0.36
const UP_T := 0.5                      # 배율 상승 연출
const LOST_T := 0.5
const LIT_T := 1.0                     # 바뀐 뒤 밝게 보이는 시간. 마지막 FADE_T 동안 두 단계로 가라앉는다
const FADE_T := 0.3
## 배율 단계별 [밝은 빛, 숫자, 어두운 빛]
const TONE := [
	[P.BONE[5], P.BONE[4], P.IRON[5]],
	[P.CYAN[4], P.CYAN[3], P.CYAN[1]],
	[P.CYAN[5], P.CYAN[4], P.CYAN[2]],
	[P.AMBER[5], P.AMBER[4], P.AMBER[2]],
	[P.AMBER[6], P.AMBER[5], P.AMBER[3]],
]
## 작은 숫자 (4×6 도트). 글꼴보다 작지만 도트 한 칸의 크기는 같다
const GLYPH := {
	"0": ["0110", "1001", "1001", "1001", "1001", "0110"],
	"1": ["010", "110", "010", "010", "010", "111"],
	"2": ["1110", "0001", "0001", "0110", "1000", "1111"],
	"3": ["1110", "0001", "0110", "0001", "0001", "1110"],
	"4": ["1001", "1001", "1001", "1111", "0001", "0001"],
	"5": ["1111", "1000", "1110", "0001", "0001", "1110"],
	"6": ["0110", "1000", "1110", "1001", "1001", "0110"],
	"7": ["1111", "0001", "0010", "0010", "0100", "0100"],
	"8": ["0110", "1001", "0110", "1001", "1001", "0110"],
	"9": ["0110", "1001", "1001", "0111", "0001", "0110"],
	"+": ["000", "010", "111", "010", "000", "000"],
	"×": ["000", "101", "010", "101", "000", "000"],
	",": ["00", "00", "00", "00", "01", "10"],
}
static var _tex := {}                  # 글자 → [숫자 그림, 외곽선 그림] (흰색, 그릴 때 물들인다)

var shown := 0.0                       # 숫자판에 보이는 값 (실제 점수로 굴러 오른다)
var lit := 0.0                         # 밝기: LIT_T → 0 (0 = 평소의 어두운 상태)
var hop := 0.0                         # 큰 점수: HOP_T → 0
var up := 0.0                          # 배율 상승: UP_T → 0
var lost := 0.0                        # 콤보 끊김: LOST_T → 0
var lost_n := 0
var age := 0.0
var feed := {}                         # 방금 얻은 점수 하나 {n, big, age} 또는 비어 있음


func clear() -> void:
	shown = 0.0
	lit = 0.0
	hop = 0.0
	up = 0.0
	lost = 0.0
	feed = {}


func gain(kind: String, n: int) -> void:
	lit = LIT_T
	var big: bool = kind in Score.BIG
	if big: hop = HOP_T
	elif not feed.is_empty() and feed["big"] and feed["age"] < FEED_HOLD: return
	feed = {"n": "+" + Score.comma(n), "big": big, "age": 0.0}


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
	if not feed.is_empty():
		feed["age"] += dt
		if feed["age"] >= FEED_T: feed = {}


## 밝기 단계: 0 밝음 · 1 가라앉는 중 · 2 평소
func dim() -> int:
	return 0 if lit > FADE_T else 1 if lit > 0.0 else 2


## right = 화면 오른쪽 끝 (도트), top = 위 여백, pop = 콤보가 막 오른 정도 (hud.combo_pop)
func draw(ci: CanvasItem, right: float, top: float, score: int, combo: int, left_k: float, pop: float) -> void:
	var tone: Array = TONE[Score.mult(combo) - 1]
	var y := top + 4.0
	if up > 0.0: _streak(ci, right, tone)
	var x := right - 6.0
	var col: Color = [P.AMBER[5] if shown < score else P.BONE[4], P.IRON[7], P.IRON[5]][dim()]
	x = _small(ci, Score.comma(int(shown)), x, y, col, hop) - 7.0
	if combo >= 2: x = _combo(ci, x, y, combo, left_k, pop, tone) - 8.0
	elif lost > 0.0: x = _lost(ci, x, y) - 8.0
	if feed.is_empty(): return
	var a: float = feed["age"]
	var slide := roundf(8.0 * pow(1.0 - minf(a / 0.1, 1.0), 2.0))               # 총점 쪽으로 밀려 들어온다
	var fade := int(clampf((a - FEED_T + 0.24) / 0.12, 0.0, 2.0))               # 사라지기 전 두 번 어두워진다
	col = [P.IRON[8], P.IRON[7], P.IRON[5]][fade]
	if feed["big"]: col = P.AMBER[6 if a < 0.1 else [5, 3, 2][fade]]
	_small(ci, feed["n"], x - slide, y, col)


## 배율과 콤보 수, 바로 밑에 남은 시간 줄. x = 오른쪽 끝, 돌려주는 값 = 왼쪽 끝
func _combo(ci: CanvasItem, x: float, y: float, combo: int, left_k: float, pop: float, tone: Array) -> float:
	var d := dim()
	var at := _small(ci, str(combo), x, y - roundf(2.0 * pop), P.BONE[5] if pop > 0.4 else [tone[1], tone[2], P.IRON[5]][d])
	var m := Score.mult(combo)
	var chip := at - 3.0                                                          # 배율의 오른쪽 끝
	if m > 1:
		var s := "×%d" % m
		at = chip - _small_width(s)
		var k := up / UP_T
		if up > 0.0: sparks(ci, Vector2(chip - 4, y + 3), 1.0 - k, 4 + m, tone, 0.4)
		if k > 0.5: Ui.write(ci, s, chip - 1.0, y - 2.0, P.BONE[5] if k > 0.8 else tone[0], true, 1.0, P.IRON[0])
		else: _small(ci, s, chip, y, [tone[0], tone[1], tone[2]][d])
	if up > UP_T * 0.5: return at                                                 # 커진 배율과 겹치지 않게
	var hot := left_k < 0.3                                                       # 곧 끊긴다: 어두울 때도 붉게 보인다
	Ui.box(ci, at, y + 8, roundf((x - at) * clampf(left_k, 0.0, 1.0)), 1, P.BLOOD[5] if hot else [tone[1], tone[2], P.IRON[4]][d])
	return at


## 배율이 오른 순간: 빛줄기가 화면 맨 위 끝을 오른쪽에서 왼쪽으로 지나간다 (싸움터로 내려오지 않는다)
func _streak(ci: CanvasItem, right: float, tone: Array) -> void:
	var k := 1.0 - up / UP_T
	var from := roundf(right * (1.0 - pow(k, 0.7) * 1.3))
	var long := roundf(right * 0.55 * (1.0 - k)) + 12.0
	Ui.box(ci, from, 0, long, 1, tone[0])
	Ui.box(ci, from + roundf(long * 0.15), 1, roundf(long * 0.7), 1, tone[1])


## 끊긴 콤보: 붉게 식는다
func _lost(ci: CanvasItem, x: float, y: float) -> float:
	var k := 1.0 - lost / LOST_T
	return _small(ci, str(lost_n), x, y + roundf(4.0 * k * k), P.BLOOD[5 if k < 0.35 else 4 if k < 0.7 else 2])


## 작은 숫자: 자리마다 폭이 같아 굴러가도 흔들리지 않는다. x = 오른쪽 끝, 돌려주는 값 = 왼쪽 끝
func _small(ci: CanvasItem, s: String, x: float, y: float, col: Color, hop_t := 0.0) -> float:
	var line := dim() < 2                                                         # 평소에는 외곽선도 뺀다
	for i in range(s.length() - 1, -1, -1):
		x -= _cell(s[i])
		var g: Array = _glyph(s[i])
		var lift := _lift(i, hop_t, 2.0)
		var in_x := 1.0 if s[i] == "1" else 0.0
		for k in ([1, 0] if line else [0]):
			var tex: Texture2D = g[k]
			ci.draw_texture_rect(tex, Rect2(Vector2(x + in_x - 1.0, y - lift - 1.0) * Ui.U, tex.get_size() * Ui.U), false, P.IRON[0] if k == 1 else col)
	return x + 1.0


static func _cell(ch: String) -> float:
	return 5.0 if ch >= "0" and ch <= "9" else GLYPH[ch][0].length() + 1.0


static func _small_width(s: String) -> float:
	var w := -1.0
	for ch in s: w += _cell(ch)
	return w


static func _glyph(ch: String) -> Array:
	if not _tex.has(ch):
		var rows: Array = GLYPH[ch]
		var size := Vector2i(rows[0].length() + 2, rows.size() + 2)
		var ink := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
		var line := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
		for j in rows.size():
			for i in rows[j].length():
				if rows[j][i] != "1": continue
				ink.set_pixel(i + 1, j + 1, Color.WHITE)
				line.fill_rect(Rect2i(i, j, 3, 3), Color.WHITE)
		_tex[ch] = [ImageTexture.create_from_image(ink), ImageTexture.create_from_image(line)]
	return _tex[ch]


## 왼쪽 자리부터 차례로 튀는 높이
static func _lift(i: int, hop_t: float, h: float) -> float:
	var t := HOP_T - hop_t - i * 0.025
	return roundf(h * sin(PI * t / 0.16)) if hop_t > 0.0 and t > 0.0 and t < 0.16 else 0.0


## 점수 숫자판: 자리마다 폭이 같다. x = 오른쪽 끝, hop_t 가 남아 있으면 왼쪽 자리부터 차례로 튄다
static func digits(ci: CanvasItem, n: int, x: float, y: float, hi: Color, col: Color, hop_t := 0.0) -> void:
	var s := Score.comma(n)
	var wide := Ui.head_width("0", true)
	var at := x
	for i in range(s.length() - 1, -1, -1):
		var w := 8.0 if s[i] == "," else wide
		Ui.head(ci, s[i], at - floorf(w * 0.5), y - _lift(i, hop_t, 5.0), hi, 0.5, true, col)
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
static func sparks(ci: CanvasItem, c: Vector2, k: float, n: int, tone: Array, reach := 1.0) -> void:
	for i in n:
		var d := Vector2.from_angle(TAU * i / n + 0.4 + 0.5 * sin(i * 7.0))
		var far := (1.0 - pow(1.0 - k, 3.0)) * (30.0 + 14.0 * absf(sin(i * 3.7))) * reach
		var q := (c + d * Vector2(1.5, 0.8) * far + Vector2(0, 16.0 * k * k)).round()
		var big := 3 if k < 0.3 else 2 if k < 0.65 else 1
		Ui.box(ci, q.x, q.y, big, big, P.BONE[5] if k < 0.2 else tone[0] if k < 0.5 else tone[1] if k < 0.8 else tone[2])
