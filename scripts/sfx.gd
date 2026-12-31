extends Node
## 레트로 펄스, 피치 스윕, 계단식 잡음으로 각 게임 사건의 소리를 합성한다.
## 큐와 우선순위는 docs/SOUND.md에 정리한다.

const RATE := 22050
const Snipe := preload("res://scripts/attacks/snipe.gd")
const BossVoices := preload("res://scripts/sfx_boss.gd")
const HELD_CUES := ["sniper_warn", "purple_snipe_warn", "fortress_charge", "carrier_charge"]   # 화면의 박자와 맞물리는 긴 소리: 일시정지·슬로우를 같이 따른다

var streams := {}
var charge_rate := 1.0      # 긴 소리(HELD_CUES)의 재생 속도 = 월드 시간 배율. 0 = 멈춤 (main이 정한다)
var players: Array[AudioStreamPlayer] = []
var serial := 0
var last_played_ms := {}
var music_duck_until_ms := 0

const MIN_INTERVAL_MS := {"bolt": 80, "hit_light": 40, "gate_block": 120, "danger": 180, "ui_move": 45}

const BACKGROUND := ["bolt", "land", "graze", "dash", "hit_light", "parry_minor"]
const UI_CUES := ["ui_move", "ui_ok", "ui_back", "ui_open", "ui_on", "ui_off", "ui_deny"]   # 메뉴 소리: 메뉴가 전투를 가려도 끊지 않는다
const FRONT_CUES := ["parry", "hit_charge", "hit_drive", "hit_perfect", "boss_crush", "sync_cleave", "intercept", "sniper_fire", "danger"]
const CRITICAL := ["parry", "parry_weight", "perfect", "hit_drive", "hit_perfect", "boss_crush", "sync_cleave", "intercept", "win", "defeat", "jump",
	"sniper_warn", "purple_snipe_warn", "sniper_fire", "cannon_fire", "danger", "beam",
	"satellite_beam", "kraken_beam", "carrier_beam", "reactor_beam", "bird_beam"]


