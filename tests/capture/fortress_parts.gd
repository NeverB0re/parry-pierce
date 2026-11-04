extends SceneTree
## 새 부품의 등록 좌표 조립도와 카탈로그. 실제 게임 적용/자연 플레이 화면이 아니다.
const Art := preload("res://scripts/fortress_art.gd")
const UiFont := preload("res://scripts/ui_font.gd")
var pages: Array[Control] = []
var tick := 0
var index := 0
var failed := false
const FILES := ["assembly","damage","parts","mounts","rear-compare"]
class Actor extends Node2D:
	var state := {}
	func _ready() -> void: texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	func _draw() -> void: Art.compose(self,state)
class Catalog extends Control:
	func _draw() -> void:
		var font := UiFont.make()
		for i in Art.NAMES.size():
			var name: String = Art.NAMES[i]
			var at := Vector2(40+(i%6)*205,68+(i/6)*106)
			var used: Rect2 = Art.bounds[Art.registration_reference(name)]
			var extent := used.size*minf(172.0/used.size.x,72.0/used.size.y)
			Art.fit(self,name,at+Vector2(86,36),extent)
			draw_string(font,at+Vector2(0,92),name,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("f1deba"))
class Mounts extends Control:
	func _draw() -> void:
		var font := UiFont.make()
		for i in 3:
			var at := Vector2(200+i*420,220)
			var angle: float = [-PI*0.65,-PI*0.5,-PI*0.35][i]
			Art.turret(self,at,angle,["normal","damaged","broken"][i])
			if i<2:
				draw_circle(at,3,Color("fff0cd"))
				draw_circle(at+Vector2.from_angle(angle)*Art.Layout.BARREL_LEN,4,Color("d95d2c"))
			Art.pod(self,Vector2(at.x,470),["normal","damaged","broken"][i],1 if i==1 else 0)
			draw_string(font,Vector2(at.x-65,570),["정상 / 닫힘","손상 / 열림","파괴 / 기능 상실"][i],HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("f1deba"))
		draw_string(font,Vector2(32,650),"크림 점: 회전축  ·  적동 점: 기존 포구 끝 좌표  ·  게임 연결 전 부착점 검수",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("f1deba"))
class Before extends Control:
	var picture: Texture2D
	func _ready() -> void:
		var raw := Image.new()
		assert(raw.load(ProjectSettings.globalize_path("res://docs/art/fortress-parts-assembly-before-rearfix.png"))==OK)
		picture = ImageTexture.create_from_image(raw)
		queue_redraw()
	func _draw() -> void:
		if picture: draw_texture_rect_region(picture,Rect2(30,50,600,610),Rect2(30,50,600,610))
func _initialize() -> void:
	root.size = Vector2i(1280,720)
	root.title = "Fortress parts / registered assembly / auto-close"
	Art.warm()
	for i in FILES.size():
		var page := ColorRect.new()
		page.color = Color("172b3a")
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(page)
		page.visible = i==0
		pages.append(page)
		label(page,"탄막 요새 — 부품 조립 검수 (게임 연결 전)",Vector2(28,12),22)
	_actor(pages[0],Vector2(330,650),{},"닫힘")
	_actor(pages[0],Vector2(950,650),{"open":1},"열림")
	_actor(pages[1],Vector2(330,650),{"open":1,"armor_left":4,"damaged":[0,2],"broken":[1,3]},"손상 / 장갑 4장")
	_actor(pages[1],Vector2(950,650),{"open":0.85,"core":true},"주포 파괴 / 코어")
	var catalog := Catalog.new()
	catalog.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pages[2].add_child(catalog)
	var mounts := Mounts.new()
	mounts.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pages[3].add_child(mounts)
	var before := Before.new()
	before.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pages[4].add_child(before)
	label(pages[4],"수정 전 — 포신까지 늘어난 일체형",Vector2(135,678),18)
	_actor(pages[4],Vector2(950,650),{},"수정 후 — 머리/받침 분리")
func _actor(page: Control, at: Vector2, state: Dictionary, title: String) -> void:
	var actor := Actor.new()
	actor.position = at
	actor.scale = Vector2.ONE*0.18
	actor.state = state
	page.add_child(actor)
	label(page,title,Vector2(at.x-100,678),18)
func label(page: Control, text: String, at: Vector2, size: int) -> void:
	var l := Label.new()
	l.text = text
	l.position = at
	l.add_theme_font_override("font",UiFont.make())
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color("f1deba"))
	page.add_child(l)
func _process(_dt: float) -> bool:
	tick+=1
	if tick%18==10: _capture(FILES[index])
	if tick%18==0:
		pages[index].visible = false
		index+=1
		if index>=FILES.size():
			quit(1 if failed else 0)
			return false
		pages[index].visible = true
	return false
func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/fortress-parts-%s.png"%name)
	if err!=OK: failed = true
	print("FORTRESS PARTS CAPTURE ",name," ",err)
