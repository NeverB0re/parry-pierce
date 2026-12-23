extends Control
## HUD: 실드 셀, 조작 표시, 콤보, 결과 띠, 비네트, 화면 플래시. 그림과 글자는 pixel_ui.gd 의 도트 부품

const Loc := preload("res://scripts/loc.gd")
const Player := preload("res://scripts/player.gd")
const DotFx := preload("res://scripts/dot_fx.gd")
const Ui := preload("res://scripts/pixel_ui.gd")
const P := preload("res://scripts/dot_palette.gd")
const Upgrades := preload("res://scripts/upgrades.gd")

const BossHpBar := preload("res://scripts/boss_hp_bar.gd")
var boss_bar := BossHpBar.new()

var main: Node
var banner_title := ""
var banner_kind := ""                # "win" · "loss"
var result := {}                     # 승리: time, record (기록 경신), best (경신이면 이전 기록), lives, core (얻은 코어 id 또는 "")
var flash_a := 0.0
var flash_c := Color.WHITE
var warp_t := 0.0                    # 퍼펙트 회피 '시간 정지' 틴트 남은 시간
var warp_max := 0.45


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func banner(title: String, kind: String, info := {}) -> void:
	banner_title = title
	banner_kind = kind
	result = info


func clear_banner() -> void:
	banner("", "")


func flash(a: float, c := Color.WHITE) -> void:
	flash_a = maxf(flash_a, a)
	flash_c = c


func warp(t: float) -> void:
	warp_t = t
	warp_max = t


var combo_pop := 0.0                  # 콤보가 오른 순간 1 → 0: 숫자가 커졌다 돌아온다


func step(dt: float) -> void:
	combo_pop = maxf(0.0, combo_pop - dt * 6.0)
	if main!=null and main.boss!=null:
		boss_bar.step(dt,main.boss.get_instance_id(),main.boss.gauge_values())
	flash_a = maxf(0.0, flash_a - dt * 3.0)
	warp_t = maxf(0.0, warp_t - dt)
	queue_redraw()


const UI_SCALE_TOUCH := 1.7           # 작은 폰 화면에서 좌상단 UI가 PC와 비슷한 크기로 보이도록
var ui_k := 1.0                       # 현재 UI 배율 (그리기 좌표는 논리 좌표)


func _draw() -> void:
	var real := get_viewport_rect().size
	_draw_vignette(real)
	ui_k = UI_SCALE_TOUCH if main.touch_ui != null else 1.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(ui_k, ui_k))
	var s := real / ui_k
	var pl = main.player
	var boss = main.boss

	# 용암 경고: 낮을수록 화면 아래가 붉게 물든다
	var heat := clampf(1.0 + pl.position.y / 500.0, 0.0, 1.0)
	if heat > 0.0:
		var hc := Color(1.0, 0.25, 0.05, 0.45 * heat)
		var hz := Color(1.0, 0.25, 0.05, 0.0)
		draw_polygon(PackedVector2Array([Vector2(0, s.y * 0.45), Vector2(s.x, s.y * 0.45), s, Vector2(0, s.y)]), PackedColorArray([hz, hz, hc, hc]))

	var quiet: bool = banner_title != "" or main.menu.visible      # 결과 띠와 일시정지 화면 옆으로는 HUD 를 내보이지 않는다
	if not quiet: _draw_status(s)
	if not boss.dead and boss.melee_warning():         # 근접공격 예고: 화면 위 ⚠ (글자 없이 위험구간·표지와 같은 진홍. 화면 밖 공격도 알린다)
		var mb := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.024)
		var wc := Vector2(s.x * 0.5, 42.0)
		DotFx.put(self, DotFx.Dots.ONE["warning"], DotFx.on_pixels(self, wc, 2.0), Color(1, 1, 1, 0.6 + 0.4 * mb), 2.0)
	if s.x >= 300.0 and s.y >= 300.0:                  # 패리 불가 공격이 화면 밖에서 다가오면 가장자리에 보라 ⚠ + 화살표
		var marked := PackedVector2Array()
		for q in boss.unparry_points(pl.position):
			_unparry_edge(s, (main.get_viewport().get_canvas_transform() * q) / ui_k, marked)

	if banner_title != "":                             # 띠는 메뉴처럼 언제나 기준 도트 크기로
		draw_set_transform(Vector2.ZERO)
		_draw_banner(real)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(ui_k, ui_k))

	# 패리 성공 후 방향 지정(슬로우)
	if pl.aim_phase:
		var total: float = pl.stats.aim_time_perfect if pl.aim_perfect else pl.stats.aim_time
		var frac := clampf(pl.aim_left / total, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.3, 0.5, 0.95, 0.14))
		var bw := minf(160.0, floorf(s.x * 0.5) - 32.0)
		var bx := floorf((s.x * 0.5 - bw) * 0.5)
		var by := floorf(s.y * 0.35)
		Ui.box(self, bx - 2, by - 2, bw + 4, 9, P.IRON[0])
		Ui.box(self, bx - 1, by - 1, bw + 2, 7, P.IRON[5])
		Ui.box(self, bx, by, bw, 5, P.IRON[1])
		Ui.box(self, bx, by, roundf(bw * frac), 5, P.CYAN[3])
		Ui.box(self, bx, by, roundf(bw * frac), 1, P.CYAN[5])

	if warp_t > 0.0:                          # 퍼펙트 회피: 청록 틴트 + 가장자리에서 모여드는 선
		var wk := clampf(warp_t / warp_max, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.1, 0.85, 0.75, 0.05 * wk))
		var c := s * 0.5
		for i in 12:
			var a := TAU * i / 12.0 + 0.11
			var d := Vector2.from_angle(a)
			var edge := minf((s.x * 0.5) / maxf(absf(d.x), 0.001), (s.y * 0.5) / maxf(absf(d.y), 0.001))
			var p1 := c + d * edge * (0.98 - 0.35 * (1.0 - wk))
			var p0 := c + d * edge * (1.0 - 0.18 * wk - 0.0)
			draw_line(p0, p1, Color(0.5, 1.0, 0.9, 0.22 * wk), 1.0)

	if flash_a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, s), Color(flash_c, flash_a))

	if not quiet:
		_draw_boss_bar(s)
		_draw_combo(s)


