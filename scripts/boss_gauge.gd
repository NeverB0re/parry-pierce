extends RefCounted
## 보스 재질에 얹는 얇은 계기 링. 값·노출 시간은 보스가 소유한다.
const CORE := Color("c77960")
const ARMOR := Color("83a6a2")
const LOSS := Color("e4d4ad")
const TRACK := Color("152631")

static func screen_width(zoom: float) -> float:
	return clampf(7.0*zoom,2.2,3.4)

static func draw(ci: CanvasItem, center: Vector2, radius: float, values: Vector3, lag: float, hit: float, opacity: float, divided := false, final_hit := false) -> void:
	var zoom := maxf(0.1,absf(ci.get_global_transform_with_canvas().get_scale().x))
	var w := screen_width(zoom)/zoom
	var pixel := 1.0/zoom
	var hp := clampf(values.x/maxf(1.0,values.y),0.0,1.0)
	var previous := clampf(lag/maxf(1.0,values.y),hp,1.0)
	var split := clampf(values.z/maxf(1.0,values.y),0.0,1.0)
	var top := -PI*0.5
	ci.draw_arc(center,radius,0,TAU,128,Color(0.025,0.045,0.06,0.68*opacity),w+2.4*pixel)
	ci.draw_arc(center,radius,0,TAU,128,Color(0.36,0.46,0.47,0.48*opacity),w+0.6*pixel)
	ci.draw_arc(center,radius,0,TAU,128,Color(TRACK,0.94*opacity),w)
	if previous>hp: _arc(ci,center,radius,hp,previous,Color(LOSS,0.78*opacity),w)
	var core_color := Color(CORE.lerp(LOSS,hit*0.2),0.92*opacity)
	var armor_color := Color(ARMOR.lerp(LOSS,hit*0.2),0.92*opacity)
	if divided:
		_arc(ci,center,radius,0,minf(hp,split),core_color,w)
		_arc(ci,center,radius,split,hp,armor_color,w)
		var d := Vector2.from_angle(top+TAU*split)
		ci.draw_line(center+d*(radius-w),center+d*(radius+w),Color(LOSS,0.75*opacity),pixel)
	else:
		_arc(ci,center,radius,0,hp,core_color,w)
	# 얇은 눈금은 남은 양을 읽는 기준이며 장식이 코어 안쪽으로 들어가지 않는다.
	for i in 4:
		var d := Vector2.from_angle(top+i*TAU/4.0)
		ci.draw_line(center+d*(radius+w*0.7),center+d*(radius+w*0.7+2.0*pixel),Color(LOSS,0.42*opacity),pixel)
	if hp<=0.0 and final_hit:
		ci.draw_arc(center,radius,0,TAU,128,Color(LOSS,0.62*opacity),1.6*pixel)

static func _arc(ci: CanvasItem, center: Vector2, radius: float, from: float, to: float, color: Color, width: float) -> void:
	if to<=from: return
	ci.draw_arc(center,radius,-PI*0.5+TAU*from,-PI*0.5+TAU*to,maxi(3,ceili((to-from)*128)),color,width)
