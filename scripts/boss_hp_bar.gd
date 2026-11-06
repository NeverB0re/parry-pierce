extends RefCounted
## 실제 잔량은 즉시 반영한다. 최근 피해와 떨어지는 조각은 표시만 담당한다.
enum DisplayState { ARMOR, OPENING, EXPOSED }

var owner_id := 0
var seen := -1.0
var maximum := 0.0
var lag := 1.0
var hold := 0.0
var punch := 0.0
var age := 0.0
var pieces: Array[Dictionary] = []

func step(dt: float, id: int, values: Vector3) -> void:
	var hp:=maxf(0,values.x)
	var full:=maxf(1,values.y)
	if owner_id!=id or seen<0 or maximum!=full or hp>seen:
		owner_id=id
		maximum=full
		seen=hp
		lag=hp/full
		pieces.clear()
		punch=0
		hold=0
	if hp<seen:
		var loss: float=(seen-hp)/full
		var strength:=clampf(sqrt(loss/0.2),0.15,1)
		pieces.append({"from":hp/full,"to":seen/full,"age":0.0,"strength":strength})
		if pieces.size()>6: pieces.pop_front()
		lag=maxf(lag,seen/full)
		hold=0.18
		punch=maxf(punch,strength)
		age=0
	seen=hp
	age+=dt
	punch=move_toward(punch,0,dt*2.8)
	hold-=dt
	if hold<=0: lag=move_toward(lag,hp/full,dt*0.8)
	for i in range(pieces.size()-1,-1,-1):
		pieces[i]["age"]+=dt
		if pieces[i]["age"]>=0.6: pieces.remove_at(i)

static func rect_for(size_: Vector2) -> Rect2:
	var width:=minf(420,size_.x*0.4)
	return Rect2((size_.x-width)/2,size_.y-65,width,12)

func offset() -> Vector2:
	return Vector2(sin(age*86)*3.5,cos(age*69)*1.5)*punch

static func display_state(hp: float, sealed: bool) -> DisplayState:
	if hp > 0.0:
		return DisplayState.ARMOR
	return DisplayState.OPENING if sealed else DisplayState.EXPOSED


func draw(ci: CanvasItem, size_: Vector2, font: Font, title: String, amount: String, state: DisplayState) -> void:
	var rect:=rect_for(size_)
	rect.position+=offset()
	var status_only := state != DisplayState.ARMOR
	if status_only: rect.size.y=22
	var ink:=Color("0b1720")
	var fill:=Color("eddbb5").lerp(Color.WHITE,punch*0.5)
	var edge:=Color("83aaa6")
	ci.draw_rect(rect.grow(3),ink)
	if status_only:
		# 장갑을 다 깎아도 개방 연출 중에는 타격할 수 없다.
		var exposed := state == DisplayState.EXPOSED
		ci.draw_rect(rect,Color("a13d3d") if exposed else Color("344c57"))
		ci.draw_line(rect.position,rect.position+Vector2(rect.size.x,0),Color("e77b65") if exposed else edge,2)
	else:
		ci.draw_rect(rect,Color("344c57"))
		ci.draw_rect(Rect2(rect.position,Vector2(rect.size.x*lag,12)),Color("54736f"))
		ci.draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(seen/maximum,0,1),12)),fill)
		for i in range(1,4): ci.draw_line(rect.position+Vector2(rect.size.x*i/4,0),rect.position+Vector2(rect.size.x*i/4,12),Color(ink,0.5),1)
	for piece in pieces:
		var u: float=piece.age/0.6
		var pos:=rect.position+Vector2(rect.size.x*piece.from,-15-(9+22*piece.strength)*u)
		var extent:=Vector2(rect.size.x*(piece.to-piece.from),12*(1-u*0.6))
		ci.draw_rect(Rect2(pos,extent).grow(1),Color(ink,1-u))
		ci.draw_rect(Rect2(pos,extent),Color(fill,1-u))

	_label(ci,font,rect.position+Vector2(0,-10),title,18,edge)
	if status_only:
		var x: float=(rect.size.x-font.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)/2
		var y: float=(rect.size.y+font.get_ascent(14)-font.get_descent(14))/2
		_label(ci,font,rect.position+Vector2(x,y),amount,14,Color("fff0dc"))
	else:
		_label(ci,font,rect.position+Vector2(rect.size.x-font.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x,-10),amount,16,fill)

func _label(ci: CanvasItem,font: Font,pos: Vector2,text: String,size_: int,color: Color) -> void:
	ci.draw_string_outline(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_,4,Color("0b1720"))
	ci.draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_,color)
