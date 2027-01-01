extends Node2D
## 프로토타입 메인: 루프, 입력, 패리/피격 판정, 카메라, 피드백(히트스톱/흔들림/플래시/사운드).
## 메타 구조: 스테이지(콜로서스 하나) 클리어 → 그 동력 코어 획득 → 월드 맵(스테이지 선택·코어 장착) → FTL 도약. 진행은 profile 에 저장된다.

const Loc := preload("res://scripts/loc.gd")
const Player := preload("res://scripts/player.gd")
const Ev := preload("res://scripts/ev.gd")
const Fx := preload("res://scripts/fx.gd")
const Pal := preload("res://scripts/dot_palette.gd")
const DotLayer := preload("res://scripts/dot_layer.gd")
const WarpRing := preload("res://scripts/warp_ring.gd")
const DrawView := preload("res://scripts/draw_view.gd")
const Ground := preload("res://scripts/ground.gd")
const Background := preload("res://scripts/background.gd")
const Hud := preload("res://scripts/hud.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Music := preload("res://scripts/music.gd")
const DangerCue := preload("res://scripts/danger_cue.gd")
const UiSound := preload("res://scripts/ui_sound.gd")
const AudioSettings := preload("res://scripts/audio_settings.gd")
const PauseMenu := preload("res://scripts/pause_menu.gd")
const TitleMenu := preload("res://scripts/title_menu.gd")
const Tutorial := preload("res://scripts/tutorial.gd")
const Telemetry := preload("res://scripts/telemetry.gd")
const Debug := preload("res://scripts/debug.gd")
const Quality := preload("res://scripts/quality.gd")
const Profile := preload("res://scripts/profile.gd")
const Stages := preload("res://scripts/stages.gd")
const Upgrades := preload("res://scripts/upgrades.gd")
const WorldMap := preload("res://scripts/world_map.gd")
const Ftl := preload("res://scripts/ftl.gd")
const UiStyle := preload("res://scripts/ui_style.gd")
const Score := preload("res://scripts/score.gd")

const SPAWN := Vector2(650, -52)   # 시작 발판 위 (Player.PLAT_CENTER - 반지름)
const CAM_ZOOM := 0.54             # 기본 줌아웃 (넓게 보여서 탄막 사이 빈틈이 보이게). v0.103: 0.6 → 0.54 (기체도 함께 작아진다 — 보스가 압도적으로 보이게)
const CAM_HALF := 1400.0           # 카메라가 보여 주는 좌우 끝. 벽(±1150) 바깥으로 조금 더 보인다
const AIM_ZOOM := 0.85             # 방향 지정 중엔 물러나 표적을 넓게 본다
const CHARGE_ZOOM := 0.85            # 차징 중에만 물러난다
const AIM_SLOW := 0.08             # 방향 지정 중 월드 시간 배율
const TUT_SLOW := 0.15             # 멈췄다 돌아온 직후(튜토리얼 장·ESC 메뉴) 월드 시간 배율 — 유예 동안 1 로 돌아온다
const RESUME_GRACE := 1.0          # 기본 유예 (실시간 초)
const TUT_GRACE := 2.5             # 관측자의 패리 불가·요격 장 뒤 유예
const RING_TUT_GAP := 450.0        # 패리 불가 장: 고리가 화면에 들어와 플레이어와 이만큼까지 다가오면
const DASH_SLOW := 0.5             # 패리 돌진 중 월드 시간 배율 (적중·종료 즉시 원래 속도). 플레이어는 항상 실시간
const RESPAWN_DELAY := 1.3         # 용암에 빠진 뒤 재출격까지
const RESPAWN_INVULN := 1.5
const PLAT_SINK_TIME := 1.0        # 발사 후 발판이 가라앉는 시간
const PLAT_RISE_TIME := 0.6
const SYNC_CLEAR_R := 280.0          # 동조 코어: 퍼펙트 회피 때 이 반경의 적 탄을 지운다
const HEAT_MAX := 3                # 잔탄에 이만큼 맞으면 실드 셀 1개가 깨진다 (과열 게이지)
const DRIVE_CLEAR_R := 80.0         # 리버스 드라이브가 지형 탄을 지우는 반지름 (지형 탄을 쓰는 보스만)
const HEAT_COOL := 4.0             # 이 시간 동안 잔탄에 안 맞으면 게이지가 한 칸 식는다
const GRAZE_INVULN := 0.35         # 잔탄에 맞은 직후 무적
const GRAZE_BREAK_INVULN := 0.8    # 게이지가 차서 셀이 깨진 직후 무적

enum State { PLAY, WON, DEAD, RESPAWN }

var player
var boss
var boss_front: Node2D            # 보스 위의 공격 예고 층 (도트 판 안). 보스를 바꿔도 그대로 쓴다
var score_line: Node2D            # 점수와 콤보: 화면에 붙어 있지만 탄보다 아래
var fx
var hud
var save_notice: Label
var sfx
var music                            # 배경음악 (music.gd)
var danger_keys := {}                # 지금 예고 중인 위험 공격 (danger_cue.gd)
var charge_cue := []                 # 울리는 중인 보스 차지음 [큐, 공격 id]
var bg
var lava_front                       # 앞쪽 바닥 (용암 표면 / 대기권 경계)
var cam: Camera2D
var aim_test = null                   # 테스트용 조준 오프셋 (Vector2). 헤드리스에선 마우스가 늘 (0,0)이라 대신 쓴다
var menu
var title                             # 메인 화면 (시작 / 이어하기 / 조작법 / 언어)
var tutorial                          # 튜토리얼 팝업
var tele                              # 플레이 기록 (user://telemetry, 텔레메트리 빌드는 실행 파일 옆 md 도)
var tele_kd := ""                      # 기록용: 직전 프레임의 보스 패턴 (새로 시작할 때마다 센다)
var debug                             # 개발용 디버그 (F1~F8)
var profile                           # 진행 저장 (user://profile.cfg)
var world                             # 월드 맵 (항로도: 스테이지 선택·코어)
var ftl                               # FTL 도약 연출
var stage_idx := 0                    # 지금 싸우는 스테이지 (Stages.LIST)

var state := State.PLAY
var hitstop := 0.0
var pending_release := {}            # 히트스톱 해제 순간 한꺼번에 터뜨릴 해방 타격 {tier, at, dir, sync}
var zoom_punch := 0.0                # PERFECT 리버스 드라이브 적중: 화면이 살짝 줌인했다 돌아온다
var drive_from := Vector2.ZERO      # PERFECT 리버스 드라이브 출발점 (잔상 궤적)
const CHARGED_SLOW := 0.12        # 차지 완료 순간 짧은 슬로우
var slowmo := 0.0
var tut_scale := 1.0                 # 튜토리얼 장을 닫은 직후의 월드 시간 배율 (_observer_tutor)
var tut_grace := 0.0
var tut_grace_len := 1.0
var pending_grace := 0.0             # 지금 띄운 장을 닫았을 때 줄 유예
var last_phys_ms := 0                # 마지막 물리 프레임 시각 (멈췄다 돌아왔는지 알아낸다)
var tut_live := {}                   # 이번 판에 띄운 장면 튜토리얼
var observer_woken := false          # 1스테이지 관측자를 한 번 이상 깨웠으면 리트라이 시 두세 대만에 기상
var shake := 0.0                     # 흔들림 세기: 실시간으로 줄고, 화면은 세기의 제곱만큼 흔들린다 (작은 일은 잔잔하게)
var shake_t := 0.0
# 타격감 (docs/RULES.md): 멈춤 · 화면 밀림 · 흔들림 · 확대 · 느린 동작 · 보스 반동 · 파편 [개수, 큰 조각 크기 단계]
enum Hit {LIGHT, MEDIUM, HEAVY, MAX}
const IMPACT := [
	{"stop": 0.05, "kick": 8.0, "shake": 5.0, "zoom": 0.0, "slow": 0.0, "knock": 8.0, "debris": [4, 1]},
	{"stop": 0.08, "kick": 24.0, "shake": 13.0, "zoom": 0.0, "slow": 0.0, "knock": 22.0, "debris": [8, 1]},
	{"stop": 0.12, "kick": 44.0, "shake": 21.0, "zoom": 0.65, "slow": 0.0, "knock": 48.0, "debris": [14, 2]},
	{"stop": 0.15, "kick": 76.0, "shake": 31.0, "zoom": 1.25, "slow": 0.2, "knock": 92.0, "debris": [26, 2]},
]
# 타격 효과의 색: 탄 색(금·주황·보라)은 쓰지 않는다. 동조가 실린 일격만 청록 (docs/RULES.md)
const HOT := Pal.BONE[5]
const ICE := Pal.CYAN[4]
const KICK_W := 26.0                  # 화면 밀림 용수철의 빠르기 (약 0.05초에 끝까지 밀리고 0.3초 안에 돌아온다)
const KICK_DAMP := 0.5
const KICK_V := 47.6                  # 밀리는 거리 1 만큼 가려면 필요한 처음 속도 (위 두 값에서 나온다)
# 콤보: 피해가 들어간 공격·패리·요격을 이어 간 횟수. 표시만 하고 피해량은 바꾸지 않는다 (docs/RULES.md)
const COMBO_TIME := 5.0               # 이 시간(월드 시간) 동안 성공이 없으면 끊긴다. 맞아도 끊긴다
var combo := 0
var combo_t := 0.0
var combo_best := 0
var hits_taken := 0                   # 이번 판 실제 실드 피격 횟수 (무피격·생존 등급 산정용)
var score := 0                        # 전투 점수 (score.gd). 처리하면 보너스를 더해 score_total 이 된다
var score_total := 0
var guard_n := 0                      # 공격을 맞히지 않고 이어서 받은 방어 점수의 횟수
const FX_SLOW := 0.5                  # 세상이 느려져도 불꽃·파편은 이보다 느려지지 않는다 (조준 중에 얼어붙어 화면을 가리지 않게)
var kick := Vector2.ZERO              # 지금 화면이 밀린 거리 (그림이 밀리는 쪽)
var kick_v := Vector2.ZERO
var run_time := 0.0
var deal_time := 0.0                       # 그중 코어에 피해를 넣을 수 있던 시간 (플레이 기록: 체력 조정용)
var lives := 0                     # 남은 실드 셀 (최대는 player.stats.shield_cells)
var dead_t := 0.0
var respawn_t := 0.0
var plat_on := true                # 발판 위에 설 수 있는가
var plat_sink := 0.0               # 0 = 떠 있음, 1 = 가라앉음
var plat_dir := 0.0                # +1 가라앉는 중, -1 떠오르는 중
var lava                           # 바닥(용암·발판) 노드
var spawn := SPAWN
var spawn_on_platform := true
var win_t := 0.0                   # 승리 후 흐른 시간 (바로 클릭해 정비로 넘어가는 실수 방지)
var residue := 0                   # 잔류 에너지: 퍼펙트 패리·보라 공격 퍼펙트 회피 연속 성공 수. 다 차면 실드 셀 1개 회복, 맞으면 사라진다
const RESIDUE_MAX := 5
var heat := 0                      # 과열 게이지 (잔탄 피격 횟수)
# 호위기 코어 (모함 보상): 평소에도 곁을 돌며 전투 중 지원 사격. PERFECT 패리 뒤 WINGMAN_TIME 동안 강화 사격(주탄급 피해)
const WINGMAN_TIME := 3.0
const WINGMAN_BASE_EVERY := 1.15
const WINGMAN_BOOST_EVERY := 0.48
const WINGMAN_ENGAGE_TIME := 5.0
const WINGMAN_ORBIT := 46.0
const THERMAL_BONUS_DMG := 8         # 축열 코어: 풀피 + 잔류 에너지 만충 시 열파 폭발 추가 피해
const THERMAL_CLEAR_R := 220.0       # 축열 코어: 주변 잔탄 소각 반경
const GALE_PUSH_R := 220.0           # 질풍 코어: 바람 파동 잔탄 밀어내기 반경
var wingman_t := 0.0
var wingman_cd := 0.0
var wingman_a := 0.0
var wingman_engage_t := 0.0
var last_strike_t := -99.0         # 마지막으로 적을 때린 시각 (텔레메트리: 때린 직후 피격)
var reflect_carry := 0.0           # 반사탄의 소수점 피해 (잔탄 0.5) 를 모아 둔다
var heat_t := 0.0                  # 다음에 한 칸 식을 때까지
var aftershocks: Array[Dictionary] = []  # 강습 코어: 2단 충격파 예약 목록


func _ready() -> void:
	randomize()
	Loc.init()                                    # 저장된 언어 (없으면 OS 언어)
	AudioSettings.init()                          # 음량 버스 (Music·SFX) + 저장된 음량 (처음엔 전체 절반)
	get_window().title = "Parry Pierce"           # 프로젝트 이름은 그대로 둔다 (저장 폴더 이름이 이 이름을 따르므로 바꾸면 기존 진행이 사라진다)
	_fit_window()
	# 저사양 효과는 명시 옵션으로만 사용한다.
	Quality.low = OS.get_cmdline_user_args().has("--lowfx")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if OS.has_feature("web") else Input.MOUSE_MODE_CONFINED
	for a in OS.get_cmdline_user_args():      # 테스트용: -- --spawn=x,y
		if a.begins_with("--spawn="):
			var xy := a.trim_prefix("--spawn=").split(",")
			if xy.size() == 2:
				spawn = Vector2(xy[0].to_float(), xy[1].to_float())
				spawn_on_platform = false

	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -10
	add_child(bg_layer)
	bg = Background.new()
	bg_layer.add_child(bg)

	profile = Profile.new()
	profile.persist = DisplayServer.get_name() != "headless"
	profile.load_from_disk()
	stage_idx = profile.stage
	lava = Ground.new()
	add_child(lava)
	boss = load(Stages.LIST[stage_idx]["script"]).new()
	add_child(boss)
	var warp := WarpRing.new()
	warp.main = self
	add_child(warp)
	# 그리는 층: 보스 → 왜곡 고리 → 점수 줄 → 공격 예고(도트 판) → 탄 → 효과·기체 둘레 표시(도트 판) → 기체 → 앞쪽 용암
	score_line = Node2D.new()           # 그림은 hud.draw_points
	score_line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	score_line.draw.connect(func() -> void: hud.draw_points(score_line))
	get_tree().process_frame.connect(score_line.queue_redraw)
	add_child(score_line)
	var warn_layer := DotLayer.new()
	add_child(warn_layer)
	boss_front = _draw_view(warn_layer, "boss", "draw_front")
	boss.ink = boss_front
	_draw_view(self, "boss", "draw_shots")
	var fx_layer := DotLayer.new()
	fx_layer.z_index = 4
	add_child(fx_layer)
	fx = Fx.new()
	fx_layer.add_child(fx)
	player = Player.new()
	player.main = self
	player.boss = boss
	var player_layer := DotLayer.new()       # 기체 둘레 표시는 기체에 맞춘 제 격자를 쓴다
	player_layer.z_index = 4
	player_layer.follow = player
	add_child(player_layer)
	player_layer.add_child(player)
	fx.absorb_target = player
	player.ship_view = _draw_view(self, "player", "draw_ship")
	player.ship_view.z_index = 5             # 효과(4) 위에서 몸체·무적 테두리를 보장. 앞쪽 용암(5)은 뒤에 추가되어 계속 가린다.
	lava_front = Ground.new()
	lava_front.front = true
	add_child(lava_front)
	_apply_theme()

	cam = Camera2D.new()
	cam.zoom = Vector2(0.9, 0.9)
	cam.limit_left = -int(CAM_HALF)
	cam.limit_right = int(CAM_HALF)
	cam.limit_top = -3250
	cam.limit_bottom = 90
	add_child(cam)
	cam.make_current()

	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)
	hud = Hud.new()
	hud.main = self
	hud_layer.add_child(hud)
	_setup_save_notice()

	music = Music.new()
	music.main = self
	add_child(music)
	sfx = Sfx.new()
	sfx.process_mode = Node.PROCESS_MODE_ALWAYS          # FTL 도약(일시정지 중)에도 소리
	add_child(sfx)
	menu = PauseMenu.new()
	add_child(menu)
	menu.restart_requested.connect(reset_run)
	menu.visibility_changed.connect(hud.queue_redraw)    # 일시정지 중에는 HUD 를 감춘다
	world = WorldMap.new()
	world.profile = profile
	add_child(world)
	world.jump_requested.connect(_on_jump)
	menu.world_requested.connect(open_world)
	ftl = Ftl.new()
	add_child(ftl)
	ftl.arrived.connect(_on_arrived)
	tutorial = Tutorial.new()
	tutorial.enabled = DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().has("--notutorial")
	add_child(tutorial)
	menu.tutorial = tutorial
	title = TitleMenu.new()
	title.profile = profile
	title.tutorial = tutorial
	add_child(title)
	var ui_sound := UiSound.new()
	ui_sound.sfx = sfx
	add_child(ui_sound)
	for screen in [menu, world, tutorial, title]:
		ui_sound.watch(screen)
	menu.title = title
	menu.info = func() -> Array: return [Loc.t(Stages.LIST[stage_idx]["name"]), "%02d:%04.1f" % [int(run_time) / 60, fmod(run_time, 60.0)]]
	menu.title_requested.connect(func() -> void: _open_title(state == State.PLAY))
	title.start_requested.connect(_on_title_start)
	title.continue_requested.connect(_on_title_continue)
	title.resume_requested.connect(menu.resume)
	title.quit_requested.connect(func() -> void: get_tree().quit())
	title.visibility_changed.connect(func() -> void: hud.visible = not title.visible)
	world.back_requested.connect(func() -> void: _open_title(title.can_resume))
	tele = Telemetry.new()
	tele.enabled = DisplayServer.get_name() != "headless" and (OS.get_cmdline_user_args().has("--telemetry") or OS.has_feature("telemetry"))   # 플레이어에게는 기록을 남기지 않는다 (dev 빌드·개발용 옵션만)
	if tele.enabled:                                     # 판마다 사람이 읽을 요약: 텔레메트리 빌드는 실행 파일 옆 logs 폴더, 에디터는 user://telemetry
		var exe := OS.get_executable_path()
		if OS.has_feature("template"):
			var dir := exe.get_base_dir().path_join("logs")
			DirAccess.make_dir_recursive_absolute(dir)
			tele.md_path = dir.path_join(exe.get_file().get_basename() + "_log.md")
		else:
			tele.md_path = Telemetry.DIR + "/log.md"
	debug = Debug.new()
	debug.main = self
	add_child(debug)
	_apply_loadout()
	reset_run()
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" and not args.has("--notitle") and not args.has("--notutorial"):
		_open_title()
	else:
		tutorial.request(["dodge", "charge", "parry"])        # 처음 실행: 돌진 → 차지 → 패리 순서로 한 장씩


