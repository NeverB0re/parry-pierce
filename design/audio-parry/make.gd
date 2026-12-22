extends SceneTree
## 패리 소리 후보 비교용 wav 를 만든다: 일반 패리 두 번 → PERFECT 두 번 (게임 안 음량 그대로).
## godot --headless --path . -s design/audio-parry/make.gd
const Sfx := preload("res://scripts/sfx.gd")
const OUT := "res://design/audio-parry/"

var s := Sfx.new()


func _init() -> void:
	_save("0_원래", _old(), s._chip_hit(0.23, 140.0, 430.0, 14.0, 0.20), -9.5, 0.0)
	_save("1_추천_맑은울림", s._parry_clang(), _rising_weight(), -9.5, 0.0)
	_save("2_묵직한대검", _heavy(), _heavy_weight(), -9.5, 0.0)
	_save("3_맑은울림_퍼펙트쨍하게", s._parry_clang(), s._parry_weight(), Sfx.TRIM["parry_weight"], 2.0)    # 지금 게임 소리
	s.free()
	quit()


## v0.206 까지 쓰던 소리
func _old() -> AudioStreamWAV:
	return s._build(0.15, func(t: float) -> float:
		var p := TAU * 765.0 * t
		var body: float = (0.93 * s._pulse(p) + 0.55 * sin(p * 1.58)) * exp(-t * 43.0)
		var ring := 0.49 * sin(p * 2.53) * exp(-t * 23.0) + 0.37 * sin(p * 4.17) * exp(-t * 40.0)
		var snap: float = (0.56 * s._chip_noise(t) + 0.35 * sin(p * 6.02)) * exp(-t * 240.0)
		return tanh(body + ring + snap))


## 후보 1 의 PERFECT 겹: 깊은 "쿵" 위로 네 음이 올라간다 (사용자 평가로 3 으로 교체)
func _rising_weight() -> AudioStreamWAV:
	return s._build(0.55, func(t: float) -> float:
		var boom := 1.1 * sin(TAU * (48.0 * t + 105.0 / 24.0 * (1.0 - exp(-24.0 * t)))) * exp(-t * 11.0)
		var sparkle := 0.0
		for i in 4:
			var age := t - 0.04 - 0.036 * i
			if age > 0.0:
				sparkle += 0.42 * sin(TAU * [1568.0, 1976.0, 2349.0, 3136.0][i] * age) * exp(-age * (18.0 if i < 3 else 8.0)) * minf(1.0, age * 500.0)
		return tanh(boom + sparkle))


## 후보 2: 더 낮은 쇳소리와 깊은 쿵, 맥놀이가 있는 어두운 울림
func _heavy() -> AudioStreamWAV:
	return s._build(0.36, func(t: float) -> float:
		var p := TAU * 540.0 * t
		var clang: float = (0.80 * s._pulse(p) + 0.55 * sin(p * 1.58) + 0.45 * sin(p * 2.53)) * exp(-t * 34.0)
		var snap: float = 0.62 * s._chip_noise(t) * exp(-t * 190.0)
		var thud := 1.05 * sin(TAU * (58.0 * t + 110.0 / 30.0 * (1.0 - exp(-30.0 * t)))) * exp(-t * 15.0)
		var ring := (0.20 * sin(TAU * 1047.0 * t) + 0.20 * sin(TAU * 1061.0 * t) + 0.10 * sin(TAU * 1661.0 * t)) * exp(-t * 9.0)
		return tanh(clang + snap + thud + ring))


func _heavy_weight() -> AudioStreamWAV:
	return s._build(0.5, func(t: float) -> float:
		var boom := 1.2 * sin(TAU * (44.0 * t + 100.0 / 22.0 * (1.0 - exp(-22.0 * t)))) * exp(-t * 9.0)
		var ring := 0.0
		for i in 2:
			var age := t - 0.045 * (i + 1)
			if age > 0.0:
				ring += 0.32 * sin(TAU * [1047.0, 1568.0][i] * age) * exp(-age * 9.0) * minf(1.0, age * 500.0)
		return tanh(boom + ring))


func _save(name: String, parry: AudioStreamWAV, weight: AudioStreamWAV, trim: float, perfect_db: float) -> void:
	var buf := PackedFloat32Array()
	buf.resize(int(Sfx.RATE * 3.4))
	for i in 4:
		var at := [0.1, 0.8, 1.6, 2.5][i] as float
		_mix(buf, parry, at, Sfx.TRIM["parry"] + (2.0 if i < 2 else perfect_db))
		if i >= 2:
			_mix(buf, weight, at, trim + 4.0)
	var peak := 0.0
	for v in buf:
		peak = maxf(peak, absf(v))
	var w: AudioStreamWAV = s._wav(buf)
	print(name, " peak ", snappedf(peak, 0.01), " err ", w.save_to_wav(OUT + name + ".wav"))


func _mix(buf: PackedFloat32Array, w: AudioStreamWAV, at: float, db: float) -> void:
	var k := db_to_linear(db) * 0.55
	for i in w.data.size() / 2:
		buf[int(at * Sfx.RATE) + i] += w.data.decode_s16(i * 2) / 32768.0 * k
