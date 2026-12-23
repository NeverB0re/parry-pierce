extends SceneTree
var main
var done := false
func _initialize() -> void:
	main=load("res://main.tscn").instantiate()
	root.add_child(main)
func _process(_dt: float) -> bool:
	if done: return false
	done=true
	main.set_physics_process(false)
	main.tele.enabled=false
	main.tutorial.enabled=false
	var ok: bool=not preload("res://scripts/quality.gd").low
	print("DESKTOP SCOPE checked 1 FAILS ",0 if ok else 1)
	quit(0 if ok else 1)
	return false