func _setup_save_notice() -> void:
	var layer := CanvasLayer.new()
	layer.name = "SaveNotice"
	layer.layer = 90
	add_child(layer)

	var message := Label.new()
	message.name = "Message"
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_font_override("font", UiStyle.UiFont.make())
	message.add_theme_font_size_override("font_size", 16)
	message.add_theme_color_override("font_color", UiStyle.C_TITLE)
	var panel := StyleBoxFlat.new()
	panel.bg_color = UiStyle.C_INK
	panel.content_margin_left = 12
	panel.content_margin_right = 12
	panel.content_margin_top = 8
	panel.content_margin_bottom = 8
	message.add_theme_stylebox_override("normal", panel)
	layer.add_child(message)
	save_notice = message
	message.set_anchors_preset(Control.PRESET_TOP_WIDE)
	message.offset_left = 16
	message.offset_right = -16
	message.offset_top = 12
	message.hide()

	_refresh_save_notice()
	Loc.on_change(_refresh_save_notice)
	profile.save_finished.connect(_on_profile_save_finished)


func _refresh_save_notice() -> void:
	save_notice.text = Loc.t("진행을 저장하지 못했습니다. 종료하면 변경 사항을 잃을 수 있습니다.")


func _on_profile_save_finished(result: Error) -> void:
	save_notice.visible = result != OK


func reset_run() -> void:
	if tele != null:
		tele.finish("restart", run_time, lives, _tele_extra())
		tele.begin()
	sfx.fade_combat()
	danger_keys = {}
	charge_cue = []
	boss.reset()
	if stage_idx == 0:
		boss.fast_wake = observer_woken or profile.is_cleared(0)
	fx.clear()
	state = State.PLAY
	run_time = 0.0
	deal_time = 0.0
	win_t = 0.0
	residue = 0
	heat = 0
	heat_t = 0.0
	wingman_t = 0.0
	wingman_cd = 0.0
	wingman_engage_t = 0.0
	reflect_carry = 0.0
	aftershocks.clear()
	lives = player.stats.shield_cells
	hitstop = 0.0
	pending_release.clear()
	slowmo = 0.0
	shake = 0.0
	zoom_punch = 0.0
	kick = Vector2.ZERO
	kick_v = Vector2.ZERO
	combo = 0
	combo_best = 0
	hits_taken = 0
	score = 0
	score_total = 0
	guard_n = 0
	hud.clear_score()
	_raise_platform(true)
	player.reset(spawn, spawn_on_platform)
	hud.clear_banner()
	cam.position = player.position
	cam.position.y = boss.view_y(cam.position.y, player.position, get_viewport_rect().size.y / CAM_ZOOM)
	cam.limit_bottom = boss.view_floor()
	cam.reset_smoothing()


## 스테이지 무대 (구역별 도트 배경·바닥 그림만 바뀐다, 판정은 같다)
func _apply_theme() -> void:
	var st: Dictionary = Stages.LIST[stage_idx]
	var sid: String = st.get("id", "")
	var orbit: bool = st.get("theme", "") == "orbit"
	var biome := "ruins"
	var tint := Color.WHITE
	match sid:
		"observer":
			biome = "ruins"
			tint = Color(0.95, 0.99, 1.08)
		"fortress":
			biome = "ruins"
			tint = Color(1.07, 0.92, 0.90)
		"kraken":
			biome = "ruins"
			tint = Color(0.84, 0.94, 1.04)
		"satellite", "carrier":
			biome = "orbit"
		"reactor":
			biome = "reactor"
		"bird":
			biome = "storm"
		_:
			biome = "orbit" if orbit else "ruins"
	bg.set_biome(biome, tint)
	lava.set_orbit(orbit)
	lava_front.set_orbit(orbit)
	var aw: float = boss.arena_half()
	lava.set_arena(aw)
	lava_front.set_arena(aw)


## 장착한 동력 코어를 플레이어 수치에 반영
func _apply_loadout() -> void:
	player.stats = Upgrades.build(Player.BASE_STATS, profile.equipped)


func _draw_view(parent: Node, whose: String, paint: String) -> DrawView:
	var v := DrawView.new()
	v.main = self
	v.whose = whose
	v.paint = paint
	parent.add_child(v)
	return v


## 스테이지 시작: 콜로서스가 다르면 바꿔 끼우고, 개조를 반영해 처음부터
func start_stage(i: int, stage_script: Script = null) -> void:
	stage_idx = i
	var path: String = Stages.LIST[i]["script"]
	if boss.get_script().resource_path != path:
		if stage_script == null:
			stage_script = load(path)
		var at: int = boss.get_index()
		remove_child(boss)
		boss.free()
		boss = stage_script.new()
		add_child(boss)
		move_child(boss, at)
		boss.ink = boss_front
		player.boss = boss
	boss.level = i
	_apply_theme()
	_apply_loadout()
	reset_run()
	hud.queue_redraw()                       # FTL 섬광 중(일시정지)에도 배너·실드 셀 표시를 새로


## 월드 맵 (승리 후, ESC 메뉴, 타이틀의 이어하기에서): 스테이지를 골라 도약한다. 깬 스테이지는 다시 싸울 수 있다
func open_world(from_title := false) -> void:
	if ftl.is_playing():
		return
	hud.clear_banner()
	hud.queue_redraw()
	world.allow_back = from_title                # 타이틀에서 왔을 때만 "뒤로"로 돌아간다
	world.open()


## 메인 화면. keep(ESC 메뉴에서 옴) = 판을 멈춘 채 두고 "이어하기"로 돌아갈 수 있다.
## 아니면 진행 중이던 판은 처음 상태(발판 위, 보스 대기)로 돌려 두고 뒤에서 흔들리게 둔다
func _open_title(keep := false) -> void:
	if ftl.is_playing():
		return
	world.close()
	title.can_resume = keep
	if keep:
		get_tree().paused = true
	else:
		get_tree().paused = false
		reset_run()
	title.open()


func _on_title_start() -> void:
	get_tree().paused = false
	profile.reset()
	profile.save()
	tutorial.reset_seen()
	tut_live.clear()
	observer_woken = false
	_on_jump()


func _on_title_continue() -> void:
	open_world(true)


func _on_jump() -> void:
	title.close()
	var destination: int = profile.stage
	var st: Dictionary = Stages.LIST[destination]
	var path: String = st["script"]
	sfx.fade_combat()
	sfx.play_cue("jump")
	# Windows에서 도약 연출 동안 스크립트를 읽는다. 교체 시점에는 기존과 같이 도착할 스테이지가 필요하다.
	var requested := false
	if OS.has_feature("windows") and boss.get_script().resource_path != path:
		requested = ResourceLoader.load_threaded_request(path, "Script") == OK
	ftl.play(Loc.t("%s — 콜로서스 「%s」") % [Loc.t(st["coord"]), Loc.t(st["name"])], func() -> void:
		var stage_script: Script
		if requested:
			stage_script = ResourceLoader.load_threaded_get(path) as Script
		start_stage(destination, stage_script))


func _on_arrived() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if OS.has_feature("web") else Input.MOUSE_MODE_CONFINED
	var ids: Array = [["dodge", "charge"], ["barrage"], [], []][mini(stage_idx, 3)]   # 그 스테이지에서 처음 배우는 장만 (나머지는 그 공격이 처음 닥칠 때: 관측자 패리·패리 불가·요격, 요새 돌진패리, 크라켄 연속 요격)
	tutorial.request(ids)


## 멈췄다 돌아오면(튜토리얼 장·ESC 메뉴) 잠깐 세계가 느렸다가 원래 속도로 돌아온다 — 상황을 파악할 유예.
## 기본 RESUME_GRACE, 관측자의 패리 불가·요격 장 뒤엔 TUT_GRACE.
## 관측자(튜토리얼 보스)의 장면별 튜토리얼: 그 공격이 처음 닥치는 순간에 장을 띄운다 (처음 보는 장일 때만).
## 패리 = 첫 저격선이 밝아질 때 (포대가 모두 부서졌으면 다가오는 금빛 탄) · 패리 불가 = 보라 동심원이 화면에 들어와 플레이어 쪽으로 더 다가왔을 때 · 요격 = 대검이 자세를 잡고 경고할 때
func _observer_tutor(delta: float) -> void:
	var now := Time.get_ticks_msec()
	if tutorial.enabled and last_phys_ms > 0 and now - last_phys_ms > 250 and state == State.PLAY:   # 멈췄다 돌아왔다
		tut_grace_len = maxf(RESUME_GRACE, pending_grace)
		tut_grace = tut_grace_len
		pending_grace = 0.0
	last_phys_ms = now
	tut_scale = 1.0
	if tut_grace > 0.0:
		tut_grace = maxf(0.0, tut_grace - delta)
		tut_scale = lerpf(1.0, TUT_SLOW, tut_grace / tut_grace_len)
	if state == State.PLAY and not boss.dead and not player.aim_phase:
		var any_snipe = boss.atk if boss.attack_kind() == "snipe" else null
		_tut_moment("parry", any_snipe != null and not any_snipe.fired and any_snipe.beat_t >= 0.0, TUT_GRACE)   # 금탄 3박자 저격 1박 시작 시 패리 튜토리얼
		_tut_moment("purple_bolt", _purple_bolt_out(), TUT_GRACE)          # 보라 유도탄 최초 등장 시 (2스테이지 2P 등)
		_tut_moment("purple_snipe", _purple_snipe_warn(), TUT_GRACE)       # 3박자 저격 보라 광선 최초 등장 시 (3스테이지 2P 등)
	if stage_idx == 1 and state == State.PLAY and not boss.dead and not player.aim_phase:   # 탄막 요새: 주포 탄이 나오면 돌진패리
		_tut_moment("dashparry", _shell_out(), TUT_GRACE)
		return
	if stage_idx == 2 and state == State.PLAY and not boss.dead and not player.aim_phase:   # 크라켄: 첫 연속 내려치기가 요격할 수 있게 되면 연속 요격
		_tut_moment("tentacle", boss.attack_kind() == "pound" and not boss.clash_box(player.position).is_empty(), TUT_GRACE)
		return
	if stage_idx != 0 or state != State.PLAY or boss.dead or not boss.awake or player.aim_phase:
		return
	observer_woken = true
	var sniper = boss.atk if boss.attack_kind() == "snipe" else null
	var snipe_warning: bool = sniper != null and not sniper.fired and sniper.beat_t >= 0.0
	var no_sniper: bool = boss.parts_left() == 0 and _bolt_coming(400.0)
	_tut_moment("parry", snipe_warning or no_sniper, TUT_GRACE)
	var ring_seen := false
	for a in boss.active_attacks():
		if a.kind == "rings":
			var d: float = player.position.distance_to(a.origin)
			for k in a.started:
				var r: float = a._radius(k)
				ring_seen = ring_seen or (_ring_on_screen(a.origin, r) and r < d and d - r < RING_TUT_GAP)
	_tut_moment("unparry", ring_seen, TUT_GRACE)
	var sw = boss.atk if boss.attack_kind() == "sword" else null
	_tut_moment("intercept", sw != null and sw.phase == "warn", TUT_GRACE)


