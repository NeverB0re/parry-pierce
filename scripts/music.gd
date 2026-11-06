extends Node
## 두 음악 플레이어로 화면 간 페이드를 처리한다. 정지 화면에서도 재생 위치를 이어 간다.

const Stages := preload("res://scripts/stages.gd")
const DIRECTORY := "res://assets/music/"
const SILENT := -80.0
const MIX_DB := -2.0

var main
var decks: Array[AudioStreamPlayer] = []
var active := -1
var cue := ""
var duck_db := 0.0
var covered := false
var transition: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var deck := AudioStreamPlayer.new()
		deck.bus = "Music"
		deck.volume_db = SILENT
		add_child(deck)
		decks.append(deck)
	set_process(DisplayServer.get_name() != "headless")


func _process(delta: float) -> void:
	var in_jump: bool = main.ftl.is_playing()
	var in_route: bool = main.title.visible or main.world.visible
	var overlay: bool = main.menu.visible or main.tutorial.is_open()
	var obscured := in_jump or in_route or overlay
	if obscured and not covered:
		main.sfx.fade_combat()
	covered = obscured

	var stage: String = Stages.LIST[main.stage_idx]["id"]
	if in_jump:
		_select(stage if main.ftl.swapped else "", 0.8 if main.ftl.swapped else 0.6)
	elif in_route:
		_select("route", 0.55)
	else:
		_select(stage, 0.55)

	var target := 0.0
	if not in_jump:
		if main.state == main.State.WON or main.state == main.State.DEAD:
			target = -42.0
		elif overlay:
			target = -9.0
		elif main.state == main.State.RESPAWN:
			target = -8.0
		elif main.player.aim_phase:
			target = -8.0
	var accent: bool = not in_route and not in_jump and Time.get_ticks_msec() < main.sfx.music_duck_until_ms
	if accent:
		target = minf(target, -7.0)
	var speed := (55.0 if accent else 12.0) if target < duck_db else 9.0
	duck_db = lerpf(duck_db, target, 1.0 - exp(-delta * speed))
	for deck in decks:
		if deck.playing:
			_mix(float(deck.get_meta("gain", 0.0)), deck)


func _select(id: String, duration: float) -> void:
	if id == cue:
		return
	var next := -1
	if id != "":
		for i in decks.size():
			if decks[i].has_meta("cue") and decks[i].get_meta("cue") == id:
				next = i
				break
		if next == -1:
			var path := DIRECTORY + ("route.wav" if id == "route" else "tension/" + id + ".wav")
			if not ResourceLoader.exists(path):
				return
			# An interrupted transition reuses the quieter deck.
			next = 0 if decks[0].volume_db <= decks[1].volume_db else 1
			var deck := decks[next]
			deck.stream = load(path)
			deck.set_meta("cue", id)
			deck.volume_db = SILENT
			deck.set_meta("gain", 0.0)
			deck.play()
	cue = id
	active = next
	if transition != null:
		transition.kill()
	transition = create_tween().set_parallel()
	for i in decks.size():
		var deck := decks[i]
		if deck.playing:
			var from := float(deck.get_meta("gain", 0.0))
			transition.tween_method(_mix.bind(deck), from, 1.0 if i == active else 0.0, duration)
	transition.chain().tween_callback(_release_old)


func _mix(gain: float, deck: AudioStreamPlayer) -> void:
	deck.set_meta("gain", gain)
	var attenuation := 0.0 if deck.get_meta("cue") == "route" else duck_db
	deck.volume_db = maxf(SILENT, linear_to_db(gain) + MIX_DB + attenuation)


func _release_old() -> void:
	for i in decks.size():
		if i != active:
			decks[i].stop()
			decks[i].stream = null
			decks[i].set_meta("cue", "")
			decks[i].set_meta("gain", 0.0)