## 왼쪽 위 실드 셀과 스테이지 · 시간, 왼쪽 아래 조작
func _draw_status(s: Vector2) -> void:
	for i in main.player.stats.shield_cells:
		_draw_life(Vector2(40 + i * 42, 42), i < main.lives, main.heat_level() if i == main.lives - 1 else 0.0)   # 다음에 깨질 셀이 달아오른다
	var place := Loc.t(main.Stages.LIST[main.stage_idx]["name"])
	Ui.write(self, place, 10, 36, P.BONE[5], true, 0.0, P.IRON[0])
	Ui.write(self, "%02d:%04.1f" % [int(main.run_time) / 60, fmod(main.run_time, 60.0)], 16.0 + Ui.width(place, true), 36, P.IRON[8], false, 0.0, P.IRON[0])
	if main.touch_ui != null: return
	var y := floorf(s.y * 0.5) - 22.0
	var x := 12.0
	for e in [["mouse_l", "돌진"], ["mouse_r", "패리"]]:
		var word := Loc.t(e[1])
		Ui.put(self, e[0], x, y)
		Ui.write(self, word, x + 14, y, P.BONE[4], false, 0.0, P.IRON[0])
		x += 24.0 + Ui.width(word)
	x += Ui.key(self, x, y - 2, "Esc")
	Ui.write(self, Loc.t("메뉴"), x + 4, y, P.BONE[4], false, 0.0, P.IRON[0])


## 콤보 (2부터): 오른쪽 위에 숫자 · 이름 · 남은 시간 막대
func _draw_combo(s: Vector2) -> void:
	if main.combo < 2 or main.state != main.State.PLAY:
		return
	var right := floorf(s.x * 0.5)
	var top := 28.0 if main.touch_ui != null else 0.0       # 터치: 메뉴 단추 아래
	var word := Loc.t("콤보")
	var edge := right - 18.0 - Ui.width(word, true)         # 숫자의 오른쪽 끝
	var n := str(main.combo)
	if combo_pop > 0.5:                                     # 오른 순간: 한 번 더 크게
		var f := Ui.font(true)
		var at := Vector2(edge + 1.0 - Ui.width(n, true) * 3.0, top + 38.0) * Ui.U
		for o in [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1), Vector2(0, 2)]:
			draw_string(f, at + o * Ui.U, n, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.FONT_SIZE * 3, P.IRON[0])
		draw_string(f, at, n, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.FONT_SIZE * 3, P.CYAN[5])
	else:
		Ui.head(self, n, edge, top + 10, P.CYAN[5], 1.0, true, P.CYAN[4])
	Ui.write(self, word, edge + 6, top + 20, P.BONE[5], true, 0.0, P.IRON[0])
	var k := roundf(86.0 * clampf(main.combo_t / main.COMBO_TIME, 0.0, 1.0))
	Ui.box(self, right - 100, top + 38, 88, 6, P.IRON[0])
	Ui.box(self, right - 99, top + 39, 86, 4, P.IRON[2])
	Ui.box(self, right - 99, top + 39, k, 4, P.CYAN[3])
	Ui.box(self, right - 99, top + 39, k, 1, P.CYAN[4])