func _ready() -> void:
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		players.append(p)
	# 패리는 접촉 프레임에 금속음·쿵·맑은 울림을 함께 낸다. PERFECT는 같은 순간에 깊은 저역과 올라가는 반짝임을 겹친다.
	streams["parry"] = _parry_clang()
	streams["parry_weight"] = _parry_weight()
	streams["parry_minor"] = _chip_sweep(0.058, 1180.0, 540.0, 0.12)
	streams["perfect"] = _chip_notes([784.0, 1175.0, 1568.0], 0.037, 0.28)
	streams["sync"] = _chip_notes([988.0, 1319.0, 1976.0, 2637.0], 0.051, 0.42)
	streams["charged"] = _chip_notes([587.0, 1175.0], 0.054, 0.18)
	streams["heal"] = _chip_notes([659.0, 880.0, 1319.0], 0.068, 0.26)
	streams["open"] = _chip_notes([330.0, 440.0, 659.0, 880.0, 1319.0, 1760.0], 0.062, 0.64)
	streams["win"] = _chip_notes([523.0, 659.0, 784.0, 1047.0, 784.0, 1047.0, 1568.0], 0.082, 1.18)
	streams["defeat"] = _chip_notes([587.0, 440.0, 311.0, 196.0], 0.094, 0.62)

	streams["hit_light"] = _chip_hit(0.105, 310.0, 1190.0, 35.0, 0.45)
	streams["hit_charge"] = _chip_hit(0.24, 218.0, 1120.0, 19.0, 0.58)
	streams["hit_drive"] = _chip_hit(0.31, 185.0, 1568.0, 13.0, 0.64)
	streams["hit_perfect"] = _chip_hit(0.45, 150.0, 2093.0, 8.5, 0.74)
	streams["boss_crush"] = _boss_crush()
	streams["sync_cleave"] = _sync_cleave()
	streams["intercept"] = _chip_hit(0.31, 252.0, 1760.0, 12.0, 0.60)
	streams["deflect"] = _chip_hit(0.13, 270.0, 455.0, 33.0, 0.34)
	streams["gate_block"] = _gate_block()
	streams["crack"] = _chip_hit(0.29, 285.0, 2330.0, 17.0, 0.80)
	streams["break"] = _chip_hit(0.44, 160.0, 720.0, 9.0, 0.89)
	streams["stomp"] = _chip_hit(0.60, 110.0, 365.0, 6.5, 0.50)
	streams["land"] = _chip_hit(0.15, 135.0, 322.0, 27.0, 0.30)
	streams["sniper_fire"] = _pew()
	streams["cannon_fire"] = _chip_hit(0.57, 122.0, 385.0, 7.0, 0.77)
	streams["carrier_fire"] = _chip_hit(0.43, 99.0, 295.0, 10.0, 0.67)

	# 짧은 레이저 스윕, 엔진 가속, 경고음은 타격과 다른 길이와 방향을 쓴다.
	streams["hurt"] = _chip_sweep(0.25, 690.0, 135.0, 0.36)
	streams["graze"] = _chip_sweep(0.085, 1170.0, 405.0, 0.62)
	streams["dash"] = _chip_sweep(0.15, 185.0, 790.0, 0.24)
	streams["dash_big"] = _chip_sweep(0.27, 105.0, 1120.0, 0.30)
	streams["bolt"] = _chip_sweep(0.085, 725.0, 200.0, 0.10)
	streams["beam"] = _chip_sweep(0.48, 110.0, 315.0, 0.39)
	streams["drive_launch"] = _chip_sweep(0.22, 160.0, 1490.0, 0.23)
	streams["jump"] = _chip_sweep(1.45, 54.0, 850.0, 0.26)
	streams["sniper_warn"] = _charge_up(Snipe.FIRE_AT)   # 1박부터 발사까지 차오른다
	streams["purple_snipe_warn"] = _purple_charge_up(Snipe.FIRE_AT)   # 보라 레이저 저격 전용 3박자 차지음
	streams["danger"] = _alarm()

	# 메뉴는 전투보다 작고 짧은 순음. 확인은 올라가고 취소는 내려간다.
	streams["ui_move"] = _chip_notes([880.0], 0.03, 0.045)
	streams["ui_ok"] = _chip_notes([659.0, 988.0], 0.038, 0.13)
	streams["ui_back"] = _chip_notes([659.0, 440.0], 0.042, 0.13)
	streams["ui_open"] = _chip_notes([440.0, 659.0], 0.045, 0.15)
	streams["ui_on"] = _chip_notes([523.0, 784.0, 1047.0], 0.040, 0.20)
	streams["ui_off"] = _chip_notes([784.0, 523.0, 392.0], 0.040, 0.18)
	streams["ui_deny"] = _chip_notes([196.0, 185.0], 0.060, 0.15)

	# 콤보 배율이 오를 때: 단계마다 더 높고 길어진다 (×2 ~ ×5)
	streams["mult_2"] = _chip_notes([784.0, 1047.0], 0.045, 0.16)
	streams["mult_3"] = _chip_notes([784.0, 1047.0, 1319.0], 0.045, 0.21)
	streams["mult_4"] = _chip_notes([784.0, 1047.0, 1319.0, 1568.0], 0.045, 0.27)
	streams["mult_5"] = _chip_notes([1047.0, 1319.0, 1568.0, 2093.0, 2637.0], 0.045, 0.36)

	var voices := BossVoices.voices()
	for name in voices:
		streams[name] = _build(voices[name][0], voices[name][1])