## trigger 가 처음 참이 되면 장을 띄운다 (처음 보는 장일 때만). grace = 장을 닫은 뒤 느린 시간
func _tut_moment(id: String, trigger: bool, grace: float) -> void:
	if tut_live.has(id) or not trigger or not tutorial.enabled or tutorial.seen.get(id, false):
		return
	tut_live[id] = true
	tutorial.request([id])
	pending_grace = maxf(pending_grace, grace)


## 탄막 요새의 대구경 포탄이 날고 있는가 (적 것, 화면 안)
func _shell_out() -> bool:
	var sh = boss.shots
	for i in sh.size():
		if sh.mine[i] == 0 and sh.kind[i] == sh.Kind.SHELL and _ring_on_screen(sh.pos[i], 0.0):
			return true
	return false


## 보라 유도탄이 화면 안에 처음 나타났는가
func _purple_bolt_out() -> bool:
	var sh = boss.shots
	for i in sh.size():
		if sh.mine[i] == 0 and sh.kind[i] == sh.Kind.PURPLE and _ring_on_screen(sh.pos[i], 0.0):
			return true
	return false


## 3박자 저격 보라 광선이 락온 박자(1박~)를 시작했는가
func _purple_snipe_warn() -> bool:
	for a in boss.active_attacks():
		if (a.kind == "purple_snipe" or a.kind == "bird_cut") and a.phase == "beats":
			return true
		if a.kind == "squad_veil" and a.mode == "cross":
			for l in a.lances:
				if l["phase"] == "lock":
					return true
	return false


## 원(동심원 고리)이 지금 화면 안에 걸쳐 있는가
func _ring_on_screen(c: Vector2, r: float) -> bool:
	var half := get_viewport().get_visible_rect().size * 0.5 / cam.zoom
	var view := Rect2(cam.position - half, half * 2.0)
	var near := Vector2(clampf(c.x, view.position.x, view.end.x), clampf(c.y, view.position.y, view.end.y)).distance_to(c)
	var far := 0.0
	for q in [view.position, Vector2(view.end.x, view.position.y), view.end, Vector2(view.position.x, view.end.y)]:
		far = maxf(far, c.distance_to(q))
	return r >= near and r <= far


## 플레이어에게 다가오는 금빛 탄(잔탄 아님)이 r 안에 있는가
func _bolt_coming(r: float) -> bool:
	var sh = boss.shots
	for i in sh.size():
		if sh.mine[i] != 0 or sh.kind[i] == sh.Kind.SMALL:
			continue
		var to: Vector2 = player.position - sh.pos[i]
		if to.length() < r and to.dot(sh.vel[i]) > 0.0:
			return true
	return false


## 발판을 띄운다 (instant: 바로 / 아니면 용암에서 솟아오르는 연출)
func _raise_platform(instant: bool) -> void:
	plat_on = true
	plat_dir = -1.0
	plat_sink = 0.0 if instant else 1.0


## 조준 입력: 마우스(플레이어 기준 오프셋). 길이가 AIM_DEADZONE 이하면 이전 방향을 유지한다
func aim_offset(from: Vector2) -> Vector2:
	if aim_test != null:
		return aim_test
	return player.get_global_mouse_position() - from


## 창을 벗어나면 일시정지 메뉴를 연다. 타이틀이나 이미 멈춘 화면(메뉴·튜토리얼·항로도·FTL)은 그대로 둔다.
## 누르고 있던 버튼은 뗀 신호가 오지 않을 수 있어 발사 없이 푼다.
func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_FOCUS_OUT or menu == null:
		return
	if get_tree().paused or (title != null and title.visible):
		return
	player.cancel_charge()
	player.dash_held = false
	player.queued_press = false
	player.parry_release()
	menu.open()


## 숨은 개발자 명령 (안내 없음, 모든 빌드에 남긴다): Ctrl+Shift+O = 모든 스테이지를 고를 수 있게
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.ctrl_pressed and e.shift_pressed and e.keycode == KEY_O:
		profile.open_all = true
		profile.save()
		if world != null:
			world.refresh()
		sfx.play("open", 0.0, 0.0)
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed)):
		var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if title != null and title.visible:
		return                                    # 메인 화면이 열려 있는 동안은 게임 입력을 받지 않는다
	if e is InputEventMouseButton:
		if state == State.WON:
			if e.button_index == MOUSE_BUTTON_LEFT and e.pressed and win_t > 1.0:
				open_world()                  # 승리 후 클릭: 월드 맵 → FTL 도약
			return
		if state != State.PLAY:
			return
		if e.button_index == MOUSE_BUTTON_LEFT:
			_dash_input(e.pressed)             # 발판 위면 발사. 짧게 떼면 돌진, 꾹 눌러 모으면 차지 돌진
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			_parry_input(e.pressed)
	elif e is InputEventKey and not e.echo and e.pressed and e.keycode == KEY_R:
		reset_run()


## 돌진 버튼: 패리 후 방향 지정 중에 누르면 즉시 패리 돌진
func _dash_input(pressed: bool) -> void:
	if pressed:
		if player.aim_phase:
			player.launch_parry_dash()
		else:
			player.press_dash()
	else:
		player.release_dash()


## 패리는 누르고 있는 동안 판정 유지. 성공 후 방향 지정 중에는 버튼을 떼면 돌진.
func _parry_input(pressed: bool) -> void:
	if pressed:
		player.parry_press()
	else:
		player.parry_release()
		if player.aim_phase:
			player.launch_parry_dash()


func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_physics_body(delta)
	debug.record_physics(Time.get_ticks_usec() - t0)


func _physics_body(delta: float) -> void:
	hud.step(delta)
	_update_camera(delta)
	if hitstop > 0.0:
		hitstop -= delta
		sfx.charge_rate = 0.0
		boss.step_hitstop(delta)          # 히트스톱 압축 구간: 보스가 제자리에서 팽팽히 떨며 번쩍인다
		fx.step(delta)                    # 기체·보스·탄만 멈춘다: 불꽃과 파편은 계속 터져 나간다
		if hitstop <= 0.0:
			_flush_release()              # 해방 프레임: 대반동·카메라 킥·파편 폭사·절단선/강철 굉음 일제 개방
		return
	if player.aim_phase:
		player.aim_left -= delta          # 방향 지정 시간은 실시간
		if player.aim_left <= 0.0:
			player.launch_parry_dash()
	_observer_tutor(delta)
	# 슬로우는 월드에만: 방향 지정 중, 그리고 패리 돌진이 적중하거나 끝날 때까지 (튜토리얼 장면도)
	var dt := delta * world_scale()
	if not player.aim_phase and slowmo > 0.0:
		slowmo -= delta
	if state == State.PLAY:
		run_time += dt
		_step_combo(dt)
		if boss.core_damageable():
			deal_time += dt
	elif state == State.WON:
		win_t += delta
		if win_t >= hud.COUNT_T and win_t - delta < hud.COUNT_T and not hud.result.is_empty():
			sfx.play_cue({"S": "mult_5", "A": "mult_4", "B": "mult_3", "C": "mult_2"}[hud.result["rank"]])
	_update_platform(dt)
	boss.strike_glow = player.is_attacking()
	boss.focus_glow = 1.0 if (player.aim_phase or player.is_charged()) else 0.0
	boss.focus_from = player.position
	boss.drive_aim = player.aim_phase
	boss.aim_from = player.position
	boss.view_c = cam.get_screen_center_position()
	boss.aim_dir = player.aim
	boss.focus_reach = player.parry_dash_reach() \
		if player.aim_phase else Player.CHARGE_SPEED * Player.CHARGE_DASH_TIME
	if player.dash_kind == "power" and player.dash_t > 0.0 and boss.drive_clears_terrain():   # 리버스 드라이브가 지형 탄을 뚫고 지나간다 (RULES 7장)
		boss.shots.clear_near(player.position, DRIVE_CLEAR_R)
	boss.player_driving = player.aim_phase or player.dash_kind == "power"
	boss.hold_attacks = player.on_platform or debug.freeze   # 시작·부활 직후 날아오르기 전에는 공격이 시작되지 않는다 (F3: 디버그 정지)
	boss.p_sync = player.buffed
	boss.step(dt, player.position)
	var kd: String = boss.attack_kind()
	if kd != tele_kd:
		if kd != "" and state == State.PLAY:
			tele.pattern(kd, run_time, {                   # 보스 패턴 사용 횟수·순서, 그때 플레이어의 자리·상황
				"x": roundi(player.position.x), "y": roundi(player.position.y),
				"zone": boss.zone(player.position), "sit": boss.situation(player.position), "note": boss.pick_note})
		tele_kd = kd
	_sync_danger_audio()
	_drain_boss_events()
	_sync_charge_audio()
	player.step(delta)
	_heat_cool(dt)
	_step_aftershocks(dt)
	_wingman(dt)
	_reflect()
	if state == State.PLAY:
		_check_attacks()
	elif state == State.RESPAWN:
		respawn_t -= delta
		if respawn_t <= 0.0:
			_respawn()
	elif state == State.DEAD:
		dead_t -= delta
		if dead_t <= 0.0:
			reset_run()
	fx.step(delta * maxf(world_scale(), FX_SLOW))


## 콤보 +1: 피해가 들어간 돌진·차지·드라이브, 패리 성공, 요격에서만 부른다. kind = 점수를 받는 행동 (score.gd)
func _combo_up(kind: String) -> void:
	combo += 1
	var m := Score.mult(combo)
	if m > Score.mult(combo - 1):
		hud.mult_up()
		sfx.play_cue("mult_%d" % m)
	combo_t = COMBO_TIME
	combo_best = maxi(combo_best, combo)
	hud.combo_pop = 1.0
	_gain(kind)


## 행동 점수: 기본점 × 콤보 배율. 공격을 맞히지 않고 방어만 이어 가면 GUARD_MAX 번까지만 받는다
func _gain(kind: String) -> void:
	if kind in Score.GUARD:
		if guard_n >= Score.GUARD_MAX:
			return
		guard_n += 1
	else:
		guard_n = 0
	var n: int = Score.POINTS[kind] * Score.mult(combo)
	score += n
	hud.gain(kind, n)


func _combo_break(why: String) -> void:
	if combo >= 2:
		tele.add("combo_" + why)
		hud.combo_lost(combo)
	combo = 0


## 남은 시간은 조준 중이거나 보스를 칠 수 없는 연출 중에는 흐르지 않는다 (히트스톱·일시정지 중에는 불리지 않는다)
func _step_combo(dt: float) -> void:
	if combo == 0 or player.aim_phase or player.frozen or boss.core_sealed() or boss.combo_paused():
		return
	combo_t -= dt
	if combo_t <= 0.0:
		_combo_break("timeout")


func _tele_extra() -> Dictionary:
	return {"combo_best": combo_best, "score": score, "score_total": score_total, "stage": Stages.LIST[stage_idx]["id"], "cores": Array(profile.equipped),
		"phase": boss.phase, "part_hp": boss.part_hp.duplicate(), "armor_hp": boss.core.armor_hp,
		"core_max": boss.ARMOR_HP, "core_dealt": boss.ARMOR_HP - boss.core.armor_hp, "deal_time": snappedf(deal_time, 0.01),
		"squads": boss.squad_log.duplicate(true) if "squad_log" in boss else []}


func _exit_tree() -> void:
	if tele != null:
		tele.finish("quit", run_time, lives, _tele_extra())


## 지금 월드 시간 배율 (조준 슬로우 0.08 / 연출 슬로우 0.3 / 리버스 드라이브 0.5 / 평소 1).
## 플레이어는 실시간으로 움직이지만, 동조 버프처럼 "월드 시간"을 따르는 값은 이 배율로 줄어든다
func world_scale() -> float:
	if player.aim_phase:
		return AIM_SLOW
	if tut_scale < 1.0:
		return tut_scale
	if slowmo > 0.0:
		return 0.3
	if player.dash_kind == "power":
		return DASH_SLOW
	return 1.0


func _update_platform(dt: float) -> void:
	if plat_dir > 0.0:
		plat_sink = minf(1.0, plat_sink + dt / PLAT_SINK_TIME)
	elif plat_dir < 0.0:
		plat_sink = maxf(0.0, plat_sink - dt / PLAT_RISE_TIME)
	lava.plat_center = Player.PLAT_CENTER
	lava.plat_half = Player.PLAT_HALF
	lava.plat_sink = plat_sink
	lava.plat_crack = clampf(plat_sink * 3.0, 0.0, 1.0) if plat_dir > 0.0 else 0.0
	lava.ship_x = player.position.x
	lava.ship_y = player.position.y


