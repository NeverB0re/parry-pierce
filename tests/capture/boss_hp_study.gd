extends "res://tests/capture/observer_audit.gd"
## 같은 실제 게임 화면에 비교용 UI만 얹는다. 제품 UI·체력 규칙을 변경하지 않는다.
var overlay
var small := false
var english := false
func _initialize() -> void:
	super._initialize()
	small=OS.get_cmdline_user_args().has("--compact")
	english=OS.get_cmdline_user_args().has("--en")
	cases.clear()
	var scenes=["half","dense","flash","low","exposed","offscreen","fortress"]
	if english: scenes=["half"]
	for scene in scenes:
		for variant in ["A","B","C"]: cases.append(scene+"-"+variant)
	var layer:=CanvasLayer.new()
	layer.layer=40
	root.add_child(layer)
	overlay=StudyOverlay.new()
	layer.add_child(overlay)
func _setup(which: String) -> void:
	var scene:=which.get_slice("-",0)
	super._setup("dense" if scene=="flash" else ("dense-plain" if scene=="dense" else "normal-chest"))
	if scene=="fortress":
		main.start_stage(1)
		main.world.close()
		main.hud.clear_banner()
		main.boss.gun_open=1
		main.boss.gun_exposed=true
		main.boss.part_hp[main.boss.BIG]=int(main.boss.BIG_HP*0.5)
		main.cam.zoom=Vector2.ONE*0.54
		main.cam.position=Vector2(0,-1850)
		main.player.reset(Vector2(430,-1550),false)
	else:
		main.boss.core.armor_hp=24 if scene=="low" else (0 if scene=="exposed" else 120)
		main.boss.core.broken=scene=="exposed"
		if scene=="offscreen": main.cam.position=Vector2(0,-1100)
	main.boss.gauge_vis=0
	main.boss.queue_redraw()
	main.player.queue_redraw()
	main.hud.queue_redraw()
	overlay.main=main
	overlay.variant=which.right(1)
	overlay.english=english
	overlay.queue_redraw()
func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var tag="en-small" if english else ("ko-small" if small else "ko")
	var err:=root.get_texture().get_image().save_png("res://docs/art/hp-study-%s-%s.png"%[tag,which])
	if err!=OK: audit_failed=true
	print("HP STUDY ",tag," ",which," ",err)
class StudyOverlay extends Node2D:
	var main
	var variant: String
	var english:=false
	var font=preload("res://scripts/ui_font.gd").make()
	const INK=Color("0b1720")
	const FILL=Color("eddbb5")
	const EDGE=Color("83aaa6")
	func _process(_dt: float) -> void: queue_redraw()
	func text_at(p: Vector2,s: String,size_: int,col: Color) -> void:
		draw_string_outline(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size_,4,INK)
		draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size_,col)
	func _draw() -> void:
		if main==null: return
		var screen:=get_viewport_rect().size
		var boss=main.boss
		var values: Vector3=boss.gauge_values()
		var hp:=clampf(values.x/maxf(1,values.y),0,1)
		var previous:=minf(1,hp+0.12)
		if hp<=0: previous=0
		var fortress: bool=main.stage_idx==1
		var title: String=("BARRAGE FORTRESS" if fortress else "OBSERVER") if english else ("탄막 요새" if fortress else "관측자")
		var detail: String=("MAIN GUN" if fortress else "ARMOR") if english else ("주포" if fortress else "장갑")
		var amount:=str(roundi(hp*100))+"%"
		if hp<=0: amount="CORE EXPOSED" if english else "코어 노출 · 한 번 더 타격"
		if variant=="A":
			var center: Vector2=boss.get_global_transform_with_canvas()*(boss.gun_center() if fortress else boss.HEART_POS)
			var radius: float=boss.gauge_radius()*main.cam.zoom.x
			draw_arc(center,radius,0,TAU,128,INK,12)
			draw_arc(center,radius,0,TAU,128,Color("465d64"),6)
			if hp>0:
				draw_arc(center,radius,-PI/2,-PI/2+TAU*previous,128,EDGE,6)
				draw_arc(center,radius,-PI/2,-PI/2+TAU*hp,128,FILL,6)
			else:
				for i in 4: draw_arc(center,radius,i*TAU/4+0.15,i*TAU/4+0.6,12,FILL,4)
			var label:=detail+" "+amount
			text_at(center+Vector2(-font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x/2,-radius-12),label,16,FILL)
		else:
			var width:=minf(420,screen.x*0.4)
			var pos:=Vector2((screen.x-width)/2,31 if variant=="B" else screen.y-65)
			var heading:=title+"  /  "+detail
			text_at(pos+Vector2(0,-10),heading,18,EDGE)
			var amount_width:=font.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
			text_at(pos+Vector2(width-amount_width,-10),amount,16,FILL)
			draw_rect(Rect2(pos-Vector2(3,3),Vector2(width+6,18)),INK)
			draw_rect(Rect2(pos,Vector2(width,12)),Color("344c57"))
			draw_rect(Rect2(pos,Vector2(width*previous,12)),EDGE)
			if hp>0: draw_rect(Rect2(pos,Vector2(width*hp,12)),FILL)
			for i in range(1,4): draw_line(pos+Vector2(width*i/4,0),pos+Vector2(width*i/4,12),Color(INK,0.5),1)
		text_at(Vector2(screen.x-225,screen.y-16),variant+" / HP UI STUDY",14,EDGE)
