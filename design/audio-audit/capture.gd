extends SceneTree
## Windows graphics/audio audit. Fixtures invoke the current game's normal feedback methods.
## Run with Godot --path . -s design/audio-audit/capture.gd (no --headless).

const OUT := "res://design/audio-audit/"
const DT := 1.0 / 60.0
const Snipe := preload("res://scripts/attacks/snipe.gd")
const BigGun := preload("res://scripts/attacks/big_gun.gd")
const CarrierCannon := preload("res://scripts/attacks/carrier_cannon.gd")

var game
var capture := AudioEffectCapture.new()
var recording := AudioEffectRecord.new()
var master := AudioEffectRecord.new()
var evidence: Array[Dictionary] = []
var start_us: int
var lost := 0


class ZeroStick:
	var stick := Vector2.ZERO


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if ProjectSettings.get_setting("application/config/version") != "0.166":
		push_error("This capture preserves the v0.166 baseline. Run it with v0.166 before writing the audit files.")
		quit(1)
		return
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.tutorial.enabled = false
	game.profile.persist = false
	game.touch_ui = ZeroStick.new()
	game.title.close()
	paused = false
	seed(3867)

	var stream_index := {}
	for name: String in game.sfx.streams:
		var stream: AudioStreamWAV = game.sfx.streams[name]
		if stream.save_to_wav(OUT + "current/" + name + ".wav") != OK:
			quit(1)
			return
		stream_index[name] = {"trim_db": game.sfx.TRIM[name], "samples": stream.data.size() / 2,
			"rate": stream.mix_rate}

	var bus := AudioServer.get_bus_index("SFX")
	capture.buffer_length = 2.0
	AudioServer.add_bus_effect(bus, capture)
	AudioServer.add_bus_effect(bus, recording)
	AudioServer.add_bus_effect(0, master)
	await create_timer(0.7).timeout
	start_us = Time.get_ticks_usec()
	capture.clear_buffer()
	var sample_zero := capture.get_pushed_frames()
	recording.set_recording_active(true)
	master.set_recording_active(true)

	await _spot("parry", func(): _bullet_contact(0.16), ["parry"])
	await _spot("perfect_parry", func(): _bullet_contact(0.025), ["parry", "parry_weight"])
	await _spot("dash_parry", func():
		game.player.dash_kind = "dash"
		game.player.dash_t = 0.2
		game.player.dash_age = 0.04
		_bullet_contact(0.16), ["parry", "parry", "dash"])
	await _spot("evade", func():
		game.player._dash("dash")
		_bullet_contact(-1.0, 40.0), ["dash", "sync"])
	await _spot("charge_hit", func(): _strike("charge"), ["hit_charge"])
	await _spot("drive_hit", func(): _strike("power"), ["hit_drive"])
	await _spot("perfect_drive_hit", func():
		game.player.perfect_dash = true
		_strike("power"), ["hit_perfect", "perfect", "break", "perfect"])
	await _spot("hurt", func(): _bullet_contact(-1.0), ["hurt"])

	var target := Vector2(150, -1560)
	_prepare(target)
	var sniper := Snipe.new(0)
	game.boss.awake = true
	game.boss.start_attack(sniper)
	sniper.start(target)
	game.cam.zoom = Vector2(0.48, 0.48)
	game.cam.position = (sniper.origin + target) * 0.5
	game.cam.reset_smoothing()
	await _spot("sniper_warn", func():
		sniper.t = sniper.WIND - sniper.FLASH + DT
		sniper.step(DT, target)
		game._drain_boss_events(), ["sniper_warn"], false, 0.16)
	await _spot("sniper_fire", func():
		sniper.t = sniper.WIND
		sniper.step(DT, target)
		game._drain_boss_events(), ["sniper_fire"], false)

	game.cam.zoom = Vector2(0.9, 0.9)
	game.start_stage(1)
	_prepare(Vector2(150, -1450))
	var gun := BigGun.new()
	game.boss.start_attack(gun)
	await _spot("cannon_fire", func():
		game.boss.gun_open = 1.0
		gun._fire()
		game._drain_boss_events(), ["stomp", "cannon_fire"], false)
	game.start_stage(4)
	_prepare(Vector2(170, -1500))
	var laser := CarrierCannon.new()
	game.boss.start_attack(laser)
	laser.t = laser.AIM
	laser.step(DT, game.player.position)
	await _spot("beam_fire", func():
		laser.t = laser.LOCK
		laser.step(DT, game.player.position)
		game._drain_boss_events(), ["beam"], false)

	recording.set_recording_active(false)
	master.set_recording_active(false)
	for item in evidence:
		item["dispatch_sample"] -= sample_zero
		item["draw_sample"] -= sample_zero
	var summary := {"cues": stream_index, "events": evidence, "sample_rate": AudioServer.get_mix_rate(),
		"buffer_frames": capture.get_discarded_frames(), "output_latency_ms": AudioServer.get_output_latency() * 1000.0,
		"mismatches": lost, "version": ProjectSettings.get_setting("application/config/version")}
	var out := FileAccess.open(OUT + "evidence/runtime.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(summary, "  "))
	out.close()
	var sfx_result := recording.get_recording().save_to_wav(OUT + "evidence/sfx.wav")
	var mix_result := master.get_recording().save_to_wav(OUT + "evidence/mix.wav")
	print("AUDIO AUDIT ", stream_index.size(), " streams, ", evidence.size(), " events, mismatches ", lost,
		", capture ", sfx_result, " / ", mix_result)
	quit(0 if lost == 0 and sfx_result == OK and mix_result == OK else 1)


func _prepare(at := Vector2(380, -1500)) -> void:
	game.reset_run()
	game.player.reset(at, false)
	game.player.evade_inv_t = 0.0
	game.debug.god = false
	game.boss.shots.clear()
	game.cam.position = at
	game.cam.reset_smoothing()


func _bullet_contact(age: float, offset := 14.0) -> void:
	if age >= 0.0:
		game.player.parry_press()
		game.player.parry_t = age
	game.boss.shots.spawn(game.player.position + Vector2(offset, 0), Vector2.LEFT * 700.0, 2.0)
	game._check_attacks()


func _strike(kind: String) -> void:
	game.boss.awake = true
	var contact: Vector2 = game.boss.part_pos(0)
	game.cam.position = contact
	game.cam.reset_smoothing()
	game.player.position = contact - Vector2(55, 0)
	var hit: Dictionary = game.boss.strike_hit(contact, game.Player.RADIUS)
	game.on_strike(hit, 3 if kind == "charge" else 8, contact, Vector2.RIGHT, kind)


func _spot(id: String, action: Callable, expected: Array, reset := true, spacing := 0.85) -> void:
	if reset:
		_prepare()
		await create_timer(0.12).timeout
	var previous: int = game.sfx.serial
	var tick := Engine.get_process_frames()
	var dispatch_ms := (Time.get_ticks_usec() - start_us) / 1000.0
	var dispatch_sample := capture.get_pushed_frames()
	action.call()
	var actual := []
	for voice: AudioStreamPlayer in game.sfx.players:
		if int(voice.get_meta("serial", -1)) <= previous:
			continue
		var name: String = game.sfx.streams.find_key(voice.stream)
		actual.append({"cue": name, "db": voice.volume_db, "pitch": voice.pitch_scale})
	var names: Array = actual.map(func(voice): return voice["cue"])
	names.sort()
	expected.sort()
	if names != expected:
		lost += 1
		push_warning("%s expected %s got %s" % [id, expected, names])
	game.fx.step(DT)
	game.hud.step(DT)
	game.boss.queue_redraw()
	game.player.queue_redraw()
	await RenderingServer.frame_post_draw
	var draw_ms := (Time.get_ticks_usec() - start_us) / 1000.0
	var draw_sample := capture.get_pushed_frames()
	var frame := root.get_texture().get_image()
	if frame.save_png(OUT + "evidence/" + id + ".png") != OK:
		lost += 1
	evidence.append({"event": id, "dispatch_ms": dispatch_ms, "draw_ms": draw_ms,
		"dispatch_frame": tick, "draw_frame": Engine.get_process_frames(), "dispatch_sample": dispatch_sample,
		"draw_sample": draw_sample, "voices": actual, "expected": expected})
	capture.clear_buffer()
	await create_timer(spacing).timeout