## 큐별 재생 게인. 패리와 타격의 첫 순간을 가장 앞으로 두고 연사음은 낮춘다.
const TRIM := {
	"beam": -4.0, "bolt": -13.0, "break": -6.5, "charged": -6.0, "crack": -6.5,
	"dash": -10.0, "dash_big": -7.0, "deflect": -7.0, "graze": -12.0, "heal": -10.0,
	"hit_charge": -3.0, "hit_drive": -2.0, "hit_light": -5.0, "hit_perfect": -4.5,
	"boss_crush": -3.0, "sync_cleave": -3.5,
	"hurt": -5.0, "land": -11.0, "open": -5.0, "parry": -1.0, "parry_weight": -6.5, "parry_minor": -2.0, "perfect": -8.0,
	"stomp": -8.5, "sync": -7.0, "win": -5.5, "intercept": -3.0,
	"sniper_warn": -1.5, "purple_snipe_warn": -1.5, "sniper_fire": 0.0, "cannon_fire": -5.5, "carrier_fire": -7.0,
	"danger": -6.0, "gate_block": -5.0, "drive_launch": -5.0, "jump": -4.0, "defeat": -5.0,
	"ui_move": -20.0, "ui_ok": -14.0, "ui_back": -14.0, "ui_open": -14.0, "ui_on": -13.0, "ui_off": -14.0, "ui_deny": -12.0,
	"mult_2": -12.0, "mult_3": -11.0, "mult_4": -10.0, "mult_5": -9.0,
	"observer_swing": -6.0, "observer_ring": -3.0,
	"fortress_charge": -13.0, "fortress_press": -6.5,
	"kraken_swing": -6.0, "kraken_beam": -2.5,
	"satellite_beam": -4.0, "satellite_ring": -2.5,
	"carrier_charge": -13.0, "carrier_beam": -5.5, "carrier_swing": -6.0, "carrier_ring": -3.5,
	"reactor_beam": -5.5, "reactor_swing": -7.0, "reactor_press": -6.0,
	"bird_beam": -5.5, "bird_press": -6.0,
}
const CALL_K := 0.5                  # 부르는 쪽이 더한 강조(+db)는 반만 쓴다 (+6 이 겹쳐 튀지 않게). 일부러 줄인 것(-db)은 그대로


func play(name: String, db := 0.0, pitch_jitter := 0.06, variant := "") -> void:
	# 기존 호출의 난수 소비 순서를 유지한다. 새 큐는 play_cue로 고정 피치를 쓴다.
	var pitch := 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	_play(variant if variant != "" else name, db, pitch)


## 지금 보스의 전용 소리 이름 (없으면 "" → play 가 공통 소리를 쓴다)
func boss_variant(stage: String, kind: String) -> String:
	var name := stage + "_" + kind
	return name if streams.has(name) else ""


func play_cue(name: String) -> void:
	_play(name, 0.0, 1.0)


func _play(name: String, db: float, pitch: float) -> void:
	if not streams.has(name):
		return
	if MIN_INTERVAL_MS.has(name):
		var now := Time.get_ticks_msec()
		if now - int(last_played_ms.get(name, -1000)) < MIN_INTERVAL_MS[name]:
			return
		last_played_ms[name] = now
	var priority := 2 if name in CRITICAL else (0 if name in BACKGROUND else 1)
	var voice: AudioStreamPlayer
	for p in players:
		if not p.playing:
			voice = p
			break
		var current := int(p.get_meta("priority"))
		if current > priority:
			continue
		if voice == null or current < int(voice.get_meta("priority")) or (
				current == int(voice.get_meta("priority")) and int(p.get_meta("serial")) < int(voice.get_meta("serial"))):
			voice = p
	if voice == null:
		return
	var fade = voice.get_meta("fade", false)
	if fade is Tween:
		fade.kill()
	voice.set_meta("fade", false)
	serial += 1
	voice.set_meta("priority", priority)
	voice.set_meta("serial", serial)
	voice.set_meta("transition", name in ["jump", "win", "defeat"] or name in UI_CUES)
	voice.stream_paused = false
	voice.stream = streams[name]
	voice.volume_db = float(TRIM[name]) + (db * CALL_K if db > 0.0 else db)
	voice.pitch_scale = pitch
	voice.play()
	if db >= 0.0 and name in FRONT_CUES:
		music_duck_until_ms = Time.get_ticks_msec() + 85


func fade_combat() -> void:
	for p in players:
		if (p.playing or p.stream_paused) and not p.get_meta("transition"):
			_fade_out(p, 0.09)


## 그 큐만 바로 끊는다 (취소된 저격의 차지음)
func stop_cue(name: String) -> void:
	for p in players:
		if (p.playing or p.stream_paused) and p.stream == streams[name]:
			_fade_out(p, 0.04)


