extends SceneTree

const MainScene := preload("res://main.tscn")

var fails := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = MainScene.instantiate()
	root.add_child(game)
	await process_frame
	var profile = game.profile
	profile.persist = true
	var notice: Label = game.get_node_or_null("SaveNotice/Message")
	_check("save notice starts hidden and does not capture input",
		notice != null and not notice.visible and notice.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	var path := "user://profile-save-test-%d.cfg" % OS.get_process_id()
	profile.path = path
	_check("block profile path with a directory", DirAccess.make_dir_absolute(path) == OK)
	profile.record_clear(0, 12.5)
	_check("blocked save shows the warning", notice != null and notice.visible and not notice.text.is_empty())
	game.Loc.set_lang("en")
	_check("a visible warning follows the selected language", notice != null and notice.text.begins_with("Could not save"))
	_check("blocked save returns an error", profile.save() != OK)
	_check("failed save keeps current progress in memory", profile.stage == 1 and profile.best_time(0) == 12.5)
	_check("remove the blocking directory", DirAccess.remove_absolute(path) == OK)
	_check("retry writes the profile", profile.save() == OK)
	_check("successful retry hides the warning", notice != null and not notice.visible)
	var low: Dictionary = profile.record_clear(0, 10.0, 70000)
	var high: Dictionary = profile.record_clear(0, 11.0, 90000)
	var none: Dictionary = profile.record_clear(0, 12.0, 80000)
	_check("best score only improves", low["score_record"] and high["score_record"] and not none["score_record"] and profile.best_score(0) == 90000 and profile.best_score(1) == -1)
	var reloaded = game.Profile.new()
	reloaded.path = path
	reloaded.load_from_disk()
	_check("reload latest progress and record", reloaded.stage == 1 and reloaded.best_time(0) == 10.0 and reloaded.best_score(0) == 90000 and reloaded.cores == profile.cores and reloaded.equipped == profile.equipped)
	_check("remove test profile", DirAccess.remove_absolute(path) == OK)
	profile.persist = false
	_check("disabled persistence does not create a file", profile.save() == OK and not FileAccess.file_exists(path))
	print("profile save: FAILS %d" % fails)
	game.queue_free()
	await process_frame
	quit(1 if fails else 0)


func _check(label: String, passed: bool) -> void:
	if not passed:
		fails += 1
		print("FAIL  ", label)