func _update_camera(delta: float) -> void:
	var v: Vector2 = player.vel
	var target: Vector2 = player.position + Vector2(v.x * 0.05, clampf(v.y * 0.1, -100.0, 100.0))
	var mode := 1.0
	if player.aim_phase:                          # 줌아웃 + 조준 방향 보여주기는 조준·차지 중에만
		target += player.aim * 160.0
		mode = AIM_ZOOM
	else:
		var cv: float = player.charge_view()      # 차지는 절반 넘게 모였을 때부터 서서히 (짧게 누르는 돌진에선 카메라가 출렁이지 않게)
		target += player.aim * 160.0 * cv
		mode = lerpf(1.0, CHARGE_ZOOM, cv)
	mode *= boss.view_zoom()
	target.y = boss.view_y(target.y, player.position, get_viewport_rect().size.y / (CAM_ZOOM * mode))
	cam.position = cam.position.lerp(target, 1.0 - exp(-6.0 * delta))
	cam.limit_bottom = boss.view_floor()
	_step_shake(delta)
	var z := CAM_ZOOM * mode * (1.0 + 0.14 * zoom_punch)
	zoom_punch = move_toward(zoom_punch, 0.0, delta * 2.5)
	cam.zoom = cam.zoom.lerp(Vector2(z, z), 1.0 - exp(-(8.0 + 16.0 * zoom_punch) * delta))
	# 화면이 전장보다 넓으면 (긴 화면비·조준 줌아웃) 한쪽으로 쏠리지 않고 가운데를 본다
	var aw: float = boss.arena_half()
	var cam_lim: float = (aw + 120.0) if aw > 1200.0 else CAM_HALF
	var half := maxf(cam_lim, get_viewport_rect().size.x * 0.5 / cam.zoom.x)
	cam.limit_left = -int(half)
	cam.limit_right = int(half)
	bg.cam = cam.get_screen_center_position()


## 기본 창(1440×900)이 모니터 작업 영역보다 크면 들어가는 크기로 줄여 가운데에 둔다
func _fit_window() -> void:
	var w := get_window()
	var base := Vector2i(w.content_scale_size)
	if OS.has_feature("web") or DisplayServer.get_name() == "headless" or w.mode != Window.MODE_WINDOWED or w.size != base:
		return
	var area := DisplayServer.screen_get_usable_rect(w.current_screen)
	var deco := w.get_size_with_decorations() - w.size
	var to := fit_window_size(base, area.size - deco)
	if to == base:
		return
	w.size = to
	w.position = area.position + (area.size - to - deco) / 2 + Vector2i(deco.x / 2, deco.y - deco.x / 2)


## 화면비를 지킨 채 room 안에 들어가는 크기 (이미 들어가면 그대로)
static func fit_window_size(base: Vector2i, room: Vector2i) -> Vector2i:
	var k := minf(1.0, minf(room.x / float(base.x), room.y / float(base.y)))
	return Vector2i(Vector2(base) * k)


## 화면 밀림과 흔들림 (실시간: 멈춤 중에도 움직인다). 판정·기체 위치는 건드리지 않고, 끝나면 정확히 0으로 돌아온다
func _step_shake(delta: float) -> void:
	var calm: float = 4.0 if player.aim_phase and hitstop <= 0.0 else 1.0    # 조준 중에는 빨리 가라앉힌다
	kick_v += (-KICK_W * KICK_W * kick - 2.0 * KICK_DAMP * KICK_W * calm * kick_v) * delta
	kick += kick_v * delta
	if kick.length() < 0.5 and kick_v.length() < 15.0:
		kick = Vector2.ZERO
		kick_v = Vector2.ZERO
	shake = move_toward(shake, 0.0, 60.0 * calm * delta)
	shake_t = shake_t + delta if shake > 0.0 else 0.0
	var wave := Vector2(sin(shake_t * 71.0) + 0.5 * sin(shake_t * 113.0), sin(shake_t * 83.0 + 1.3) + 0.5 * sin(shake_t * 47.0)) / 1.5
	cam.offset = wave * shake * shake / 26.0 - kick


## 화면을 dir 쪽으로 peak 만큼 밀쳤다 돌아오게 한다 (이미 더 세게 밀리는 중이면 그대로)
func _kick(dir: Vector2, peak: float) -> void:
	if peak * KICK_V > kick_v.length():
		kick_v = dir.normalized() * peak * KICK_V


## 타격감 한 묶음: 멈춤·밀림·흔들림·확대·느린 동작. 세기는 IMPACT 표에서만 고친다
func _impact(tier: int, dir: Vector2) -> void:
	var m: Dictionary = IMPACT[tier]
	hitstop = maxf(hitstop, m["stop"])
	shake = maxf(shake, m["shake"])
	zoom_punch = maxf(zoom_punch, m["zoom"])
	slowmo = maxf(slowmo, m["slow"])
	_kick(dir, m["kick"])


## 보스를 때렸다: 타격감 + 보스 비주얼 리액션 + 껍질 조각.
## HEAVY·MAX 는 1단계(접촉 박힘·압축 진동·고대비 점멸) → 히트스톱 해제 2단계(대반동·카메라 킥·파편 폭사·강철 굉음/청록 절단)로 터진다.
func _blow(tier: int, at: Vector2, dir: Vector2, sync := false) -> void:
	var m: Dictionary = IMPACT[tier]
	if tier >= Hit.HEAVY:
		hud.boss_bar_impact(1.15 if tier == Hit.MAX else 0.72, sync)
		hitstop = maxf(hitstop, float(m["stop"]))
		slowmo = maxf(slowmo, float(m["slow"]))
		zoom_punch = maxf(zoom_punch, 0.75 if tier == Hit.MAX else 0.4)
		shake = maxf(shake, float(m["shake"]) * 0.5)
		_kick(dir, float(m["kick"]) * 0.62)
		fx.debris(at, -dir, maxi(4, int(m["debris"][0]) / 3), 1)
		var knock_amt: float = float(m["knock"]) * (0.72 if sync else 1.0)
		boss.on_hit_react(dir, tier, sync, true, knock_amt)
		if pending_release.is_empty() or tier >= int(pending_release.get("tier", -1)):
			pending_release = {"tier": tier, "at": at, "dir": dir, "sync": sync}
		return
	_impact(tier, dir)
	boss.on_hit_react(dir, tier, sync, false, float(m["knock"]))
	fx.debris(at, -dir, m["debris"][0], m["debris"][1])


## 히트스톱이 풀리는 바로 그 프레임에 눌려 있던 타격 에너지를 해방한다
func _flush_release() -> void:
	boss.release_hitstop()
	if pending_release.is_empty():
		return
	var r := pending_release
	pending_release = {}
	var tier: int = int(r["tier"])
	var at: Vector2 = r["at"]
	var dir: Vector2 = r["dir"]
	var sync: bool = bool(r["sync"])
	var d := dir.normalized() if dir.length_squared() > 0.01 else Vector2.UP
	var m: Dictionary = IMPACT[tier]
	shake = maxf(shake, float(m["shake"]))
	zoom_punch = maxf(zoom_punch, float(m["zoom"]))
	slowmo = maxf(slowmo, float(m["slow"]))
	_kick(d, float(m["kick"]))
	fx.debris(at, -d, int(m["debris"][0]) - maxi(4, int(m["debris"][0]) / 3), m["debris"][1])
	if sync:
		var strong := tier >= Hit.MAX
		var cut_back := 340.0 if strong else 210.0
		var cut_thru := 460.0 if strong else 280.0
		fx.streak(at - d * cut_back, at + d * cut_thru, Color(0.75, 1.0, 1.0) if strong else ICE, 0.44 if strong else 0.30)
		fx.arc(at, Color(0.8, 1.0, 1.0), 220.0 if strong else 145.0, d.angle(), 2.6 if strong else 2.2, 0.36 if strong else 0.26, 10.0 if strong else 7.0)
		fx.burst(at, 22 if strong else 12, Color(0.75, 1.0, 1.0), 2100.0 if strong else 1450.0, 0.36, 3.5, 0.0, d, 0.22)
		fx.burst(at, 12 if strong else 6, ICE, 1500.0 if strong else 1000.0, 0.28, 3.0, 0.0, -d, 0.3)
		if strong:
			sfx.play_cue("sync_cleave")
		else:
			sfx._play("sync_cleave", -5.0, 1.08)
	elif tier >= Hit.MAX:
		fx.ring(at, HOT, 400.0, 0.42, 10.0)
		fx.burst(at, 26, HOT, 1950.0, 0.40, 4.5, 450.0, -d, 0.75)
		sfx.play_cue("boss_crush")


func _check_attacks() -> void:
	var p: Vector2 = player.position
	var wall: Vector2 = boss.wall_hit(p, Player.RADIUS)
	if wall != Vector2.ZERO and not player.is_immune():
		hurt_player(wall, "bird_wall")
		return
	var graze: float = Player.RADIUS + Player.PERFECT_EVADE_GRAZE
	if player.can_evade_reward() and boss.beam_hit(p, graze) != Vector2.ZERO and boss.beam_absorbable(p, graze):   # 두꺼운 보라는 완전 동조 불가 (v0.129)
		player.try_evade_reward(true)                   # 패리 불가 공격을 돌진 직후 스침 = 강한 퍼펙트 회피 (완전 동조, 4배)
		_absorb_beam_fx(p)
		fx.absorb(boss.mark_beam_dodged(p, graze), p)   # 그 공격(줄기)의 에너지를 빨아들인다: 줄기가 닿은 곳부터 풀려 보라 빛알이 기체로 빨려 든다
	var beam_push: Vector2 = boss.beam_hit(p, Player.RADIUS)   # 패리 불가: 돌진 무적으로만 피한다
	if beam_push != Vector2.ZERO and player.can_refresh_evade():
		player.refresh_evade_invuln()
	if beam_push != Vector2.ZERO and not player.is_immune():
		hurt_player(beam_push, boss.attack_kind())
		return
	var reach: float = player.parry_reach()
	for hb in boss.hitboxes(p):
		var melee: bool = hb.get("melee", false)        # 근접공격 = 회피 불가 (일반 돌진 무적으로 통과 못 함, 퍼펙트 회피도 없음)
		var unparry: bool = hb.get("unparry", false)    # 보라 탄 = 패리·반사 불가, 돌진 회피만 가능 (퍼펙트 회피 시 일반 동조 + 탄 흡수)
		if hb["id"] == "press":
			if _press(hb):
				return
			continue
		var pass_r: float = Player.RADIUS + (player.stats.parry_reach if hb.get("snipe", false) else 0.0)   # 저격탄은 패리 범위에 닿은 순간부터 돌진으로 통과한다 (피격은 그대로 몸)
		var dodged: bool = boss.hb_dodged(hb)          # 이미 회피 무적으로 통과한 공격: 맞지 않고 회피 보상도 다시 주지 않는다 (패리는 된다)
		if unparry and not dodged and not melee and player.can_evade_reward() and boss.overlaps(hb, p, maxf(graze, pass_r)):
			player.try_evade_reward(false)              # 퍼펙트 회피 동조는 보라 공격 전용: 보라 탄은 일반 동조(2배) + 해당 탄 흡수 소멸
			if hb.has("idx"):
				boss.mark_hb_dodged(hb)
				dodged = true
				var bi: int = int(hb["idx"])
				if bi < boss.shots.life.size():
					boss.shots.life[bi] = -1.0
				fx.ring(hb["pos"], Color(0.55, 0.18, 0.88), 86.0, 0.26, 3.0, true)
				fx.burst(hb["pos"], 8, Color(0.75, 0.38, 0.96), 380.0, 0.26, 2.5)
		if not dodged and not melee and player.can_refresh_evade() and boss.overlaps(hb, p, pass_r):
			player.refresh_evade_invuln()               # 퍼펙트 회피한 돌진 중 다른 탄에 닿을 때마다 추가 무적을 처음 길이로
		if not dodged and player.dodge_immune(melee) and boss.overlaps(hb, p, pass_r):
			boss.mark_hb_dodged(hb)                     # 회피 무적으로 통과: 이 탄·공격은 그 뒤로 맞지 않는다
			dodged = true
		if not boss.overlaps(hb, p, reach):
			continue
		if player.parry_active and not unparry:
			if hb.get("small", false):              # 잔탄: 패리하면 흡수되어 사라지기만 한다 (조준 없음, 패리 판정은 그대로, 쿨다운은 평소대로 — v0.128)
				_parried_bullet(hb, false)
				player.on_absorb()
				_absorb_feedback(hb["pos"])
				return
			var dash_parry: bool = player.is_dash_parry()          # 돌진패리: PERFECT 는 타이밍대로, 대신 드라이브 뒤 쿨다운 회복 (player.gd)
			var perfect: bool = player.parry_t <= Player.PERFECT_WINDOW
			if hb["id"] == "arm" or hb.get("parry_push", false):   # 팔·격벽은 그냥 패리하면 피해 없이 튕겨나기만 (받아치기는 차지 돌진)
				var hp_pos: Vector2 = hb["pos"]
				var away: Vector2 = p - hp_pos
				if away.length() < 0.1:
					away = -Vector2(hb["push"])
				player.on_parry_push(away)
				_parry_push_feedback(p.lerp(hp_pos, 0.3), away)
				return
			var dp_dir: Vector2 = player.vel.normalized() if player.vel.length() > 10.0 else player.aim
			player.on_parry_success(perfect, dash_parry)
			_parried_bullet(hb, dash_parry)
			_parry_feedback(p, perfect, hb)
			if dash_parry:
				_dash_parry_feedback(p, dp_dir)
			return
		var small: bool = hb.get("small", false)
		if small and player.small_guard > 0.0:         # 일반 돌진이 끝난 직후 잠깐: 잔탄은 맞지 않는다
			continue
		var immune: bool = dodged or (player.is_immune_melee() if melee else player.is_immune())
		if not immune and boss.overlaps(hb, p, Player.RADIUS):
			if small:                                  # 잔탄: 실드 셀이 바로 깨지지 않고 과열 게이지만 오른다 (제어 불능 없음)
				_graze(hb)
				return
			var cause: String = hb["id"]
			if cause == "bolt" and unparry:
				cause = "purple_bolt"
			elif cause == "bolt" and hb["lava"]:
				cause = "lava_glob"
			hurt_player(hb["push"], cause, not boss.soft_hit(hb))
			boss.on_hit_player(hb)
			return