func _fade_out(p: AudioStreamPlayer, time: float) -> void:
	var fade = p.get_meta("fade", false)
	if fade is Tween and fade.is_running():
		return
	fade = p.create_tween()
	fade.tween_property(p, "volume_db", -55.0, time)
	fade.tween_callback(p.stop)
	p.set_meta("fade", fade)


func _process(_delta: float) -> void:
	var hold := get_tree().paused or charge_rate <= 0.0
	for p in players:
		for name in HELD_CUES:
			if p.stream != streams[name] or not (p.playing or p.stream_paused):
				continue
			if charge_rate > 0.0:
				p.pitch_scale = charge_rate
			p.stream_paused = hold
			if (name == "sniper_warn" or name == "purple_snipe_warn") and p.playing and not hold:      # 차지음이 나는 동안 음악이 자리를 비켜 준다
				music_duck_until_ms = Time.get_ticks_msec() + 85


## 구형파의 주된 홀수 배음만 합성해 게임기의 펄스 음색을 낸다.
func _pulse(phase: float) -> float:
	return sin(phase) + 0.33 * sin(phase * 3.0)


func _chip_noise(t: float) -> float:
	return float(hash(floori(t * 6400.0)) % 2048) / 1024.0 - 1.0


func _parry_clang() -> AudioStreamWAV:
	return _build(0.40, func(t: float) -> float:
		# "챙": 몸통과 비정수 배음이 한 번에 시작하고, 높을수록 빨리 감쇠한다.
		var p := TAU * 765.0 * t
		var body := (0.93 * _pulse(p) + 0.55 * sin(p * 1.58)) * exp(-t * 43.0)
		var ring := 0.49 * sin(p * 2.53) * exp(-t * 23.0) + 0.37 * sin(p * 4.17) * exp(-t * 40.0)
		var snap := (0.56 * _chip_noise(t) + 0.35 * sin(p * 6.02)) * exp(-t * 240.0)
		# "쿵": 200 → 70Hz 로 떨어지는 짧은 저역. 그 뒤에 5도로 어울리는 두 음이 맑게 남는다
		var thud := 0.85 * sin(TAU * (70.0 * t + 130.0 / 34.0 * (1.0 - exp(-34.0 * t)))) * exp(-t * 20.0)
		var tail := (0.26 * sin(TAU * 1568.0 * t) + 0.17 * sin(TAU * 2349.0 * t)) * exp(-t * 8.5)
		return tanh(body + ring + snap + thud + tail))


## PERFECT 의 겹: 기본 패리음과 같은 쇳소리의 높은 배음이 "쨍" 하고 크게 터져 길게 울린다 (새 가락은 없다)
func _parry_weight() -> AudioStreamWAV:
	return _build(0.80, func(t: float) -> float:
		var p := TAU * 765.0 * t
		var strike := (-0.50 * sin(p * 4.17) + 0.45 * sin(p * 6.02) + 0.25 * sin(p * 8.9)) * exp(-t * 30.0)
		var ring := (0.46 * sin(TAU * 1568.0 * t) + 0.40 * sin(TAU * 2349.0 * t)) * exp(-t * 5.5) \
			+ (0.42 * sin(TAU * 3136.0 * t) + 0.20 * sin(TAU * 4698.0 * t)) * exp(-t * 8.0)
		return tanh(strike + ring) * minf(1.0, (0.80 - t) * 40.0))


func _chip_notes(notes: Array[float], spacing: float, duration: float) -> AudioStreamWAV:
	return _build(duration, func(t: float) -> float:
		var index := mini(floori(t / spacing), notes.size() - 1)
		var age := t - index * spacing
		var last := index == notes.size() - 1
		var release := exp(-age * (19.0 if last else 8.0))
		var gate := minf(1.0, age * 850.0)
		if not last:
			gate *= minf(1.0, (spacing - age) * 720.0)
		return 0.78 * gate * release * _pulse(TAU * notes[index] * age))