func _draw_boss_bar(s: Vector2) -> void:
	if main.state!=main.State.PLAY or banner_title!="" or main.stage_idx>=4: return
	var boss=main.boss
	if boss.dead or (main.stage_idx==0 and not boss.awake): return
	var values: Vector3=boss.gauge_values()
	if values.y<=0: return
	# 물리 정지 캡처/도약 직후에도 이전 보스의 수치를 그리지 않는다.
	if boss_bar.owner_id!=boss.get_instance_id() or boss_bar.seen!=values.x:
		boss_bar.step(0,boss.get_instance_id(),values)
	var title:=Loc.t(main.Stages.LIST[main.stage_idx]["name"])
	var state := BossHpBar.display_state(values.x,boss.core_sealed())
	var amount: String
	match state:
		BossHpBar.DisplayState.OPENING: amount=Loc.t("개방 중")
		BossHpBar.DisplayState.EXPOSED: amount=Loc.t("코어 노출")
		_: amount=str(ceili(values.x/values.y*100))+"%"
	boss_bar.draw(self,s,title,amount,state)


## 다음 표적(부위 또는 심장)이 화면 밖이면 가장자리에 방향 표시
## 화면 밖의 패리 불가 공격(sp) 쪽 가장자리: 보라 ⚠ 표지 + 그쪽을 가리키는 화살표 (글자 없음, 점멸)
## marked = 이번 화면에 이미 찍은 표지. 거의 같은 자리에는 겹쳐 찍지 않는다 (겹치면 표지가 번져 보인다)
func _unparry_edge(s: Vector2, sp: Vector2, marked: PackedVector2Array) -> void:
	if Rect2(Vector2.ZERO, s).has_point(sp):
		return
	var m := 30.0
	var center := s * 0.5
	var d := sp - center
	var k := minf((s.x * 0.5 - m) / maxf(absf(d.x), 0.001), (s.y * 0.5 - m) / maxf(absf(d.y), 0.001))
	var p := ((center + d * k) * 0.5).floor() * 2.0 + Vector2.ONE   # 두 픽셀 칸의 한가운데 (화살표 위아래가 똑같게)
	for q in marked:
		if q.distance_to(p) < 48.0:
			return
	marked.append(p)
	var dir := d.normalized()
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02)
	var core := Color(1.0, 0.62, 0.86)
	var a := dir * 18.0                                     # 화살표 (바깥 = 공격 쪽)
	var o := dir.orthogonal() * 13.0
	DotFx.fill(self, PackedVector2Array([p + a, p - a * 0.6 + o, p - a * 0.2, p - a * 0.6 - o]), Color(core, 0.75 + 0.25 * pulse), 2.0)
	var wc := p - dir * 44.0                                # ⚠ 표지 (화살표 안쪽)
	DotFx.put(self, DotFx.Dots.ONE["warning_violet"], DotFx.on_pixels(self, wc, 2.0), Color(1, 1, 1, 0.75 + 0.25 * pulse), 2.0)


## 목숨 아이콘: 플레이어 기체 스프라이트. 잃은 목숨은 어둡게 식은 회색 + 금 간 모양
## 실드 셀 아이콘. heat(0~1): 잔탄 긁힘이 쌓이면 이 셀이 달아오르고 금이 간다 (깨질 셀)
func _draw_life(o: Vector2, alive: bool, heat := 0.0) -> void:
	const DOT := 2.0
	o = DotFx.on_pixels(self, o, DOT)
	if alive:
		if heat <= 0.0:
			DotFx.put(self, DotFx.Dots.SHIP[0], o, Color.WHITE, DOT)
			return
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * (0.006 + 0.012 * heat))
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:                       # 달아오른 테두리 1도트
			DotFx.put(self, DotFx.Dots.MASK[0], o + d * DOT, DotFx.P.EMBER[3 + int(heat * 2.0 + pulse)], DOT)
		DotFx.put(self, DotFx.Dots.SHIP[0], o, Color(1.0, 1.0 - 0.12 * heat, 1.0 - 0.3 * heat), DOT)
		DotFx.put(self, DotFx.Dots.CRACK[1 if heat >= 0.75 else 0][0], o, Color(1, 1, 1, 0.6 + 0.4 * pulse), DOT)
		return
	DotFx.put(self, DotFx.Dots.SHIP[0], o, Color(0.3, 0.31, 0.36), DOT)
	DotFx.put(self, DotFx.Dots.CRACK[1][0], o, DotFx.P.STEEL[0], DOT)


