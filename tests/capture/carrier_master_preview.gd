extends "res://scripts/colossi/carrier.gd"
## Compare the master materials with the real parallax transform and muzzle positions.
var hull: ImageTexture
var fighters: Array[ImageTexture] = []

func _draw_ship_at(spread: float) -> void:
	if hull == null or split_k() > 0.0:
		super._draw_ship_at(spread)
		return
	var shake := Vector2(sin(t*47.0),cos(t*39.0))*10.0*hull_shake*hull_shake
	draw_set_transform(ship_to_world(Vector2.ZERO)+shake,0.0,Vector2.ONE*SHIP_SCALE)
	draw_texture_rect(hull,Rect2(-1918,-927,3836,1222),false)
	_draw_main_gun(shake)
	_draw_traffic()
	draw_set_transform(Vector2.ZERO)

func _draw_drone(p: Vector2, i: int, scale_k: float, lit: float, spin: float, target := false) -> void:
	if fighters.is_empty():
		super._draw_drone(p,i,scale_k,lit,spin,target)
		return
	var leader := is_leader(i)
	var texture := fighters[squad_of(i)*2+int(not leader)]
	var extent := (LEADER_SIZE if leader else WING_SIZE)*scale_k
	var angle: float = daim[i]+spin
	draw_set_transform(p,angle)
	var tint := Color.WHITE.darkened(0.28*(1.0-lit))
	var rim := rim_color(i) if target else Color.TRANSPARENT
	tint = tint.lerp(Color(rim,1.0),rim.a*0.4)
	draw_texture_rect(texture,Rect2(Vector2(-1.0,-1.0)*extent,Vector2.ONE*2.0*extent),false,tint)
	draw_set_transform(Vector2.ZERO)
