extends "res://scripts/colossi/satellite.gd"
## Static shell preview. Barrier, attacks and bullets are drawn by the original routines.
var master: ImageTexture
var master_origin := Vector2.ZERO
var master_scale := 1.0

func _draw() -> void:
	if master == null:
		super._draw()
		return
	_draw_aura()
	draw_texture_rect(master,Rect2(master_origin,master.get_size()*master_scale),false)
	_draw_barrier()
	for attack in active_attacks():
		attack.draw()
	shots.draw(self)
