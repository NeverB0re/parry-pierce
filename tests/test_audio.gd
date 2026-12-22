extends SceneTree
## 음악 버스, 실제 화면 전환 경로, 음성 우선순위의 회귀 검사.
## 창이 있는 실행에서 -- --record-audio 를 붙이면 Master 믹스를 .godot에 기록한다.

var main
var checks := 0
var fails := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.tutorial.enabled = false
	main.profile.persist = false
	main.set_physics_process(false)
	main.music.set_process(true)

	var recorder: AudioEffectRecord
	if OS.get_cmdline_user_args().has("--record-audio"):
		recorder = AudioEffectRecord.new()
		AudioServer.add_bus_effect(0, recorder)
		recorder.set_recording_active(true)

	for stage in main.Stages.LIST:
		var track: AudioStreamWAV = load("res://assets/music/tension/%s.wav" % stage["id"])
		_check(track != null and track.stereo and track.loop_mode == AudioStreamWAV.LOOP_FORWARD,
			"%s stereo forward loop" % stage["id"])

	main._open_title()
	await _wait(0.65)
	var music = main.music
	var route: AudioStreamPlayer = music.decks[music.active]
	_check(music.cue == "route" and route.playing and route.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD,
		"title plays looping route theme")
	var route_stream := route.stream
	main._on_title_continue()
	await _wait(0.2)
	_check(music.decks[music.active] == route and not music.transition.is_running(), "map keeps route deck")

	main.profile.stage = 1
	main.world.close()
	main._on_jump()
	await _wait(0.3)
	_check(music.cue.is_empty() and route.playing and route.volume_db < -3.0, "FTL first fades out route")
	await _wait(1.16)
	_check(main.ftl.is_playing() and main.ftl.swapped and music.cue == "fortress", "FTL flash starts new stage music")
	await _wait(0.78)
	var combat: AudioStreamPlayer = music.decks[music.active]
	_check(combat.playing and combat.stream != route_stream and combat.volume_db > -4.0
		and not music.decks[1 - music.active].playing and music.decks[1 - music.active].stream == null,
		"new deck reaches full gain and releases the old resource")
	var combat_stream := combat.stream
	_check(combat_stream.resource_path == "res://assets/music/tension/fortress.wav", "active combat deck uses approved tension arrangement")
	main.player.aim_phase = true
	await _wait(0.36)
	_check(combat.volume_db < -6.0, "aiming reduces music")
	main.player.aim_phase = false
	main.menu.open()
	await _wait(0.36)
	_check(paused and combat.playing and combat.volume_db < -10.0, "ESC keeps music playing at lower volume")
	main.menu.resume()
	main.tutorial.enabled = true
	main.tutorial.replay("parry")
	await _wait(0.3)
	_check(main.tutorial.is_open() and combat.playing and combat.volume_db < -10.0, "tutorial keeps music playing")
	main.tutorial._close()
	main.tutorial.enabled = false
	main.reset_run()
	await _wait(0.55)
	_check(music.decks[music.active] == combat and combat.stream == combat_stream and combat.volume_db > -3.0,
		"closing overlays and restarting restores the same music")

	var sfx = main.sfx
	sfx.play("bolt")
	sfx.play("bolt")
	_check(_voices(sfx.streams["bolt"]) == 1, "bolt spam is throttled")
	main._parry_feedback(Vector2.ZERO, false, {"pos": Vector2.ZERO})
	_check(_voices(sfx.streams["parry"]) == 1, "parry success plays the restored metallic cue")
	await _wait(0.055)
	_check(combat.volume_db < -6.0, "parry briefly opens space in the music mix")
	await _wait(0.21)
	var voices_before: int = sfx.serial
	main._parry_feedback(Vector2.ZERO, true, {"pos": Vector2.ZERO})
	_check(sfx.serial == voices_before + 2 and _voices(sfx.streams["parry"]) == 1
		and _voices(sfx.streams["parry_weight"]) == 1,
		"PERFECT parry plays the restored clang and its low layer")
	await _wait(0.32)
	voices_before = sfx.serial
	main._parry_feedback(Vector2.ZERO, false, {"pos": Vector2.ZERO})
	main._dash_parry_feedback(Vector2.ZERO, Vector2.RIGHT)
	_check(sfx.serial == voices_before + 3 and _voices(sfx.streams["parry"]) == 2 and _voices(sfx.streams["dash"]) == 1,
		"dash parry plays the v0.170 contact and movement mix")
	await _wait(0.24)
	var last_duck: int = sfx.music_duck_until_ms
	main._absorb_feedback(Vector2.ZERO)
	_check(_voices(sfx.streams["parry_minor"]) == 1 and sfx.music_duck_until_ms == last_duck,
		"small shot absorption plays its own cue without ducking the music")
	sfx.play("dash_big", 4.0, 0.0, "drive_launch")
	await _wait(0.22)
	main._perfect_impact(Vector2.ZERO, Vector2.RIGHT)
	for i in 25:
		sfx.play("hit_light")
	_check(_voices(sfx.streams["hit_light"]) == 1, "simultaneous light hits are coalesced")
	for i in 15:
		sfx.play("land", -50.0)
	_check(_voices(sfx.streams["hit_perfect"]) == 1, "light hits cannot steal the strongest impact")
	await _wait(0.65)
	var Snipe = load("res://scripts/attacks/snipe.gd")
	_check(absf(sfx.streams["sniper_warn"].get_length() - Snipe.FIRE_AT) < 0.02, "sniper charge lasts from the first beat to the shot")
	var sniping = Snipe.new(0)
	sniping.boss = main.boss
	sniping.beat_t = 0.0
	main.boss.lingering.append(sniping)
	main.boss.emit(main.Ev.SNIPER_WARN, Vector2.ZERO)
	main._drain_boss_events()
	main._sync_charge_audio()
	_check(_voices(sfx.streams["sniper_warn"]) == 1, "first sniper beat starts the charge")
	await _wait(0.15)
	_check(sfx.music_duck_until_ms > Time.get_ticks_msec(), "the charge keeps room in the music mix")
	var charge_serial: int = sfx.serial
	main.boss.emit(main.Ev.SNIPER_WARN, Vector2.ZERO, {"beat": 2})
	main._drain_boss_events()
	_check(sfx.serial == charge_serial, "second beat does not restart the charge")
	main.player.aim_phase = true                      # 월드가 느려지면 박자(화면)도 느려진다
	main._sync_charge_audio()
	await _wait(0.03)
	var slowed := _voice_of(sfx.streams["sniper_warn"])
	_check(slowed != null and absf(slowed.pitch_scale - main.AIM_SLOW) < 0.001, "charge slows with world time")
	main.player.aim_phase = false
	main._sync_charge_audio()
	sfx.charge_rate = 0.0                             # 히트스톱: 보스가 멈추면 차지음도 멈춘다
	await _wait(0.05)
	_check(slowed != null and slowed.stream_paused, "hitstop holds the charge")
	main._sync_charge_audio()
	await _wait(0.05)
	_check(slowed != null and not slowed.stream_paused and is_equal_approx(slowed.pitch_scale, 1.0), "charge returns to normal speed")
	paused = true
	await _wait(0.05)
	var frozen := _voice_of(sfx.streams["sniper_warn"])
	_check(frozen != null and frozen.stream_paused, "pause holds the charge")
	paused = false
	await _wait(0.05)
	_check(frozen != null and not frozen.stream_paused, "resume continues the charge")
	main.boss.lingering.erase(sniping)               # 발사 전에 저격이 취소됨
	main._sync_charge_audio()
	await _wait(0.12)
	_check(_voices(sfx.streams["sniper_warn"]) == 0, "a cancelled shot cuts the charge")
	main.boss.emit(main.Ev.BOLT, Vector2.ZERO, {"sniper": true})
	main._drain_boss_events()
	_check(_voices(sfx.streams["sniper_fire"]) == 1, "sniper event plays its distinct firing cue")
	_check(sfx.music_duck_until_ms > Time.get_ticks_msec(), "the sniper shot ducks the music")
	await _wait(0.45)
	main.boss.emit(main.Ev.BOLT, Vector2.ZERO, {"sound": "cannon_fire"})
	main._drain_boss_events()
	_check(_voices(sfx.streams["cannon_fire"]) == 1, "cannon event plays its distinct firing cue")
	await _wait(0.7)
	# 전투 음악의 겹: 원래 곡과 같이 돌고 체력이 줄 때만 들린다
	var rise: AudioStreamPlayer = music.layers[music.active]["rise"]
	var peak: AudioStreamPlayer = music.layers[music.active]["peak"]
	for id in ["observer", "fortress", "kraken", "satellite", "carrier", "reactor"]:
		var whole: float = load("res://assets/music/tension/%s.wav" % id).get_length()
		for layer in music.LAYERS:
			var track: AudioStreamWAV = load("res://assets/music/layers/%s-%s.wav" % [id, layer])
			_check(track.loop_mode == AudioStreamWAV.LOOP_FORWARD and absf(track.get_length() * 2.0 - whole) < 0.001,
				"%s %s layer loops in step with the track" % [id, layer])
	var offset := fmod(combat.get_playback_position(), rise.stream.get_length()) - rise.get_playback_position()
	_check(rise.playing and peak.playing and absf(offset) < 0.03, "layers run in time with the combat track")
	_check(rise.volume_db < -60.0 and peak.volume_db < -60.0, "layers stay silent at full gauge")
	main.boss.part_hp[main.boss.BIG] = main.boss.BIG_HP * 0.5
	await _wait(1.5)
	_check(rise.volume_db > -4.0 and peak.volume_db < -60.0, "the first layer joins below two thirds")
	main.boss.part_hp[main.boss.BIG] = main.boss.BIG_HP * 0.2
	await _wait(1.5)
	_check(rise.volume_db > -4.0 and peak.volume_db > -4.0, "both layers play below one third")

	# 메뉴 소리: 전투음을 걷어내는 장면 전환에도 남고, 한 프레임에 하나만 난다
	main.menu.open()
	await _wait(0.05)   # 소리 길이가 0.15초라 0.1초에 세면 이미 끝난 것으로 잡힐 때가 있다
	_check(_ui_voices() == 1, "opening the pause menu makes one sound")
	main.menu.resume()
	await _wait(0.4)
	sfx.play_cue("ui_ok")
	sfx.play_cue("danger")
	sfx.fade_combat()
	await _wait(0.03)
	_check(_ui_voices() >= 1 and _voices(sfx.streams["ui_ok"]) == 1, "menu sounds survive the combat fade")
	for stage in main.Stages.LIST:
		var own := 0
		for kind in ["beam", "swing", "press", "ring", "charge"]:
			if sfx.boss_variant(stage["id"], kind) != "":
				own += 1
		_check(own >= 1, "%s has its own sounds" % stage["id"])

	main._die()
	await _wait(0.35)
	_check(combat.volume_db < -32.0 and _voices(sfx.streams["defeat"]) == 1, "loss fades music behind defeat cue")
	main.reset_run()
	await _wait(0.55)
	_check(combat.playing and combat.volume_db > -3.0, "retry brings combat music back")
	await _wait(1.0)
	_check(rise.volume_db < -60.0 and peak.volume_db < -60.0, "retry drops the layers")
	main._core_destroyed(Vector2.ZERO)
	await _wait(0.4)
	_check(combat.volume_db < -32.0 and _voices(sfx.streams["win"]) == 1, "victory fades music behind victory cue")
	main.open_world()
	await _wait(0.65)
	_check(music.cue == "route" and not combat.playing, "result returns to route theme")

	if recorder != null:
		recorder.set_recording_active(false)
		var version := str(ProjectSettings.get_setting("application/config/version")).replace(".", "")
		var path := "res://.godot/audio_mix_v%s.wav" % version
		_check(recorder.get_recording().save_to_wav(path) == OK, "Windows mix saved")
	print("AUDIO ", checks, " CHECKS / FAILS ", fails)
	quit(1 if fails else 0)


func _wait(seconds: float) -> Signal:
	return create_timer(seconds).timeout


func _voices(stream: AudioStream) -> int:
	var count := 0
	for voice in main.sfx.players:
		if voice.playing and voice.stream == stream:
			count += 1
	return count


func _ui_voices() -> int:
	var count := 0
	for cue in main.sfx.UI_CUES:
		count += _voices(main.sfx.streams[cue])
	return count


func _voice_of(stream: AudioStream) -> AudioStreamPlayer:
	for voice in main.sfx.players:
		if (voice.playing or voice.stream_paused) and voice.stream == stream:
			return voice
	return null


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL  ", message)
