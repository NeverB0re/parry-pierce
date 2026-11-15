extends RefCounted
## 요새 부품의 그림만 담당한다. 판정·상태·모션 시간은 보스 코드가 소유한다.
const Layout := preload("res://scripts/fortress_layout.gd")
const BASE := "res://art/original/fortress/"
const NAMES := ["tier_lower","tier_middle","tier_upper","bridge","track_frame","wheel","stack","rear_tower","turret","barrel","turret_damaged","turret_broken","pod","pod_damaged","pod_broken","hatch","frame","shutter","shutter_broken","core_plate","crystal","grille","conduit","piston","core_housing","core_armor_0","core_armor_1","core_armor_2","core_armor_3","core_armor_4","core_armor_5","core_armor_6","core_armor_7","rear_gun","rear_barrel"]
const REFERENCES := {"turret_damaged":"turret","turret_broken":"turret","pod_damaged":"pod","pod_broken":"pod","shutter_broken":"shutter","core_housing":"core_plate"}
static var cache := {}
static var bounds := {}
# Bearing center measured inside the cropped v2 master housing.
const REAR_JOINT_UV := Vector2(82.0/119.0,60.0/106.0)
const REAR_WIDTH := 340.0
const HYDRAULIC_CYLINDER := 350.0
const HYDRAULIC_FIXED_X := 740.0
static func warm() -> void:
	for name in NAMES: tex(name)
static func tex(name: String) -> Texture2D:
	if not cache.has(name):
		var texture: Texture2D = load(BASE+name+".png")
		cache[name] = texture
		bounds[name] = Rect2(texture.get_image().get_used_rect())
	return cache[name]
static func registration_reference(name: String) -> String:
	return "core_plate" if name.begins_with("core_armor_") else REFERENCES.get(name,name)

## 제거된 조각·파괴 부품도 정상 셀 기준으로 그려 부착점이 흔들리지 않는다.
static func fit(ci: CanvasItem, name: String, at: Vector2, extent: Vector2, angle := 0.0, flip := false, tint := Color.WHITE) -> void:
	var texture := tex(name)
	var ref := registration_reference(name)
	tex(ref)
	var used: Rect2 = bounds[ref]
	var scale := extent/used.size
	var full := texture.get_size()*scale
	var offset := (texture.get_size()*0.5-used.get_center())*scale
	if flip: offset.x=-offset.x
	var center := at+offset.rotated(angle)
	var d := Vector2.from_angle(angle)*full.x*0.5
	var n := Vector2.from_angle(angle+PI*0.5)*full.y*0.5
	var uv := PackedVector2Array([Vector2.RIGHT,Vector2.ZERO,Vector2.DOWN,Vector2.ONE]) if flip else PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
	ci.draw_primitive(PackedVector2Array([center-d-n,center+d-n,center+d+n,center-d+n]),PackedColorArray([tint]),uv,texture)

static func turret(ci: CanvasItem, pivot: Vector2, angle: float, status := "normal", tint := Color.WHITE) -> void:
	if status!="broken":
		fit(ci,"barrel",pivot+Vector2.from_angle(angle)*Layout.BARREL_LEN*0.5,Vector2(Layout.BARREL_LEN,48),angle,false,tint)
	fit(ci,"turret" if status=="normal" else "turret_"+status,pivot,Vector2(128,128),0,false,tint)

static func pod(ci: CanvasItem, at: Vector2, status := "normal", opening := 0.0, tint := Color.WHITE) -> void:
	fit(ci,"pod" if status=="normal" else "pod_"+status,at,Vector2(104,124),0,false,tint)
	if status=="broken": return
	for side in [-1,1]: fit(ci,"hatch",at+Vector2(side*(22+26*opening),-36),Vector2(44,24),0,side>0,tint)

## 포대 머리는 원본 비율을 유지하며 포구 끝을 기존 BG_GUNS에 고정한다.
static func rear_head_extent() -> Vector2:
	tex("rear_gun")
	var used: Rect2 = bounds["rear_gun"]
	return used.size*(REAR_WIDTH/used.size.x)
static func rear_head_center(side: int) -> Vector2:
	var offset := (REAR_JOINT_UV-Vector2.ONE*0.5)*rear_head_extent()
	offset.x*=side
	return Layout.REAR_PIVOTS[0 if side<0 else 1]-offset
static func rear_head(ci: CanvasItem, side: int, angle := -PI*0.25) -> void:
	var pivot: Vector2 = Layout.REAR_PIVOTS[0 if side<0 else 1]
	tex("rear_barrel")
	var used: Rect2 = bounds["rear_barrel"]
	var extent := used.size*(Layout.REAR_BARREL_LEN/used.size.x)
	fit(ci,"rear_gun",rear_head_center(side),rear_head_extent(),0,side<0,Color(0.68,0.73,0.77))
	fit(ci,"rear_barrel",pivot+Vector2.from_angle(angle)*Layout.REAR_BARREL_LEN*0.5,extent,angle,false,Color(0.68,0.73,0.77))
static func rear_mount(side: int) -> Vector2:
	# The tower's tapered crown sits inside the underside of the housing.
	return rear_head_center(side)+Vector2(0,rear_head_extent().y*0.31)

## 원본의 실린더/로드 영역을 나눠 그린다. 실린더와 연결부는 고정, 금속 로드만 늘어난다.
static func piston_piece(ci: CanvasItem, uv: Rect2, rect: Rect2) -> void:
	var texture := tex("piston")
	var used: Rect2 = bounds["piston"]
	ci.draw_texture_rect_region(texture,rect,Rect2(used.position+uv.position*used.size,uv.size*used.size))
static func hydraulic_fixed(side: int) -> Vector2:
	return Vector2(side*HYDRAULIC_FIXED_X,Layout.CASEMATE.position.y-12)
