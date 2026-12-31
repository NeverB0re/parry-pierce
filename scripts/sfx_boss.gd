extends RefCounted
## 보스별 전용 소리: 같은 사건(휘두름·광선·파동·찍기)도 보스의 재질과 동력에 따라 다르게 들린다.
## 이름은 <스테이지 id>_<사건>. 없는 짝은 sfx.gd 의 공통 소리가 난다. 음량은 sfx.gd 의 TRIM 에 둔다.
## 발사음은 첫 10ms 안에 가장 커진다 (느리게 차오르면 발사 순간이 흐려진다).


static func _pulse(phase: float) -> float:
	return sin(phase) + 0.33 * sin(phase * 3.0)


static func _noise(t: float, hz: float) -> float:
	return float(hash(floori(t * hz)) % 2048) / 1024.0 - 1.0


## 주파수가 a 에서 b 로 지수 감쇠(속도 k)하며 옮겨 갈 때의 위상
static func _glide(t: float, a: float, b: float, k: float) -> float:
	return TAU * (b * t + (a - b) / k * (1.0 - exp(-k * t)))


## 이름 → [길이(초), 파형 함수]
static func voices() -> Dictionary:
	return {
		# 관측자: 빛의 대검 — 바람을 가르고 맑은 금속이 길게 운다. 파동은 종소리
		"observer_swing": [0.42, func(t: float) -> float:
			var cut := _noise(t, 5200.0) * minf(1.0, t * 180.0) * exp(-t * 15.0)
			var blade := (sin(_glide(t, 1650.0, 830.0, 11.0)) + 0.6 * sin(_glide(t, 2570.0, 1290.0, 11.0))) * exp(-t * 9.0)
			return tanh(0.85 * cut + 0.62 * blade + 0.7 * sin(TAU * 105.0 * t) * exp(-t * 20.0))],
		"observer_ring": [0.50, func(t: float) -> float:
			var bell := sin(TAU * 392.0 * t) + 0.55 * sin(TAU * 1082.0 * t) * exp(-t * 7.0) + 0.3 * sin(TAU * 2117.0 * t) * exp(-t * 16.0)
			return tanh(0.95 * bell * exp(-t * 7.5) * minf(1.0, t * 700.0))],

		# 탄막 요새: 무거운 철과 유압. 주포는 발사까지 쇳덩이가 달아오르며 낮게 운다
		"fortress_charge": [2.4, func(t: float) -> float:
			var x := minf(1.0, t / 1.8)
			var phase := TAU * (46.0 * t + 16.0 * t * t)
			var gear := 0.55 + 0.45 * signf(sin(TAU * (6.0 * t + 3.0 * t * t)))
			return tanh(minf(1.0, t * 12.0) * lerpf(0.35, 1.0, x) * (_pulse(phase) + 0.5 * sin(phase * 2.02) + 0.34 * gear * _noise(t, 1800.0)))],
		"fortress_press": [0.62, func(t: float) -> float:
			var slam := (sin(_glide(t, 150.0, 52.0, 18.0)) + 0.3 * sin(TAU * 118.0 * t)) * exp(-t * 7.0)
			var plate := (_pulse(TAU * 311.0 * t) + 0.7 * sin(TAU * 497.0 * t) + 0.4 * sin(TAU * 823.0 * t)) * exp(-t * 13.0)
			return tanh(1.2 * slam + 0.62 * plate + 0.7 * _noise(t, 6400.0) * exp(-t * 60.0))],

		# 크라켄: 촉수는 젖은 채찍(당겼다가 짧게 터진다), 외눈 광선은 목울림
		"kraken_swing": [0.40, func(t: float) -> float:
			var whip := sin(TAU * (210.0 * t + 2600.0 * t * t)) * clampf((0.115 - t) * 40.0, 0.0, 1.0) * minf(1.0, t * 60.0)
			var age := maxf(0.0, t - 0.11)
			var on := 1.0 if t >= 0.11 else 0.0
			var snap := on * _noise(t, 9000.0) * exp(-age * 55.0)
			var wet := on * sin(_glide(age, 420.0, 95.0, 24.0)) * exp(-age * 13.0)
			return tanh(0.7 * whip + 1.1 * snap + 1.05 * wet)],
		"kraken_beam": [0.62, func(t: float) -> float:
			var throat := _pulse(_glide(t, 235.0, 98.0, 6.0) + 2.4 * sin(TAU * 23.0 * t))
			var growl := 0.62 + 0.38 * sin(TAU * 31.0 * t)
			return tanh(1.25 * throat * growl * exp(-t * 4.2) + 0.55 * _noise(t, 3000.0) * exp(-t * 26.0))],

		# 결계 위성: 궤도 에너지 광선 — 맑고 단단한 플라즈마 방출 (금속성 링모드 제거). 결계가 닫히면 거꾸로 잠긴다
		"satellite_beam": [0.48, func(t: float) -> float:
			var zap := sin(_glide(t, 980.0, 155.0, 16.0)) * exp(-t * 7.5)
			var core := (sin(TAU * 155.0 * t) + 0.42 * sin(TAU * 310.0 * t)) * exp(-t * 5.2)
			var hiss := _noise(t, 8200.0) * exp(-t * 15.0)
			return tanh(1.05 * zap + 0.85 * core + 0.52 * hiss)],
		"satellite_ring": [0.60, func(t: float) -> float:
			var seal := _pulse(TAU * (330.0 * t + 210.0 * t * t)) * (0.65 + 0.35 * sin(TAU * 44.0 * t))
			var lock_age := maxf(0.0, t - 0.40)
			var bolt := (1.0 if t >= 0.40 else 0.0) * (sin(TAU * 196.0 * lock_age) + 0.6 * sin(TAU * 1175.0 * lock_age)) * exp(-lock_age * 20.0)
			return tanh(0.9 * seal * clampf((0.40 - t) * 30.0, 0.0, 1.0) * minf(1.0, t * 300.0) + 1.3 * bolt)],

		# 모함: 넓고 낮은 함포와, 스쳐 지나가는 편대기 엔진
		"carrier_charge": [2.4, func(t: float) -> float:
			var x := minf(1.0, t / 1.8)
			var phase := TAU * (58.0 * t + 22.0 * t * t)
			return tanh(minf(1.0, t * 12.0) * lerpf(0.3, 1.0, x) * (sin(phase) + 0.7 * sin(phase * 1.503) + 0.4 * sin(phase * 3.01) * (0.6 + 0.4 * sin(TAU * 7.0 * t))))],
		"carrier_beam": [0.78, func(t: float) -> float:
			var bore := sin(_glide(t, 260.0, 62.0, 13.0)) * exp(-t * 4.0)
			var wide := _pulse(TAU * 124.0 * t) * sin(TAU * 1.5 * t + 1.2) * exp(-t * 4.6)
			return tanh(1.35 * bore + 0.7 * wide + 0.62 * _noise(t, 4200.0) * exp(-t * 11.0))],
		"carrier_swing": [0.46, func(t: float) -> float:
			var jet := _pulse(_glide(t, 760.0, 230.0, 7.0)) * 0.6 + 0.75 * _noise(t, 7600.0)
			return tanh(1.15 * jet * minf(1.0, t * 90.0) * exp(-t * 7.5))],
		"carrier_ring": [0.42, func(t: float) -> float:
			var step := 1.0 if fmod(t, 0.084) < 0.055 else 0.25
			return tanh(1.1 * _pulse(_glide(t, 610.0, 175.0, 8.0)) * step * exp(-t * 6.5))],

		# 반응로: 즉시 터지는 방출, 증기를 뿜는 격벽, 쇳덩이가 맞물리는 압착
		"reactor_beam": [0.52, func(t: float) -> float:
			var burst := _noise(t, 8800.0) * exp(-t * 9.0)
			var core := _pulse(_glide(t, 1250.0, 146.0, 36.0)) * exp(-t * 6.5)
			return tanh(0.95 * burst + 1.15 * core)],
		"reactor_swing": [0.48, func(t: float) -> float:
			var steam := _noise(t, 11000.0) * minf(1.0, t * 120.0) * exp(-t * 6.0)
			return tanh(0.95 * steam + 0.85 * _pulse(TAU * (74.0 * t + 90.0 * t * t)) * exp(-t * 5.0) * minf(1.0, t * 200.0))],
		"reactor_press": [0.66, func(t: float) -> float:
			var age := maxf(0.0, t - 0.075)
			var first := (_pulse(TAU * 174.0 * t) + 0.5 * sin(TAU * 613.0 * t)) * exp(-t * 26.0)
			var second := (1.0 if t >= 0.075 else 0.0) * (sin(_glide(age, 132.0, 47.0, 14.0)) * 1.3 + 0.55 * sin(TAU * 427.0 * age) * exp(-age * 9.0)) * exp(-age * 7.0)
			return tanh(first + second + 0.5 * _noise(t, 5200.0) * exp(-t * 45.0))],

		# 강철 새: 칼날처럼 얇고 높은 광선, 발톱 두 벌이 쇳소리로 맞물리는 덮침
		"bird_beam": [0.7, func(t: float) -> float:
			var edge := _pulse(_glide(t, 1760.0, 330.0, 9.0)) * exp(-t * 4.6)
			var hum := sin(TAU * 98.0 * t + 1.6 * sin(TAU * 49.0 * t)) * exp(-t * 3.6)
			return tanh(0.85 * edge + 0.95 * hum + 0.55 * _noise(t, 9800.0) * exp(-t * 16.0))],
		"bird_press": [0.6, func(t: float) -> float:
			var late := maxf(0.0, t - 0.06)
			var dive := sin(_glide(t, 210.0, 44.0, 11.0)) * exp(-t * 6.0)
			var claw := (sin(TAU * 1480.0 * t) + 0.7 * sin(TAU * 2210.0 * t)) * exp(-t * 20.0)
			claw += (1.0 if t >= 0.06 else 0.0) * (sin(TAU * 1130.0 * late) + 0.6 * sin(TAU * 1870.0 * late)) * exp(-late * 15.0)
			return tanh(1.35 * dive + 0.5 * claw + 0.6 * _noise(t, 6400.0) * exp(-t * 24.0))],
	}
