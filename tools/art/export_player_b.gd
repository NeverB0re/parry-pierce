extends SceneTree
## 승인된 B 포즈 시안을 64×64 PNG로 내보내는 오프라인 도구. 게임 실행 중에는 사용하지 않는다.
## 실행: Godot --headless --path . -s <이 파일의 절대 경로>

const SOURCE := "res://docs/art/player-b-bank-poses-v1.png"
const OUT := "res://art/original/player/"
const NAMES := ["l2", "l1", "m", "r1", "r2"]
# 시안의 실제 기체 영역. 희미한 알파 잡음은 경계로 취급하지 않는다.
const REGIONS := [Rect2i(68, 125, 210, 483), Rect2i(421, 125, 350, 483),
	Rect2i(831, 125, 430, 483), Rect2i(1316, 125, 353, 483), Rect2i(1823, 125, 211, 483)]
const NOZZLE_X := [231.0, 600.0, 1045.0, 1484.0, 1868.0]
const SCALE := 40.0 / 483.0
# 같은 밝기 단계만 공유해 포즈 사이 색 흔들림과 생성 이미지의 미세 색 잡음을 줄인다.
const PALETTE := [Color("101e29"), Color("1b3442"), Color("294b59"), Color("3c6371"),
	Color("56818b"), Color("76a5aa"), Color("a3c6c3"), Color("9b8b70"),
	Color("bbaa8c"), Color("d8c6a3"), Color("f1deba"), Color("fff0ce"),
	Color("9f4e22"), Color("cf692b"), Color("ed923a"), Color("ffc05a")]
const ATTACK_COLORS := {Color("9f4e22"): Color("b57926"), Color("cf692b"): Color("f6b83f"),
	Color("ed923a"): Color("ffe4a0"), Color("ffc05a"): Color("fff8dc")}


func _initialize() -> void:
	var source := Image.load_from_file(SOURCE)
	if source == null or source.get_size() != Vector2i(2100, 749):
		push_error("B 시안 원본의 크기·경로를 확인하세요")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var manifest := {"source": SOURCE, "cell": [64, 64], "pivot": [32, 32],
		"nose": "up", "nozzle": [32, 49], "runtime_applied": false, "frames": []}
	for i in NAMES.size():
		var frame := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		var region: Rect2i = REGIONS[i]
		# 모든 포즈에 동일 배율과 y 기준 적용. 강한 기울임을 억지로 같은 폭으로 늘리지 않는다.
		for y in 64:
			for x in 64:
				var sx := int(floor(NOZZLE_X[i] + (x - 31.5) / SCALE))
				var sy := int(floor(125.0 + (y - 11.5) / SCALE))
				if not region.has_point(Vector2i(sx, sy)):
					continue
				var c := source.get_pixel(sx, sy)
				if c.a < 0.75:
					continue
				frame.set_pixel(x, y, _nearest(c))
		var bounds := frame.get_used_rect()
		if bounds.position.y != 12 or bounds.size.y != 40:
			push_error("프레임 높이·상단 기준 불일치: " + NAMES[i])
			quit(1)
			return
		var nozzle_sum := 0.0
		var nozzle_count := 0
		for y in range(48, 52):
			for x in 64:
				var c := frame.get_pixel(x, y)
				if c.a > 0.0 and c.r > c.b * 2.0:
					nozzle_sum += x + 0.5
					nozzle_count += 1
		print("NOZZLE ", NAMES[i], " ", nozzle_sum / maxi(nozzle_count, 1))
		if nozzle_count == 0 or absf(nozzle_sum / nozzle_count - 32.0) > 1.0:
			push_error("노즐 중심 불일치: " + NAMES[i])
			quit(1)
			return
		var path: String = OUT + "player_b_idle_" + NAMES[i] + ".png"
		if frame.save_png(path) != OK:
			push_error("PNG 저장 실패: " + path)
			quit(1)
			return
		# 정렬된 평상 프레임의 색만 바꿔 공격 상태에서도 형태·피벗을 유지한다.
		var attack := _attack(frame)
		var changed := 0
		for y in 64:
			for x in 64:
				var a := frame.get_pixel(x, y)
				var b := attack.get_pixel(x, y)
				if a.a != b.a:
					push_error("평상·공격 상태의 외곽 불일치: " + NAMES[i])
					quit(1)
					return
				if a != b:
					changed += 1
		var attack_path: String = OUT + "player_b_attack_" + NAMES[i] + ".png"
		if changed == 0 or attack.save_png(attack_path) != OK:
			push_error("공격 상태 PNG 저장 실패: " + NAMES[i])
			quit(1)
			return
		var entry := {"name": NAMES[i], "path": path, "bounds": [bounds.position.x,
			bounds.position.y, bounds.size.x, bounds.size.y], "nozzle_source_x": NOZZLE_X[i],
			"nozzle_center_x": nozzle_sum / nozzle_count, "attack_path": attack_path,
			"attack_changed_pixels": changed}
		manifest.frames.append(entry)
		print("EXPORT ", NAMES[i], " ", frame.get_size(), " bounds ", bounds, " attack changed ", changed)
	var file := FileAccess.open(OUT + "player_b_frames.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "\t") + "\n")
	quit()


func _nearest(c: Color) -> Color:
	var best: Color = PALETTE[0]
	var distance := INF
	for p: Color in PALETTE:
		var delta := Vector3(c.r - p.r, c.g - p.g, c.b - p.b)
		var d := delta.length_squared()
		if d < distance:
			distance = d
			best = p
	return best


func _energy(c: Color) -> bool:
	return c.a == 1.0 and ATTACK_COLORS.has(c)


func _attack(idle: Image) -> Image:
	var attack := idle.duplicate() as Image
	for y in range(28, 52):
		for x in range(1, 63):
			var c := idle.get_pixel(x, y)
			if not _energy(c):
				continue
			var inner := _energy(idle.get_pixel(x - 1, y)) and _energy(idle.get_pixel(x + 1, y)) \
				and _energy(idle.get_pixel(x, y - 1)) and _energy(idle.get_pixel(x, y + 1))
			attack.set_pixel(x, y, Color("fff8dc") if inner else ATTACK_COLORS[c])
	return attack
