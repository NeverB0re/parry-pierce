extends RefCounted
## 음량 설정: 전체 · 음악 · 효과음 (0~1). 버스 Music·SFX (default_bus_layout.tres) 는 Master 로 보낸다. user://settings.cfg 의 [audio] 에 저장된다.
## 슬라이더 값은 귀에 들리는 크기에 맞춰 제곱해서 쓴다 (0.5 = -12dB ≈ 체감 절반).
## 신규 기본 전체 음량은 90%다. 저장된 사용자 설정을 우선하고 PC Master 끝에 리미터를 둔다.

const Loc := preload("res://scripts/loc.gd")
const Ui := preload("res://scripts/pixel_ui.gd")
const P := preload("res://scripts/dot_palette.gd")
const PATH := "user://settings.cfg"
const BUSES := ["Master", "Music", "SFX"]
const NAMES := {"Master": "전체 음량", "Music": "음악", "SFX": "효과음"}
const DEFAULT := {"Master": 0.9, "Music": 1.0, "SFX": 1.0}

static var vol := DEFAULT.duplicate()
static var persist := true           # 헤드리스(테스트)에서는 읽고 쓰지 않는다


## 시작할 때 한 번: 저장된 음량을 적용한다. 버스 Music·SFX 는 default_bus_layout.tres 에 있다
## (실행 중에 add_bus 로 만들면 웹판(샘플 재생 방식)에서 그 버스로 가는 소리가 전부 무음이 된다, v0.120)
static func init() -> void:
	var has_limiter := false
	for k in AudioServer.get_bus_effect_count(0):
		has_limiter = has_limiter or AudioServer.get_bus_effect(0, k) is AudioEffectHardLimiter
	if not has_limiter and not OS.has_feature("web"):     # 웹 샘플 재생은 버스 효과를 쓰지 않는다
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, lim)
	persist = DisplayServer.get_name() != "headless"
	if persist:
		var cf := ConfigFile.new()
		if cf.load(PATH) == OK:
			for b in BUSES:
				vol[b] = clampf(float(cf.get_value("audio", b, DEFAULT[b])), 0.0, 1.0)
	for b in BUSES:
		_apply(b)


static func set_volume(b: String, v: float) -> void:
	vol[b] = clampf(v, 0.0, 1.0)
	_apply(b)


static func save() -> void:
	if not persist:
		return
	var cf := ConfigFile.new()
	cf.load(PATH)                                  # 언어 등 다른 설정은 그대로 둔다
	for b in BUSES:
		cf.set_value("audio", b, vol[b])
	cf.save(PATH)


static func _apply(b: String) -> void:
	var i := AudioServer.get_bus_index(b)
	if i < 0:
		return
	var v: float = vol[b]
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001)))


## 옵션 판 (메인 메뉴·일시정지 공용): 기준 화면 stage 가운데의 철 명판에 음량 세 줄과 뒤로. 값이 바뀔 때마다 저장한다 (키보드로 바꾸고 Esc 로 나가도 남는다)
static func build_panel(stage: Control, back: Callable) -> void:
	var sliders: Array[HSlider] = []
	var plate := Ui.Canvas.new(func(c: Control) -> void:
		var w := 318.0
		Ui.plate(c, 0, 0, w, 184)
		Ui.head(c, Loc.t("옵션"), 20, 12)
		Ui.write(c, Loc.t("소리"), w - 24, 22, P.IRON[7], false, 1.0)
		Ui.box(c, 16, 44, w - 32, 1, P.IRON[0])
		Ui.box(c, 16, 45, w - 32, 1, P.IRON[4])
		for i in sliders.size():
			var y := 60.0 + i * 28.0
			var on := sliders[i].has_focus()
			if on:
				Ui.box(c, 12, y - 7, w - 24, 26, P.IRON[0])
				Ui.box(c, 13, y - 6, w - 26, 24, P.IRON[1])
				Ui.box(c, 13, y - 6, 3, 24, P.CYAN[3])
			Ui.write(c, Loc.t(NAMES[BUSES[i]]), 24, y, P.BONE[5 if on else 4], on)
			Ui.write(c, "%d%%" % roundi(sliders[i].value * 100.0), w - 24, y, P.CYAN[4] if on else P.IRON[7], on, 1.0))
	stage.add_child(plate)
	Ui.place(plate, 161, 89, 318, 184)
	for i in BUSES.size():
		var bus: String = BUSES[i]
		var s := Ui.DotSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.value = vol[bus]
		s.value_changed.connect(func(v: float) -> void:
			set_volume(bus, v)
			save()
			plate.queue_redraw())
		s.focus_entered.connect(plate.queue_redraw)
		s.focus_exited.connect(plate.queue_redraw)
		plate.add_child(s)
		Ui.place(s, 120, 53 + i * 28, 109, 26)
		sliders.append(s)
	var b := Ui.DotButton.new(Loc.t("뒤로"))
	b.pressed.connect(func() -> void:
		save()
		back.call())
	plate.add_child(b)
	Ui.place(b, floorf(159.0 - b.need() * 0.5), 150, b.need(), 23)
	sliders[0].grab_focus()