## 요격(받아치기 / 사전 저지): 차지 강습이나 리버스 드라이브가 근접공격에 부딪힘 (player.gd 가 이동 중에 호출). 팔이 위치를 잡고 멈춰 있을 때(set·warn)도,
## 휘두르는 중에도 가능. 그 팔 관절에 즉시 피해 + 공격이 끊기고 팔이 밀려나 멈춘다
func try_clash(p: Vector2) -> bool:
	var hb: Dictionary = boss.clash_box(p)
	if not hb.is_empty() and boss.overlaps(hb, p, Player.RADIUS):
		_clash(hb, p)
		return true
	return false




## 리버스 드라이브·동조 일격 성공: 쌓인 잔탄 긁힘(과열) 한 칸을 치료한다. 5초 식는 시계도 다시 시작
func _cure_heat(at: Vector2) -> void:
	if heat <= 0:
		return
	heat -= 1
	heat_t = _heat_cool_time()
	tele.add("heat_cure")
	fx.mark("energy", at, 44.0, 0.25)
	sfx.play("heal", -2.0, 0.0)


## 때린 자리의 그림 한 벌: 충격 모양 하나 + 고리 하나(ring_r 0 = 없음) + 충격 반대쪽으로만 튀는 불티.
## 뒤늦게 이어지는 폭발은 두지 않는다. 껍질 조각은 _blow 가 튀긴다
func _hit_fx(at: Vector2, dir: Vector2, size: float, ring_r: float, sparks: int, sync := false) -> void:
	var c := ICE if sync else HOT
	fx.mark("impact", at, clampf(size * 0.5, 90.0, 180.0), 0.18, c, dir.angle())
	fx.sprite(at, 4, size, 0.2 + size * 0.0005, false, c)
	if ring_r > 0.0:
		fx.ring(at, c, ring_r, 0.35, 8.0)
	fx.burst(at, sparks, c, 1000.0 + size * 2.0, 0.32, 4.0, 0.0, -dir, 0.6)


## 퍼펙트 패리 급 임팩트 (적에게 가하는 일격에 쓴다)
## sync = 완전 동조(퍼펙트 회피 버프) 일격: 같은 규모, 색만 청록 계열
func _perfect_impact(at: Vector2, dir: Vector2, sync := false) -> void:
	hud.flash(0.28, Color(0.85, 1.0, 1.0) if sync else Color(1.0, 0.95, 0.85))
	_hit_fx(at, dir, 380.0, 300.0, 24, sync)
	sfx.play("hit_perfect", 6.0)
	sfx.play("sync" if sync else "perfect", 0.0)


## 요격의 그림: 네 날 별 + 흰 파열 + 고리 하나 + 반대쪽 불티
func _clash_fx(at: Vector2, dir: Vector2) -> void:
	fx.mark("intercept", at, 120.0, 0.2, Color.WHITE, dir.angle())
	fx.sprite(at, 4, 320.0, 0.36, false, HOT)
	fx.ring(at, HOT, 300.0, 0.4, 9.0)
	fx.burst(at, 20, HOT, 1600.0, 0.32, 4.0, 0.0, -dir, 0.6)


func _clash(hb: Dictionary, p: Vector2) -> void:
	var contact: Vector2 = hb["pos"]
	var dir: Vector2 = player.vel.normalized()
	var kind: String = player.dash_kind
	var dmg: int = (player.intercept_damage() * debug.dmg_mult()) if (hb.has("part") or hb.has("core") or hb.has("fling")) else 0
	player.pass_target = {}                      # 요격은 표적 원과 무관하다
	player.bounce_off(dir, kind, true)           # 먼저 튕긴다 (리버스 드라이브가 끝나며 풀어 주는 경직이 이번 요격의 경직을 풀지 않게)
	hb["dir"] = dir                              # 촉수는 부딪힌 방향으로 크게 튕겨 나간다
	hb["dmg"] = dmg                              # 관측자 대검: 쳐낸 검이 코어에 꽂혀 이만큼 피해 (도착할 때 REFLECT_HIT)
	boss.on_parried(hb)                          # 팔: 휩쓸던 반대쪽으로 밀려나 잠시 멈춘다 (관절 노출) / 프레스: 걸려서 도로 올라간다
	var at := p.lerp(contact, 0.4)
	last_strike_t = run_time
	_combo_up("intercept")
	if hb.has("part"):                           # 부위에 달린 공격(팔·촉수)이면 그 부위에 피해. 프레스는 끊기만 한다
		tele.hit("intercept_power" if kind == "power" else "intercept", dmg)
		boss.damage_part(int(hb["part"]), dmg)
		if hb.has("splash_parts"):               # 모함 일렬 돌격 대장기 요격: 편대원들에게 소량 충격 피해
			var sp_dmg := maxi(2, int(round(dmg * 0.4)))
			for sp in hb["splash_parts"]:
				if boss.part_alive(int(sp)):
					boss.damage_part(int(sp), sp_dmg)
					fx.burst(boss.part_pos(int(sp)), 10, HOT, 1100.0, 0.28, 3.5)
		if player.stats.assault and not boss.dead and not boss.chase_on():
			_queue_aftershock({"kind": "part", "idx": int(hb["part"])}, at, dir, 5, player.last_hit_strong, false)
	elif hb.has("core"):                         # 크라켄 코어 페이즈: 다시 자란 촉수 요격 → 코어에 바로 피해
		tele.hit("intercept_power" if kind == "power" else "intercept", dmg)
		if boss.intercept_core(int(hb["tent"]), dmg):
			_core_destroyed(at)
			return
		if player.stats.assault and not boss.dead and not boss.chase_on():
			_queue_aftershock({"kind": "core", "idx": int(hb["tent"])}, at, dir, 5, player.last_hit_strong, true)
	else:
		tele.add("intercept_" + str(hb["id"]))
	player.on_intercept()                        # 기본 시스템: 차지 쿨다운 초기화 (연속 요격). 강습 코어는 연쇄 단계도 올린다
	wingman_engage_t = WINGMAN_ENGAGE_TIME
	if kind == "power":
		_cure_heat(at)                           # 리버스 드라이브 성공: 긁힘 한 칸 치료
	_gale_wave(true)
	_blow(Hit.MAX if player.last_hit_strong else Hit.HEAVY, at, dir, player.last_hit_strong)
	hud.flash(0.22, Color(1.0, 0.95, 0.85))
	sfx.play("hit_drive", 4.0, 0.03, "intercept")
	sfx.play("hit_charge", -8.0)
	if hb.has("tent"):                           # 촉수 요격: 더 과장되게 (부딪힌 방향으로 쏟아지는 강철 불꽃 + 큰 흔들림)
		shake = maxf(shake, 28.0)
		fx.burst(at, 20, Pal.IRON[8], 1900.0, 0.45, 4.0, 900.0, dir, 0.5)
		sfx.play("stomp", 2.0)
	if player.last_hit_strong:                   # 4배 버프가 실린 받아치기: 퍼펙트 패리 급 (그림은 이것 하나만)
		_perfect_impact(at, dir, true)
	else:
		_clash_fx(at, dir)


## 피격 = 목숨 −1 + 스턴. 잠시 조작을 잃고 추락 → 용암 위험
func hurt_player(push: Vector2, cause := "attack", damage := true) -> void:
	if debug.god:
		return
	if cause == "":
		cause = "unparry"                          # 자리를 내준(진행 중 공격이 없는) 패리 불가 판정
	tele.hurt_by(cause if boss.attack_kind() == "" or cause == boss.attack_kind() else "%s(%s)" % [cause, boss.attack_kind()], run_time, player.position)   # 맞은 판정(진행 중이던 패턴)
	boss.p_hurt_t = boss.HURT_REST                 # 보스의 패턴 선택이 잠깐 숨을 돌려 준다
	_tele_after_strike()
	_combo_break("hurt")
	_lose_residue()
	var p: Vector2 = player.position
	player.on_hurt(push)
	hitstop = 0.07
	shake = maxf(shake, 18.0)
	_kick(push, 30.0)
	hud.flash(0.25, Color(0.9, 0.1, 0.1))
	fx.burst(p, 14, Color(0.9, 0.15, 0.15), 500.0)
	sfx.play("hurt")
	if damage:
		hits_taken += 1
		lives -= 1
		heat = 0                                   # 셀이 다른 이유로 깨지면 쌓인 과열은 다음 셀로 넘어가지 않는다
		if lives <= 0:
			player.frozen = true
			fx.burst(p, 40, Color(0.9, 0.2, 0.15), 900.0, 0.8, 5.0)
			_die()


## 돌진패리 전용 이펙트: 패리 그림에 더해 진행 방향으로 쏟아지는 청록 불꽃. 이어지는 리버스 드라이브는 사거리가 늘고 청록 꼬리를 단다
func _dash_parry_feedback(p: Vector2, dir: Vector2) -> void:
	tele.add("dash_parry")
	hud.flash(0.18, Color(0.6, 1.0, 0.9))
	hud.warp(0.4)
	shake = maxf(shake, 20.0)
	sfx.play("parry", 2.0)
	sfx.play("dash", 0.0, 0.0)
	fx.burst(p, 18, ICE, 1700.0, 0.4, 3.5, 0.0, dir, 0.35)   # 고리와 빛줄기는 패리 쪽 하나로 충분하다


## 잔탄 피격: 실드 셀이 바로 깨지지 않고 과열 게이지가 한 칸 오른다. 제어 불능도, 동조·차지 취소도 없다.
## 과열 한 칸이 식는 시간
func _heat_cool_time() -> float:
	return HEAT_COOL


## 게이지가 가득 차면(HEAT_MAX) 셀 1개가 깨지고 비워진다. HEAT_COOL 초 동안 안 맞으면 한 칸 식는다
func _graze(hb: Dictionary) -> void:
	boss.on_hit_player(hb)
	if debug.god:
		return
	tele.hurt_by("small", run_time, player.position)
	_tele_after_strike()
	var p: Vector2 = player.position
	heat += 1
	player.on_small_hit()
	heat_t = _heat_cool_time()
	if heat < HEAT_MAX:
		player.invuln = maxf(player.invuln, GRAZE_INVULN)
		shake = maxf(shake, 5.0)
		sfx.play("graze", -2.0)
		hud.flash(0.08, Color(1.0, 0.55, 0.15))
		fx.burst(p, 8, Color(1.0, 0.6, 0.2), 420.0, 0.25, 2.5)
		return
	heat = 0
	lives -= 1
	_lose_residue()
	player.on_heat_break()
	player.invuln = maxf(player.invuln, GRAZE_BREAK_INVULN)
	hitstop = maxf(hitstop, 0.06)
	shake = maxf(shake, 12.0)
	sfx.play("hurt")
	hud.flash(0.22, Color(0.9, 0.15, 0.1))
	fx.burst(p, 18, Color(1.0, 0.45, 0.15), 600.0)
	if lives <= 0:
		player.frozen = true
		fx.burst(p, 40, Color(0.9, 0.2, 0.15), 900.0, 0.8, 5.0)
		_die()


## 과열 정도 0~1 (HUD 실드 셀의 금·기체의 달아오름). 한 번 맞으면 0.5, 두 번이면 1.0 이고 식어 가면서 연속으로 줄어든다
func heat_level() -> float:
	if heat <= 0:
		return 0.0
	var f := float(heat - 1) + clampf(heat_t / _heat_cool_time(), 0.0, 1.0)
	return clampf(f / float(HEAT_MAX - 1), 0.0, 1.0)


## 호위기 위치 (기체 둘레를 돈다)
func wingman_pos() -> Vector2:
	return player.position + Vector2.from_angle(wingman_a) * WINGMAN_ORBIT


## 호위기: 평소에도 곁을 돌며 전투 참여 중 지원 사격(잔탄 0.5). PERFECT 패리 강화 중에는 빠르게 주탄(1.0)
func _wingman(dt: float) -> void:
	if not player.stats.wingman:
		return
	wingman_t = maxf(0.0, wingman_t - dt)
	wingman_engage_t = maxf(0.0, wingman_engage_t - dt)
	var boosted := wingman_t > 0.0
	wingman_a += (7.5 if boosted else 4.2) * dt
	if state != State.PLAY or player.on_platform or (not boosted and wingman_engage_t <= 0.0) or not boss.wingman_can_fire(wingman_pos()):
		return
	wingman_cd -= dt
	if wingman_cd > 0.0:
		return
	wingman_cd = WINGMAN_BOOST_EVERY if boosted else WINGMAN_BASE_EVERY
	var o := wingman_pos()
	var k: int = boss.shots.Kind.BOLT if boosted else boss.shots.Kind.SMALL
	boss.shots.spawn(o, Vector2.ZERO, 3.0, boss.shots.WARMUP, 0.0, k)
	boss.shots.reflect_one(boss.shots.size() - 1, boss.target_pos(o))
	tele.add("wingman_boost_shot" if boosted else "wingman_shot")


## 축열 코어: 실드가 가득이고 잔류 에너지가 다 찼으면 다음 차지·드라이브가 열파 폭발을 일으킨다
func thermal_ready() -> bool:
	return player.stats.thermal and residue >= RESIDUE_MAX and lives >= player.stats.shield_cells


## 질풍 코어: 주변 자유 잔탄을 밀어낸다. grant_quick 가 true 일 때만 빠른 차지를 부여한다 (무한 차지 연타 방지)
func _gale_wave(grant_quick: bool) -> void:
	if not player.stats.gale:
		return
	boss.shots.push_small_near(player.position, GALE_PUSH_R)
	if grant_quick:
		player.quick_t = maxf(player.quick_t, Player.QUICK_TIME)
	tele.add("gale_wave")
	fx.ring(player.position, Color(0.75, 0.96, 1.0), GALE_PUSH_R, 0.28, 5.0)
	sfx.play("dash", -4.0)


func _heat_cool(dt: float) -> void:
	if heat <= 0 or state != State.PLAY:
		return
	heat_t -= dt
	if heat_t <= 0.0:
		heat -= 1
		heat_t = _heat_cool_time()