func _chip_hit(duration: float, low_hz: float, snap_hz: float, decay: float, grit: float) -> AudioStreamWAV:
	return _build(duration, func(t: float) -> float:
		var body := TAU * low_hz * (0.62 * t + 0.015 * (1.0 - exp(-64.0 * t)))
		var snap := TAU * snap_hz * (0.46 * t + 0.008 * (1.0 - exp(-95.0 * t)))
		var thump := (sin(body) + 0.27 * sin(2.0 * body) + 0.20 * sin(3.0 * body)) * exp(-decay * t)
		var click := _pulse(snap) * exp(-t * 49.0)
		var noise := _chip_noise(t) * grit * exp(-t * 32.0)
		return tanh(1.12 * thump + 0.84 * click + noise))


## 잠긴 문에 튕김: 두꺼운 금속의 둔한 "쿵-캉" 뒤에 낮게 떠는 "잠김" 버즈 (맑은 배음이 없어 성공 타격음과 갈린다)
func _gate_block() -> AudioStreamWAV:
	return _build(0.34, func(t: float) -> float:
		var thud := (sin(TAU * 92.0 * t) + 0.4 * sin(TAU * 184.0 * t)) * exp(-t * 24.0)
		var age := maxf(0.0, t - 0.045)
		var clank := (_pulse(TAU * 236.0 * age) + 0.5 * sin(TAU * 389.0 * age)) * exp(-age * 30.0) * minf(1.0, age * 900.0)
		var snap := 0.4 * _chip_noise(t) * exp(-t * 90.0)
		var b := maxf(0.0, t - 0.11)
		var buzz := signf(sin(TAU * 112.0 * b)) * (0.6 + 0.4 * signf(sin(TAU * 17.0 * b))) * minf(1.0, b * 200.0) * clampf((0.34 - t) * 14.0, 0.0, 1.0)
		return tanh(1.2 * thud + 0.8 * clank + snap + 0.3 * buzz))


func _chip_sweep(duration: float, start_hz: float, end_hz: float, grit: float) -> AudioStreamWAV:
	return _build(duration, func(t: float) -> float:
		var x := t / duration
		var phase := TAU * t * lerpf(start_hz, end_hz, x * 0.5)
		var gate := minf(t * 320.0, 1.0) * pow(1.0 - x, 1.4)
		if end_hz > start_hz:
			gate = sin(PI * x)
		return gate * (0.60 * _pulse(phase) + grit * _chip_noise(t)))


## "우우웅~": 음높이(150 → 1000Hz)와 음량, 떨림(9 → 26Hz)이 함께 빨라지다가 끝에서 짧게 끊긴다.
## 위상은 주파수를 시간으로 적분해 구한다 (그래야 음높이가 식대로 오른다)
func _charge_up(duration: float) -> AudioStreamWAV:
	return _build(duration, func(t: float) -> float:
		var x := t / duration
		var phase := TAU * (150.0 * t + 850.0 * t * t * t / (3.0 * duration * duration))
		var wobble := 0.74 + 0.26 * sin(TAU * (9.0 * t + 8.5 * t * t / duration))
		var gate := minf(1.0, t * 40.0) * minf(1.0, (duration - t) * 80.0) * lerpf(0.34, 1.0, x)
		return 0.62 * gate * wobble * (_pulse(phase) + 0.36 * sin(phase * 0.5)))


## 보라 레이저 저격 전용 3박자 차지음: 주탄 저격과 같은 0.76초 상승 박자지만, 더 높고 날 선 보라빛 위상/불협 배음과 1·2박 맥동으로 즉시 구별된다
func _purple_charge_up(duration: float) -> AudioStreamWAV:
	return _build(duration, func(t: float) -> float:
		var x := t / duration
		var phase := TAU * (230.0 * t + 1250.0 * t * t * t / (3.0 * duration * duration))
		var sh := sin(phase * 1.414) * 0.42 + sin(phase * 2.01) * 0.24
		var b1 := exp(-t * 24.0) * 0.45
		var b2 := (exp(-maxf(0.0, t - duration * 0.5) * 22.0) * 0.55) if t >= duration * 0.5 else 0.0
		var beat_accent := 1.0 + b1 + b2
		var wobble := 0.78 + 0.22 * sin(TAU * (13.0 * t + 11.0 * t * t / duration))
		var gate := minf(1.0, t * 65.0) * minf(1.0, (duration - t) * 80.0) * lerpf(0.36, 1.0, x)
		return tanh(0.58 * gate * wobble * beat_accent * (_pulse(phase) + sh)))


