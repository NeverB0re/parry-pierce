extends Control
## 모바일 터치 조작: 왼쪽 플로팅 스틱(방향), 오른쪽 큰 돌진/차지 버튼 + 바로 붙은 작은 패리 버튼, 우상단 일시정지.
## 모바일에서만(또는 --touch 로 시험할 때) main.gd 가 만든다. 마우스 조작은 그대로 유지된다.

const BTN_PARRY_R := 122.0           # 기존 이름 유지: 실제 큰 회피/차지 버튼 반지름
const BTN_DASH_R := 78.0             # 기존 이름 유지: 실제 작은 패리 버튼 반지름
const BTN_GAP := 6.0
const STICK_R := 120.0               # 스틱 최대 반경
const STICK_ZONE := 0.5              # 화면 왼쪽 이 비율 안에서 시작한 터치만 스틱
const MARGIN := 60.0                 # 노치/가장자리 여유
const LIFT := 96.0                   # 바닥에서 띄우는 높이 (손바닥에 가려지지 않도록)
const UiStyle := preload("res://scripts/ui_style.gd")
const UiFont := preload("res://scripts/ui_font.gd")
const Loc := preload("res://scripts/loc.gd")
var font: Font
var _labels := {}

var main: Node
var stick := Vector2.ZERO            # -1..1 (방향 입력)
var stick_origin := Vector2.ZERO
var stick_pos := Vector2.ZERO
var fingers := {}                    # index -> "stick" | "parry" | "dash" | "pause"
var parry_down := false
var dash_down := false


func _ready() -> void:
	font = UiFont.make()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


## 큰 회피/차지: 오른쪽 아래, 기존 좌표·호출 이름을 유지한다.
func parry_center() -> Vector2:
	var s := get_viewport_rect().size
	return Vector2(s.x - MARGIN - BTN_PARRY_R - 16.0, s.y - LIFT - BTN_PARRY_R)


## 작은 패리: 큰 버튼의 왼쪽 위에 거의 맞닿게
func dash_center() -> Vector2:
	var dir := Vector2(-0.8, -0.6)
	return parry_center() + dir * (BTN_PARRY_R + BTN_DASH_R + BTN_GAP)


func pause_center() -> Vector2:
	return Vector2(get_viewport_rect().size.x - MARGIN - 20.0, MARGIN + 20.0)


func _input(e: InputEvent) -> void:
	if get_tree().paused:
		return
	if main.state==main.State.WON:
		fingers.clear()
		stick = Vector2.ZERO
		parry_down = false
		dash_down = false
		if e is InputEventScreenTouch and e.pressed and main.win_t>1.0:
			main.open_world()
			get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_down(e.index, e.position)
		else:
			_up(e.index)
	elif e is InputEventScreenDrag:
		if fingers.get(e.index, "") == "stick":
			_drag(e.position)


func _down(idx: int, pos: Vector2) -> void:
	var s := get_viewport_rect().size
	if pos.distance_to(pause_center()) < 52.0:
		fingers[idx] = "pause"
		main.touch_pause()
	elif pos.distance_to(parry_center()) < BTN_PARRY_R * 1.1 or pos.distance_to(dash_center()) < BTN_DASH_R * 1.1:
		# 두 버튼이 맞닿아 있으므로 더 가까운(반지름 대비) 쪽을 누른 것으로 본다
		var pr := pos.distance_to(parry_center()) / BTN_PARRY_R
		var dr := pos.distance_to(dash_center()) / BTN_DASH_R
		if pr <= dr:
			fingers[idx] = "dash"
			dash_down = true
			main.touch_dash(true)
		else:
			fingers[idx] = "parry"
			parry_down = true
			main.touch_parry(true)
	elif pos.x < s.x * STICK_ZONE and not fingers.values().has("stick"):
		fingers[idx] = "stick"
		stick_origin = pos
		stick_pos = pos
		stick = Vector2.ZERO


func _up(idx: int) -> void:
	var role: String = fingers.get(idx, "")
	fingers.erase(idx)
	match role:
		"stick":
			stick = Vector2.ZERO
		"parry":
			parry_down = false
			main.touch_parry(false)
		"dash":
			dash_down = false
			main.touch_dash(false)


