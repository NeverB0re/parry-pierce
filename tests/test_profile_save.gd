extends SceneTree

const Profile := preload("res://scripts/profile.gd")

var fails := 0


func _initialize() -> void:
	var profile := Profile.new()
	var path := "user://profile-save-test-%d.cfg" % OS.get_process_id()
	profile.path = path
	_check("block profile path with a directory", DirAccess.make_dir_absolute(path) == OK)
	profile.record_clear(0, 12.5)
	_check("blocked save returns an error", profile.save() != OK)
	_check("failed save keeps current progress in memory", profile.stage == 1 and profile.best_time(0) == 12.5)
	_check("remove the blocking directory", DirAccess.remove_absolute(path) == OK)
	_check("retry writes the profile", profile.save() == OK)
	profile.record_clear(0, 10.0)
	var reloaded := Profile.new()
	reloaded.path = path
	reloaded.load_from_disk()
	_check("reload latest progress and record", reloaded.stage == 1 and reloaded.best_time(0) == 10.0 and reloaded.cores == profile.cores and reloaded.equipped == profile.equipped)
	_check("remove test profile", DirAccess.remove_absolute(path) == OK)
	profile.persist = false
	_check("disabled persistence does not create a file", profile.save() == OK and not FileAccess.file_exists(path))
	print("profile save: FAILS %d" % fails)
	quit(1 if fails else 0)


func _check(label: String, passed: bool) -> void:
	if not passed:
		fails += 1
		print("FAIL  ", label)
