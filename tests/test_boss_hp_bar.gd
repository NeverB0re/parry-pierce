extends SceneTree
const Bar=preload("res://scripts/boss_hp_bar.gd")
const Fortress=preload("res://scripts/colossi/fortress.gd")
var checks:=0
var fails:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		fails+=1
		print("FAIL  ",label)
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var bar=Bar.new()
	bar.step(0,1,Vector3(240,240,240))
	check(bar.seen==240 and bar.pieces.is_empty(),"initial state without false damage")
	bar.step(0,1,Vector3(228,240,240))
	var weak: float=bar.punch
	check(bar.seen==228 and bar.lag==1,"actual HP immediate, loss retained")
	check(is_equal_approx(bar.pieces[0].from,0.95) and bar.pieces[0].to==1,"detached interval equals real loss")
	bar.step(0,1,Vector3(168,240,240))
	check(bar.punch>weak,"stronger damage produces stronger recoil")
	check(bar.pieces.size()==2,"successive hits retain separate pieces")
	for frame in 90: bar.step(1.0/60,1,Vector3(168,240,240))
	check(bar.pieces.is_empty() and bar.punch==0,"pieces and recoil expire")
	check(is_equal_approx(bar.lag,0.7),"recent damage converges to actual HP")
	bar.step(0,1,Vector3(240,240,240))
	check(bar.pieces.is_empty() and bar.lag==1,"restart clears damage feedback")
	for hp in range(239,225,-1): bar.step(0,1,Vector3(hp,240,240))
	check(bar.pieces.size()==6,"effect storage bounded")
	bar.step(0,2,Vector3(125,250,250))
	check(bar.pieces.is_empty() and bar.maximum==250,"boss switch resets instead of faking damage")
	bar.step(0,2,Vector3(0,250,250))
	check(bar.seen==0 and bar.pieces[0].from==0,"final damage detaches exact remaining range")
	for size_ in [Vector2(1280,720),Vector2(960,540)]:
		var rect=Bar.rect_for(size_)
		check(rect.get_center().x==size_.x/2 and rect.end.y<size_.y-45,"centered and above controls")
		check(rect.position.y>size_.y*0.7+12,"separate from aim gauge")
	_fortress_opening()
	print("BOSS HP BAR checked ",checks," FAILS ",fails)
	quit(1 if fails else 0)

func _fortress_opening() -> void:
	var boss:=Fortress.new()
	root.add_child(boss)
	var bar:=Bar.new()
	var id:=boss.get_instance_id()
	var hp:=boss.gauge_values()
	bar.step(0,id,hp)
	check(Bar.display_state(hp.x,boss.core_sealed())==Bar.DisplayState.ARMOR,"positive armor uses the HP bar")
	boss.gun_exposed=true
	boss.damage_part(Fortress.BIG,Fortress.BIG_HP*10)
	hp=boss.gauge_values()
	bar.step(0,id,hp)
	check(hp.x==0 and boss.core_sealed(),"destroyed fortress gun leaves a sealed core")
	check(Bar.display_state(hp.x,boss.core_sealed())==Bar.DisplayState.OPENING,"sealed core reads opening")
	var pieces:=bar.pieces.size()
	boss.step(boss.open_time+0.01,Vector2.ZERO)
	hp=boss.gauge_values()
	bar.step(0,id,hp)
	check(hp.x==0 and not boss.core_sealed(),"opening animation ends without changing HP")
	check(Bar.display_state(hp.x,boss.core_sealed())==Bar.DisplayState.EXPOSED,"unsealed core reads exposed")
	check(pieces==1 and bar.pieces.size()==pieces,"opening completion adds no fake damage")
	boss.reset()
	hp=boss.gauge_values()
	bar.step(0,id,hp)
	check(Bar.display_state(hp.x,boss.core_sealed())==Bar.DisplayState.ARMOR and bar.pieces.is_empty(),"restart restores the HP bar and clears damage pieces")
	boss.free()
