extends SceneTree
const Bar=preload("res://scripts/boss_hp_bar.gd")
var checks:=0
var fails:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		fails+=1
		print("FAIL  ",label)
func _initialize() -> void:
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
	print("BOSS HP BAR checked ",checks," FAILS ",fails)
	quit(1 if fails else 0)