## 잔류 에너지 +1. 다섯이 모이면 실드 셀 하나를 되살린다 (셀이 온전하면 가득 찬 채로 남는다). 일반 패리는 늘리지도 끊지도 않는다
func _gain_residue(at: Vector2) -> void:
	residue = mini(residue + 1, RESIDUE_MAX)
	hud.residue_pop = 1.0
	if residue < RESIDUE_MAX or lives >= player.stats.shield_cells or lives <= 0:
		return
	residue = 0
	lives += 1
	hud.residue_heal = 1.0
	tele.add("residue_heal")
	sfx.play("heal", 4.0, 0.0)
	hud.flash(0.2, ICE)
	fx.mark("energy", at, 130.0, 0.35)
	fx.ring(at, ICE, 220.0, 0.45, 6.0, true)


func _lose_residue() -> void:
	if residue > 0:
		hud.residue_lost = 1.0
	residue = 0


## 붙잡힌 채 돌진하려 함: 못 움직인다는 짧은 대답
func on_held_struggle(at: Vector2) -> void:
	shake = maxf(shake, 3.0)
	sfx.play("deflect", -14.0)
	fx.burst(at, 4, Color(0.7, 0.75, 0.82), 260.0, 0.2, 2.0)


## 단단한 몸에 돌진이 막힘: 팅 (둔한 쇳소리 + 쇳가루)
func on_hull(at: Vector2, n: Vector2) -> void:
	tele.add("hull_bounce")
	shake = maxf(shake, 7.0)
	hitstop = maxf(hitstop, 0.04)
	sfx.play("deflect", 0.0, 0.05)
	var steel := Color(0.7, 0.75, 0.82)
	_kick(-n, 8.0)
	fx.arc(at, steel, 56.0, n.angle(), 1.6, 0.25, 6.0)
	fx.burst(at, 12, steel, 620.0, 0.28, 2.5, 700.0, n, 0.9)


func _parry_feedback(p: Vector2, perfect: bool, hb: Dictionary) -> void:
	tele.add("parry_perfect" if perfect else "parry")
	_combo_up("parry_perfect" if perfect else "parry")
	wingman_engage_t = WINGMAN_ENGAGE_TIME
	if perfect:
		_gain_residue(p)
	if perfect and player.stats.wingman:         # 호위기 코어: 호위기 강화 사격 (다시 PERFECT 면 시간 갱신)
		wingman_t = WINGMAN_TIME
		wingman_cd = 0.0
	var hp_pos: Vector2 = hb["pos"]
	var contact := p.lerp(hp_pos, 0.25) if not hb.has("rect") else p
	fx.mark("parry", contact, 120.0 if perfect else 72.0, 0.18)
	var back := hp_pos - p                                 # 받아친 쪽: 불꽃이 쏟아지고 화면이 밀린다
	if back.length() < 1.0:
		back = player.aim
	_impact(Hit.HEAVY if perfect else Hit.MEDIUM, back)
	if perfect:
		hud.flash(0.28, Color(1.0, 0.95, 0.85))
		fx.burst(contact, 26, HOT, 1900.0, 0.4, 4.5, 0.0, back, 0.6)
		fx.rays_burst(contact, 18, HOT, 520.0, 0.4, 7.0)
		fx.ring(contact, HOT, 300.0, 0.45, 10.0)
		sfx.play("perfect", 4.0, 0.0, "parry_weight")      # 두 겹이 한 소리로 울리게 음높이를 흔들지 않는다
		sfx.play("parry", 2.0, 0.0)
	else:
		hud.flash(0.15)
		fx.burst(contact, 16, HOT, 1400.0, 0.35, 3.5, 0.0, back, 0.6)
		fx.rays_burst(contact, 12, HOT, 380.0, 0.35, 6.0)
		fx.ring(contact, HOT, 200.0, 0.35, 8.0)
		sfx.play("parry", 2.0)


## 프레스(천장 근접공격): 판 아래로 밀어낸다. 패리하면 막기는 하지만 아래로 내리꽂힌다(융해 지대로).
## 회피 불가라 일반 돌진 중이어도 내려오는 판에 닿으면 피해. 다 내려온 뒤(멈춤·올라감)는 판에 막히기만 하고 피해가 없다. 처리했으면 true
func _press(hb: Dictionary) -> bool:
	var p: Vector2 = player.position
	var bottom: float = Rect2(hb["rect"]).end.y
	if hb.get("harmless", false):
		if p.y - Player.RADIUS >= bottom:
			return false
		player.position.y = bottom + Player.RADIUS + 1.0
		player.vel.y = maxf(player.vel.y, 0.0)
		return false
	if player.parry_active and p.y - player.parry_reach() < bottom:
		tele.add("parry_press")
		player.on_press_pin()
		_parry_push_feedback(Vector2(p.x, bottom), Vector2.DOWN)
		shake = maxf(shake, 18.0)
		return true
	if p.y - Player.RADIUS >= bottom:
		return false
	player.position.y = bottom + Player.RADIUS + 1.0          # 판 아래로 밀어낸다 (판보다 위에 있을 수 없다)
	if not player.is_immune_melee():
		hurt_player(Vector2.DOWN, "press")
		player.vel.y = 0.0                                      # 맞은 충격으로 융해 지대까지 날아가지는 않게
	else:
		player.vel.y = maxf(player.vel.y, 0.0)
	return true


## 패리한 탄: 보통은 사라진다. 돌파 코어는 돌진패리 성공 시 거대탄이 아닌 탄을 표적으로 되돌린다
func _parried_bullet(hb: Dictionary, dash_parry := false) -> void:
	if not (dash_parry and player.stats.breakthrough) or hb["id"] != "bolt" or boss.soft_hit(hb) or boss.chase_on():
		boss.on_parried(hb)
		return
	var idx := int(hb["idx"])
	if idx < 0 or idx >= boss.shots.size() or boss.shots.radius(idx) == boss.shots.GIANT_R:
		boss.on_parried(hb)
		return
	boss.shots.reflect_one(idx, boss.target_pos(player.position))
	tele.add("counter")
	fx.ring(hb["pos"], Color(0.75, 1.0, 1.0), 60.0, 0.15, 3.0)


## 강습 코어: 차지 강습·요격 적중 뒤 짧은 2단 충격파 예약 (콤보·히트스톱 없음)
func _queue_aftershock(hit: Dictionary, pos: Vector2, dir: Vector2, dmg: int, sync: bool, core_intercept := false) -> void:
	aftershocks.append({
		"t": 0.18,
		"hit": hit.duplicate(),
		"pos": pos,
		"dir": dir,
		"dmg": dmg,
		"sync": sync,
		"core_intercept": core_intercept,
	})


func _step_aftershocks(dt: float) -> void:
	if aftershocks.is_empty():
		return
	var i := aftershocks.size() - 1
	while i >= 0:
		var s: Dictionary = aftershocks[i]
		s["t"] = float(s["t"]) - dt
		if float(s["t"]) > 0.0:
			i -= 1
			continue
		aftershocks.remove_at(i)
		i -= 1
		if state != State.PLAY or boss.dead or boss.chase_on():
			continue
		var hit: Dictionary = s["hit"]
		var hkind: String = hit.get("kind", "")
		if hkind == "shield":
			continue
		if hkind == "part":
			var idx := int(hit.get("idx", -1))
			if idx < 0 or idx >= boss.part_hp.size() or boss.part_hp[idx] <= 0:
				continue
		elif hkind == "core" and boss.core_sealed():
			continue
		var dmg: int = int(s["dmg"]) * debug.dmg_mult()
		var pos: Vector2 = s["pos"]
		var dir: Vector2 = s["dir"]
		var col := ICE if bool(s["sync"]) else HOT
		tele.hit("assault_shock", dmg)
		shake = maxf(shake, 14.0)
		sfx.play("hit_charge", 1.0)
		fx.ring(pos, col, 190.0, 0.28, 7.0)
		fx.burst(pos, 10, col, 900.0, 0.25, 3.0, 0.0, -dir, 0.6)
		var killed := false
		if bool(s["core_intercept"]):
			killed = boss.intercept_core(int(hit.get("idx", 0)), dmg)
		else:
			killed = boss.damage(hit, dmg)
		if killed:
			_core_destroyed(pos)
			return


## 잔탄 흡수: 아주 작은 연출 (탄막 속에서 연달아 일어난다)
func _absorb_feedback(at: Vector2) -> void:
	tele.add("parry_absorb")
	sfx.play("parry", -12.0, 0.06, "parry_minor")
	fx.burst(at, 4, HOT, 260.0, 0.18, 2.0)


## 반사 코어: 리버스 드라이브로 돌진하는 동안 둘레의 탄을 표적으로 되돌린다 (일반·PERFECT 범위/개수 차이)
func _reflect() -> void:
	if state != State.PLAY or not player.is_reflecting():
		return
	var n: int = boss.shots.reflect_near(player.position, player.reflect_radius(), boss.target_pos(player.position), player.reflect_left)
	if n > 0:
		player.reflect_left = maxi(0, player.reflect_left - n)
		tele.add("reflect", n)
		sfx.play("parry", -6.0, 0.06, "parry_minor")
		fx.ring(player.position, Color(0.75, 1.0, 1.0), player.reflect_radius() + 15.0, 0.2, 4.0)


## 근접공격(팔·촉수·프레스)을 그냥 패리: 막아 내 튕겨났지만 피해는 주지 못했다 → 글자 없이 "튕겨냄"으로 읽히게.
## 둔탁한 금속음(맑게 울리는 패리음 대신) + 표면을 따라 미끄러지는 회색 강철 불꽃 + 플레이어 쪽 방패 호 + 안으로 오그라드는 회색 링.
## 피해 표시(주황 폭발 스프라이트·적의 번쩍임)는 없다. away = 접점에서 플레이어 쪽
func _parry_push_feedback(at: Vector2, away := Vector2.UP, sound := "deflect") -> void:
	fx.mark("deflect", at, 100.0, 0.24, Color.WHITE, away.angle())
	tele.add("parry_push")
	hitstop = maxf(hitstop, 0.06)
	shake = maxf(shake, 8.0)
	sfx.play(sound, 2.0)
	var d := away.normalized() if away.length() > 0.1 else Vector2.UP
	_kick(-d, 10.0)
	var steel := Color(0.7, 0.75, 0.82)
	fx.arc(at, Color(0.85, 0.95, 1.0), 64.0, d.angle(), 2.0, 0.32, 7.0)
	fx.burst(at, 7, steel, 760.0, 0.3, 2.5, 700.0, d.orthogonal(), 0.3)
	fx.burst(at, 7, steel, 760.0, 0.3, 2.5, 700.0, -d.orthogonal(), 0.3)


## 새 위험 예고가 시작되면 "삐빅", 보스의 큰 포가 모으는 동안은 그 보스의 차지음
func _sync_danger_audio() -> void:
	var now: Dictionary = DangerCue.warnings(boss) if state == State.PLAY else {}
	for key in now:
		if not danger_keys.has(key):
			sfx.play_cue("danger")
			break
	danger_keys = now
	var charge: Array = DangerCue.charge(boss) if state == State.PLAY else []
	if charge != charge_cue:
		if not charge_cue.is_empty():
			sfx.stop_cue(charge_cue[0])
		if not charge.is_empty():
			sfx.play_cue(charge[0])
		charge_cue = charge


## 차지음을 화면의 박자에 맞춘다: 월드가 느려지면 같이 늘어지고,
## 발사 전 박자에 든 저격(금탄 / 보라 광선)이 없으면 해당 차지음을 끊는다
func _sync_charge_audio() -> void:
	sfx.charge_rate = world_scale()
	var gold_on := false
	var purple_on := false
	for a in boss.active_attacks():
		if a.kind == "snipe" and a.beat_t >= 0.0 and not a.fired:
			gold_on = true
		elif (a.kind == "purple_snipe" and a.phase == "beats") or (a.kind == "bird_cut" and a.phase == "beats") or (a.kind == "bird_chase" and a.snipe_phase == "beats") or (a.kind == "squad_veil" and a.in_beats()):
			purple_on = true
	if not gold_on:
		sfx.stop_cue("sniper_warn")
	if not purple_on:
		sfx.stop_cue("purple_snipe_warn")


## 같은 사건도 보스마다 다른 소리 (sfx_boss.gd). 전용 소리가 없으면 공통 소리
func _boss_sound(kind: String) -> String:
	return sfx.boss_variant(Stages.LIST[stage_idx]["id"], kind)


