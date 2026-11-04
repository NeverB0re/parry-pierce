extends SceneTree
## 실제 PNG만 읽어 치수·사용 영역·알파·해시를 기록한다. 게임 동작은 실행하지 않는다.
var count := 0
var groups := {}
func _initialize() -> void:
	var out := FileAccess.open("res://design/asset_files.csv",FileAccess.WRITE)
	out.store_csv_line(PackedStringArray(["kind","group","path","width","height","alpha","used_x","used_y","used_width","used_height","sha256"]))
	for kind in ["source","original"]: _scan("res://art/"+kind,kind,out)
	out.close()
	print("ASSET INVENTORY ",count," PNG ",groups)
	quit()

func _scan(path: String, kind: String, out: FileAccess) -> void:
	var names := DirAccess.get_files_at(path)
	names.sort()
	for name in names:
		if not name.ends_with(".png"): continue
		var file := path+"/"+name
		var img := Image.new()
		assert(img.load(ProjectSettings.globalize_path(file))==OK)
		assert(img!=null)
		var used := img.get_used_rect()
		var group := path.get_file()
		out.store_csv_line(PackedStringArray([kind,group,file.trim_prefix("res://"),str(img.get_width()),str(img.get_height()),str(img.detect_alpha()),str(used.position.x),str(used.position.y),str(used.size.x),str(used.size.y),FileAccess.get_sha256(file)]))
		count+=1
		groups[kind+"/"+group] = groups.get(kind+"/"+group,0)+1
	var dirs := DirAccess.get_directories_at(path)
	dirs.sort()
	for dir in dirs: _scan(path+"/"+dir,kind,out)
