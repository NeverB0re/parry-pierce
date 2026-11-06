extends Node
## 에셋 없이 효과음을 합성한다(AudioStreamWAV, 16bit mono). 체계: docs/SOUND.md
##   보상(쾌감) = 크고 선명하고 높은 소리 (맑은 금속음·차임·상승음)  — parry, perfect, hit_drive, hit_perfect, sync, crack, open, heal, charged
##   실패·막힘   = 둔탁하거나 튕겨 나는 소리 (낮은 퉁·텅, 울림 없음)   — deflect, hurt, graze
##   이동·회피   = 쉬익 하는 바람 소리 (걸러진 잡음이 쓸고 지나감)       — dash, dash_big
##   중립 타격   = 짧고 가벼운 타격 (보상보다 작게)                     — hit_light, hit_charge
##   적          = 낮거나 기계적인 소리 (플레이어 보상음과 겹치지 않게)  — bolt, beam, stomp, break, land
## 배경음악은 music.gd (따로)

const RATE := 22050

var streams := {}
var players: Array[AudioStreamPlayer] = []
var serial := 0
var last_played_ms := {}

const MIN_INTERVAL_MS := {"bolt": 80, "hit_light": 40}

const BACKGROUND := ["bolt", "land", "graze", "dash", "hit_light"]
const CRITICAL := ["parry", "perfect", "hit_drive", "hit_perfect", "intercept", "win", "defeat", "jump",
	"sniper_warn", "sniper_fire", "cannon_fire", "melee_warn", "beam"]


