extends Control
## HUD: 체력 가면, 추진 게이지, 배너, 비네트, 화면 플래시.
const UiFont := preload("res://scripts/ui_font.gd")

const Loc := preload("res://scripts/loc.gd")
const Player := preload("res://scripts/player.gd")
const DotFx := preload("res://scripts/dot_fx.gd")
const UiStyle := preload("res://scripts/ui_style.gd")

const BossHpBar := preload("res://scripts/boss_hp_bar.gd")
var boss_bar := BossHpBar.new()

var main: Node
var font: Font
var banner_title := ""
var banner_sub := ""
var banner_kind := ""
var banner_detail := ""
var flash_a := 0.0
var flash_c := Color.WHITE
var warp_t := 0.0                    # 퍼펙트 회피 '시간 정지' 틴트 남은 시간
var warp_max := 0.45


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = UiFont.make()


func banner(title: String, sub := "", kind := "", detail := "") -> void:
	banner_title = title
	banner_sub = sub
	banner_kind = kind
	banner_detail = detail


func clear_banner() -> void:
	banner_title = ""
	banner_sub = ""
	banner_detail = ""
	banner_kind = ""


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


var _tl_cache := {}                  # 문자열 조형(셰이핑)은 비싸므로 TextLine 을 재사용한다


func _line(s: String, size: int) -> TextLine:
	var key := "%d|%s" % [size, s]
	var tl: TextLine = _tl_cache.get(key)
	if tl == null:
		if _tl_cache.size() > 48:
			_tl_cache.clear()
		tl = TextLine.new()
		tl.add_string(s, font, size)
		_tl_cache[key] = tl
	return tl


func _text(pos: Vector2, s: String, size: int, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var tl := _line(s, size)
	var x := pos.x
	if align == HORIZONTAL_ALIGNMENT_CENTER and width > 0.0:
		x += (width - tl.get_size().x) * 0.5
	var top := Vector2(x, pos.y - tl.get_line_ascent())
	tl.draw_outline(get_canvas_item(),top,2,Color("0c1822",c.a))
	tl.draw(get_canvas_item(), top + Vector2(1, 2), Color(0, 0, 0, c.a * 0.7))
	tl.draw(get_canvas_item(), top, c)


const UI_SCALE_TOUCH := 1.7           # 작은 폰 화면에서 좌상단 UI가 PC와 비슷한 크기로 보이도록
var ui_k := 1.0                       # 현재 UI 배율 (그리기 좌표는 논리 좌표)

## 실제 내용의 폭으로 두 줄의 중심을 맞춘다. 큰 고정 배경판은 만들지 않는다.
static func status_width(cells: int, caption_width: float) -> float:
	return maxf(cells*40.0,caption_width)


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

	# 실드 셀과 보조 정보는 같은 중심축. 제목 설명은 기존 조작법에 남는다.
	var elapsed := "%02d:%04.1f"%[int(main.run_time)/60,fmod(main.run_time,60.0)]
	var caption := "%s · %s"%[Loc.t(main.Stages.LIST[main.stage_idx]["name"]),elapsed]
	var width := status_width(pl.stats.shield_cells,_line(caption,12).get_size().x)
	var center := 20.0+width*0.5
	for i in pl.stats.shield_cells:
		var cell := Vector2(center+(i-(pl.stats.shield_cells-1)*0.5)*40,40)
		_draw_life(cell, i < main.lives, main.heat_level() if i == main.lives - 1 else 0.0)   # 다음에 깨질 셀이 달아오른다
	if not boss.dead and boss.melee_warning():         # 근접공격 예고: 화면 위 ⚠ (글자 없이 위험구간·표지와 같은 진홍. 화면 밖 공격도 알린다)
		var mb := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.024)
		var wc := Vector2(s.x * 0.5, 42.0)
		DotFx.put(self, DotFx.Dots.ONE["warning"], DotFx.on_pixels(self, wc, 2.0), Color(1, 1, 1, 0.6 + 0.4 * mb), 2.0)
	if s.x >= 300.0 and s.y >= 300.0:                  # 패리 불가 공격이 화면 밖에서 다가오면 가장자리에 보라 ⚠ + 화살표
		var marked := PackedVector2Array()
		for q in boss.unparry_points(pl.position):
			_unparry_edge(s, (main.get_viewport().get_canvas_transform() * q) / ui_k, marked)

	# 상태 정보
	_text(Vector2(20,77),caption,12,UiStyle.C_TEXT,HORIZONTAL_ALIGNMENT_CENTER,width)

	# 배너
	if banner_title != "":
		_draw_banner(s)

	# 패리 성공 후 방향 지정(슬로우)
	if pl.aim_phase:
		var total: float = pl.stats.aim_time_perfect if pl.aim_perfect else pl.stats.aim_time
		var frac := clampf(pl.aim_left / total, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.3, 0.5, 0.95, 0.14))
		var bw := minf(320.0,s.x-64.0)
		var bx := (s.x - bw) * 0.5
		draw_rect(Rect2(bx-2,s.y*0.7-2,bw+4,10),UiStyle.C_INK)
		draw_rect(Rect2(bx,s.y*0.7,bw,6),Color("35505b"))
		draw_rect(Rect2(bx,s.y*0.7,bw*frac,6),Color("a6ece7"))

	# 조작
	if main.touch_ui == null:
		var hint := Loc.t("좌클릭: 회피·돌진 / 꾹: 차지 강습   우클릭 꾹: 패리   Esc: 메뉴 (조작법 보기)")
		var hint_size := 12
		while hint_size>9 and _line(hint,hint_size).get_size().x>s.x-40: hint_size-=1
		_text(Vector2(20,s.y-22),hint,hint_size,UiStyle.C_DIM)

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

	_draw_boss_bar(s)
	_draw_combo(s)


