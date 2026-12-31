extends RefCounted
## 실제 잔량은 즉시 반영한다. 최근 피해와 떨어지는 조각은 표시만 담당한다.
const Ui := preload("res://scripts/pixel_ui.gd")
const P := preload("res://scripts/dot_palette.gd")
enum DisplayState { ARMOR, OPENING, EXPOSED }

var owner_id := 0
var seen := -1.0
var maximum := 0.0
var lag := 1.0
var hold := 0.0
var punch := 0.0
var impact_punch := 0.0
var impact_sync := false
var age := 0.0
var pieces: Array[Dictionary] = []

func impact(strength: float, sync := false) -> void:
	impact_punch = maxf(impact_punch, clampf(strength, 0.0, 1.25))
	impact_sync = sync
	age = 0.0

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
		impact_punch=0
		hold=0
	if hp<seen:
		var loss: float=(seen-hp)/full
		var strength:=clampf(sqrt(loss/0.2),0.15,1)
		var boost := maxf(strength, impact_punch)
		pieces.append({"from":hp/full,"to":seen/full,"age":0.0,"strength":boost,"sync":impact_sync and impact_punch>0.35})
		if pieces.size()>6: pieces.pop_front()
		lag=maxf(lag,seen/full)
		hold=0.22 if impact_punch>0.5 else 0.18
		punch=maxf(punch,strength)
		age=0
	seen=hp
	age+=dt
	punch=move_toward(punch,0,dt*2.8)
	impact_punch=move_toward(impact_punch,0,dt*3.2)
	hold-=dt
	if hold<=0: lag=move_toward(lag,hp/full,dt*0.8)
	for i in range(pieces.size()-1,-1,-1):
		pieces[i]["age"]+=dt
		if pieces[i]["age"]>=0.6: pieces.remove_at(i)

static func rect_for(size_: Vector2) -> Rect2:
	var width:=minf(440,size_.x*0.4)
	return Rect2((size_.x-width)/2,size_.y-62,width,16)

func offset() -> Vector2:
	var k := punch + impact_punch * 0.9
	return Vector2(sin(age*86)*3.5,cos(age*69)*1.5 - impact_punch*3.0)*k

static func display_state(hp: float, sealed: bool) -> DisplayState:
	if hp > 0.0:
		return DisplayState.ARMOR
	return DisplayState.OPENING if sealed else DisplayState.EXPOSED


## 양 끝에 송곳니를 문 뼈 막대. 장갑이 다 깎이면 상태 글만 담은 명판이 된다
func draw(ci: CanvasItem, size_: Vector2, title: String, amount: String, state: DisplayState) -> void:
	var rect:=rect_for(size_)
	var at:=((rect.position+offset())/Ui.U).round()
	var x:=at.x
	var y:=at.y
	var w:=roundf(rect.size.x/Ui.U)
	var hit:=punch>0.5 or impact_punch>0.35
	var hot_col: Color = P.CYAN[5] if (impact_sync and impact_punch>0.35) else P.BONE[5]
	Ui.write(ci,title,x,y-17,hot_col if impact_punch>0.4 else P.BONE[5],true,0,P.IRON[0])
	if state!=DisplayState.ARMOR:
		# 장갑을 다 깎아도 개방 연출 중에는 타격할 수 없다.
		var exposed:=state==DisplayState.EXPOSED
		_frame(ci,x,y,w,16)
		Ui.box(ci,x,y,w,16,P.BLOOD[3] if exposed else P.STEEL[3])
		Ui.box(ci,x,y,w,1,P.BLOOD[5] if exposed else P.STEEL[5])
		Ui.box(ci,x,y+15,w,1,P.BLOOD[2] if exposed else P.STEEL[2])
		Ui.write(ci,amount,x+floorf(w*0.5),y+1,P.BONE[5],true,0.5,P.IRON[0])
	else:
		_frame(ci,x,y,w,8,hot_col if impact_punch>0.4 else P.IRON[5])
		Ui.box(ci,x,y,w,8,P.IRON[0])
		var full:=roundf(w*clampf(seen/maximum,0,1))
		Ui.box(ci,x,y+1,roundf(w*lag),6,P.BLOOD[4] if impact_punch>0.4 else P.BLOOD[2])
		Ui.box(ci,x,y+1,full,6,hot_col if hit else P.BONE[4])
		Ui.box(ci,x,y+1,full,2,hot_col if hit else P.BONE[5])
		Ui.box(ci,x,y+6,full,1,P.BONE[3])
		for i in range(1,4): Ui.box(ci,x+roundf(w*i/4)-1,y+1,2,6,P.IRON[0])
		Ui.write(ci,amount,x+w,y-17,hot_col if impact_punch>0.4 else P.BONE[5],true,1,P.IRON[0])
	Ui.put(ci,"fang_l",x,y)
	Ui.put(ci,"fang_r",x+w,y)
	for piece in pieces:                                  # 깎인 조각이 튀어 오르며 납작해진다
		var u: float=piece.age/0.6
		var px:=x+roundf(w*piece.from)
		var pw:=maxf(1,roundf(w*(piece.to-piece.from)))
		var ph:=roundf((7 if piece.strength>0.9 else 6)*(1-u))
		var py:=y-3-ph-roundf((5+18*piece.strength)*u)
		if ph<1: continue
		Ui.box(ci,px-1,py-1,pw+2,ph+2,P.IRON[0])
		var psync: bool = piece.get("sync", false)
		Ui.box(ci,px,py,pw,ph,(P.CYAN[5] if psync else P.BONE[5]) if u<0.3 else (P.CYAN[3] if psync else P.BONE[3]) if u<0.65 else P.BONE[2])

func _frame(ci: CanvasItem, x: float, y: float, w: float, h: float, rim: Color = P.IRON[5]) -> void:
	Ui.box(ci,x-2,y-2,w+4,h+4,P.IRON[0])
	Ui.box(ci,x-1,y-1,w+2,h+2,rim)
	Ui.box(ci,x-1,y+h,w+2,1,P.IRON[2])
