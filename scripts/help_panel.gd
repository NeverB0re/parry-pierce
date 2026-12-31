## 조작법 목록 (메인 화면과 ESC 메뉴가 함께 쓴다): 배우는 동작 열 가지를 그림 칸으로 보여 주고, 고르면 그 연습 장면을 다시 튼다.
const Loc := preload("res://scripts/loc.gd")
const Ui := preload("res://scripts/pixel_ui.gd")
const P := preload("res://scripts/dot_palette.gd")
const AT := Rect2(105, 70, 430, 236)          # 기준 화면(640×360)에서의 판 (5줄 10칸)


## stage = 640×360 칸 기준 화면. 첫 칸에 초점을 준다
static func build(stage: Control, tutorial, back: Callable) -> void:
	var plate := Ui.Canvas.new(_paint)
	stage.add_child(plate)
	Ui.place(plate, AT.position.x, AT.position.y, AT.size.x, AT.size.y)
	var cells: Array[Button] = []
	for i in tutorial.ORDER.size():
		var id: String = tutorial.ORDER[i]
		var b := Lesson.new(tutorial.page_title(id))
		b.id = id
		b.pressed.connect(func() -> void: tutorial.replay(id))
		plate.add_child(b)
		Ui.place(b, 16 + (i % 2) * 202, 48 + (i / 2) * 32, 196, 30)
		cells.append(b)
	var out := Ui.DotButton.new(Loc.t("뒤로"))
	out.pressed.connect(back)
	plate.add_child(out)
	Ui.place(out, floorf((AT.size.x - out.need()) * 0.5), 210, out.need(), 23)
	for i in 2:                               # 아래 줄에서 내려가면 [뒤로]
		cells[-2 + i].focus_neighbor_bottom = cells[-2 + i].get_path_to(out)
	out.focus_neighbor_top = out.get_path_to(cells[-2])
	cells[0].grab_focus()


static func _paint(c: Control) -> void:
	var w := AT.size.x
	Ui.plate(c, 0, 0, w, AT.size.y)
	Ui.head(c, Loc.t("조작법"), 20, 10)
	Ui.write(c, Loc.t("연습 다시 보기"), w - 20, 20, P.IRON[7], false, 1.0)
	Ui.box(c, 16, 41, w - 32, 1, P.IRON[0])
	Ui.box(c, 16, 42, w - 32, 1, P.IRON[4])


## 그림 칸 + 이름
class Lesson extends Ui.DotButton:
	const P := preload("res://scripts/dot_palette.gd")
	var id := ""

	func _draw() -> void:
		var on := has_focus()
		if on:
			Ui.box(self, 0, 0, 196, 30, P.IRON[0])
			Ui.box(self, 1, 1, 194, 28, P.CYAN[1])
			Ui.box(self, 1, 1, 194, 1, P.CYAN[3])
			Ui.box(self, 1, 28, 194, 1, P.CYAN[0])
		Ui.box(self, 3, 2, 46, 26, P.CYAN[3] if on else P.IRON[4])
		Ui.box(self, 3, 2, 45, 25, P.CYAN[3] if on else P.IRON[0])
		Ui.box(self, 4, 3, 44, 24, P.STEEL[0])
		Ui.put(self, "help_" + id, 4, 3)
		Ui.write(self, label(), 60, 9, P.BONE[5 if on else 4], on, 0.0, P.CYAN[0] if on else Color.TRANSPARENT)