## "삐빅!": 같은 높이의 짧은 음 둘. 살짝 어긋난 두 음이 맞부딪혀 거칠다.
## 보상음은 여러 음으로 올라가는 맑은 가락이라 같은 높이를 끊어 치는 것만으로 구별된다.
func _alarm() -> AudioStreamWAV:
	return _build(0.215, func(t: float) -> float:
		var second := t >= 0.105
		var age := t - 0.105 if second else t
		var length := 0.105 if second else 0.070
		var gate := minf(1.0, age * 900.0) * clampf((length - age) * 260.0, 0.0, 1.0)
		var tone := signf(sin(TAU * 1175.0 * t)) * 0.55 + 0.5 * _pulse(TAU * 1245.0 * t)
		return tanh(1.1 * gate * tone))


## "뿅!": 높은 음이 순식간에 미끄러져 내려오는 발사음. 첫 순간에 짧은 타격감
func _pew() -> AudioStreamWAV:
	return _build(0.2, func(t: float) -> float:
		var phase := TAU * (380.0 * t + 1700.0 / 28.0 * (1.0 - exp(-28.0 * t)))
		var tone := 0.82 * _pulse(phase) * exp(-t * 15.0)
		var thump := 0.38 * sin(TAU * 150.0 * t) * exp(-t * 30.0)
		var snap := 0.34 * _chip_noise(t) * exp(-t * 220.0)
		return tanh(tone + thump + snap))


## 거대 강철 보스 피격 굉음 (퍼펙트 드라이브 해방): 초저음 펀치 + 우그러지며 울리는 묵직한 강철 공명
func _boss_crush() -> AudioStreamWAV:
	return _build(0.56, func(t: float) -> float:
		var sub_p := TAU * (42.0 * t + 68.0 / 16.0 * (1.0 - exp(-16.0 * t)))
		var sub := (1.15 * sin(sub_p) + 0.42 * sin(sub_p * 2.0)) * exp(-t * 6.2)
		var groan_p := TAU * (118.0 * t - 26.0 * t * t)
		var groan := (0.48 * _pulse(groan_p) + 0.36 * sin(groan_p * 1.47) + 0.24 * sin(groan_p * 2.31)) * exp(-t * 5.2)
		var crunch := (0.62 * _chip_noise(t) + 0.32 * sin(TAU * 540.0 * t)) * exp(-t * 22.0)
		return tanh(sub + groan + crunch) * minf(1.0, (0.56 - t) * 28.0))


## 완전 동조 관통·절단 공명음 (동조 일격 해방): 날카로운 고전압 청록 절단 스윕 + 맑은 공명 배음
func _sync_cleave() -> AudioStreamWAV:
	return _build(0.48, func(t: float) -> float:
		var slash_p := TAU * (420.0 * t + 2150.0 / 26.0 * (1.0 - exp(-26.0 * t)))
		var slash := 0.92 * _pulse(slash_p) * exp(-t * 14.0)
		var ring := (0.42 * sin(TAU * 1760.0 * t) + 0.34 * sin(TAU * 2637.0 * t) + 0.22 * sin(TAU * 3520.0 * t)) * exp(-t * 7.5)
		var snap := (0.65 * sin(TAU * (85.0 * t + 95.0 / 38.0 * (1.0 - exp(-38.0 * t)))) + 0.42 * _chip_noise(t)) * exp(-t * 26.0)
		return tanh(slash + ring + snap) * minf(1.0, (0.48 - t) * 32.0))


func _build(dur: float, gen: Callable) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		buf[i] = gen.call(float(i) / RATE)
	return _wav(buf)


func _wav(buf: PackedFloat32Array) -> AudioStreamWAV:
	var n := buf.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var s := clampf(buf[i], -1.0, 1.0)
		s *= minf(1.0, float(i) / (RATE * 0.001)) * minf(1.0, float(n - i - 1) / (RATE * 0.01))    # 끝부분 클릭 방지 페이드
		data.encode_s16(i * 2, int(s * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