func _ready() -> void:
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		players.append(p)
	# ── 보상: 크고 선명하고 높게 ──
	streams["sync"] = _build(0.75, func(t: float) -> float:             # 완전 동조(청록): 빠르게 오르는 3화음 반짝임
		var s := 0.0
		for k in 3:
			var st := k * 0.045
			if t >= st:
				var f: float = [1568.0, 2093.0, 2637.0][k]
				s += sin(TAU * f * (t - st)) * exp(-(t - st) * 6.0) * 0.32
		return s + sin(TAU * 5274.0 * t) * exp(-t * 12.0) * 0.08)
	streams["crack"] = _build(0.55, func(t: float) -> float:            # 결계·장갑에 금: 유리가 갈라지는 밝은 파열 + 낮은 받침
		return randf_range(-1, 1) * exp(-t * 14.0) * 0.45 + sin(TAU * 3200.0 * t) * exp(-t * 10.0) * 0.28 \
			+ sin(TAU * 4700.0 * t) * exp(-t * 13.0) * 0.18 + sin(TAU * 160.0 * t) * exp(-t * 9.0) * 0.45)
	streams["open"] = _build(0.9, func(t: float) -> float:              # 열림·코어 노출: 위로 쓸어 올리는 밝은 상승음
		var ph := TAU * (300.0 * t + 700.0 * t * t)
		return (sin(ph) * 0.35 + sin(ph * 2.0) * 0.15) * sin(PI * clampf(t / 0.9, 0.0, 1.0)) + randf_range(-1, 1) * exp(-t * 30.0) * 0.3)
	streams["heal"] = _build(0.28, func(t: float) -> float:             # 긁힘 치료: 부드러운 높은 두 음
		return (sin(TAU * 1320.0 * t) + sin(TAU * 1760.0 * t) * 0.7) * exp(-t * 11.0) * 0.28)
	streams["charged"] = _build(0.22, func(t: float) -> float:          # 차지 완료: 올라가는 두 음 '띵-딩'
		var f := 880.0 if t < 0.06 else 1320.0
		return sin(TAU * f * t) * exp(-fmod(t, 0.06) * 10.0) * 0.32)
	# ── 실패·막힘: 둔탁하게 ──
	streams["hurt"] = _build(0.35, func(t: float) -> float:
		var ph := TAU * 420.0 * t * exp(-t * 3.0)
		return (fmod(ph, TAU) / PI - 1.0) * exp(-t * 7.0) * 0.4 + randf_range(-1, 1) * exp(-t * 30.0) * 0.3)
	streams["graze"] = _build(0.2, func(t: float) -> float:             # 잔탄 긁힘: 치익 (작은 실패)
		return randf_range(-1, 1) * exp(-t * 16.0) * 0.3 * (0.6 + 0.4 * sin(TAU * 90.0 * t)) + sin(TAU * 260.0 * t) * exp(-t * 25.0) * 0.2)
	# ── 이동·회피: 쉬익 ──
	streams["dash"] = _whoosh(0.22, 900.0, 3200.0, 0.55)
	streams["dash_big"] = _whoosh(0.34, 500.0, 4200.0, 0.75)
	# ── 적 ──
	streams["break"] = _build(0.5, func(t: float) -> float:
		return randf_range(-1, 1) * exp(-t * 9.0) * 0.6 + sin(TAU * (220.0 - 150.0 * t) * t) * exp(-t * 8.0) * 0.6)
	streams["stomp"] = _build(0.9, func(t: float) -> float:
		return sin(TAU * (50.0 - 15.0 * t) * t) * exp(-t * 4.0) + randf_range(-1, 1) * exp(-t * 12.0) * 0.35)
	streams["bolt"] = _build(0.25, func(t: float) -> float:
		return sin(TAU * 660.0 * t + 3.0 * sin(TAU * 30.0 * t)) * exp(-t * 10.0) * 0.3)
	streams["beam"] = _build(0.6, func(t: float) -> float:               # 패리 불가 발사: 낮게 웅웅거리는 전기음
		var saw := fmod(110.0 * t, 1.0) * 2.0 - 1.0
		return (saw * 0.35 + randf_range(-1, 1) * 0.15) * (0.7 + 0.3 * sin(TAU * 18.0 * t)) * minf(1.0, t * 30.0) * exp(-t * 3.5))
	streams["land"] = _build(0.3, func(t: float) -> float:
		return sin(TAU * 80.0 * t) * exp(-t * 10.0) * 0.6 + randf_range(-1, 1) * exp(-t * 30.0) * 0.3)
	streams["win"] = _build(2.5, func(t: float) -> float:
		return (sin(TAU * 220.0 * t) + sin(TAU * 277.2 * t) + sin(TAU * 329.6 * t) + sin(TAU * 440.0 * t)) * exp(-t * 1.2) * 0.18 \
			+ sin(TAU * (60.0 - 20.0 * t) * t) * exp(-t * 3.0) * 0.7)

	# 아케이드 리워크: 금속성 어택, 무게 중심, 잔향을 서로 독립적으로 만든다.
	streams["parry"] = _impact(0.29, 340.0, 1468.0, 0.36, 0.54, 12.0)
	streams["perfect"] = _impact(0.46, 97.0, 1860.0, 0.65, 0.53, 8.0)
	streams["hit_light"] = _impact(0.11, 278.0, 1275.0, 0.35, 0.28, 40.0)
	streams["hit_charge"] = _impact(0.24, 145.0, 960.0, 0.58, 0.43, 17.0)
	streams["hit_drive"] = _impact(0.32, 125.0, 1265.0, 0.64, 0.53, 12.0)
	streams["hit_perfect"] = _impact(0.57, 105.0, 1460.0, 0.85, 0.54, 6.5)
	streams["intercept"] = _impact(0.35, 168.0, 1720.0, 0.68, 0.60, 10.0)
	streams["deflect"] = _impact(0.16, 205.0, 384.0, 0.55, 0.20, 29.0)
	streams["sniper_fire"] = _impact(0.23, 173.0, 630.0, 0.66, 0.68, 23.0)
	streams["cannon_fire"] = _impact(0.61, 88.0, 350.0, 0.92, 0.62, 6.0)
	streams["carrier_fire"] = _impact(0.44, 80.0, 275.0, 0.73, 0.36, 9.0)
	streams["sniper_warn"] = _build(0.135, func(t: float) -> float:
		return sin(TAU * 1040.0 * t + sin(TAU * 410.0 * t)) * exp(-t * 18.0) * 0.43)
	streams["melee_warn"] = _build(0.17, func(t: float) -> float:
		return sin(TAU * 520.0 * t + sin(TAU * 340.0 * t)) * (0.75 + 0.25 * cos(TAU * 24.0 * t)) * exp(-t * 15.0) * 0.48)
	streams["drive_launch"] = _build(0.24, func(t: float) -> float:
		var p := TAU * (200.0 * t + 2000.0 * t * t)
		return sin(p + 1.5 * sin(1.5 * p)) * sin(PI * t / 0.24) * exp(-t * 4.0) * 0.42)
	streams["jump"] = _build(1.45, func(t: float) -> float:
		var p := TAU * (55.0 * t + 40.0 * t * t + 64.0 * t * t * t)
		var lift := sin(PI * pow(t / 1.45, 1.65))
		return (sin(p + sin(2.03 * p)) * 0.33 + sin(1.49 * p) * 0.12) * lift)
	streams["defeat"] = _build(0.66, func(t: float) -> float:
		var p := TAU * (80.0 * t + 54.0 * (1.0 - exp(-3.8 * t)))
		return (sin(p) + 0.4 * sin(1.51 * p)) * exp(-t * 5.5) * 0.54)


