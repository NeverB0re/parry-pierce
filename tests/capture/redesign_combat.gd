extends "res://tests/capture/effects_stage.gd"
## 기존 실제 이벤트 재현을 재사용해 새 HUD를 탄막·폭발·이동과 함께 검수한다.
var saves_failed := 0
func _capture(which: String) -> void:
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://docs/art/ui-v0147-combat-%s.png"%which)
	if err!=OK: saves_failed+=1
	print("REDESIGN COMBAT ",which," ",err)
	if which==FX_STATES[-1] and saves_failed>0: quit(1)