func _drag(pos: Vector2) -> void:
	var d := pos - stick_origin
	if d.length() > STICK_R:                 # 손가락이 멀어지면 스틱 중심이 따라온다 (플로팅)
		stick_origin = pos - d.normalized() * STICK_R
		d = pos - stick_origin
	stick_pos = pos
	stick = d / STICK_R


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if get_tree().paused or main.state!=main.State.PLAY:
		return
	var pl = main.player
	# 스틱
	if fingers.values().has("stick"):
		draw_circle(stick_origin, STICK_R, Color(1, 1, 1, 0.07))
		draw_arc(stick_origin, STICK_R, 0.0, TAU, 40, Color(1, 1, 1, 0.3), 3.0)
		draw_circle(stick_origin + stick * STICK_R, 44.0, Color(0.7, 0.92, 1.0, 0.45))
	else:
		var s := get_viewport_rect().size
		var hint := Vector2(MARGIN + STICK_R + 40.0, s.y - LIFT - STICK_R * 0.8)
		draw_arc(hint, STICK_R * 0.8, 0.0, TAU, 40, Color(1, 1, 1, 0.12), 3.0)
		draw_circle(hint, 30.0, Color(1, 1, 1, 0.08))
	# 큰 회피/차지: 청백 화살표. 충전은 주황, 대기 면은 전투를 적게 가린다.
	var pc := parry_center()
	var pa := 0.5 if dash_down else 0.28
	draw_circle(pc, BTN_PARRY_R+3, Color(UiStyle.C_INK,0.32))
	draw_circle(pc, BTN_PARRY_R, Color(UiStyle.C_BG,0.55 if dash_down else 0.12))
	draw_arc(pc, BTN_PARRY_R, 0.0, TAU, 48, Color(0.7, 0.92, 1.0, pa + 0.25), 4.0)
	for offset in [-18.0,18.0]:
		draw_polyline(PackedVector2Array([pc+Vector2(-14,offset+10),pc+Vector2(0,offset-8),pc+Vector2(14,offset+10)]),Color("d4f3ed"),4.0)
	_label(pc+Vector2(0,58),Loc.t("회피")+" / "+Loc.t("차지 강습"),UiStyle.C_TEXT)
	if pl.charging:
		var fr := clampf(pl.charge_t / pl.charge_need(), 0.0, 1.0)
		draw_arc(pc, BTN_PARRY_R * 0.78, -PI * 0.5, -PI * 0.5 + TAU * fr, 40, Color(1.0, 0.6, 0.2, 0.95), 6.0)
	if pl.dash_cd > 0.0:
		draw_arc(pc, BTN_PARRY_R + 9.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - pl.dash_cd / pl.stats.dash_cooldown), 48, Color(0.7, 0.92, 1.0, 0.9), 5.0)
	# 작은 패리: 금색 막기 기호. 실제 쿨다운과 누름 상태를 표시한다.
	var dc := dash_center()
	var da := 0.5 if parry_down else 0.28
	draw_circle(dc, BTN_DASH_R+3, Color(UiStyle.C_INK,0.32))
	draw_circle(dc, BTN_DASH_R, Color(UiStyle.C_BG,0.55 if parry_down else 0.12))
	draw_arc(dc, BTN_DASH_R, 0.0, TAU, 40, Color(1.0, 0.88, 0.4, da + 0.25), 4.0)
	draw_arc(dc, BTN_DASH_R * 0.5, PI * 1.15, PI * 1.85, 16, Color(1.0, 0.92, 0.55, da + 0.4), 6.0)
	draw_line(dc+Vector2(-9,-4),dc+Vector2(9,-4),UiStyle.C_GOLD,3)
	draw_line(dc+Vector2(0,-13),dc+Vector2(0,5),UiStyle.C_GOLD,3)
	_label(dc+Vector2(0,34),Loc.t("패리"),UiStyle.C_GOLD)
	if pl.parry_cd>0:
		var ready := 1.0-clampf(pl.parry_cd/pl.PARRY_COOLDOWN,0,1)
		draw_arc(dc,BTN_DASH_R+9,-PI*0.5,-PI*0.5+TAU*ready,40,UiStyle.C_GOLD,4)
	# 일시정지
	var qc := pause_center()
	draw_circle(qc,26,Color(UiStyle.C_INK,0.55))
	draw_arc(qc,26,0,TAU,32,Color(UiStyle.C_EDGE,0.8),2)
	draw_rect(Rect2(qc + Vector2(-9, -11), Vector2(6, 22)), Color(1, 1, 1, 0.55))
	draw_rect(Rect2(qc + Vector2(3, -11), Vector2(6, 22)), Color(1, 1, 1, 0.55))

func _label(at: Vector2, text: String, color: Color) -> void:
	if not _labels.has(text):
		var line := TextLine.new()
		line.add_string(text,font,14)
		_labels[text] = line
	var line: TextLine = _labels[text]
	var pos := (at-Vector2(line.get_size().x*0.5,line.get_line_ascent())).floor()
	line.draw_outline(get_canvas_item(),pos,2,UiStyle.C_INK)
	line.draw(get_canvas_item(),pos,color)