## 소리마다 크기 맞춤 (dB): 합성한 소리의 순간 최대 음량(K 가중, 400ms)을 재서 등급별 목표에 맞춘 값 (v0.121 측정).
##   큰 보상·사건(퍼펙트·파괴·개방·승리) -16 / 보통 보상(패리·드라이브 적중) -18 / 피격 -17 / 적의 큰 소리 -19 /
##   돌진 -19~-21 / 잔잔한 것(작은 탄·스침·가벼운 타격) -22  — 음악(-24 LUFS)보다 4~8dB 위에 오게
const TRIM := {
	"beam": -0.2, "bolt": -1.8, "break": -6.4, "charged": -3.6, "crack": -4.4, "dash": -4.3, "dash_big": -7.3,
	"deflect": -3.7, "graze": 0.5, "heal": -0.3, "hit_charge": -4.3, "hit_drive": -5.4, "hit_light": 0.3,
	"hit_perfect": -10.2, "hurt": -0.5, "land": -5.6, "open": -7.1, "parry": -3.3, "perfect": -6.6,
	"stomp": -9.1, "sync": -6.3, "win": -7.2,
	"intercept": -6.0, "sniper_warn": -7.0, "sniper_fire": -7.0,
	"cannon_fire": -8.0, "carrier_fire": -9.0, "melee_warn": -8.0,
	"drive_launch": -6.0, "jump": -7.0, "defeat": -6.0,
}
const CALL_K := 0.5                  # 부르는 쪽이 더한 강조(+db)는 반만 쓴다 (+6 이 겹쳐 튀지 않게). 일부러 줄인 것(-db)은 그대로


func play(name: String, db := 0.0, pitch_jitter := 0.06, variant := "") -> void:
	# 기존 호출의 난수 소비 순서를 유지한다. 새 큐는 play_cue로 고정 피치를 쓴다.
	var pitch := 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	_play(variant if variant != "" else name, db, pitch)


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
	voice.set_meta("transition", name in ["jump", "win", "defeat"])
	voice.stream = streams[name]
	voice.volume_db = float(TRIM[name]) + (db * CALL_K if db > 0.0 else db)
	voice.pitch_scale = pitch
	voice.play()


func fade_combat() -> void:
	for p in players:
		if p.playing and not p.get_meta("transition"):
			var fade = p.get_meta("fade", false)
			if fade is Tween and fade.is_running():
				continue
			fade = p.create_tween()
			fade.tween_property(p, "volume_db", -55.0, 0.09)
			fade.tween_callback(p.stop)
			p.set_meta("fade", fade)


func _impact(dur: float, body_hz: float, metal_hz: float, body: float, snap: float, decay: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7523
	var noise_state := [0.0]
	return _build(dur, func(t: float) -> float:
		var p := TAU * body_hz * (0.57 * t + 0.006 * (1.0 - exp(-72.0 * t)))
		var m := TAU * metal_hz * t
		var n := rng.randf_range(-1.0, 1.0)
		noise_state[0] = lerpf(noise_state[0], n, 0.16)
		var grit: float = (n - noise_state[0]) * exp(-t * 115.0)
		var ring := (sin(m) * 0.48 + sin(1.47 * m) * 0.24 + sin(2.37 * m) * 0.10)
		return body * (sin(p) + 0.21 * sin(2.07 * p)) * exp(-t * decay) \
			+ snap * (ring * exp(-t * decay * 1.3) + 0.78 * grit))


func _build(dur: float, gen: Callable) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		buf[i] = gen.call(float(i) / RATE)
	return _wav(buf)


## 쉬익: 잡음을 한 극 저역 통과 필터로 거르며 차단 주파수를 f0 → f1 로 올려 쓸고 지나가는 바람 소리
func _whoosh(dur: float, f0: float, f1: float, gain: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / n
		var fc := lerpf(f0, f1, t * t)
		var a := 1.0 - exp(-TAU * fc / RATE)
		lp += (randf_range(-1, 1) - lp) * a
		lp2 += (lp - lp2) * a
		buf[i] = lp2 * sin(PI * t) * gain * 1.8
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
