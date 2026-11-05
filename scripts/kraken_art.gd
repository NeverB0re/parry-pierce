extends RefCounted
## 그림만 담당한다. 원래 척추·발사점·공격/절단 상태는 kraken.gd 소유다.
const BASE="res://art/original/kraken/"
const NAMES=["mantle","fin","collar","siphon","root_socket","root_cut","segment_wide","segment_mid","segment_tip","joint","clamp","hunter_segment","hunter_tip","segment_damaged","eye_bezel","iris","pupil","shield_plate","shield_damaged","eye_shell"]
static var cache:={}
static var bounds:={}
static func warm() -> void:
	for name in NAMES:
		if cache.has(name): continue
		var texture: Texture2D=load(BASE+name+".png")
		cache[name]=texture
		bounds[name]=Rect2(texture.get_image().get_used_rect())
static func fit(ci: CanvasItem,name: String,at: Vector2,extent: Vector2,angle:=0.0,tint:=Color.WHITE) -> void:
	var texture: Texture2D=cache[name]
	var used: Rect2=bounds[name]
	var scale:=extent/used.size
	ci.draw_set_transform(at,angle,scale)
	ci.draw_texture_rect(texture,Rect2(-used.get_center(),texture.get_size()),false,tint)
	ci.draw_set_transform(Vector2.ZERO)
static func local_rect(ci: CanvasItem,name: String,rect: Rect2,tint:=Color.WHITE,flip:=false) -> void:
	var texture: Texture2D=cache[name]
	var used: Rect2=bounds[name]
	var dest:=rect
	if flip:
		dest.position.x+=dest.size.x
		dest.size.x=-dest.size.x
	ci.draw_texture_rect_region(texture,dest,used,tint)
static func segment(ci: CanvasItem,name: String,a: Vector2,b: Vector2,wa: float,wb: float,tint:=Color.WHITE) -> void:
	if a.distance_to(b)<1: return
	var d:=(b-a).normalized()
	var o:=d.orthogonal()
	# 생성 원본은 위가 좁고 아래가 넓다. UV를 뒤집어 넓은 근원을 a에 둔다.
	var points:=PackedVector2Array([a-o*wa,a+o*wa,b+o*wb,b-o*wb])
	var used: Rect2=bounds[name]
	var size_: Vector2=cache[name].get_size()
	var uvs:=PackedVector2Array([used.end/size_,Vector2(used.position.x,used.end.y)/size_,used.position/size_,Vector2(used.end.x,used.position.y)/size_])
	ci.draw_primitive(points,PackedColorArray([tint]),uvs,cache[name])
static func patch(ci: CanvasItem,name: String,points: PackedVector2Array,flip:=false) -> void:
	var lo:=points[0]
	var hi:=points[0]
	for point in points:
		lo=lo.min(point)
		hi=hi.max(point)
	var used: Rect2=bounds[name]
	var size_: Vector2=cache[name].get_size()
	var uv:=PackedVector2Array()
	for point in points:
		var ratio:=(point-lo)/(hi-lo)
		if flip: ratio.x=1-ratio.x
		uv.append((used.position+used.size*ratio)/size_)
	ci.draw_colored_polygon(points,Color("385965"))
	ci.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,cache[name])
	var rim:=points.duplicate()
	rim.append(rim[0])
	ci.draw_polyline(rim,Color("101e2c"),10)