## 콤보 (2부터): 오른쪽 위에 숫자 · 이름 · 남은 시간 막대
func _draw_combo(s: Vector2) -> void:
	if main.combo < 2 or main.state != main.State.PLAY:
		return
	var cyan := DotFx.P.CYAN
	var top := 72.0 if main.touch_ui != null else 16.0      # 터치: 메뉴 단추 아래
	var right := s.x - 20.0
	var n := str(main.combo)
	var size := 60 if combo_pop > 0.5 else 48 if combo_pop > 0.0 else 36
	_text(Vector2(right - _line(n, size).get_size().x, top + 36.0 + (size - 36) * 0.25), n, size, cyan[5] if combo_pop > 0.5 else cyan[4])
	var word := Loc.t("콤보")
	_text(Vector2(right - _line(word, 12).get_size().x, top + 56.0), word, 12, cyan[3])
	var k := clampf(main.combo_t / main.COMBO_TIME, 0.0, 1.0)
	draw_rect(Rect2(right - 82.0, top + 62.0, 84.0, 8.0), UiStyle.C_INK)
	draw_rect(Rect2(right - 80.0, top + 64.0, 80.0, 4.0), cyan[1])
	draw_rect(Rect2(right - roundf(80.0 * k), top + 64.0, roundf(80.0 * k), 4.0), cyan[3])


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
	boss_bar.draw(self,s,font,title,amount,state)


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


var _banner_key := ""
var _banner_paragraph: TextParagraph
var _banner_detail_paragraph: TextParagraph
func _draw_banner(s: Vector2) -> void:
	var width := minf(820,s.x-48)
	var key := banner_sub+"|"+banner_detail+str(width)
	if key!=_banner_key:
		_banner_key = key
		_banner_paragraph = TextParagraph.new()
		_banner_paragraph.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_banner_paragraph.width = width-40
		_banner_paragraph.add_string(banner_sub,font,16)
		_banner_detail_paragraph = TextParagraph.new()
		_banner_detail_paragraph.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_banner_detail_paragraph.width = width-40
		_banner_detail_paragraph.add_string(banner_detail,font,20)
	var detail_height := _banner_detail_paragraph.get_size().y+16 if banner_detail!="" else 0.0
	var height := maxf(148,108+_banner_paragraph.get_size().y+detail_height)
	var top := Vector2((s.x-width)*0.5,(s.y-height)*0.5)
	# 결과는 큰 상자 대신 장면을 어둡게 잇는 띠와 독립 표제로 구분한다.
	var ink := Color(UiStyle.C_INK,0.85)
	var clear := Color(UiStyle.C_INK,0)
	var y := top.y-30
	draw_polygon(PackedVector2Array([Vector2(0,y),Vector2(s.x,y),Vector2(s.x,y+50),Vector2(0,y+50)]),PackedColorArray([clear,clear,ink,ink]))
	draw_rect(Rect2(0,y+50,s.x,height-40),ink)
	draw_polygon(PackedVector2Array([Vector2(0,top.y+height-20),Vector2(s.x,top.y+height-20),Vector2(s.x,top.y+height+30),Vector2(0,top.y+height+30)]),PackedColorArray([ink,ink,clear,clear]))
	var accent := Color("edaa8b") if banner_kind=="loss" else Color("a6ece7")
	draw_line(Vector2(s.x*0.5-36,top.y+2),Vector2(s.x*0.5+36,top.y+2),accent,3)
	var title_size := 42
	while title_size>18 and _line(banner_title,title_size).get_size().x>width-40: title_size-=2
	_text(Vector2(top.x,top.y+58),banner_title,title_size,accent,HORIZONTAL_ALIGNMENT_CENTER,width)
	var body_y := top.y+82
	if banner_detail!="":
		_banner_detail_paragraph.draw(get_canvas_item(),Vector2(top.x+20,body_y),UiStyle.C_TEXT)
		body_y+=detail_height
	_banner_paragraph.draw(get_canvas_item(),Vector2(top.x+20,body_y),UiStyle.C_DIM)