func _draw_vignette(s: Vector2) -> void:
	var inset := 260.0
	var dark := Color(0, 0, 0, 0.55)
	var clear := Color(0, 0, 0, 0)
	var o := [Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]
	var i := [Vector2(inset, inset * 0.6), Vector2(s.x - inset, inset * 0.6), Vector2(s.x - inset, s.y - inset * 0.6), Vector2(inset, s.y - inset * 0.6)]
	for k in 4:
		var n := (k + 1) % 4
		draw_polygon(PackedVector2Array([o[k], o[n], i[n], i[k]]), PackedColorArray([dark, dark, clear, clear]))


## 결과: 장면을 어둡게 가로지르는 철 띠. 승리는 기록 명판 셋, 패배는 한 줄
func _draw_banner(s: Vector2) -> void:
	var w := ceilf(s.x / Ui.U)
	var cx := floorf(w * 0.5)
	var win := banner_kind == "win"
	var h := 126.0 if win else 72.0
	var y := floorf(s.y / Ui.U * 0.5) - (72.0 if win else 36.0)
	draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.5))
	Ui.box(self, 0, y - 3, w, h + 6, P.IRON[0])
	Ui.box(self, 0, y - 2, w, 1, P.BONE[4])
	Ui.box(self, 0, y - 1, w, 1, P.BONE[2])
	Ui.box(self, 0, y + h, w, 1, P.BONE[3])
	Ui.box(self, 0, y + h + 1, w, 1, P.BONE[1])
	Ui.box(self, 0, y + 1, w, h - 2, P.IRON[1])
	for x in [10, 26, 42]:
		for ry in [y + 8, y + h - 10]:
			Ui.rivet(self, x, ry)
			Ui.rivet(self, w - 2 - x, ry)
	Ui.head(self, banner_title, cx, y + 12, P.CYAN[4] if win else P.BLOOD[4], 0.5)
	if not win:
		_prompt(cx, y + 48, [["", Loc.t("잠시 후 재시작")]] if main.touch_ui != null else [["", Loc.t("잠시 후 재시작")], ["key", "R"], ["", Loc.t("바로")]])
		return
	if not result.is_empty(): _draw_result(cx, y + 46)
	_prompt(cx, y + 104, [["bold", Loc.t("탭")], ["", Loc.t("항로도로")]] if main.touch_ui != null else [["bold", Loc.t("클릭")], ["", Loc.t("항로도로")], ["key", "R"], ["", Loc.t("다시")]])


func _draw_result(cx: float, y: float) -> void:
	var core: String = result["core"]
	var names := ["새 최단 기록" if result["record"] else "시간", "남은 실드", "얻은 코어" if core != "" else "이전 기록" if result["record"] else "최단 기록"]
	for i in 3:
		var x := cx + (i - 1) * 170.0
		Ui.plate(self, x - 75, y, 150, 50, false, false)
		Ui.write(self, Loc.t(names[i]), x, y + 5, P.AMBER[4] if i == 0 and result["record"] else P.IRON[7], false, 0.5)
	Ui.write(self, main.world.fmt_time(result["time"]), cx - 170, y + 26, P.AMBER[5], true, 0.5)
	for i in int(result["lives"]):
		DotFx.put(self, DotFx.Dots.SHIP[0], (Vector2(cx + roundf((i - (result["lives"] - 1) * 0.5) * 22.0), y + 33) + Vector2(0.5, 0.5)) * Ui.U, Color.WHITE, Ui.U)
	if core == "":
		Ui.write(self, main.world.fmt_time(result["best"]), cx + 170, y + 26, P.BONE[5], true, 0.5)
		return
	var word := Loc.t(Upgrades.CORES[core]["name"])
	var left := cx + 170.0 - roundf((14.0 + Ui.width(word, true)) * 0.5)
	Ui.put(self, "heart", left, y + 28)
	Ui.write(self, word, left + 14, y + 26, P.BONE[5], true)


## 가운데로 모은 조작 한 줄. parts = [["" 글 · "bold" 강조 · "key" 키 그림, 글], …]
func _prompt(cx: float, y: float, parts: Array) -> void:
	var wide := -6.0
	for p in parts: wide += Ui.width(p[1], p[0] == "bold") + (26.0 if p[0] == "key" else 6.0)
	var x := cx - roundf(wide * 0.5)
	for p in parts:
		if p[0] == "key":
			x += 12.0 + Ui.key(self, x + 12, y - 2, p[1]) + 6.0
		else:
			Ui.write(self, p[1], x, y, P.CYAN[4] if p[0] == "bold" else P.BONE[4], p[0] == "bold")
			x += Ui.width(p[1], p[0] == "bold") + 6.0