func _drain_boss_events() -> void:
	var evs: Array[Dictionary] = boss.events.duplicate()
	boss.events.clear()                      # 처리 중 새로 생긴 이벤트(반사 피해 → 부위 파괴 등)는 다음 프레임에
	for ev in evs:
		var pos: Vector2 = ev["pos"]
		match ev["type"]:
			Ev.STOMP:                            # 발 구르기 → 용암이 튄다
				shake = maxf(shake, 14.0)
				sfx.play("stomp", ev.get("sound_db", 2.0))
				fx.burst(pos, 30, Color(1.0, 0.45, 0.15, 0.9), 700.0, 0.7, 5.0, 1200.0, Vector2.UP, PI * 0.4)
				fx.ring(pos, Color(1.0, 0.5, 0.2, 0.6), 360.0, 0.35, 6.0)
			Ev.GUN_KICK:                         # 요새 주포의 반동·되돌린 포탄: 쇳가루가 날리고 화면이 밀린다 (노란 고리·불티 없음: 탄과 헷갈린다)
				shake = maxf(shake, 14.0)
				sfx.play("stomp", ev.get("sound_db", 2.0))
				_kick(-Vector2(ev["dir"]), 16.0)
				fx.debris(pos, ev["dir"], 6, 0)
				fx.burst(pos, 10, Color(0.6, 0.62, 0.68), 520.0, 0.4, 4.0, 500.0, ev["dir"], 0.7)
			Ev.BLAST:                            # 리버스 드라이브가 꽂혀 터진 폭발: 크게 밀려나 아래로 (무적)
				player.blast_back(ev.get("dir", Vector2.DOWN))
				shake = maxf(shake, 30.0)
				hitstop = maxf(hitstop, 0.18)
				fx.ring(pos, Color(1.0, 0.75, 0.4), 520.0, 0.5, 12.0)
				fx.burst(pos, 50, Color(1.0, 0.6, 0.3), 1300.0, 0.7, 5.0)
				sfx.play("break", 4.0)
				sfx.play("stomp", 2.0)
			Ev.BEAM:                             # 패리 불가 레이저 발사
				shake = maxf(shake, 16.0)
				sfx.play("beam", 2.0, 0.0, _boss_sound("beam"))
				hud.flash(0.12, Color(0.6, 0.1, 0.4))
			Ev.ERUPT:
				sfx.play("bolt", -6.0)
				shake = maxf(shake, 5.0)
			Ev.SWING:
				shake = maxf(shake, 10.0)
				sfx.play("dash_big", 0.0, 0.0, _boss_sound("swing"))
				sfx.play("stomp", -4.0)
				fx.ring(pos, Color(0.9, 0.5, 0.4, 0.7), 260.0, 0.3, 6.0)
			Ev.BOLT:
				var shot_sound: String = ev.get("sound", "sniper_fire" if ev.get("sniper", false) else "bolt")
				sfx.play("bolt", -4.0 if shot_sound == "bolt" else 0.0, 0.06, shot_sound)
			Ev.SNIPER_WARN:
				if int(ev.get("beat", 1)) == 1:      # 차지음은 1박에 한 번: 발사까지 이어진다 (보라 저격 광선은 전용 차지음)
					sfx.play_cue("purple_snipe_warn" if ev.get("purple", false) else "sniper_warn")
			Ev.SUCTION:                          # 흡입이 시작된다: 화면이 떨리고 고리가 한 점으로 오그라든다
				shake = maxf(shake, 14.0)
				sfx.play("open", 3.0, 0.0)
				fx.ring(pos, Color(1.0, 0.72, 0.24, 0.8), 900.0, 0.6, 8.0, true)
				fx.ring(pos, Color(1.0, 0.72, 0.24, 0.6), 480.0, 0.45, 6.0, true)
			Ev.JOLT:                             # 마지막 보스가 한 단 내려앉는다: 양쪽 벽 레일에서 불똥과 부스러기
				shake = maxf(shake, 10.0)
				sfx.play("stomp", -7.0)
				for side in [-1.0, 1.0]:
					var rail := Vector2(side * 1120.0, pos.y - 40.0)
					fx.debris(rail, Vector2(-side, 0.6), 3, 0)
					fx.burst(rail, 8, Color(1.0, 0.72, 0.24), 520.0, 0.35, 2.5, 900.0, Vector2(-side, 0.4), 0.7)
			Ev.BOLT_POP:
				fx.burst(pos, 5, HOT, 300.0, 0.25)
			Ev.PART_BREAK:                       # 부위 파괴: 크게 터지고 떨어져 나간다
				fx.mark("smoke", pos, 120.0, 0.7)
				tele.mark("part_break", run_time)
				hitstop = 0.16
				shake = 22.0
				sfx.play("break", 4.0)
				sfx.play("stomp", -2.0)
				fx.burst(pos, 24, HOT, 1200.0, 0.6, 5.0, 900.0)
				fx.burst(pos, 20, Color(0.6, 0.62, 0.68), 700.0, 1.0, 6.0, 1400.0)
				fx.shards_burst(pos, 12, HOT, 380.0, 0.4, 6.0)
				fx.sprite(pos, 1, 420.0, 0.55)
				fx.sprite(pos, 2, 340.0, 0.5)
				hud.flash(0.12, Color(1.0, 0.8, 0.6))
			Ev.PART_STAGE:                       # 부위 손상 단계 상승: 불꽃·파편이 튄다
				shake = maxf(shake, 10.0)
				sfx.play("crack", -4.0)
				fx.burst(pos, 8, HOT, 800.0, 0.35, 3.0)
				fx.burst(pos, 10, Color(0.55, 0.58, 0.64), 500.0, 0.8, 5.0, 1200.0)
			Ev.CORE_STAGE:                       # 코어 껍질이 한 단계 더 부서진다
				fx.mark("crack_high" if int(ev.get("stage", 1)) >= 3 else "crack_low", pos, 150.0, 0.45)
				hitstop = maxf(hitstop, 0.12)
				shake = maxf(shake, 18.0)
				sfx.play("crack", 4.0)
				sfx.play("stomp", -6.0)
				fx.burst(pos, 24, Color(0.6, 0.64, 0.72), 800.0, 0.9, 5.0, 1300.0)
				fx.ring(pos, HOT, 200.0, 0.35, 6.0)
				hud.flash(0.1, Color(1.0, 0.75, 0.5))
			Ev.ARMOR_BREAK:                      # 껍질이 완전히 부서짐: 코어가 드러난다 (한 발 더 필요)
				tele.mark("armor_break", run_time)
				hitstop = maxf(hitstop, 0.25)
				shake = maxf(shake, 30.0)
				sfx.play("break", 6.0)
				sfx.play("stomp", 2.0)
				sfx.play("perfect", -2.0, 0.0)
				hud.flash(0.3, Color(1.0, 0.7, 0.5))
				fx.burst(pos, 44, Color(0.65, 0.68, 0.76), 1200.0, 1.0, 6.0, 1400.0)
				fx.burst(pos, 18, HOT, 1300.0, 0.5, 4.0)
				fx.shards_burst(pos, 16, HOT, 700.0, 0.6, 8.0)
				fx.ring(pos, HOT, 520.0, 0.6, 10.0)
				fx.sprite(pos, 1, 520.0, 0.6)
			Ev.DEBRIS_LAND:
				shake = maxf(shake, 10.0)
				sfx.play("land", 2.0)
				fx.burst(pos, 20, Color(0.55, 0.57, 0.6, 0.8), 500.0, 0.6, 5.0, 900.0, Vector2.UP, PI * 0.45)
			Ev.WAKE:                             # 잠든 관측자가 깨어난다
				shake = maxf(shake, 18.0)
				sfx.play("open", 2.0, 0.0)
				sfx.play("stomp", -2.0)
				fx.ring(pos, Color(1.0, 0.8, 0.45), 900.0, 0.9, 10.0)
				hud.flash(0.12, Color(1.0, 0.85, 0.55))
			Ev.CORE_OPEN:                        # 모든 부위 파괴 → 가슴이 열린다
				tele.mark("core_open", run_time)
				hitstop = 0.25
				shake = 26.0
				sfx.play("stomp", 4.0)
				sfx.play("open", 2.0, 0.0)
				fx.shards_burst(pos, 16, HOT, 700.0, 0.8, 8.0)
				fx.ring(pos, HOT, 500.0, 0.6, 10.0)
				hud.flash(0.2, Color(1.0, 0.6, 0.4))
			Ev.REFLECT_HIT:                     # 반사된 탄이 표적에 닿음
				if state != State.PLAY:
					continue
				if boss.reflect_blocked(ev["hit"]):      # 닫힌 문에 튕김: 성공 타격음·폭발 없이 둔한 금속음과 강철 불꽃
					tele.add("shield_block")
					boss.shield_flash = 1.0
					boss.shield_hit_n = ev["hit"]["n"]
					sfx.play(boss.block_sound(), -4.0)
					fx.burst(pos, 8, Color(0.7, 0.75, 0.82), 520.0, 0.25, 2.5, 700.0)
					fx.ring(pos, Color(0.55, 0.6, 0.68, 0.9), 60.0, 0.25, 3.0, true)
					continue
				var rd: float = ev["dmg"]                # 잔탄 0.5 · 주탄 1 · 유도탄 3 (소수점은 모아서 준다)
				reflect_carry += rd
				var dmg := int(reflect_carry)
				reflect_carry -= dmg
				shake = maxf(shake, 6.0 + rd * 2.0)
				sfx.play("hit_light", -2.0)
				fx.burst(pos, int(5 + rd * 2), ICE, 600.0, 0.3, 2.5)
				fx.sprite(pos, 4, 90.0 + rd * 40.0, 0.25, false, ICE)
				if ev["hit"].get("shell", false):        # 되돌린 주포 탄: 크게 폭발한다 (푸른빛)
					hitstop = maxf(hitstop, 0.14)
					shake = maxf(shake, 30.0)
					sfx.play("break", 4.0)
					sfx.play("stomp", 0.0)
					fx.shards_burst(pos, 18, Color(0.55, 0.85, 1.0), 900.0, 0.6, 9.0)
					fx.ring(pos, Color(0.6, 0.9, 1.0), 520.0, 0.55, 12.0)
					fx.burst(pos, 24, Color(0.6, 0.9, 1.0), 1300.0, 0.5, 5.0)
					fx.sprite(pos, 1, 480.0, 0.6, false, ICE)
					hud.flash(0.14, Color(0.7, 0.9, 1.0))
				if dmg <= 0 or not boss.takes_reflect(ev["hit"]):
					continue
				dmg *= debug.dmg_mult()
				tele.hit("reflect", dmg)
				if boss.damage(ev["hit"], dmg):
					_core_destroyed(pos)
			Ev.PRESS:                           # 프레스가 정지선에 닿음
				shake = maxf(shake, 26.0)
				sfx.play("stomp", 6.0)
				sfx.play("break", 0.0, 0.06, _boss_sound("press"))
				fx.burst(Vector2(player.position.x, pos.y), 30, Color(0.7, 0.68, 0.64), 900.0, 0.6, 5.0, 1200.0, Vector2.DOWN, PI * 0.4)
			Ev.RING:                            # 동심원 파동 하나가 퍼지기 시작
				shake = maxf(shake, 8.0)
				sfx.play("beam", -4.0, 0.0, _boss_sound("ring"))
				hud.flash(0.06, Color(0.6, 0.1, 0.4))
			Ev.MINE:                            # 기뢰 폭발
				shake = maxf(shake, 8.0)
				sfx.play("stomp", -4.0)
				fx.burst(pos, 22, Color(1.0, 0.55, 0.25, 0.9), 700.0, 0.5, 4.0, 900.0, Vector2.UP, PI * 0.45)
				fx.ring(pos, Color(1.0, 0.5, 0.25, 0.7), 140.0, 0.3, 5.0)
			Ev.CORE_READY:
				shake = maxf(shake, 12.0)
				sfx.play("perfect", 0.0, 0.0)
				fx.ring(pos, Color(1.0, 0.45, 0.25), 320.0, 0.5, 8.0)


# ── player.gd 에서 호출 ───────────────────────────────
## kind: "dash"(일반 돌진, 청백·가볍게) / "charge"(차지 돌진, 주황·묵직하게)
func on_dash(pos: Vector2, dir: Vector2, kind := "dash") -> void:
	if kind == "dash": fx.mark("deflect", pos, 64.0, 0.16, Color(0.7, 0.95, 1.0), dir.angle())
	if kind == "charge" and player.sync_charge:    # 완전 동조 차지(4배): 고속 공명 청록 돌진 출발
		drive_from = pos
		sfx.play("dash_big", 4.0, 0.08)
		sfx.play("sync", 2.0, 0.0)
		shake = maxf(shake, 18.0)
		hud.warp(0.45)
		hud.flash(0.16, Color(0.72, 1.0, 1.0))
		fx.mark("deflect", pos, 110.0, 0.22, ICE, dir.angle())
		fx.burst(pos, 22, ICE, 1750.0, 0.38, 3.5, 0.0, -dir, 0.28)
		fx.arc(pos, Color(0.72, 1.0, 0.96), 130.0, dir.angle(), 2.1, 0.30, 7.0)
		return
	if kind == "charge" and player.buffed:         # 일반 동조 차지(2배): 청록 공명 돌진 출발
		drive_from = pos
		sfx.play("dash_big", 2.0, 0.06)
		sfx.play("sync", -2.0, 0.08)
		shake = maxf(shake, 12.0)
		hud.warp(0.24)
		hud.flash(0.08, Color(0.72, 1.0, 0.96))
		fx.mark("deflect", pos, 84.0, 0.18, ICE, dir.angle())
		fx.burst(pos, 15, ICE, 1250.0, 0.32, 3.0, 0.0, -dir, 0.28)
		fx.arc(pos, ICE, 96.0, dir.angle(), 2.0, 0.25, 5.0)
		return
	if kind == "charge":
		sfx.play("dash_big", 0.0)
		shake = maxf(shake, 8.0)
		fx.burst(pos, 11, HOT, 700.0, 0.35, 3.0, 0.0, -dir, 0.4)
		fx.ring(pos, HOT, 160.0, 0.3, 5.0)
	else:
		sfx.play("dash", -4.0)
		fx.burst(pos, 6, Color(0.6, 0.85, 1.0, 0.6), 420.0, 0.25, 2.0, 0.0, -dir, 0.4)


## 차지 완료
## 차지 완료: 짧은 슬로우 + 링 (조준 슬로우 중에는 조준이 우선)
func on_charged(pos: Vector2) -> void:
	sfx.play("charged", -2.0, 0.0)
	shake = maxf(shake, 4.0)
	slowmo = maxf(slowmo, CHARGED_SLOW)
	hud.warp(0.12)
	fx.ring(pos, HOT, 90.0, 0.25, 4.0)


## 스턴에서 회복: 다시 조종할 수 있다는 신호
func on_stun_recover(pos: Vector2) -> void:
	sfx.play("land", -2.0, 0.0)
	fx.ring(pos, Color(0.85, 0.95, 1.0), 70.0, 0.25, 4.0)


## 발판에서 첫 돌진 = 발사. 발판은 금이 가며 가라앉는다
func on_launch(pos: Vector2) -> void:
	plat_on = false
	plat_dir = 1.0
	shake = maxf(shake, 14.0)
	sfx.play("dash_big", 0.0, 0.0)
	fx.burst(pos + Vector2(0, 20), 40, Color(1.0, 0.6, 0.3), 900.0, 0.6, 4.0, 900.0, Vector2.DOWN, 0.9)
	fx.ring(pos, Color(0.85, 0.95, 1.0), 200.0, 0.35, 6.0)