static func hydraulic_door(side: int, opening: float) -> Vector2:
	return Vector2(side*(128+230*opening),Layout.CASEMATE.position.y-12)
static func hydraulic(ci: CanvasItem, side: int, opening: float, broken := false) -> void:
	var fixed := hydraulic_fixed(side)
	var door := hydraulic_door(side,opening)
	if broken: door=fixed-Vector2(side*400,0)
	ci.draw_set_transform(fixed,0,Vector2(-side,1))
	var length := absf(door.x-fixed.x)
	# 스트로크230을 수납할 실린더350. 양 끝/연결부는 고정하고 중간 강철 면만 길이를 맞춘다.
	piston_piece(ci,Rect2(0.60,0.25,0.24,0.5),Rect2(HYDRAULIC_CYLINDER-10,-7,length-HYDRAULIC_CYLINDER-2,14))
	piston_piece(ci,Rect2(0,0,0.12,1),Rect2(0,-16,20,32))
	piston_piece(ci,Rect2(0.12,0,0.35,1),Rect2(20,-16,HYDRAULIC_CYLINDER-44,32))
	piston_piece(ci,Rect2(0.47,0,0.13,1),Rect2(HYDRAULIC_CYLINDER-24,-16,24,32))
	piston_piece(ci,Rect2(0.84,0,0.16,1),Rect2(length-12,-12,16,24))
	ci.draw_set_transform(Vector2.ZERO,0)
	ci.draw_rect(Rect2(fixed-Vector2(7,20),Vector2(14,40)),Color("385965"))
	if not broken:
		ci.draw_rect(Rect2(door-Vector2(13,8),Vector2(26,35)),Color("0b1824"))
		ci.draw_rect(Rect2(door-Vector2(8,5),Vector2(16,25)),Color("8b7758"))
		ci.draw_rect(Rect2(door-Vector2(8,5),Vector2(6,21)),Color("cba981"))
		ci.draw_rect(Rect2(door+Vector2(-9,16),Vector2(18,4)),Color("e4c69b"))

## 기존 코드 좌표를 사용하는 조립 검수용 상태. 적 판정·공격·시간은 소유하지 않는다.
static func compose(ci: CanvasItem, state: Dictionary) -> void:
	var time: float = state.get("t",1.3)
	var opening: float = state.get("open",0.0)
	var broken: Array = state.get("broken",[])
	var damaged: Array = state.get("damaged",[])
	var core: bool = state.get("core",false)
	for side in [-1,1]:
		var mount := rear_mount(side)
		var height := -1100.0-mount.y
		fit(ci,"rear_tower",mount+Vector2(0,height*0.5),Vector2(240,height),0,side<0,Color(0.5,0.58,0.64))
		fit(ci,"stack",Vector2(side*575,-2925),Vector2(112,450))
	for i in range(2,-1,-1):
		var tier: Array = Layout.TIERS[i]
		fit(ci,["tier_lower","tier_middle","tier_upper"][i],Vector2(0,(tier[2]+tier[3])*0.5),Vector2(tier[0]*2,tier[2]-tier[3]))
	fit(ci,"bridge",Vector2(0,-2850),Vector2(860,300))
	for k in 6: ci.draw_rect(Rect2(-310+k*105,-2942,64,22),Color("d6ad72"))
	# 머리 전체를 외장보다 앞에 두어 포신·포미가 외장 경계에서 잘리지 않는다.
	for side in [-1,1]: rear_head(ci,side,-PI*0.25 if side>0 else -PI*0.75)
	for side in [-1,1]: fit(ci,"conduit",Vector2(side*300,-2335),Vector2(44,1190))
	fit(ci,"grille",Vector2(0,-2310),Vector2(512,552))
	# 옥상 비파괴 회전 발사구는 파괴 가능한 포탑보다 어둡다.
	fit(ci,"turret",Layout.SPIRE_TOP,Vector2.ONE*132,0,false,Color(0.45,0.52,0.57))
	var center := Layout.CASEMATE.get_center()
	ci.draw_rect(Layout.CASEMATE,Color("0b1824"))
	fit(ci,"frame",center,Vector2(560,460))
	if opening>0 and not core:
		ci.draw_circle(center,160,Color("50382f"))
		fit(ci,"core_housing",center,Vector2.ONE*400)
		var left: int = state.get("armor_left",8)
		for n in range(8-left,8): fit(ci,"core_armor_%d"%Layout.SEG_ORDER[n],center,Vector2.ONE*400)
		fit(ci,"crystal",center,Vector2.ONE*84*opening,time*0.4)
	for side in [-1,1]:
		var pos := center+Vector2(side*(125+230*opening),0)
		fit(ci,"shutter_broken" if core else "shutter",pos,Vector2(244,400),0,side>0)
	if core: fit(ci,"crystal",Layout.REACTOR_POS,Vector2.ONE*Layout.CORE_R*2)
	for i in 2:
		var angle: float = (Layout.BARREL_TIPS[i]-Layout.BATTERIES[i]).angle()
		if state.has("angles"): angle = state.angles[i]
		turret(ci,Layout.BATTERIES[i],angle,"broken" if broken.has(i) else ("damaged" if damaged.has(i) else "normal"))
		pod(ci,Layout.SILOS[i],"broken" if broken.has(i+2) else ("damaged" if damaged.has(i+2) else "normal"),state.get("pod_open",0))
	for side in [-1,1]:
		var start := -1150.0 if side<0 else 80.0
		for k in 6:
			fit(ci,"wheel",Vector2(start+90+k*178,-220),Vector2.ONE*156,time*side*1.5)
		fit(ci,"track_frame",Vector2(start+535,-220),Vector2(1070,400))