## 용암에 빠짐: 목숨 하나를 잃고 시작 발판에서 재출격 (부순 부위는 그대로)
func on_lava(pos: Vector2) -> void:
	if state != State.PLAY:
		return
	if debug.god:                             # 디버그 무적: 빠지지 않고 튀어 오른다
		player.position.y = -60.0
		player.vel.y = -1400.0
		return
	tele.hurt_by("lava_fall", run_time, pos)
	_combo_break("hurt")
	_lose_residue()
	player.frozen = true
	player.visible = false
	lives -= 1
	heat = 0
	shake = 20.0
	hitstop = 0.1
	sfx.play("stomp", 2.0)
	sfx.play("break", 0.0)
	fx.burst(Vector2(pos.x, -10), 50, Color(1.0, 0.45, 0.15), 900.0, 0.9, 5.0, 1400.0, Vector2.UP, 0.7)
	fx.ring(Vector2(pos.x, -10), Color(1.0, 0.5, 0.2), 160.0, 0.4, 6.0)
	hud.flash(0.3, Color(1.0, 0.3, 0.1))
	if lives <= 0:
		_die()
	else:
		state = State.RESPAWN
		respawn_t = RESPAWN_DELAY


func _respawn() -> void:
	state = State.PLAY
	_raise_platform(false)
	player.reset(SPAWN, true)
	player.invuln = RESPAWN_INVULN
	sfx.play("land", 0.0)


## 퍼펙트 회피: 일반은 과하지 않게(짧은 슬로우, 옅은 틴트, 얇은 링 하나).
## strong(패리 불가 공격을 피함)은 확실히 더 크게 — 긴 슬로우, 금빛·청록 이중 링, 입자
func on_perfect_evade(pos: Vector2, strong := false) -> void:
	wingman_engage_t = WINGMAN_ENGAGE_TIME
	fx.mark("energy", pos, 68.0 if strong else 40.0, 0.2)
	tele.add("perfect_evade_strong" if strong else "perfect_evade")
	_combo_up("evade_strong" if strong else "evade")
	if strong:
		_gain_residue(pos)
	if player.stats.sync_clear:                  # 동조 코어: 기체 둘레의 적 탄이 사라진다
		var n: int = boss.shots.clear_near(pos, SYNC_CLEAR_R)
		if n > 0:
			fx.ring(pos, Color(0.5, 1.0, 0.88), SYNC_CLEAR_R, 0.35, 5.0)
	var mint := Color(0.5, 1.0, 0.88)
	if not strong:
		slowmo = maxf(slowmo, 0.25)
		hud.warp(0.25)
		sfx.play("sync", -8.0, 0.1)
		fx.ring(pos, mint, 90.0, 0.3, 2.0, true)
		fx.burst(pos, 6, Color(0.6, 1.0, 0.9), 320.0, 0.3, 2.0, 0.0, Vector2.ZERO, PI)
		return
	slowmo = maxf(slowmo, 0.5)
	hud.warp(0.5)
	shake = maxf(shake, 8.0)
	sfx.play("sync", 2.0, 0.0)
	sfx.play("perfect", -4.0, 0.0)
	fx.ring(pos, mint, 240.0, 0.45, 5.0, true)
	fx.burst(pos, 12, ICE, 600.0, 0.4, 2.5, 0.0, Vector2.ZERO, PI)


## 완전 동조로 보라 공격의 에너지를 빨아들임: 보라 → 청록 입자가 기체로 모여든다
func _absorb_beam_fx(at: Vector2) -> void:
	for k in 3:
		fx.ring(at, Color(0.6, 0.08, 0.36).lerp(Color(0.5, 1.0, 0.88), k / 2.0), 160.0 + 90.0 * k, 0.35 + 0.1 * k, 4.0, true)
	fx.burst(at, 20, Color(0.85, 0.5, 1.0), 500.0, 0.35, 3.0)


## 패리 돌진 종료(적중 또는 빗나감): 패리로 밀려난 팔은 바로 제자리로
## 동조 차지 종료(적중·빗나감): 출발점부터 청록 광선 궤적 (완전 동조는 더 굵고 길게)
func on_sync_charge_end(strong := true) -> void:
	fx.streak(drive_from, player.position, Color(0.6, 1.0, 0.95) if strong else ICE, 0.42 if strong else 0.28)


func on_power_dash_end(perfect := false) -> void:
	boss.release_stagger()
	if perfect:                                  # PERFECT 리버스 드라이브: 출발점부터 끝까지 뼈빛 잔상 궤적이 잠깐 남는다
		fx.streak(drive_from, player.position, HOT, 0.4)


func on_parry_launch(pos: Vector2, dir: Vector2) -> void:
	drive_from = pos
	if not player.perfect_dash:                 # 일반 패리 드라이브: 작게
		sfx.play("dash_big", -2.0, 0.0, "drive_launch")
		shake = maxf(shake, 6.0)
		fx.burst(pos, 6, HOT, 800.0, 0.3, 2.5, 0.0, -dir, 0.4)
		return
	sfx.play("dash_big", 4.0, 0.0, "drive_launch")
	shake = maxf(shake, 16.0)
	hud.flash(0.14, Color(1.0, 0.92, 0.75))
	fx.burst(pos, 20, HOT, 1500.0, 0.4, 3.5, 0.0, -dir, 0.4)
	fx.ring(pos, HOT, 200.0, 0.35, 7.0)


## 돌진 적중. kind: "dash"(피해 1, 가볍게) / "charge"(3, 주황) / "power"(패리 돌진 12·16, 크게)
## 텔레메트리: 적을 때린(막힌 것 포함) 직후 1초 안에 맞았는가 (무적이었는지와 함께)
func _tele_after_strike() -> void:
	if run_time - last_strike_t < 1.0:
		tele.add("hurt_after_strike")


func on_strike(hit: Dictionary, dmg: int, pos: Vector2, dir: Vector2, kind := "dash", buffed := false, strong := false) -> void:
	var contact := pos + dir * Player.RADIUS
	last_strike_t = run_time
	if hit.get("kind", "") == "core" and boss.core_sealed():   # 코어가 드러나는 중: 무적 (튕겨 나온다)
		_parry_push_feedback(contact, -dir)
		return
	if boss.blocks_strike(hit, kind, player.perfect_dash, strong):   # 방어막·결계: 튕겨 나온다 (크라켄 = 리버스 드라이브만, 결계 위성 = 완전 동조 차지·PERFECT 드라이브만 뚫는다)
		tele.add("shield_block")
		if "shield_flash" in boss:
			boss.shield_flash = 1.0
		if "shield_hit_n" in boss:
			boss.shield_hit_n = hit["n"]
		_parry_push_feedback(contact, -dir, boss.block_sound())
		return
	tele.hit(kind, dmg)
	wingman_engage_t = WINGMAN_ENGAGE_TIME
	if buffed:
		tele.add("sync_strong_hit" if strong else "sync_hit")
		_cure_heat(contact)                      # 동조 일격도 잔탄 긁힘 한 칸 치료 (리버스 드라이브와 같이)
		if player.stats.sync_clear and boss.shots.clear_small_near(contact, 180.0) > 0:
			fx.ring(contact, Color(0.5, 1.0, 0.88), 180.0, 0.28, 4.0)
	var tier := Hit.LIGHT
	if strong or (kind == "power" and player.perfect_dash):
		tier = Hit.MAX
	elif buffed:
		tier = Hit.HEAVY
	elif kind != "dash":
		tier = Hit.MEDIUM
	_blow(tier, contact, dir, strong or buffed)
	var act := kind                            # 점수를 받는 행동
	if strong: act = "sync_full"
	elif kind == "power": act = "drive_perfect" if player.perfect_dash else "drive"
	elif buffed: act = "sync"
	_combo_up(act)
	if strong:                                 # 완전 동조(4배): 패리의 묵직한 폭발과 다른 고속 청록 공명 관통·절단 연출
		_sync_pierce_impact(contact, dir, true)
	elif buffed:                               # 일반 동조(2배): 날카로운 청록 관통 충격파 + 화면 왜곡
		_sync_pierce_impact(contact, dir, false)
	elif tier != Hit.MAX:                      # 일반 돌진 / 일반 차지 / 일반 드라이브
		if kind == "dash":
			_hit_fx(contact, dir, 110.0, 0.0, 7)
		else:
			_hit_fx(contact, dir, 200.0, 150.0, 9, false)
	if tier == Hit.MAX:                        # 저격을 준비하던 시스템에 PERFECT 드라이브·완전 동조 일격: 저격이 끊긴다
		var muzzle: Vector2 = boss.jam_snipe(hit)
		if muzzle != Vector2.INF:
			tele.add("snipe_jam")
			fx.mark("smoke", muzzle, 170.0, 0.6)
	if (kind == "power" or kind == "charge") and hit.get("kind", "") != "shield" and thermal_ready():
		residue = 0
		hud.residue_heal = 1.0
		dmg += THERMAL_BONUS_DMG
		boss.shots.clear_small_near(contact, THERMAL_CLEAR_R)
		tele.add("thermal_burst")
		fx.ring(contact, HOT, THERMAL_CLEAR_R, 0.35, 8.0)
		fx.burst(contact, 18, HOT, 1200.0, 0.35, 4.0)
		shake = maxf(shake, 22.0)
		sfx.play("break", 2.0)
	dmg *= debug.dmg_mult()
	if boss.damage(hit, dmg):                  # 동력 코어가 부서짐 = 승리
		_core_destroyed(contact)
		return
	if kind == "power":
		_gale_wave(true)
	elif kind == "charge":
		_gale_wave(false)
	if kind == "charge" and player.stats.assault and hit.get("kind", "") != "shield" and not boss.dead and not boss.chase_on():
		_queue_aftershock(hit, contact, dir, 5 if buffed else 3, strong or buffed, false)
	match kind:
		"power" when not player.perfect_dash:    # 일반 패리 드라이브: 차지 강습 정도의 작은 타격
			_cure_heat(contact)
			sfx.play("hit_drive", 3.0)
		"power":                                 # PERFECT 리버스 드라이브: 가장 크게
			_cure_heat(contact)
			_perfect_impact(contact, dir)
			sfx.play("break", 4.0)
			sfx.play("perfect", 0.0)
			hud.flash(0.1, Color(1.0, 0.9, 0.7))
		"charge":
			hud.flash(0.08, Color(1.0, 0.95, 0.85))
			sfx.play("hit_charge", 3.0)
		_:                                     # 일반 돌진: 피해가 들어가고 있다는 확실한 피드백 (파열·파편·불꽃·플래시)
			hud.flash(0.05, Color(0.85, 0.93, 1.0))
			sfx.play("hit_light", 0.0)


## 동조 일격 전용 타격감: 패리(묵직한 폭발)와 다르게 표적을 뚫고 베어 가르는 고속 청록 관통·공명 충격파
func _sync_pierce_impact(at: Vector2, dir: Vector2, strong: bool) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.01 else Vector2.UP
	var back_len := 260.0 if strong else 170.0
	var thru_len := 380.0 if strong else 230.0
	fx.streak(at - d * back_len, at + d * thru_len, Color(0.7, 1.0, 0.98) if strong else ICE, 0.42 if strong else 0.28)
	fx.arc(at, Color(0.75, 1.0, 1.0), 170.0 if strong else 115.0, d.angle(), 2.4 if strong else 2.1, 0.34 if strong else 0.26, 9.0 if strong else 6.0)
	fx.sprite(at, 4, 340.0 if strong else 240.0, 0.34 if strong else 0.24, false, ICE)
	fx.burst(at, 20 if strong else 13, ICE, 1850.0 if strong else 1350.0, 0.34, 3.5, 0.0, d, 0.24)
	fx.burst(at, 10 if strong else 6, Color(0.78, 1.0, 1.0), 1300.0 if strong else 950.0, 0.26, 3.0, 0.0, -d, 0.24)
	if strong:
		fx.ring(at, Color(0.65, 1.0, 0.95), 320.0, 0.36, 7.0, true)
		hud.warp(0.55)
		hud.flash(0.24, Color(0.75, 1.0, 1.0))
		sfx.play("sync", 4.0, 0.0)
		sfx.play("hit_perfect", 5.0, 0.10)
		sfx.play("dash_big", 2.0, 0.15)
	else:
		hud.warp(0.32)
		hud.flash(0.12, Color(0.72, 1.0, 0.96))
		sfx.play("sync", 2.0, 0.06)
		sfx.play("hit_drive", 2.0, 0.12)


## 코어 파괴 = 승리
func _core_destroyed(pos: Vector2) -> void:
	pending_release.clear()
	fx.sprite(pos, 1, 580.0, 0.65)
	fx.mark("smoke", pos, 260.0, 0.8)
	tele.mark("core", run_time)
	var stage_id: String = Stages.LIST[stage_idx]["id"]
	var extra := Score.bonus(run_time, lives, player.stats.shield_cells, hits_taken)
	var eval := Score.evaluate(stage_id, score, run_time, lives, player.stats.shield_cells, hits_taken)
	score_total = score + extra["time"] + extra["shield"] + extra["no_hit"]
	tele.finish("win", run_time, lives, _tele_extra())
	state = State.WON
	player.frozen = true
	player.vel = Vector2.ZERO
	boss.die()
	hitstop = 0.3
	slowmo = 1.5
	shake = 26.0
	hud.flash(0.5, Color(1.0, 0.85, 0.7))
	fx.burst(pos, 40, HOT, 1400.0, 0.9, 5.0)
	fx.ring(pos, HOT, 500.0, 0.8, 10.0)
	sfx.play("perfect", -6.0, 0.0)
	sfx.play("win", 0.0, 0.0)
	var before: float = profile.best_time(stage_idx)
	var top: int = profile.best_score(stage_idx)
	var got: Dictionary = profile.record_clear(stage_idx, run_time, score_total)
	var record: bool = got["record"] and not got["first"]
	hud.banner(Loc.t("코어 에너지 확보"), "win", {"time": run_time, "record": record, "best": before if record else profile.best_time(stage_idx), "lives": lives, "core": got["core"],
		"score": score, "combo": combo_best, "bonus": extra, "total": score_total, "top": top, "score_record": got["score_record"], "rank": eval["rank"], "grades": eval, "demo_end": got.get("demo_end", false)})

func _die() -> void:
	tele.finish("dead", run_time, lives, _tele_extra())
	state = State.DEAD
	sfx.fade_combat()
	sfx.play_cue("defeat")
	dead_t = 2.5
	hud.banner(Loc.t("기체 손실"), "loss")
