extends SceneTree
# dash-rework: 무제한 돌진(쿨다운) / 차지 / 반사 / 받아치기 / 팔 패리 / 접촉 피해 / 코어

var main
var fails := 0
var started := false
const DT := 1.0 / 60.0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)


func _process(_d: float) -> bool:
	if started:
		return false
	started = true
	_run()
	_observer_pair_test()
	_hold_test()
	_sync_test()
	_meta_test()
	_fortress_test()
	_v034_test()
	_v035_test()
	_volley_test()
	_snipe_jam_test()
	_v036_test()
	_v037_test()
	_v038_test()
	_v039_test()
	_v042_test()
	_v044_test()
	_v047_test()
	_i18n_test()
	_zone_test()
	_title_test()
	_pattern_choice_test()
	_telemetry_test()
	_satellite_test()
	_carrier_test()
	_carrier_combo_test()
	_v0125_test()
	_reactor_test()
	_camera_test()
	_feedback_art_test()
	_impact_test()
	_combo_test()
	_score_test()
	_core_rework_test()
	_midboss_purple_test()
	print("FAILS ", fails)
	quit(fails)
	return false


func _step(n: int) -> void:
	for i in n:
		main._physics_process(DT)


func _feedback_art_test() -> void:
	main.start_stage(0)
	var p = main.player
	var at := Vector2(0,-1800)
	_air(at)
	main.fx.clear()
	main._parry_feedback(at,false,{"pos":at})
	_check("normal parry retains radial rays",main.fx.rays.size()==12)
	main.fx.clear()
	main._parry_feedback(at,true,{"pos":at})
	_check("perfect parry retains stronger radial rays",main.fx.rays.size()==18)
	_check("parry art stays white and bone",_hit_art_ok(30))
	var max_sizes: Array[float] = []
	for kind in ["dash","charge","power"]:
		_air(at)
		main.fx.clear()
		p.perfect_dash = kind=="power"
		main.on_strike({"kind":"part","idx":0,"n":Vector2.UP},1,at,Vector2.RIGHT,kind)
		_check(kind+" enemy hit does not use parry rays",main.fx.rays.is_empty())
		_check(kind+" hit art is one shape, one ring, few sparks, no shot colours",_hit_art_ok(46) and main.fx.sprites.size()==1)
		var max_size := 0.0
		for sp in main.fx.sprites:
			if sp["kind"]==4: max_size = maxf(max_size,sp["size"])
		max_sizes.append(max_size)
		_check(kind+" hit includes explosion",max_size>0)
	_check("stronger hits have larger explosions",max_sizes[0]<max_sizes[1] and max_sizes[1]<max_sizes[2])
	main.fx.clear()
	main._clash_fx(at,Vector2.RIGHT)
	_check("clash art is one shape and one ring",_hit_art_ok(20) and main.fx.sprites.size()==1)
	main.fx.clear()
	main._perfect_impact(at,Vector2.RIGHT,true)
	_check("sync hit art is cyan",_hit_art_ok(24) and main.fx.sprites.size()==1 and main.fx.rings.all(func(r): return r["color"]==main.ICE))
	main.fx.clear()
	main.boss.damage_part(1,999)
	main._drain_boss_events()
	_check("part destruction does not use parry rays",main.fx.rays.is_empty() and not main.fx.sprites.is_empty())


## 타격 그림 규칙(docs/RULES.md): 고리는 하나까지, 조각은 max_parts 까지, 탄 색(금·주황·보라)은 없다. 붉은 기가 푸른 기보다 뚜렷하면 금·주황으로 본다
func _hit_art_ok(max_parts: int) -> bool:
	var fx = main.fx
	if fx.rings.size() > 1 or fx.parts.size() > max_parts:
		return false
	for e in fx.rings+fx.parts+fx.rays:
		var c: Color = e["color"]
		if c.r-c.b > 0.2 or (c.b-c.g > 0.12 and c.r > c.g):
			return false
	return fx.sprites.all(func(sp): return sp["kind"]!=2 and sp["delay"]==0.0)


## 콤보: 피해·패리·요격으로 오르고, 5초 비거나 맞으면 끊긴다. 막힌 공격은 세지 않고, 조준·멈춤 중에는 시간이 멈춘다
func _combo_test() -> void:
	main.start_stage(2)
	var p = main.player
	var b = main.boss
	_air(Vector2(0, -1500))
	var hit := {"kind": "part", "idx": 0, "n": Vector2.UP}
	_check("combo starts at zero", main.combo == 0)
	main.on_strike(hit, 1, Vector2(0, -1700), Vector2.RIGHT, "dash")
	main._parry_feedback(p.position, false, {"pos": p.position + Vector2(40, 0), "r": 10.0})
	_check("strike and parry each add one (%d)" % main.combo, main.combo == 2)
	main.on_strike({"kind": "shield", "n": Vector2.UP}, 1, Vector2(0, -1700), Vector2.RIGHT, "dash")
	_check("blocked strike does not count", main.combo == 2)
	var left: float = main.combo_t
	main.hitstop = 0.1
	_step(5)
	_check("combo time stands still in hitstop", main.combo_t == left)
	main.hitstop = 0.0
	p.aim_phase = true
	p.aim_left = 1.0
	_step(5)
	_check("combo time stands still while aiming", main.combo_t == left)
	p.aim_phase = false
	b.phase = 2
	main._step_combo(1.0)
	_check("combo time stands still while the core is sealed", main.combo_t == left)
	b.phase = 1
	main._step_combo(4.9)
	_check("combo survives 4.9 s", main.combo == 2)
	main._step_combo(0.2)
	_check("combo breaks after 5 s", main.combo == 0 and main.combo_best == 2)
	for i in 3:
		main.on_strike(hit, 1, Vector2(0, -1700), Vector2.RIGHT, "dash")
	main.hurt_player(Vector2.UP)
	_check("getting hit breaks the combo", main.combo == 0 and main.combo_best == 3)
	main.reset_run()
	_check("a new run clears the combo", main.combo == 0 and main.combo_best == 0)


## 점수: 행동 기본점 × 콤보 배율, 방어만 이어 가면 세 번까지, 처리하면 보너스. 전투에는 영향이 없다
func _score_test() -> void:
	var Score = main.Score
	main.start_stage(2)
	var p = main.player
	var b = main.boss
	_air(Vector2(0, -1500))
	var hit := {"kind": "part", "idx": 0, "n": Vector2.UP}
	var at := Vector2(0, -1700)
	var hb := {"pos": p.position + Vector2(40, 0), "r": 10.0}
	_check("score starts at zero", main.score == 0 and main.score_total == 0)
	main.on_strike(hit, 1, at, Vector2.RIGHT, "dash")
	_check("a dash gives 50 (%d)" % main.score, main.score == 50)
	main.on_strike(hit, 1, at, Vector2.RIGHT, "charge")
	_check("a charge gives 200 (%d)" % main.score, main.score == 250)
	main.on_strike({"kind": "shield", "n": Vector2.UP}, 1, at, Vector2.RIGHT, "dash")
	_check("a blocked strike gives nothing", main.score == 250)
	p.perfect_dash = false
	main.on_strike(hit, 1, at, Vector2.RIGHT, "power")
	p.perfect_dash = true
	main.on_strike(hit, 1, at, Vector2.RIGHT, "power")
	p.perfect_dash = false
	_check("a drive gives 400 and a PERFECT drive 800 (%d)" % main.score, main.score == 250 + 400 + 800 and main.combo == 4)
	main.on_strike(hit, 1, at, Vector2.RIGHT, "dash")
	_check("the fifth combo doubles its own points (%d)" % main.score, main.score == 1450 + 100)
	var now: int = main.score
	for i in 5: main._parry_feedback(p.position, false, hb)
	_check("defence alone is paid three times in a row, the combo still rises (%d, combo %d)" % [main.score - now, main.combo], main.score - now >= 3 * 400 and main.score - now <= 3 * 600 and main.combo == 10)
	now = main.score
	main.on_perfect_evade(p.position, false)
	_check("an evade counts as defence too", main.score == now)
	main.on_strike(hit, 1, at, Vector2.RIGHT, "dash")
	now = main.score
	main._parry_feedback(p.position, true, hb)
	_check("a hit opens defence points again: PERFECT parry 500 at x3 (%d)" % (main.score - now), main.score - now == 1500)
	now = main.score
	var held: int = main.combo
	main.on_perfect_evade(p.position, true)
	_check("a strong evade pays 400 at x3 and raises the combo (%d, combo %d->%d)" % [main.score - now, held, main.combo], main.score - now == 1200 and main.combo == held + 1)
	now = main.score
	main.hurt_player(Vector2.UP)
	_check("getting hit keeps the score and drops the multiplier", main.score == now and Score.mult(main.combo) == 1)
	_check("multiplier steps", [0, 4, 5, 9, 10, 19, 20, 29, 30, 200].map(func(n: int) -> int: return Score.mult(n)) == [1, 1, 2, 2, 3, 3, 4, 4, 5, 5])
	var e: Dictionary = Score.bonus(90.0, 2, 3)
	var full: Dictionary = Score.bonus(200.0, 3, 3)
	_check("clear bonus: time, shields, no damage (%s / %s)" % [e, full], e == {"time": 24000, "shield": 10000, "no_hit": 0} and full == {"time": 0, "shield": 15000, "no_hit": 20000})
	_check("rank by stage", Score.rank("observer", 110000) == "S" and Score.rank("fortress", 110000) == "B" and Score.rank("kraken", 105000) == "A" and Score.rank("kraken", 1000) == "C")
	var ev_clean: Dictionary = Score.evaluate("fortress", 45000, 95.0, 3, 3, 0)
	var ev_fast1: Dictionary = Score.evaluate("bird", 82000, 80.0, 2, 3, 1)
	var ev_slow: Dictionary = Score.evaluate("kraken", 18000, 190.0, 1, 3, 2)
	_check("3-axis evaluate: clean no-hit S, fast stylish 1-hit S, slow sloppy C (%s / %s / %s)" % [ev_clean, ev_fast1, ev_slow],
		ev_clean["rank"] == "S" and ev_clean["survival"] == "S" and ev_fast1["rank"] == "S" and ev_fast1["speed"] == "S" and ev_fast1["style"] == "S" and ev_slow["rank"] == "C")
	_check("thousands separators", Score.comma(0) == "0" and Score.comma(950) == "950" and Score.comma(1234567) == "1,234,567")
	main.reset_run()
	_check("a new run clears the score", main.score == 0 and main.guard_n == 0 and main.hud.points.feed.is_empty() and main.hud.points.shown == 0.0)
	main.hud.gain("dash", 50)
	main.score = 50
	for i in 200: main.hud.step(1.0 / 60.0)
	_check("score effects return to rest", main.hud.points.shown == 50.0 and main.hud.points.feed.is_empty() and main.hud.points.hop == 0.0 and main.hud.points.up == 0.0)
	_check("the score panel rests one step dimmer after a gain", main.hud.points.lit == 0.0)
	var Panel_ := preload("res://scripts/score_hud.gd")
	var PUi := preload("res://scripts/pixel_ui.gd")
	var widest := 0.0
	for lang in ["ko", "en"]:
		main.Loc.set_lang(lang)
		for k in main.Score.NAMES: widest = maxf(widest, PUi.width(main.Loc.t(main.Score.NAMES[k]) + "  +10,000", true) + 12.0)
	main.Loc.set_lang("ko")
	_check("score lines stay inside the top-right corner (%d)" % widest, widest <= Panel_.WIDE and Panel_.digits_width(9999999) + 10.0 <= Panel_.WIDE)
	_check("score sparks are bone, never bullet colours", Panel_.SPARK.all(func(c: Color) -> bool: return c in preload("res://scripts/dot_palette.gd").BONE))
	var shots_view: Array = main.get_children().filter(func(c: Node) -> bool: return c.get("paint") == "draw_shots")
	_check("the score line is drawn under the bullets and warnings", shots_view.size() == 1 and main.score_line.get_index() < shots_view[0].get_index() and main.score_line.get_index() < main.boss_front.get_parent().get_index() and main.score_line.z_index == 0)
	var keep: Dictionary = main.profile.top.duplicate()
	main.profile.top.clear()
	main.hits_taken = 0
	main.run_time = 100.0
	main.score = 5000
	main._core_destroyed(at)
	var want: int = 5000 + 20000 + main.lives * 5000 + 20000
	_check("a clear adds the bonus and records the best score (%d / %d)" % [main.score_total, want], main.score_total == want and main.profile.best_score(2) == want and main.hud.result["total"] == want and main._tele_extra()["score_total"] == want)
	main.profile.top = keep
	main.start_stage(0)


## 타격감: 멈춤 중에도 불꽃은 움직이고, 밀림·흔들림·반동은 그림만 움직였다가 정확히 제자리로 돌아온다
func _impact_test() -> void:
	main.start_stage(0)
	var p = main.player
	var b = main.boss
	_air(Vector2(0, -1500))
	b.shots.spawn(Vector2(600, -1500), Vector2(-100, 0), 9.0)
	var hit := {"kind": "part", "idx": 0, "n": Vector2.UP}
	var last := 0.0
	for k in [["dash", false], ["charge", false], ["power", true]]:
		main.hitstop = 0.0
		p.perfect_dash = k[1]
		main.on_strike(hit, 1, Vector2(0, -1700), Vector2.RIGHT, k[0])
		_check("stronger %s hit stops longer (%.2f)" % [k[0], main.hitstop], main.hitstop > last and main.hitstop <= 0.15)
		last = main.hitstop
	var boxes := str(b.part_pos(0)) + str(b.target_pos(p.position))
	var ship: Vector2 = p.position
	var bt: float = b.t
	var shot: Vector2 = b.shots.pos[0]
	var chunk: Vector2 = main.fx.chunks[0]["pos"]
	_step(4)
	_check("hitstop freezes ship, boss and bullets", p.position == ship and b.t == bt and b.shots.pos[0] == shot)
	_check("debris keeps flying through hitstop, away from the hit", (main.fx.chunks[0]["pos"] as Vector2).x < chunk.x - 20.0)
	_check("camera is pushed along the hit (%s)" % main.kick, main.kick.x > 20.0)
	_check("boss picture recoils but its hit spots do not move (%s)" % b.position, b.position.x > 20.0 and boxes == str(b.part_pos(0)) + str(b.target_pos(p.position)))
	_step(120)
	_check("kick, shake and recoil return to exactly zero", main.cam.offset == Vector2.ZERO and main.kick == Vector2.ZERO and main.shake == 0.0 and b.recoil == Vector2.ZERO and b.self_modulate == Color.WHITE)
	_check("debris is gone", main.fx.chunks.is_empty())


func _air(pos: Vector2) -> void:
	main.reset_run()
	if main.boss.has_method("wake"):                 # 관측자는 잠든 채 시작한다 (어깨포 꺼짐): 규칙 시험은 깨어난 상태에서
		main.boss.wake()
		main.boss.wake_k = 1.0
	main.boss.next_t = 99.0
	main.player.reset(pos, false)
	main.player.aim = Vector2.RIGHT


## 관측자 대검 긋기를 원하는 단계·각도로 바로 세운다 (회전축 SWORD_PIV 고정)
const SWORD_PIV := Vector2(-300, -1900)
func _swing(ph: String, tt: float, th0: float, th1: float) -> void:
	var b = main.boss
	var sw = b.Greatsword.new()
	b.start_attack(sw)
	sw.piv = SWORD_PIV
	sw.phase = ph
	sw.t = tt
	sw.th0 = th0
	sw.th1 = th1
	sw.th = th0
	b.sword_piv = SWORD_PIV
	b.sword_ang = th0
	sw.from_piv = SWORD_PIV
	sw.from_ang = th0


## 쳐낸 대검이 코어에 닿을 때까지
func _fling() -> void:
	for k in 180:
		if _ph() != "fling":
			break
		_step(1)


func _ph() -> String:
	var a = main.boss.atk
	return "" if a == null else a.phase


func _check(name: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)
	if not ok:
		fails += 1


## 마우스가 (0,0)이라 매 프레임 조준이 덮어써지므로, 돌진은 직접 방향을 정해 쏜다
func _dash_dir(kind: String, d: Vector2) -> void:
	var p = main.player
	p.aim = d.normalized()
	p._dash(kind)


func _run() -> void:
	var b = main.boss
	var p = main.player
	main.aim_test = Vector2.ZERO

	_check("numbers (cd %.2f, dmg %d/%d/%d/%d, part %d, core %d)" % [p.stats.dash_cooldown, p.DASH_DAMAGE, p.stats.charge_damage, p.stats.power_damage, p.stats.clash_damage, b.PART_HP, b.core.CORE_HP],
		absf(p.stats.dash_cooldown - 0.9) < 0.001 and p.DASH_DAMAGE == 1 and p.stats.charge_damage == 3 and p.stats.power_damage == 8 and p.stats.power_damage_perfect == 16 and p.stats.clash_damage == 8 and b.PART_HP == 30 and b.ARMOR_HP == 240 and b.core.CORE_HP == 1)

	# ── 돌진: 짧게 = 돌진, 쿨다운 ──
	_air(Vector2(-900, -1500))
	main._dash_input(true)
	_step(2)
	main._dash_input(false)
	_check("tap -> dash", p.dash_kind == "dash" and p.dash_t > 0.0 and absf(p.dash_cd - p.stats.dash_cooldown) < 0.05)
	_step(int(0.3 / DT))
	main._dash_input(true)
	main._dash_input(false)
	_check("tap during long cooldown ignored (cd %.2f)" % p.dash_cd, p.dash_t <= 0.0 and p.pending_kind == "")
	_step(int((p.dash_cd - 0.1) / DT))
	main._dash_input(true)
	main._dash_input(false)
	_check("tap near end of cooldown buffered", p.pending_kind == "dash")
	_step(8)
	_check("buffered dash fires when ready", p.dash_kind == "dash" and p.dash_t > 0.0)
	_check("unlimited: no gauge left in player", not ("gauge" in p))
	# 짧게 누르는 연속 돌진: 카메라 줌이 거의 변하지 않는다
	_air(Vector2(-900, -1500))
	main.cam.zoom = Vector2(main.CAM_ZOOM, main.CAM_ZOOM)
	var zmin := 9.0
	var zmax := 0.0
	for k in 6:
		main._dash_input(true)
		_step(6)
		main._dash_input(false)
		_step(40)
		zmin = minf(zmin, main.cam.zoom.x)
		zmax = maxf(zmax, main.cam.zoom.x)
	_check("tap dashes don't pump the camera zoom (%.3f..%.3f)" % [zmin, zmax], zmax - zmin < 0.01)

	# 위쪽 관성은 남기지 않는다
	_air(Vector2(-900, -1500))
	_dash_dir("dash", Vector2.UP)
	_step(int(0.3 / DT))
	_check("up dash keeps momentum (vy %.0f)" % p.vel.y, p.dash_t <= 0.0 and p.vel.y < -300.0)

	# ── 차지 ──
	_air(Vector2(-900, -1500))
	main._dash_input(true)
	_step(int(0.7 / DT))
	_check("hold -> charged", p.is_charged())
	main._dash_input(false)
	_check("release charged -> charge dash", p.dash_kind == "charge")
	_air(Vector2(-900, -1500))
	main._dash_input(true)
	_step(int(0.3 / DT))
	main._dash_input(false)
	_check("partial charge release -> normal dash", p.dash_kind == "dash")
	# 쿨다운 중 다 모은 차지는 쿨다운이 끝나면 나간다
	_air(Vector2(-900, -1500))
	p.dash_cd = 0.6
	main._dash_input(true)
	p.dash_cd = 0.6
	_step(int(0.62 / DT))
	main._dash_input(false)
	_check("charged release during cooldown is kept (pending %s)" % p.pending_kind, p.pending_kind == "charge" or p.dash_kind == "charge")
	_step(int(0.2 / DT))
	_check("pending charge fires after cooldown", p.dash_kind == "charge" or p.charge_t > 0.0)
	# 시험판: 차지 강습 뒤 바로 모을 수 있지만, 빗나간 뒤 돌진 쿨다운은 그대로다.
	_air(Vector2(-900, -1500))
	_dash_dir("charge", Vector2.RIGHT)
	_check("trial charge has no separate cooldown but keeps dash cooldown", p.charge_cd == 0.0 and is_equal_approx(p.dash_cd, p.stats.dash_cooldown))
	main._dash_input(true)
	_step(int(0.3 / DT))
	_check("next charge builds immediately but still needs the normal hold", p.charge_t > 0.0 and not p.is_charged())
	_step(int(0.32 / DT))
	_check("next charge completes while dash cooldown is still running", p.is_charged() and p.dash_cd > 0.0)
	main._dash_input(false)
	_check("ready charge waits for the remaining dash cooldown", p.pending_kind == "charge" and p.dash_t <= 0.0)
	_step(int(0.35 / DT))
	_check("queued charge launches once the dash cooldown ends", p.dash_kind == "charge" and p.dash_t > 0.0)
	# 1.2초 비교 수치를 넣어도 기존 대기 규칙이 작동하는지 확인한다.
	var trial_stats: Resource = p.stats
	p.stats = trial_stats.duplicate()
	p.stats.charge_cooldown = 1.2
	_air(Vector2(-900, -1500))
	_dash_dir("charge", Vector2.RIGHT)
	_check("charge sets charge cooldown (%.2f)" % p.charge_cd, absf(p.charge_cd - p.stats.charge_cooldown) < 0.01 and p.stats.charge_cooldown >= 1.0)
	_step(int(0.75 / DT))
	main._dash_input(true)
	_step(int(0.62 / DT))
	_check("charge not complete during charge cooldown (cd %.2f, t %.2f)" % [p.charge_cd, p.charge_t], not p.is_charged())
	main._dash_input(false)
	_check("early release during charge cooldown -> normal dash", p.dash_kind == "dash")
	_air(Vector2(-900, -1500))
	_dash_dir("charge", Vector2.RIGHT)
	_step(int(0.75 / DT))
	main._dash_input(true)
	_check("no charge hover while charge cooldown runs (t %.2f)" % p.charge_t, p.charge_t == 0.0 and not p.is_hovering_charge())
	_step(int((p.charge_cd + 0.1) / DT))
	_check("charge starts only after charge cooldown (t %.2f)" % p.charge_t, not p.is_charged() and p.charge_t > 0.0)
	_step(int(p.charge_need() / DT))
	_check("then completes after a full charge time", p.is_charged())
	main._dash_input(false)
	_check("then fires a charge assault", p.dash_kind == "charge")
	p.stats = trial_stats

	# ── 타격 + 솟구침 (v0.6 방식) ──
	var pp: Vector2 = b.part_pos(0)
	_air(pp + Vector2(-140, 0))
	_dash_dir("dash", Vector2.RIGHT)
	var cd_before: float = p.dash_cd
	_step(6)
	_check("dash hit part: 1 dmg (hp %d)" % b.part_hp[0], b.part_hp[0] == b.PART_HP - 1)
	_check("rises a little after a side hit (vy %.0f, up=%.0f)" % [p.vel.y, p.stats.bounce_up], p.vel.y < -p.stats.bounce_up * 0.3 and p.vel.y > -p.stats.bounce_up * 0.9)
	_check("knocked back the way it came (vx %.0f)" % p.vel.x, p.vel.x < -500.0)
	_check("cooldown not reset on hit (cd %.2f)" % p.dash_cd, p.dash_cd > 0.4 and p.dash_cd <= cd_before)
	_check("bounce height reduced vs v0.6 (1050 -> %.0f)" % p.stats.bounce_up, p.stats.bounce_up < 1050.0 and p.stats.bounce_up >= 800.0)
	_air(pp + Vector2(0, 140))
	_dash_dir("dash", Vector2.UP)
	_step(6)
	_check("hit from below knocks the ship back down, away from the target (vy %.0f)" % p.vel.y, p.vel.y > 300.0)
	_air(pp + Vector2(0, -140))
	_dash_dir("dash", Vector2.DOWN)
	_step(6)
	_check("hit from above bounces up no harder than other directions (|v| %.0f, up=%.0f)" % [p.vel.length(), p.stats.bounce_up], p.vel.y < -300.0 and p.vel.length() <= p.stats.bounce_up * 1.1)
	_air(pp + Vector2(-140, 0))
	main.aim_test = Vector2(1, 0) * 160.0
	_dash_dir("dash", Vector2.RIGHT)
	_step(6)
	_check("mouse still on the target does not pull the bounce back in (vx %.0f)" % p.vel.x, p.vel.x < -500.0)
	main.aim_test = Vector2.ZERO
	_air(pp + Vector2(-140, 0))
	main.aim_test = Vector2(-1, 0) * 160.0
	_dash_dir("dash", Vector2.RIGHT)
	_step(6)
	_check("steering away with the mouse adds to the bounce (vx %.0f)" % p.vel.x, p.vel.x < -900.0)
	main.aim_test = Vector2(-1, 0) * 160.0
	_air(pp + Vector2(-140, 0))
	_dash_dir("dash", Vector2.RIGHT)
	_step(6)
	_check("steer other way (vx %.0f)" % p.vel.x, p.vel.x < -800.0)
	main.aim_test = Vector2.ZERO
	_air(pp + Vector2(-140, 0))
	_dash_dir("dash", Vector2.RIGHT)
	_step(6)
	var vy_dash: float = p.vel.y
	_air(pp + Vector2(-160, 0))
	_dash_dir("charge", Vector2.RIGHT)
	_step(6)
	_check("charge rises higher than dash (%.0f vs %.0f)" % [p.vel.y, vy_dash], p.vel.y < vy_dash)

	_air(pp + Vector2(-160, 0))
	_dash_dir("charge", Vector2.RIGHT)
	_step(6)
	_check("charge hit: 3 dmg (hp %d)" % b.part_hp[0], b.part_hp[0] == b.PART_HP - 3)
	_air(pp + Vector2(-160, 0))
	p.buffed = true
	_dash_dir("charge", Vector2.RIGHT)
	_step(6)
	_check("buffed charge: x2 = 6 (hp %d)" % b.part_hp[0], b.part_hp[0] == b.PART_HP - 6 and not p.buffed)
	_air(pp + Vector2(-200, 0))
	p.aim_phase = true
	p.aim_perfect = false
	p.aim = Vector2.RIGHT
	p.launch_parry_dash()
	_step(6)
	_check("normal parry drive: 8 dmg (hp %d)" % b.part_hp[0], b.part_hp[0] == b.PART_HP - 8)
	_check("normal parry drive: short invulnerability after the hit (shield %.2f)" % p.shield_t, p.shield_t > 0.0 and p.shield_t <= p.NORMAL_DRIVE_SHIELD + 0.001)
	_air(pp + Vector2(-200, 0))
	p.aim_phase = true
	p.aim_perfect = true
	p.aim = Vector2.RIGHT
	p.launch_parry_dash()
	_step(6)
	_check("PERFECT parry drive: 16 dmg + strike shield (hp %d, shield %.2f)" % [b.part_hp[0], p.shield_t], b.part_hp[0] == b.PART_HP - 16 and p.shield_t > 0.0)
	_check("part damage stage 1 at 60%% (stage %d)" % b.part_stage[0], b.part_stage[0] >= 1)
	_air(pp + Vector2(-600, 0))                           # 반사탄 피해: 잔탄 0.5 · 주탄 1 · 유도탄 3 (소수점은 모아서)
	var rhit: Dictionary = b.strike_hit(b.part_pos(0), 20.0)
	for k in 3:
		b.emit(b.Ev.REFLECT_HIT, b.part_pos(0), {"hit": rhit, "dmg": b.shots.REFLECT_DMG[b.shots.Kind.SMALL]})
	main._drain_boss_events()
	_check("reflected small bullets deal 0.5 each, carried over (hp %d, carry %.1f)" % [b.part_hp[0], main.reflect_carry], b.part_hp[0] == b.PART_HP - 1 and absf(main.reflect_carry - 0.5) < 0.01 and b.shots.REFLECT_DMG == [1.0, 1.0, 0.5, 3.0, 3.0, 0.0])

	# ── 접촉: 돌진 중이 아니면 표적을 통과한다 (충돌·피해·스턴 없음) ──
	_air(pp + Vector2(-90, 0))
	p.vel = Vector2(600, 0)
	var lives0: int = main.lives
	var hp_c: int = b.part_hp[0]
	_step(30)
	_check("no contact: passes through target (x %.0f, lives %d, stun %.2f)" % [p.position.x, main.lives, p.stun], p.position.x > pp.x + 40.0 and main.lives == lives0 and p.stun <= 0.0 and b.part_hp[0] == hp_c)
	_air(b.HEART_POS + Vector2(-380, 0))
	p.vel = Vector2(600, 0)
	_step(60)
	_check("no contact with core shell either (lives %d)" % main.lives, main.lives == main.player.stats.shield_cells and p.stun <= 0.0)

	# ── 퍼펙트 회피 (보라 공격 전용: 보라 탄 = 일반 동조 2배, 금탄·잔탄은 무적 통과만) ──
	_air(Vector2(-700, -1500))
	_dash_dir("dash", Vector2.RIGHT)
	b.shots.spawn(p.position + Vector2(20, 0), Vector2.ZERO, 5.0, 0.0, 0.0, b.shots.Kind.BOLT)
	b.shots.spawn(p.position + Vector2(24, 0), Vector2.ZERO, 5.0, 0.0, 0.0, b.shots.Kind.SMALL)
	main.slowmo = 0.0
	_step(1)
	_check("gold/small graze does not trigger sync", not p.buffed and main.slowmo <= 0.0)
	_air(Vector2(-700, -1500))
	_dash_dir("dash", Vector2.RIGHT)
	b.shots.spawn(p.position + Vector2(20, 0), Vector2.ZERO, 5.0, 0.0, 0.0, b.shots.Kind.PURPLE)
	_step(1)
	_check("perfect evade: buff, cd reset to dash end", p.buffed and p.dash_cd <= p.dash_t + 0.001 and main.slowmo > 0.0)
	_check("buffed charge needs half time", is_equal_approx(p.charge_need(), p.stats.charge_time * 0.5))
	_air(Vector2(-700, -1500))
	_dash_dir("dash", Vector2.RIGHT)
	_step(int(0.15 / DT))
	b.shots.clear()
	b.shots.spawn(p.position, Vector2.ZERO, 5.0, 0.0, 0.0, b.shots.Kind.PURPLE)
	main.slowmo = 0.0
	_step(1)
	_check("late graze: no reward, no slowmo", not p.buffed and main.slowmo <= 0.0)

	# ── 패리 불가(방패 동심원) 퍼펙트 회피 = 강한 버프 4배 ──
	_air(Vector2(-300, -1500))
	_dash_dir("dash", Vector2.RIGHT)
	var bm = b.Rings.new(b.shield_center())
	b.start_attack(bm)
	bm.t = bm.wind + 400.0 / bm.SPEED
	p.position = bm.origin + Vector2(400.0, 0)
	p.dash_t = 0.2
	main.slowmo = 0.0
	_step(1)
	_check("shield rings perfect dodge: strong buff (buffed %s, strong %s, slowmo %.2f)" % [p.buffed, p.buff_strong, main.slowmo], p.buffed and p.buff_strong and main.slowmo >= 0.45)
	b.atk = null
	var hp_core: int = b.core.core_hp
	b.phase = 1
	var pp2: Vector2 = b.part_pos(0)
	_air(pp2 + Vector2(-160, 0))
	p.buffed = true
	p.buff_strong = true
	_dash_dir("charge", Vector2.RIGHT)
	var hp_a: int = b.part_hp[0]
	var hit_stop := 0.0
	for i in 6:
		_step(1)
		hit_stop = maxf(hit_stop, main.hitstop)
	_check("strong buffed charge: x4 = 12 (hp %d -> %d)" % [hp_a, b.part_hp[0]], b.part_hp[0] == hp_a - 12 and not p.buff_strong and not p.buffed)
	_check("strong hit gets perfect-parry level impact (hitstop %.2f zoom %.1f)" % [hit_stop, main.zoom_punch], hit_stop >= 0.14 and main.zoom_punch > 0.5 and main.slowmo > 0.0)
	_air(pp2 + Vector2(-160, 0))
	p.buffed = true
	p.buff_strong = false
	_dash_dir("charge", Vector2.RIGHT)
	hp_a = b.part_hp[0]
	_step(6)
	_check("normal buffed charge still x2 = 6 (hp %d -> %d)" % [hp_a, b.part_hp[0]], b.part_hp[0] == hp_a - 6)
	_air(Vector2(-700, -1500))
	p.buffed = true
	p.buff_strong = true
	p.on_hurt(Vector2.RIGHT)
	_check("hit clears strong buff", not p.buffed and not p.buff_strong)

	# ── 탄 패리 → 조준 ──
	_air(Vector2(-700, -1500))
	b.shots.clear()
	p.parry_press()
	b.shots.spawn(p.position + Vector2(25, 0), Vector2.ZERO, 5.0)
	_step(1)
	_check("bolt parry -> aim phase", p.aim_phase)
	p.parry_release()

	# ── 팔: 받아치기 / 그냥 패리 ──
	_air(Vector2(-700, -1500))
	b.shots.clear()
	_swing("swing", 0.0, 1.0, 1.0)
	var mid: Vector2 = b.sword_piv + Vector2.from_angle(b.sword_ang) * (b.HILT_GAP + b.BLADE_L * 0.5)   # 대검 날 가운데
	var side: Vector2 = Vector2.from_angle(b.sword_ang).orthogonal()
	_air(mid + side * 220.0)
	_swing("swing", 0.0, 1.0, 1.0)
	var hp3: int = b.core.armor_hp
	_dash_dir("charge", -side)
	_step(4)
	_check("clash: the greatsword is flung toward the core", _ph() == "fling")
	_check("clash: player rises, no life lost", p.dash_t <= 0.0 and p.vel.y < -800.0 and main.lives == main.player.stats.shield_cells)
	_fling()
	_check("clash: the flung sword stabs the core harder than a perfect drive (armour %d -> %d, phase %s)" % [hp3, b.core.armor_hp, _ph()], b.core.armor_hp == hp3 - b.Greatsword.FLING_DMG and _ph() == "stuck")

	# ── 사전 저지: 위치 고정 후 멈춰 있을 때(set/warn)는 차지 돌진으로 끊을 수 있고, 들어올리는 중(prep)은 아니다 ──
	for ph in ["set", "warn"]:
		_air(mid + side * 220.0)
		_swing(ph, 0.2, 1.0, 2.0)
		hp3 = b.core.armor_hp
		_dash_dir("charge", -side)
		_step(4)
		_fling()
		_check("pre-swing interrupt in %s: flung into the core, attack cut (armour %d->%d, phase %s)" % [ph, hp3, b.core.armor_hp, _ph()], b.core.armor_hp == hp3 - b.Greatsword.FLING_DMG and _ph() == "stuck")
	_air(mid + side * 220.0)
	_swing("rise", 0.2, 1.0, 2.0)
	hp3 = b.core.armor_hp
	_dash_dir("charge", -side)
	_step(4)
	_check("no interrupt while the sword is still rising", b.core.armor_hp == hp3 and _ph() == "rise")
	_air(mid + side * 220.0)
	_swing("warn", 0.2, 1.0, 2.0)
	hp3 = b.core.armor_hp
	_dash_dir("dash", -side)
	_step(4)
	_check("normal dash does not interrupt", b.core.armor_hp == hp3 and _ph() == "warn")

	_air(mid + side * 100.0)
	_swing("swing", 0.0, 1.0, 1.0)
	hp3 = b.core.armor_hp
	p.parry_press()
	p.vel = -side * 400.0
	_step(4)
	_check("sword parry: no aim, no damage, pushed (|v| %.0f, phase %s, lives %d, aim %s, armour %d/%d)" % [p.vel.length(), _ph(), main.lives, p.aim_phase, b.core.armor_hp, hp3], not p.aim_phase and b.core.armor_hp == hp3 and main.lives == main.player.stats.shield_cells and p.vel.length() > 600.0)
	_check("sword parry: the sword keeps swinging", _ph() == "swing")
	p.parry_release()

	# ── 코어: 껍질(체력 208)을 다 부수고 나서도 한 발을 더 맞혀야 부서진다 ──
	main.reset_run()
	b.next_t = 99.0
	_check("observer: the core is a target from the start (hit %s)" % b.strike_hit(b.HEART_POS, 20.0).get("kind", ""), b.strike_hit(b.HEART_POS, 20.0).get("kind", "") == "core" and b.phase == 1)
	for i in b.part_count():
		b.damage_part(i, 99)
	_check("breaking both shoulder cannons does not open a phase", b.phase == 1)
	b.next_t = 99.0
	b.atk = null
	_check("core armour = 3x3 plates, all on (%d)" % b.plates_left(), b.plates_left() == b.PLATE_N)
	var d20 := int(ceil(b.ARMOR_HP * 0.2))
	b.damage_core(d20)
	_check("armor 20%%: stage 1, armor_hp %d" % b.core.armor_hp, b.core.stage == 1 and b.core.armor_hp == b.ARMOR_HP - d20 and not b.core.broken)
	b.damage_core(int(ceil(b.ARMOR_HP * 0.4)))
	var gone_mid: int = b.PLATE_N - b.plates_left()
	_check("armor 60%%: plates falling one by one (gone %d / %d), shards %d" % [gone_mid, b.PLATE_N, b.shards.size()], gone_mid >= 1 and gone_mid < b.PLATE_N and b.shards.size() == gone_mid)
	var died: bool = b.damage_core(9999)
	_check("overkill breaks armor but NOT the core (armor %d, broken %s, died %s, core_hp %d)" % [b.core.armor_hp, b.core.broken, died, b.core.core_hp], b.core.armor_hp == 0 and b.core.broken and not died and b.core.core_hp == b.core.CORE_HP and b.plates_left() == 0)
	var again: bool = b.damage_core(50)
	_check("core guard right after armor break (no kill within guard)", not again and b.core.core_hp == b.core.CORE_HP)
	_step(90)
	var hc: Vector2 = b.HEART_POS
	p.reset(hc + Vector2(-420, 0), false)
	p.aim = Vector2.RIGHT
	_dash_dir("dash", Vector2.RIGHT)
	main.hitstop = 0.0
	_step(14)
	_check("one more hit on the exposed core destroys it -> win", main.state == main.State.WON and b.dead)


## 발판 위에서는 공격이 시작되지 않고, 날아오른 뒤 시작된다
func _hold_test() -> void:
	var b = main.boss
	var p = main.player
	main.reset_run()
	b.next_t = 0.0
	p.reset(main.SPAWN, true)
	_step(120)
	_check("no attack while standing on platform (atk %s)" % b.attack_kind(), b.atk == null and b.shots.is_empty())
	p.on_platform = false
	p.position = Vector2(300, -1200)
	p.vel = Vector2.ZERO
	p.invuln = 99.0
	_step(150)
	_check("attacks start after launch (atk %s)" % b.attack_kind(), b.atk != null or not b.shots.is_empty() or b.next_t > 0.0 and b.next_t < 3.0)


## 동조(퍼펙트 회피 버프): 4초 지속, 다시 얻으면 갱신, 끝날 무렵 시전한 차지 강습은 끝날 때까지 유지,
## 슬로우 중엔 느리게 줄어든다. 요격에는 강한 버프(4배)가 걸리지 않는다
func _sync_test() -> void:
	var b = main.boss
	var p = main.player
	_air(Vector2(-700, -1500))
	b.shots.clear()
	_dash_dir("dash", Vector2.RIGHT)
	b.shots.spawn(p.position + Vector2(20, 0), Vector2.ZERO, 5.0, 0.0, 0.0, b.shots.Kind.PURPLE)
	_step(1)
	b.shots.clear()
	_check("sync starts at %.1fs" % p.buff_t, p.buffed and absf(p.buff_t - p.stats.sync_time) < 0.1)
	main.slowmo = 0.0
	main.hitstop = 0.0
	_step(int(2.0 / DT))
	_check("sync ticking (%.2fs left)" % p.buff_t, p.buffed and p.buff_t < p.stats.sync_time - 1.5)
	p.evade_window = 0.1
	p.evade_rewarded = false
	p.dash_kind = "dash"
	p.dash_t = 0.2
	p.try_evade_reward()
	_check("regaining sync refreshes to full (%.2fs)" % p.buff_t, absf(p.buff_t - p.stats.sync_time) < 0.01)
	main.slowmo = 0.0
	main.hitstop = 0.0
	_step(int((p.stats.sync_time + 0.3) / DT))
	_check("sync expires after 4s", not p.buffed)
	# 슬로우(조준) 중엔 느리게 줄어든다
	_air(Vector2(-700, -1500))
	p.buffed = true
	p.buff_t = 2.0
	p.aim_phase = true
	p.aim_left = 99.0
	_step(60)
	_check("sync decays slowly during aim slow-mo (%.2fs left after 1s)" % p.buff_t, p.buffed and p.buff_t > 1.85)
	p.aim_phase = false
	# 끝날 무렵 시전한 차지 강습은 끝날 때까지 유지
	_air(Vector2(-700, -1500))
	p.buffed = true
	p.buff_t = 0.03
	_dash_dir("charge", Vector2.RIGHT)
	_step(5)
	_check("charge assault launched at the end keeps sync until it ends", p.buffed and p.dash_t > 0.0)
	_step(30)
	_check("sync cleared after that charge ends (miss)", not p.buffed)
	# 요격: 강한 버프여도 2배만
	_air(Vector2(-700, -1500))
	p.buffed = true
	p.buff_strong = true
	p.buff_t = 3.0
	_check("intercept uses x2 even with strong sync (dmg %d)" % p.clash_damage(), not p.buffed and not p.last_hit_strong)


## 공통 선택 틀: 구역 셋, 상황 읽기, 조건이 안 맞는 수는 절대 안 나옴, 같은 수는 드물게, 파동이 닿는 순간과 겹치지 않기
func _pattern_choice_test() -> void:
	main.start_stage(1)
	var b = main.boss
	var c: Vector2 = b.position
	var corner_x: float = b.arena_half() - 100.0
	_check("zone: side wall and lava edge are corners", b.zone(Vector2(corner_x, -1500)) == "corner" and b.zone(Vector2(-corner_x, -1500)) == "corner" and b.zone(Vector2(0, -200)) == "corner")
	var got := {}
	for x in range(-800, 801, 100):
		for y in range(-2900, -500, 200):
			got[b.zone(Vector2(x, y))] = true
	_check("zone: both near and far exist away from the edges (%s, boss %s)" % [got.keys(), c], got.has("near") and got.has("far"))
	b.p_hurt_t = 1.0
	_check("situation: just hit", b.situation(Vector2(0, -1500)) == "hurt")
	b.p_hurt_t = 0.0
	b.p_sync = true
	_check("situation: synced", b.situation(Vector2(0, -1500)) == "sync")
	b.p_sync = false
	var n := {"a": 0, "b": 0, "c": 0}
	for i in 400:
		n[b.pick_move({"a": {}, "b": {}, "c": {"ok": false, "w": 99.0}}, Vector2(0, -1500), "a")] += 1
	_check("pick: a move that is not allowed never appears, the repeated one is rare (%s)" % n, n["c"] == 0 and n["a"] > 0 and n["a"] < n["b"] / 3)
	_check("pick: nothing allowed gives nothing", b.pick_move({"a": {"ok": false}}, Vector2(0, -1500)) == "")
	b.lingering.clear()
	var r = b.Rings.new(b.REACTOR_POS)
	b.start_side(r)
	var at: Vector2 = b.REACTOR_POS + Vector2(0, 900)
	var times: Array = r.answer_times(at)
	_check("answer spacing: rings tell when they arrive (%s)" % [times], not times.is_empty() and not b.answer_clear(times[0], at) and b.answer_clear(times[times.size() - 1] + 1.0, at))
	b.lingering.clear()


## 플레이 기록: 한 판의 행동이 JSON 으로 남는다 (테스트 전용 폴더에 쓰고 지운다)
func _telemetry_test() -> void:
	var t = main.tele
	t.enabled = true
	t.dir = "user://telemetry_test"
	main.reset_run()
	t.add("parry_perfect")
	t.hit("charge", 3)
	t.hurt_by("beam")
	t.mark("part_break", 12.5)
	t.pattern("pound", 3.0)
	t.pattern("pound", 9.5)
	t.pattern("rings", 12.0, {"x": 10, "y": -900, "zone": "far", "sit": "sync"})
	t.hurt_by("rings", 13.0, Vector2(10, -900))
	t.md_path = "user://telemetry_test/log.md"                # 텔레메트리 빌드: 실행 파일 옆 md 요약 (여기서는 테스트 폴더)
	t.finish("dead", 42.0, 0, {"phase": 1, "stage": "kraken"})
	var ok := FileAccess.file_exists(t.last_path)
	var data = JSON.parse_string(FileAccess.get_file_as_string(t.last_path)) if ok else null
	_check("telemetry file written (%s)" % t.last_path, ok and data is Dictionary and data["result"] == "dead" and int(data["counts"]["parry_perfect"]) == 1 and int(data["damage"]["charge"]) == 3 and int(data["hurt"]["beam"]) == 1)
	t.begin()
	t.add("parry")
	t.finish("win", 80.0, 2, {"phase": 3, "stage": "kraken"})
	var md := FileAccess.get_file_as_string(t.md_path)
	_check("telemetry md log: two runs appended, readable summary (%d chars)" % md.length(), md.count("\n## ") == 2 and md.contains("kraken · dead · 0분 42초") and md.contains("보스 패턴: pound ×2") and md.contains("패턴 순서: 0:03 pound, 0:09 pound") and md.contains("beam ×1") and md.contains("0:12 rings[멂·동조]") and md.contains("맞은 순간: 0:13 rings[10,-900]"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(t.md_path))
	for fn in DirAccess.get_files_at("user://telemetry_test"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetry_test/" + fn))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetry_test"))
	t.md_path = ""
	t.enabled = false
	t.dir = t.DIR


## 메타 구조: 얻은 코어는 모두 영구 적용, 저장(구버전 저장 이전 포함), 승리 → 월드 맵 → FTL 도약 → 코어가 반영된 출격,
## 월드 맵에서 깬 스테이지 다시 고르기 (안 깬 곳·아직 없는 곳은 못 고름)
func _meta_test() -> void:
	var Up = main.Upgrades
	var base = main.Player.BASE_STATS
	var st = Up.build(base, ["breakthrough", "reflect"])
	_check("all owned cores apply at once (breakthrough %s, reflect %s)" % [st.breakthrough, st.reflect], st.breakthrough and st.reflect)
	_check("base stats untouched", not base.breakthrough and not base.reflect)
	_check("no cores = base", not Up.build(base, []).breakthrough)
	_check("skill tree is gone", not ("NODES" in Up) and not ("nodes" in main.Profile.new()))

	var pr = main.Profile.new()
	pr.path = "user://profile_test.cfg"
	pr.reset()
	var got: Dictionary = pr.record_clear(0)
	_check("first clear: gets the core", got["first"] and got["core"] == "breakthrough" and pr.cores.size() == 1 and pr.cores[0] == "breakthrough")
	var again: Dictionary = pr.record_clear(0)
	_check("re-clear gives nothing (no farming)", not again["first"] and again["core"] == "" and pr.cores.size() == 1)
	var pr2 = main.Profile.new()
	pr2.path = pr.path
	pr2.load_from_disk()
	_check("profile saved and loaded (cores %s, stage %d)" % [pr2.cores, pr2.stage], pr2.cores == pr.cores and pr2.cleared == pr.cleared and pr2.stage == 1)
	_check("one equip slot; the first core is equipped on pickup (%s)" % [pr.equipped], pr.slots() == 1 and pr.equipped == ["breakthrough"] and pr2.equipped == ["breakthrough"])
	pr.record_clear(1)
	var prb = main.Profile.new()
	prb.persist = false
	var r1: Dictionary = prb.record_clear(0, 100.0)
	var r2: Dictionary = prb.record_clear(0, 120.0)
	var r3: Dictionary = prb.record_clear(0, 90.0)
	_check("best clear time only improves (%.1f, no record for stage 2: %.1f)" % [prb.best_time(0), prb.best_time(1)], r1["record"] and not r2["record"] and r3["record"] and absf(prb.best_time(0) - 90.0) < 0.01 and prb.best_time(1) < 0.0)
	_check("a new core is owned but not equipped while the slot is full (%s / %s)" % [pr.cores, pr.equipped], pr.cores.has("reflect") and pr.equipped == ["breakthrough"])
	pr.toggle_equip("reflect")
	_check("equipping another core swaps it in (%s)" % [pr.equipped], pr.equipped == ["reflect"])
	var eq_st = Up.build(base, pr.equipped)
	_check("only the equipped core works (breakthrough %s, reflect %s)" % [eq_st.breakthrough, eq_st.reflect], eq_st.reflect and not eq_st.breakthrough)
	pr.toggle_equip("reflect")
	pr.save()
	var pr4 = main.Profile.new()
	pr4.path = pr.path
	pr4.load_from_disk()
	_check("unequipping everything is kept after reload (%s)" % [pr4.equipped], pr.equipped.is_empty() and pr4.equipped.is_empty())
	_check("cannot equip a core you do not own", not pr.toggle_equip("assault"))
	# 4스테이지(결계 위성) 클리어 후 2번째 장착 칸 개방
	pr.record_clear(2)
	_check("after stage 3 still 1 slot", pr.slots() == 1)
	pr.record_clear(3)
	_check("after stage 4 (satellite) 2 equip slots open", pr.slots() == 2)
	# 구버전 저장: 노드·장착 코어·기동 코어 → 무시하고, 처리한 콜로서스의 코어는 모두 가진다
	var cf := ConfigFile.new()
	cf.set_value("run", "stage", 1)
	cf.set_value("run", "cleared", ["observer", "fortress"])
	cf.set_value("upgrade", "nodes", ["P1", "U1"])
	cf.set_value("upgrade", "cores", ["mobility", "pulse"])
	cf.set_value("upgrade", "equipped", "mobility")
	cf.save(pr.path)
	var pr3 = main.Profile.new()
	pr3.path = pr.path
	pr3.load_from_disk()
	_check("old save migrates: dropped cores replaced by the stage's core (cores %s)" % [pr3.cores], pr3.cores.has("breakthrough") and pr3.cores.has("reflect") and pr3.cores.size() == 2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pr.path))

	# 승리 → 월드 맵 → FTL 도약
	var old = main.profile
	var mp = main.Profile.new()
	mp.persist = false
	main.profile = mp
	main.world.profile = mp
	main.start_stage(0)
	var p = main.player
	_check("no core yet", not p.stats.breakthrough)
	_check("before any clear only stage 1 is open", mp.can_play(0) and not mp.can_play(1))
	main.run_time = 77.0
	main._core_destroyed(main.boss.core.center)
	_check("win records clear and core (state %d, cores %s)" % [main.state, mp.cores], main.state == main.State.WON and mp.cleared.has("observer") and mp.cores.has("breakthrough"))
	_check("win records the clear time as the best time (%.2f)" % mp.best_time(0), mp.best_time(0) > 0.0 and absf(mp.best_time(0) - main.run_time) < 0.01)
	var tx: Dictionary = main._tele_extra()
	var dl: String = main.tele.deal_line(100, 240, 50.0, 40.0)
	_check("play log measures core damage and dealing time (%s)" % dl, tx.has("core_dealt") and tx.has("deal_time") and int(tx["core_max"]) == main.boss.ARMOR_HP
		and dl.contains("초당 2.00") and dl.contains("(80%)") and dl.contains("1:30 → 체력 180") and dl.contains("2:00 → 체력 240"))
	main.open_world()
	_check("world map opens and pauses, ship on the next stage (%d)" % mp.stage, main.world.visible and paused and mp.stage == 1)
	# 동력 코어 장착은 따로 화면: 열고, 코어를 눌러 빼고 다시 끼우고, 닫는다
	main.world.open_cores()
	var cv_open: bool = main.world.cores_view.visible
	main.world.core_tiles["breakthrough"].pressed.emit()
	var off: bool = mp.equipped.is_empty()
	main.world.core_tiles["breakthrough"].pressed.emit()
	main.world.close_cores()
	_check("cores screen opens over the map, a core tile toggles equip (open %s, off %s, now %s)" % [cv_open, off, mp.equipped], cv_open and off and mp.equipped == ["breakthrough"] and not main.world.cores_view.visible and main.world.visible)
	main.world.jump()
	_check("FTL starts", main.ftl.is_playing() and not main.world.visible)
	if OS.has_feature("windows"):
		var destination: String = main.Stages.LIST[1]["script"]
		var load_status := ResourceLoader.load_threaded_get_status(destination)
		_check("FTL requests the destination script before the flash",
			load_status == ResourceLoader.THREAD_LOAD_IN_PROGRESS or load_status == ResourceLoader.THREAD_LOAD_LOADED)
	main.ftl.skip()
	_check("arrived: next stage with the core on (stage %d, breakthrough %s)" % [main.stage_idx, p.stats.breakthrough],
		not paused and main.state == main.State.PLAY and main.stage_idx == 1 and p.stats.breakthrough and main.lives == p.stats.shield_cells)

	# 월드 맵에서 이전 스테이지 다시 고르기
	main.open_world()
	_check("can't pick a stage that doesn't exist yet or isn't unlocked", not main.world.select(2) and not main.world.select(8) and not main.world.select(9) and mp.stage == 1)
	_check("pick a cleared stage again", main.world.select(0) and mp.stage == 0)
	main.world.jump()
	main.ftl.skip()
	_check("replaying stage 1 (stage %d, observer %s)" % [main.stage_idx, main.boss.get_script().resource_path.get_file()], main.stage_idx == 0 and main.boss.get_script().resource_path.ends_with("observer.gd") and p.stats.breakthrough)
	main._core_destroyed(main.boss.core.center)
	_check("re-clear: nothing new, next is stage 2 again", mp.cores.size() == 1 and mp.stage == 1)
	main.open_world()
	main.world.jump()
	main.ftl.skip()

	main.profile = old
	main.world.profile = old
	main.start_stage(0)


## 탄막 요새: 잔탄 흡수 / 주탄 패리 / 유도탄 / 반사 코어 / 공격 4종 / 처치
func _fortress_test() -> void:
	main.start_stage(1)
	var b = main.boss
	var p = main.player
	var K = b.shots.Kind
	_check("stage 2 is the barrage fortress (%s, parts %d)" % [b.get_script().resource_path.get_file(), b.part_count()], b.get_script().resource_path.ends_with("fortress.gd") and b.part_count() == 5 and b.phase == 1)
	b.next_t = 99.0
	p.stats.breakthrough = false                       # 앞선 승리로 얻은 돌파 코어가 탄을 되돌리지 않게
	p.reset(Vector2(-700, -1500), false)
	p.invuln = 0.0
	p.parry_press()
	b.shots.spawn(p.position + Vector2(25, 0), Vector2.ZERO, 5.0, 0.0, 0.0, K.SMALL)
	_step(1)
	_check("small bullet parried = absorbed, no aim, parry stays open", b.shots.is_empty() and not p.aim_phase and p.parry_active and main.lives == p.stats.shield_cells)
	b.shots.spawn(p.position + Vector2(25, 0), Vector2.ZERO, 5.0, 0.0, 0.0, K.SMALL)
	_step(1)
	_check("absorbs several in one parry window", b.shots.is_empty() and not p.aim_phase)
	b.shots.spawn(p.position + Vector2(30, 0), Vector2.ZERO, 5.0, 0.0, 0.0, K.HOMING)
	_step(1)
	_check("homing (main) parry -> reverse drive aim", p.aim_phase)
	p.parry_release()
	p.reset(Vector2(-700, -1500), false)
	p.invuln = 99.0
	b.shots.clear()
	b.shots.spawn(p.position + Vector2(500, -300), Vector2(0, -230), 7.0, 0.0, 0.0, K.HOMING)
	_step(120)
	var to_p: Vector2 = (p.position - b.shots.pos[0]).normalized()
	_check("homing turns toward the player (dot %.2f)" % b.shots.vel[0].normalized().dot(to_p), b.shots.vel[0].normalized().dot(to_p) > 0.5)
	b.shots.clear()

	# 반사 코어
	p.reset(Vector2(-300, -1300), false)
	p.invuln = 99.0
	p.stats.reflect = true
	p.dash_kind = "power"                              # 반사는 일반·PERFECT 리버스 드라이브 모두 작동
	p.perfect_dash = true
	p.reflect_left = p.REFLECT_CAP_PERFECT
	p.dash_t = 0.3
	var tgt: Vector2 = b.target_pos(p.position)
	var ti := -1
	for i in b.part_count():
		if b.part_pos(i) == tgt:
			ti = i
	var hp0: int = b.part_hp[ti]
	b.shots.spawn(p.position + Vector2(30, 0), Vector2(-200, 0), 5.0)
	_step(1)
	_check("reflect core turns nearby bullet into player shot", b.shots.size() == 1 and b.shots.mine[0] == 1)
	_step(90)
	_check("reflected shot damages the target part (%d -> %d)" % [hp0, b.part_hp[ti]], b.part_hp[ti] == hp0 - 1 and b.shots.is_empty())
	p.stats.reflect = false

	# 공격 4종이 오류 없이 돌고 끝난다
	for kd in ["spiral", "fan", "homing"]:
		main.start_stage(1)
		b = main.boss
		p.reset(Vector2(300, -1500), false)
		p.invuln = 999.0
		var a
		match kd:
			"spiral": a = b.Spiral.new(0, b.battery_tip(0))
			"fan": a = b.Fan.new(0, b.battery_tip(0), p.position)
			"homing": a = b.Homing.new()
		b.start_attack(a)
		var most := 0
		var smalls := 0
		var done := false
		for k in 360:
			p.invuln = 999.0
			main._physics_process(DT)
			most = maxi(most, b.shots.size())
			for j in b.shots.size():
				if b.shots.kind[j] == K.SMALL:
					smalls += 1
			if b.atk == null:
				done = true
				break
		_check("%s fires (max %d bullets, small seen %s) and finishes" % [kd, most, smalls > 0], done and most > 0 and (kd == "homing" or smalls > 0))

	# 처치: 반사 코어 획득
	main.start_stage(1)
	b = main.boss
	var old = main.profile
	var mp = main.Profile.new()
	mp.persist = false
	main.profile = mp
	b.next_t = 99.0
	b.gun_exposed = true                     # 닫힌 주포문은 피해를 안 받는다: 열고 부순다
	for i in b.part_count():
		b.damage_part(i, 9999)
	_step(int((b.OPEN_TIME + 1.0) / DT))
	_check("fortress core phase", b.phase == 3)
	b.damage_core(999)
	_step(30)
	b.damage_core(1)
	main._core_destroyed(b.core.center)
	_check("fortress clear gives reflect core", mp.cores.has("reflect") and mp.cleared.has("fortress"))
	main.profile = old
	main.start_stage(0)


## v0.34: 직격 튕김 무적은 통제 회복까지, 패리 성공 시 쿨다운 초기화, 파동 코어, 근접공격 회피 불가, 프레스, 동심원 파동
func _v034_test() -> void:
	main.start_stage(0)
	var b = main.boss
	var p = main.player
	var pp: Vector2 = b.part_pos(0)
	_air(pp + Vector2(-140, 0))
	_dash_dir("dash", Vector2.RIGHT)
	_step(6)
	_check("plain dash strike: bounce without invulnerability, only a small-bullet guard (shield %.2f, guard %.2f)" % [p.shield_t, p.small_guard], p.shield_t <= 0.0 and p.small_guard > 0.0 and p.bouncing)
	_air(Vector2(-700, -1500))                           # 일반 돌진은 처음 DASH_INVULN 동안만 무적 (끝 무렵 탄 속에선 맞는다)
	_dash_dir("dash", Vector2.RIGHT)
	_step(3)
	var early_immune: bool = p.is_immune()
	_step(int(p.DASH_INVULN / DT))
	_check("plain dash: invulnerable only at the start (early %s, late %s, dash left %.2f)" % [early_immune, p.is_immune(), p.dash_t], early_immune and p.dash_t > 0.0 and not p.is_immune())
	_air(Vector2(-700, -1500))                           # 회피 무적으로 통과한 탄은 그 뒤로 맞지 않는다
	p.invuln = 0.0
	main.debug.god = false
	_dash_dir("dash", Vector2.RIGHT)
	_step(1)
	b.shots.clear()
	b.shots.spawn(p.position, Vector2.ZERO, 5.0)
	main._check_attacks()
	_check("bullet touched during dash invulnerability is marked dodged", b.shots.dodged[0] == 1)
	p.dash_t = 0.0
	p.dash_kind = ""
	p.invuln = 0.0
	p.shield_t = 0.0
	p.small_guard = 0.0
	var lv_d: int = main.lives
	b.shots.pos[0] = p.position
	main._check_attacks()
	_check("the dodged bullet no longer hits afterwards (lives %d -> %d)" % [lv_d, main.lives], main.lives == lv_d)
	b.shots.clear()
	var dring = load("res://scripts/attacks/rings.gd").new(p.position)   # 고리는 닿은 고리만 회피 처리, 다음 고리는 그대로
	dring.boss = b
	dring.count = 2
	dring.t = dring.wind + 0.0001
	dring.mark_dodged(p.position, p.RADIUS)
	_check("only the touched ring is marked dodged and it no longer hits (%s)" % str(dring.dodged_rings), dring.dodged_rings == [0] and dring._ring_at(p.position, p.RADIUS) == -1)
	_air(pp + Vector2(-140, 0))
	_dash_dir("charge", Vector2.RIGHT)
	_step(6)
	_check("charge strike bounce: like a plain dash, no shield (%.2f, guard %.2f)" % [p.shield_t, p.small_guard], p.shield_t <= 0.0 and p.small_guard > 0.0 and p.bouncing)
	_air(pp + Vector2(-200, 0))
	p.aim_phase = true
	p.aim_perfect = true
	p.aim = Vector2.RIGHT
	p.launch_parry_dash()
	_step(6)
	_check("PERFECT drive bounce gives a shield (%.2f)" % p.shield_t, p.shield_t > 0.0 and p.bouncing)
	var frames := 0
	while p.shield_t > 0.0 and frames < 120:
		_step(1)
		frames += 1
	_check("PERFECT strike shield lasts about STRONG_SHIELD (%.2fs, %.2f)" % [frames * DT, p.STRONG_SHIELD], frames * DT <= p.STRONG_SHIELD + 0.35 and frames * DT >= p.STRONG_SHIELD - 0.05)   # (PERFECT 타격 히트스톱 0.3초 포함)

	# 잔탄 흡수 → 판정이 끝나면 쿨다운은 평소대로 (v0.128: 잔탄을 패리 연타로 버티지 못하게)
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(-700, -1500), false)
	p.parry_press()
	b.shots.spawn(p.position + Vector2(25, 0), Vector2.ZERO, 5.0, 0.0, 0.0, b.shots.Kind.SMALL)
	_step(int(0.3 / DT))
	_check("a parry window that only absorbed small bullets still ends with the normal cooldown (cd %.2f)" % p.parry_cd, not p.parry_active and p.parry_cd > 0.0)
	p.parry_release()
	p.parry_press()
	_step(int(0.3 / DT))
	p.parry_release()
	_check("empty parry still has its cooldown (cd %.2f)" % p.parry_cd, p.parry_cd > 0.0)

	# 돌파 코어: 돌진패리 성공 시에만 탄이 표적으로 되돌아간다 (제자리 패리는 반격 안 됨)
	p.reset(Vector2(-300, -1300), false)
	p.invuln = 99.0
	p.stats.breakthrough = true
	var tgt: Vector2 = b.target_pos(p.position)
	var ti := -1
	for i in b.part_count():
		if b.part_pos(i) == tgt:
			ti = i
	var hp0: int = b.part_hp[ti]
	p.parry_press()
	b.shots.spawn(p.position + Vector2(25, 0), Vector2.ZERO, 5.0)
	_step(1)
	_check("breakthrough core: standing parry does not reflect", p.aim_phase and b.shots.is_empty())
	p.launch_parry_dash()
	p.parry_release()
	b.shots.clear()
	p.reset(Vector2(-300, -1300), false)
	main.hitstop = 0.0
	p.invuln = 99.0
	p.dash_parry_t = 0.1
	p.parry_press()
	p.parry_t = 0.1                                    # PERFECT 아님 → 일반 돌진패리
	b.shots.spawn(p.position + Vector2(25, 0), Vector2.ZERO, 5.0)
	_step(1)
	_check("breakthrough core: dash-parry returns main bullet and grants unlimited reach without forcing PERFECT",
		p.aim_phase and not p.aim_perfect and p.aim_boost and p.parry_dash_reach() == p.UNLIMITED_REACH and b.shots.size() == 1 and b.shots.mine[0] == 1)
	p.launch_parry_dash()
	p.parry_release()
	_check("breakthrough core: launched dash-parry drive stays non-perfect and unlimited", not p.perfect_dash and p._unlimited())
	_step(90)
	_check("returned shot damages the target (%d -> %d)" % [hp0, b.part_hp[ti]], b.part_hp[ti] == hp0 - 1)
	p.stats.breakthrough = false
	b.shots.clear()
	_check("pulse core is gone", not ("pulse" in p.stats) and not ("pulse_t" in p))

	# 프레스: 정지선 위에 있으면 피해 + 아래로 밀림, 일반 돌진으로 못 피함
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(300, -1600), false)
	var pr = b.Press.new()
	b.start_attack(pr)
	var lives0: int = main.lives
	var hit := false
	for k in int((pr.WARN + pr.DROP + 0.3) / DT):
		if pr.phase == "drop" and not hit and p.dash_t <= 0.0 and p.dash_cd <= 0.0:
			_dash_dir("dash", Vector2.UP)
		_step(1)
		if main.lives < lives0:
			hit = true
	_check("press: dash i-frames don't help, pushed below the plate (lives %d->%d, y %.0f)" % [lives0, main.lives, p.position.y], main.lives == lives0 - 1 and p.position.y > pr.STOP_Y and main.state == main.State.PLAY)
	# 패리하면 아래로 내리꽂힌다
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(300, -1200), false)
	pr = b.Press.new()
	b.start_attack(pr)
	var pinned := false
	for k in int((pr.WARN + pr.DROP + 1.5) / DT):
		if not pinned and p.stun <= 0.0:              # 맞을 때까지 그 자리에 떠 있는다
			p.position = Vector2(300, -1200)
			p.vel = Vector2.ZERO
		if pr.phase == "drop" and pr.bottom > p.position.y - 300.0 and not p.parry_active and not pinned:
			p.parry_press()
		_step(1)
		if p.vel.y > 1500.0 and p.stun > 0.0:
			pinned = true
		if main.state != main.State.PLAY:
			break
	_check("parrying the press pins you down into the lava (state %d, pinned %s, lives %d)" % [main.state, pinned, main.lives], pinned and main.state == main.State.RESPAWN)
	p.parry_release()

	# 근접(팔): 일반 돌진으로 통과 못 함
	main.start_stage(0)
	b = main.boss
	_air(Vector2(-700, -1500))
	_swing("swing", 0.0, 1.0, 1.0)
	var mid: Vector2 = b.sword_piv + Vector2.from_angle(b.sword_ang) * (b.HILT_GAP + b.BLADE_L * 0.5)   # 대검 날 가운데
	var side: Vector2 = Vector2.from_angle(b.sword_ang).orthogonal()
	p.position = mid + side * 120.0
	_swing("swing", 0.0, 1.0, 1.0)
	lives0 = main.lives
	_dash_dir("dash", -side)
	_step(4)
	_check("arm swing is not dodgeable by dash i-frames (lives %d->%d)" % [lives0, main.lives], main.lives == lives0 - 1)

	# 동심원 파동: 패리 불가, 돌진으로 통과
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	var rg = b.Rings.new(b.REACTOR_POS)
	b.start_attack(rg)
	rg.t = rg.WIND + 1.0
	var at: Vector2 = b.REACTOR_POS + Vector2(rg.SPEED * 1.0, 0)
	_check("rings hit at their radius, not between", b.beam_hit(at, 12.0) != Vector2.ZERO and b.beam_hit(at + Vector2(150, 0), 12.0) == Vector2.ZERO)
	p.reset(at, false)
	p.parry_press()
	lives0 = main.lives
	main._check_attacks()
	_check("rings can't be parried (lives %d->%d)" % [lives0, main.lives], main.lives == lives0 - 1)
	p.parry_release()
	main.start_stage(0)


## v0.35: 프레스 요격·다 내려온 뒤 무해, 동심원 한 줄기, 차지 강습·리버스 드라이브 적중 시 돌진 쿨다운 반환,
## 요새가 쉬지 않고 몰아침(화면이 비지 않음), 코어 페이즈 반응로 폭주
func _v035_test() -> void:
	var p = main.player
	# 차지 강습·리버스 드라이브 적중 → 돌진 쿨다운 반환 (일반 돌진은 그대로)
	main.start_stage(0)
	var b = main.boss
	var pp: Vector2 = b.part_pos(0)
	_air(pp + Vector2(-160, 0))
	_dash_dir("charge", Vector2.RIGHT)
	_step(6)
	_check("charge hit refunds dash cooldown (cd %.2f, bouncing %s)" % [p.dash_cd, p.bouncing], p.dash_cd <= 0.0 and p.bouncing)
	main._dash_input(true)
	main._dash_input(false)
	_check("can dash right away while bouncing", p.dash_kind == "dash" and p.dash_t > 0.0)
	_air(pp + Vector2(-200, 0))
	p.aim_phase = true
	p.aim_perfect = false
	p.aim = Vector2.RIGHT
	p.launch_parry_dash()
	_step(6)
	_check("reverse drive hit refunds dash cooldown (cd %.2f)" % p.dash_cd, p.dash_cd <= 0.0 and p.bouncing)
	_air(pp + Vector2(-140, 0))
	_dash_dir("dash", Vector2.RIGHT)
	_step(6)
	_check("normal dash hit keeps its cooldown (cd %.2f)" % p.dash_cd, p.dash_cd > 0.4)

	# 프레스: 차지 강습으로 요격 → 도로 올라간다, 피해 없음
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(300, -1300), false)
	var pr = b.Press.new()
	b.start_attack(pr)
	_step(int((pr.WARN + pr.DROP * 0.6) / DT))
	var lives0: int = main.lives
	p.position = Vector2(300, pr.bottom + 150.0)
	p.vel = Vector2.ZERO
	_dash_dir("charge", Vector2.UP)
	_step(4)
	_check("charge assault intercepts the press (phase %s, lives %d->%d)" % [pr.phase, lives0, main.lives], pr.phase == "jam" and main.lives == lives0 and p.bouncing)
	_check("intercepted press gives way to the next attack", b.atk == null and b.is_lingering("press"))
	_step(int((pr.JAM + 0.5) / DT))
	_check("press goes back up and ends", not b.is_lingering("press") and pr.bottom <= pr.START + 1.0)
	# 다 내려온 뒤(멈춤·올라감)에는 판에 닿아도 피해 없음
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(300, -400), false)
	pr = b.Press.new()
	b.start_attack(pr)
	for k in int((pr.WARN + pr.DROP + 0.5) / DT):          # 정지선 아래에 떠서 기다린다
		if pr.phase == "hold":
			break
		p.position = Vector2(300, -400)
		p.vel = Vector2.ZERO
		p.invuln = 99.0
		_step(1)
	_check("press holding (phase %s)" % pr.phase, pr.phase == "hold")
	lives0 = main.lives
	p.invuln = 0.0
	p.position = Vector2(300, pr.STOP_Y + 30.0)
	_dash_dir("dash", Vector2.UP)
	_step(10)
	_check("touching the press after it landed: blocked, no damage (lives %d->%d, y %.0f)" % [lives0, main.lives, p.position.y], main.lives == lives0 and p.position.y > pr.STOP_Y)
	_step(int(pr.HOLD / DT))
	_check("rising press gives way to the next attack (phase %s)" % pr.phase, pr.phase == "rise" and b.atk == null and b.is_lingering("press"))
	p.invuln = 0.0
	p.position = Vector2(300, pr.bottom + 20.0)
	_dash_dir("dash", Vector2.UP)
	_step(6)
	_check("rising press does no damage", main.lives == lives0)

	# 동심원 파동: 한 줄기, 내보낸 뒤 자리를 내주고 판정은 남는다
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	var rg = b.Rings.new(b.REACTOR_POS)
	b.start_attack(rg)
	_check("rings: a single ring", rg.COUNT == 1)
	p.reset(Vector2(-1000, -400), false)
	p.invuln = 999.0
	_step(int((rg.WIND + 0.2) / DT))
	_check("ring launched -> next attack can start, ring keeps going", b.atk == null and b.is_lingering("rings"))
	var r_now: float = rg._radius(0)
	_check("lingering ring still hits", b.beam_hit(b.REACTOR_POS + Vector2(r_now, 0), 12.0) != Vector2.ZERO)

	# 요새는 쉬지 않고 몰아친다: 30초 동안 탄도 공격도 없는 시간이 길게 이어지지 않는다 (페이즈 1·코어 페이즈)
	for ph in [1, 3]:
		main.start_stage(1)
		b = main.boss
		if ph == 3:
			b.gun_exposed = true                     # 닫힌 주포문은 피해를 안 받는다: 열고 부순다
			for i in b.part_count():
				b.damage_part(i, 9999)
			_step(int((b.OPEN_TIME + 0.2) / DT))
		p.reset(Vector2(-500, -1500), false)
		var quiet := 0.0
		var longest := 0.0
		var kinds := {}
		var began := false                                 # 첫 공격(시작 대기·개방 연출 뒤)부터 잰다
		var dur := 45.0 if ph == 3 else 30.0
		for k in int(dur / DT):
			p.position = Vector2(-500 + 400.0 * sin(k * 0.01), -1500)
			p.vel = Vector2.ZERO
			p.invuln = 999.0
			main.lives = 9
			main._physics_process(DT)
			if b.atk != null:
				kinds[b.atk.kind] = true
			var busy: bool = b.shots.size() > 0 or b.attack_kind() == "press" or b.is_lingering("rings")
			began = began or b.shots.size() > 0
			if not began:
				continue
			quiet = 0.0 if busy else quiet + DT
			longest = maxf(longest, quiet)
		_check("phase %d: field never sits empty for long (longest quiet %.2fs, attacks %s, now phase %d, hp %s)" % [ph, longest, kinds.keys(), b.phase, str(b.part_hp)], longest < 1.6 and b.phase == ph)
		if ph == 3:
			_check("core phase uses the reactor overload", kinds.has("overload"))

	_test_fortress_door()

	# 대구경 포대: 포방패가 열리고 호위탄에 싸인 대구경 포탄 → 드러난 동안 3번 맞으면 부서지고 코어가 열린다
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(300, -1300), false)
	var bg = b.BigGun.new()
	b.start_side(bg)
	var shell_n := 0
	var loose_n := 0
	var small_n := 0
	for k in int((bg.OPEN + bg.AIM + 0.1) / DT):
		b.step(DT, Vector2(300, -1300))
	for i in b.shots.size():
		if b.shots.kind[i] == b.shots.Kind.SHELL:
			shell_n += 1
		elif b.shots.kind[i] == b.shots.Kind.SMALL and b.shots.grp[i] != 0:
			small_n += 1
		elif b.shots.kind[i] == b.shots.Kind.SMALL:
			loose_n += 1
	_check("big gun opens, aims and fires one heavy shell ringed by escorts (shell %d, escorts %d, open %.2f)" % [shell_n, small_n, b.gun_open], shell_n == 1 and small_n == bg.ESCORT and b.gun_exposed and b.gun_open >= 1.0)
	_check("v0.77: the core also sprays loose small bullets everywhere but toward the player (%d)" % loose_n, loose_n >= bg.SCATTER)
	_check("the exposed gun is the brightest target", b.part_emphasis(b.BIG) > 1.5 and b.part_emphasis(0) == 1.0)
	b.damage_part(b.BIG, 8)
	_check("a hit on the exposed gun takes half its damage and staggers it (hp %d, phase %s)" % [b.part_hp[b.BIG], bg.phase], b.part_hp[b.BIG] == b.BIG_HP - 4 and bg.phase == "stagger")
	for k in int(3.0 / DT):
		b.step(DT, Vector2(300, -1300))
	var hp_c: int = b.part_hp[b.BIG]
	b.damage_part(b.BIG, 16)
	_check("closed gun door: no damage gets through (%d -> %d, exposed %s)" % [hp_c, b.part_hp[b.BIG], b.gun_exposed], not b.gun_exposed and hp_c == b.part_hp[b.BIG] and b.part_emphasis(b.BIG) < 1.0)
	b.damage_part(0, b.PART_HP)
	_check("breaking a subsystem knocks one armour plate off the core through the closed door (%d -> %d)" % [hp_c, b.part_hp[b.BIG]], not b.part_alive(0) and b.part_hp[b.BIG] == hp_c - b.PART_BREAK_DMG and b.PART_BREAK_DMG == b.BIG_HP / b.SEGS)
	b.part_hp[b.BIG] = 3
	b.damage_part(1, b.PART_HP)
	_check("a breaking subsystem never lands the last blow on the core (hp %d, phase %d)" % [b.part_hp[b.BIG], b.phase], b.part_hp[b.BIG] == 1 and b.phase == 1)
	_check("the open core signals with a colourless warp ring, the closed one with none", b.warp_rings().is_empty())
	b.gun_open = 1.0
	_check("open core: one warp ring round the core, at most two dots of shift", b.warp_rings().size() == 1 and b.warp_rings()[0].w <= 2.0)
	b.gun_open = 0.0
	b.part_hp[0] = b.PART_HP
	b.part_hp[1] = b.PART_HP
	b.part_hp[b.BIG] = hp_c
	var more := 0
	while b.part_alive(b.BIG) and more < 40:
		b.gun_exposed = true
		b.damage_part(b.BIG, 16)
		more += 1
	_check("the big gun has hit points: about twenty-five PERFECT drives break it and open the core (%d, phase %d, other parts alive %d)" % [more, b.phase, b.parts_left()], more >= 24 and more <= 26 and b.phase == 2 and b.parts_left() == 4)
	main.start_stage(1)
	b = main.boss
	b.gun_exposed = true
	var dmg_open: bool = b.core_damageable()
	b.gun_exposed = false
	_check("fortress dealing window = big gun open (open %s, closed %s)" % [dmg_open, b.core_damageable()], dmg_open and not b.core_damageable())
	b.gun_exposed = true
	b.damage_part(b.BIG, 1)
	_check("small hits (reflected bullets) on the exposed gun only chip it, no stagger", b.part_hp[b.BIG] == b.BIG_HP - 1 and b.gun_shake == 0.0)
	# 주포 탄을 막거나 되돌리면 호위탄 고리는 사라진다
	for how in ["parry", "return", "parry_escort", "return_escort"]:
		b.shots.clear()
		var g: int = b.shots.new_group()
		b.shots.spawn(Vector2(0, -1200), Vector2(0, 200), 5.0, 0.0, 0.0, b.shots.Kind.SHELL, g)
		for k in 6:
			b.shots.spawn(Vector2(0, -1200) + Vector2.from_angle(k) * 120.0, Vector2(0, 200), 5.0, 0.0, 0.0, b.shots.Kind.SMALL, g, k, 120.0)
		match how:
			"parry":
				b.on_parried({"id": "bolt", "idx": 0})
			"return":
				b.shots.reflect_one(0, Vector2(0, -1600))
			"parry_escort":
				b.on_parried({"id": "bolt", "idx": 2})
			"return_escort":
				b.shots.reflect_one(2, Vector2(0, -1600))
		var want: int = {"parry": 0, "return": 1, "parry_escort": 6, "return_escort": 7}[how]
		var shell_left := false
		for k in b.shots.size():
			shell_left = shell_left or (b.shots.kind[k] == b.shots.Kind.SHELL and b.shots.mine[k] == 0)
		_check("%s: the shell clears its escort ring only when the shell itself is hit (%d left, shell %s)" % [how, b.shots.size(), shell_left],
			b.shots.size() == want and shell_left == how.ends_with("escort"))
	b.shots.clear()
	# 주포 탄은 바닥·벽에 닿아도 사라지지 않고 튕긴다 (수명 16초로만 사라진다), 동조 코어로도 지워지지 않는다
	var gf: int = b.shots.new_group()
	b.shots.spawn(Vector2(0, -60), Vector2(0, 250), 16.0, 1.0, 0.0, b.shots.Kind.SHELL, gf)
	for k in 6:
		b.shots.spawn(Vector2(0, -60) + Vector2.from_angle(k) * 120.0, Vector2(0, 250), 16.0, 1.0, 0.0, b.shots.Kind.SMALL, gf, k, 120.0)
	b.shots.spawn(Vector2(1240, -800), Vector2(300, 0), 16.0, 1.0, 0.0, b.shots.Kind.SHELL)
	for k in 60:
		b.shots.step(1.0 / 60.0, Vector2(0, -40), Vector2.ZERO)
	_check("heavy shells bounce off the floor and walls instead of vanishing (%d left)" % b.shots.size(), b.shots.size() == 8 and b.shots.vel[0].y < 0.0)
	b.shots.clear_near(Vector2(0, -100), 400.0)
	var sh_left := 0
	for k in b.shots.size():
		sh_left += 1 if b.shots.kind[k] == b.shots.Kind.SHELL else 0
	_check("sync clear leaves heavy shells (%d)" % sh_left, sh_left == 2)
	b.shots.clear()
	# 반격 코어로 되돌린 주포 탄: 열린 코어에 크게 (닫혀 있으면 통과·피해 없음)
	var hp_s: int = b.part_hp[b.BIG]
	b.gun_exposed = true
	var sh_hit: Dictionary = b.strike_hit(b.gun_center(), 40.0)
	sh_hit["shell"] = true
	b.damage(sh_hit, 3)
	_check("a returned heavy shell hits the open core for SHELL_RETURN_DMG (%d -> %d)" % [hp_s, b.part_hp[b.BIG]], b.part_hp[b.BIG] == hp_s - b.SHELL_RETURN_DMG)
	b.gun_exposed = false
	hp_s = b.part_hp[b.BIG]
	b.damage(sh_hit, 3)
	_check("a returned shell on the closed door does nothing (%d -> %d)" % [hp_s, b.part_hp[b.BIG]], hp_s == b.part_hp[b.BIG])
	var seg0: int = b.segs_left()
	var sh0: int = b.shards.size()
	for k in 3:
		b.gun_exposed = true
		b.damage_part(b.BIG, 16)
	_check("hits on the core battery knock armour segments off the core (%d -> %d, shards +%d, armour %d)" % [seg0, b.segs_left(), b.shards.size() - sh0, b.core.armor_hp], b.segs_left() < seg0 and b.shards.size() > sh0 and b.core.armor_hp == b.part_hp[b.BIG])
	# v0.75: 맨 코어(마지막 한 방)는 반사탄으로는 안 터지고 직접 때려야 터진다
	b.part_hp[b.BIG] = 1
	b.gun_exposed = true
	b.damage_part(b.BIG, 8)
	for k in int((b.open_time + 0.3) / DT):
		b.step(DT, Vector2(300, -1300))
	var bare: Dictionary = b.strike_hit(b.core.center, 20.0)
	main.reflect_carry = 0.0
	for k in 4:
		b.emit(b.Ev.REFLECT_HIT, b.core.center, {"hit": bare, "dmg": 3.0})
	main._drain_boss_events()
	_check("bare fortress core shrugs off reflected shots (broken %s, dead %s)" % [b.core.broken, b.dead], b.core.broken and not b.dead and bare.get("kind", "") == "core" and not b.takes_reflect(bare))
	_check("a direct strike on the bare core finishes it", b.damage(bare, 1))
	# v0.78: 한 번 열리면 포탄은 꼭 한 발 쏜다 (모으는 중에 맞아도 닫히지 않는다)
	main.start_stage(1)
	b = main.boss
	b.next_t = 999.0
	var bg2 = b.BigGun.new()
	b.start_attack(bg2)
	for k in int((bg2.OPEN + 0.2) / DT):
		b.step(DT, Vector2(300, -1300))
	b.damage_part(b.BIG, 16)
	var shell2 := false
	for k in int(bg2.AIM / DT):
		b.step(DT, Vector2(300, -1300))
		for i in b.shots.size():
			shell2 = shell2 or b.shots.kind[i] == b.shots.Kind.SHELL
	_check("a hit while the core charges does not close it: the shell still fires (phase %s, shell %s)" % [bg2.phase, shell2], shell2 and bg2.phase == "out")
	b.shots.clear()
	b.lingering.clear()
	b.shots.clear()

	# 반응로 폭주: 잔탄 고리 + 주탄, 끝난다
	main.start_stage(1)
	b = main.boss
	for i in b.part_count():
		b.damage_part(i, 9999)
	_step(int((b.OPEN_TIME + 1.2) / DT))
	b.next_t = 99.0
	b.atk = null
	b.lingering.clear()
	b.shots.clear()
	var ov = b.Overload.new(b.REACTOR_POS)
	b.start_attack(ov)
	p.reset(Vector2(-1000, -400), false)
	var most := 0
	var mains := 0
	var done := false
	for k in 360:
		p.invuln = 999.0
		main._physics_process(DT)
		most = maxi(most, b.shots.size())
		if b.atk == null:
			done = true
			break
	for j in b.shots.size():
		if b.shots.kind[j] != b.shots.Kind.SMALL:
			mains += 1
	_check("overload: dense rings with main shots, then ends (max %d, mains %d)" % [most, mains], done and most >= ov.RINGS * ov.COUNT * 0.8 and mains >= 2)
	# 코어 페이즈엔 기존 탄막도 강해진다
	_check("hard spiral has 2 arms, hard fan 4 waves", b.Spiral.new(-1, b.SPIRE_TOP, Vector2.ZERO, true).arms == 2 and b.Fan.new(-1, b.SPIRE_TOP, Vector2.ZERO, true).wave_n == 4)
	main.start_stage(0)


## v0.36: 리버스 드라이브로도 근접 요격, 프레스 에임 보조 임시 표적
func _v036_test() -> void:
	var p = main.player
	# 리버스 드라이브로 팔 요격: 리버스 드라이브 피해, 팔이 밀려나 멈춘다 (드라이브가 끝나도 경직 유지)
	main.start_stage(0)
	var b = main.boss
	_air(Vector2(-700, -1500))
	_swing("warn", 0.2, 1.0, 2.0)
	var mid: Vector2 = b.sword_piv + Vector2.from_angle(b.sword_ang) * (b.HILT_GAP + b.BLADE_L * 0.5)   # 대검 날 가운데
	var side: Vector2 = Vector2.from_angle(b.sword_ang).orthogonal()
	_air(mid + side * 190.0)
	_swing("warn", 0.2, 1.0, 2.0)
	var hp3: int = b.core.armor_hp
	p.aim_phase = true
	p.aim_perfect = false
	p.aim = -side
	p.launch_parry_dash()
	_step(4)
	var flung: bool = _ph() == "fling"
	_check("after reverse drive intercept: bounce, dash ready, world speed back", p.bouncing and p.dash_cd <= 0.0 and p.dash_kind == "" and main.world_scale() == 1.0)
	_fling()
	_check("reverse drive intercepts the sword and flings it into the core (armour %d -> %d, flung %s)" % [hp3, b.core.armor_hp, flung], flung and b.core.armor_hp == hp3 - b.Greatsword.FLING_DMG and b.Greatsword.FLING_DMG > p.stats.power_damage_perfect)
	# 리버스 드라이브로 프레스 요격
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(300, -1300), false)
	var pr = b.Press.new()
	b.start_attack(pr)
	_step(int((pr.WARN + pr.DROP * 0.6) / DT))
	var lives0: int = main.lives
	p.position = Vector2(300, pr.bottom + 200.0)
	p.vel = Vector2.ZERO
	p.aim_phase = true
	p.aim = Vector2.UP
	p.launch_parry_dash()
	_step(4)
	_check("reverse drive intercepts the press (phase %s)" % pr.phase, pr.phase == "jam" and main.lives == lives0)
	# 프레스 준비 중: 에임 보조 임시 표적
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	pr = b.Press.new()
	b.start_attack(pr)
	_step(10)
	var tg: Array = b.assist_targets(Vector2(400, -2500))
	var found := false
	for t in tg:
		if absf(t["pos"].x - 400.0) < 1.0 and absf(t["pos"].y - (pr.bottom - 30.0)) < 1.0:
			found = true
	_check("press warn adds a temporary aim-assist target above the player (%d targets)" % tg.size(), found and tg.size() == 5)
	p.reset(Vector2(450, -2500), false)
	p.aim = Vector2.from_angle(-PI * 0.5 + 0.25)
	var a2: Vector2 = p._assisted(p.aim, p.CHARGE_SPEED * p.CHARGE_DASH_TIME, 0.0)
	_check("assist pulls the charge aim straight up into the press (x %.2f)" % a2.x, absf(a2.x) < 0.05 and a2.y < -0.99)
	b.atk = null
	b.lingering.clear()
	_check("no press, no temporary target", b.assist_targets(Vector2(400, -2500)).size() == 4)
	main.start_stage(0)


## v0.37: 잔탄 피격 = 과열 게이지, 돌진 직후 잔탄 무적, 퍼펙트 회피 무적 갱신, 반사는 돌진하는 동안만,
## 회전 탄막은 부채꼴 안에서만·다른 패턴이 쉴 때만, 유도탄 상향, 관측자의 잔탄
func _v037_test() -> void:
	var p = main.player
	main.start_stage(1)
	var b = main.boss
	var K = b.shots.Kind
	b.next_t = 99.0
	# 과열 게이지: 잔탄은 셀을 바로 깨지 않고 제어 불능도 없다. 동조는 유지
	p.reset(Vector2(-700, -1500), false)
	p.buffed = true
	p.buff_t = 3.0
	var lives0: int = main.lives
	for n in 3:
		p.position = Vector2(-700, -1500)
		p.vel = Vector2.ZERO
		p.invuln = 0.0
		b.shots.spawn(p.position + Vector2(5, 0), Vector2.ZERO, 5.0, 0.0, 0.0, K.SMALL)
		_step(1)
		if n == 0:
			_check("first graze starts damaged-shield feedback", p.graze_flash > 0.0)
			_check("small bullet: gauge +1, no cell lost, no stun, sync kept, brief invuln (heat %d, lives %d, stun %.2f, invuln %.2f)" % [main.heat, main.lives, p.stun, p.invuln],
				main.heat == 1 and main.lives == lives0 and p.stun <= 0.0 and p.invuln > 0.0 and p.buffed and b.shots.is_empty())
		elif n == 1:
			_check("second graze depletes shield without losing a cell", main.heat == 2 and main.lives == lives0 and p.graze_flash > 0.0)
	_check("3 small hits break one cell, gauge resets, still no stun (heat %d, lives %d)" % [main.heat, main.lives], main.heat == 0 and main.lives == lives0 - 1 and p.stun <= 0.0)
	p.position = Vector2(-700, -1500)
	p.vel = Vector2.ZERO
	p.invuln = 0.0
	main.hitstop = 0.0
	b.shots.spawn(p.position + Vector2(5, 0), Vector2.ZERO, 5.0)
	_step(1)
	_check("main bolt still hurts fully (lives %d, stun %.2f)" % [main.lives, p.stun], main.lives == lives0 - 2 and p.stun > 0.0)
	# 식는다
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(-700, -1500), false)
	main.heat = 2
	main.heat_t = main.HEAT_COOL
	for k in int((main.HEAT_COOL + 0.3) / DT):
		p.position = Vector2(-700, -1500)
		p.vel = Vector2.ZERO
		p.invuln = 999.0
		_step(1)
	_check("gauge cools one notch after %.0fs (heat %d)" % [main.HEAT_COOL, main.heat], main.heat == 1)
	# 일반 돌진 직후 0.25초는 잔탄 무적, 그 뒤엔 맞는다
	p.reset(Vector2(-700, -1500), false)
	p.invuln = 0.0
	_dash_dir("dash", Vector2.RIGHT)
	_step(int(0.3 / DT))
	_check("small guard after a normal dash (%.2f)" % p.small_guard, p.small_guard > 0.0 and p.dash_t <= 0.0)
	var h0: int = main.heat
	main.hitstop = 0.0
	b.shots.spawn(p.position + Vector2(3, 0), Vector2.ZERO, 5.0, 0.0, 0.0, K.SMALL)
	_step(1)
	_check("small bullet ignored during the guard (heat %d)" % main.heat, main.heat == h0 and b.shots.size() == 1)
	_step(int(0.3 / DT))
	p.position = b.shots.pos[0]
	p.vel = Vector2.ZERO
	_step(1)
	_check("hits once the guard is over (heat %d)" % main.heat, main.heat == h0 + 1)
	b.shots.clear()

	# 퍼펙트 회피한 돌진 중 다른 탄에 닿으면 추가 무적이 처음 길이로 되돌아온다
	p.reset(Vector2(-700, -1500), false)
	b.shots.clear()
	_dash_dir("dash", Vector2.RIGHT)
	b.shots.spawn(p.position + Vector2(20, 0), Vector2.ZERO, 5.0, 0.0, 0.0, b.shots.Kind.PURPLE)
	_step(1)
	_check("perfect evade granted (invuln %.2f)" % p.invuln, p.evade_rewarded and p.invuln > 0.75)
	_step(8)
	var low: float = p.invuln
	b.shots.spawn(p.position + Vector2(30, 0), Vector2.ZERO, 5.0)       # 이번 프레임에 기체가 앞으로 나아가며 닿는다
	var lv: int = main.lives
	_step(1)
	_check("touching another bullet mid-dash resets the invuln (%.2f -> %.2f), no damage" % [low, p.invuln], p.invuln > low + 0.1 and p.invuln > 0.75 and main.lives == lv and p.dash_t > 0.0)
	b.shots.clear()

	# 반사 코어: 리버스 드라이브로 돌진하는 동안만 (적중해 튕겨나면 끝)
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	p.stats.reflect = true
	p.reset(b.part_pos(0) + Vector2(-200, 0), false)
	p.aim_phase = true
	p.aim = Vector2.RIGHT
	_check("reflect is off before the dash", not p.is_reflecting())
	p.aim_perfect = false
	p.launch_parry_dash()
	_check("normal parry drive also reflects (up to cap)", p.is_reflecting() and p.reflect_left == p.REFLECT_CAP_NORMAL)
	p.reset(b.part_pos(0) + Vector2(-200, 0), false)
	p.aim_phase = true
	p.aim_perfect = true
	p.aim = Vector2.RIGHT
	p.launch_parry_dash()
	_check("reflect is on during the PERFECT reverse drive", p.is_reflecting())
	_step(6)
	_check("hit -> bouncing: reflect ends right away (bouncing %s)" % p.bouncing, p.bouncing and not p.is_reflecting())
	b.shots.spawn(p.position + Vector2(30, 0), Vector2.ZERO, 5.0)
	_step(1)
	_check("bullet near the bouncing ship is not returned", b.shots.size() == 1 and b.shots.mine[0] == 0)
	p.stats.reflect = false
	b.shots.clear()

	# 회전 탄막: 부채꼴 안에서만, 줄기 하나, 옛날보다 훨씬 성김
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(500, -1500), false)
	var sp = b.Spiral.new(-1, b.SPIRE_TOP, p.position)
	b.start_attack(sp)
	var maxdev := 0.0
	for k in 330:
		p.position = Vector2(500, -1500)
		p.vel = Vector2.ZERO
		p.invuln = 999.0
		main._physics_process(DT)
		for j in b.shots.size():
			if b.shots.kind[j] == K.SMALL:
				maxdev = maxf(maxdev, absf(wrapf(b.shots.vel[j].angle() - sp.center, -PI, PI)))
		if b.atk == null:
			break
	var toward: float = (p.position - b.SPIRE_TOP).angle()
	_check("spiral: aimed at the player, sweeps only inside its fan (dev %.2f <= %.2f)" % [maxdev, sp.SWEEP], absf(wrapf(sp.center - toward, -PI, PI)) < 0.05 and maxdev <= sp.SWEEP + 0.02 and maxdev > sp.SWEEP * 0.8)
	_check("spiral: sparse (%d small bullets, was ~64)" % sp.smalls, sp.smalls >= 20 and sp.smalls <= 30 and sp.arms == 1)
	# 다른 패턴이 쉬는 동안에만 혼자
	var calm_seen := false
	var busy_seen := false
	var dummy = b.Rings.new(b.REACTOR_POS)
	for k in 150:
		b.atk = null
		b.beat = 2                                     # 큰 탄막 박
		b.last_heavy = ""
		b.want = ""
		b.hold = 0.0
		b.shots.clear()
		b.lingering.clear()
		b._choose(Vector2(-500, -1500))
		if b.atk != null and b.atk.kind == "spiral":
			calm_seen = true
		b.atk = null
		b.beat = 2
		b.last_heavy = ""
		b.want = ""
		b.hold = 0.0
		b.lingering = [dummy]
		for w in 20:                                   # 기다려도(GUN_HOLD) 필드가 안 비면 다른 탄막으로 넘어간다
			if b.atk == null:
				b._choose(Vector2(-500, -1500))
		if b.atk != null and b.atk.kind == "spiral":
			busy_seen = true
	b.lingering.clear()
	_check("spiral is used only when nothing else is going on (calm %s, with another pattern %s)" % [calm_seen, busy_seen], calm_seen and not busy_seen)
	# 많은 탄이 떠 있어도 안 쓴다 / 쓰는 순간엔 유도탄을 같이 쏘지 않는다
	var many_seen := false
	var homing_with_spiral := false
	for k in 150:
		b.atk = null
		b.beat = 2
		b.last_heavy = ""
		b.want = ""
		b.hold = 0.0
		b.shots.clear()
		b.lingering.clear()
		b._choose(Vector2(-500, -1500))
		if b.atk != null and b.atk.kind == "spiral" and b.is_lingering("homing"):
			homing_with_spiral = true
		b.atk = null
		b.beat = 2
		b.last_heavy = ""
		b.want = ""
		b.hold = 0.0
		b.lingering.clear()
		for j in 12:
			b.shots.spawn(Vector2(300, -1500), Vector2.ZERO, 5.0)
		for w in 20:
			if b.atk == null:
				b._choose(Vector2(-500, -1500))
		if b.atk != null and b.atk.kind == "spiral":
			many_seen = true
	b.shots.clear()
	b.lingering.clear()
	b.atk = null
	_check("spiral skipped while many bullets are out; never started with homing (many %s, homing+spiral %s)" % [many_seen, homing_with_spiral], not many_seen and not homing_with_spiral)

	# 유도탄: 더 빠르고 더 잘 쫓는다
	b.last = ""
	var hm = b.Homing.new()
	b.start_attack(hm)
	for k in int(1.2 / DT):
		main._physics_process(DT)
		if b.shots.size() > 0:
			break
	_check("homing is faster (%.0f px/s) and turns harder (%.1f rad/s)" % [b.shots.vel[0].length() if b.shots.size() > 0 else 0.0, b.shots.HOMING_TURN],
		b.shots.size() > 0 and b.shots.vel[0].length() >= 265.0 and b.shots.HOMING_TURN >= 2.0)
	b.shots.clear()
	b.atk = null

	# 관측자: 어깨포마다 큰 유도탄 한 발 (둘 다 부서지면 방패 보석에서)
	main.start_stage(0)
	b = main.boss
	b.wake()
	b.next_t = 99.0
	p.reset(Vector2(-700, -1500), false)
	b.start_attack(b.Homing.new())
	for k in int(2.0 / DT):
		p.invuln = 999.0
		main._physics_process(DT)
		if b.shots.size() > 0:
			break
	_check("observer missile: one big homing missile per shoulder cannon (%d)" % b.shots.size(), b.shots.size() == 2 and b.shots.kind[0] == K.HOMING)
	b.shots.clear()
	b.atk = null
	b.damage_part(0, 999)
	b.damage_part(1, 999)
	_check("observer missile: with both cannons broken it comes from the shield gem", b.homing_origins().size() == 1 and b.homing_origins()[0][1] == b.shield_center())
	# 관측자 유도탄 선회: 앞쪽 목표는 쫓고, 지나친 목표로는 돌아오지 않는다
	var sh = b.shots
	sh.clear()
	sh.spawn(Vector2(0, -1500), Vector2(300, 0), 5.0, 0.0, 0.0, K.HOMING, 0, 0.0, 0.0, b.PLACEMENT_STEER)
	for k in 20:
		sh.step(DT, Vector2(400, -1300), Vector2.ZERO)
	var bent_front: float = sh.vel[0].angle()
	sh.clear()
	sh.spawn(Vector2(0, -1500), Vector2(300, 0), 5.0, 0.0, 0.0, K.HOMING, 0, 0.0, 0.0, b.PLACEMENT_STEER)
	for k in 20:
		sh.step(DT, Vector2(-400, -1500), Vector2.ZERO)
	var bent_back: float = sh.vel[0].angle()
	sh.clear()
	# 돌진패리 리버스 드라이브 = 피해 20% 더
	var pdp = main.player
	pdp.dash_kind = "power"
	pdp.perfect_dash = true
	pdp.power_boost = false
	var d_plain: int = pdp._strike_damage()
	pdp.power_boost = true
	var d_boost: int = pdp._strike_damage()
	pdp.power_boost = false
	pdp.dash_kind = ""
	_check("dash-parry reverse drive deals 20%% more (%d -> %d)" % [d_plain, d_boost], d_boost == int(round(d_plain * 1.2)) and d_boost > d_plain)
	_check("observer missile chases a target ahead but does not turn back for one behind (ahead %.2f rad, behind %.2f)" % [bent_front, bent_back], bent_front > 0.10 and bent_front < 0.25 and absf(bent_back) < 0.01)
	var pr_open = main.Profile.new()
	pr_open.persist = false
	pr_open.open_all = true
	_check("hidden open-all: every stage can be chosen", pr_open.can_play(pr_open.Stages.LIST.size() - 1) and not main.Profile.new().can_play(pr_open.Stages.LIST.size() - 1))
	main.start_stage(0)


## v0.38: 프레스 정지선이 위로, 돌진패리(퍼펙트 회피 직후 구간의 패리 = PERFECT), 외부 시스템 체력 30
func _v038_test() -> void:
	var p = main.player
	main.start_stage(1)
	var b = main.boss
	var K = b.shots.Kind
	b.next_t = 99.0
	_check("fortress parts have 70 hp", b.PART_HP == 70 and b.part_hp[0] == 70)
	# 프레스 정지선: 예전 정지선(-650)과 새 정지선(-900) 사이는 이제 판 아래(안전)가 아니라 안전 구역이 더 넓다
	var pr = b.Press.new()
	_check("press stops higher (STOP_Y %.0f)" % pr.STOP_Y, pr.STOP_Y == -900.0)
	b.start_attack(pr)
	p.reset(Vector2(300, -780), false)                 # 새 정지선 아래: 예전엔 정지선 위라 맞았을 높이
	p.invuln = 0.0
	var lives0: int = main.lives
	for k in int((pr.WARN + pr.DROP + 0.6) / DT):
		p.position = Vector2(300, -780)
		p.vel = Vector2.ZERO
		main._physics_process(DT)
	_check("standing below the new stop line is safe (lives %d->%d, phase %s)" % [lives0, main.lives, pr.phase], main.lives == lives0 and pr.phase == "hold")
	b.atk = null
	b.lingering.clear()

	# 돌진패리: PERFECT 는 타이밍대로 (돌진해도 늦게 누른 패리는 일반), 대신 드라이브 뒤 돌진·차지 쿨다운이 바로 돌아온다
	p.reset(Vector2(-700, -1500), false)
	p.stats.breakthrough = false
	main.hitstop = 0.0
	main.slowmo = 0.0
	b.shots.clear()
	p.parry_press()
	_step(6)                                            # 패리를 누른 지 0.1초 (PERFECT 판정 0.07초는 지났고, 패리 유지 0.14초 안)
	_dash_dir("dash", Vector2.RIGHT)
	_check("dash-parry state while dashing", p.is_dash_parry() and p.parry_active and p.parry_t > p.PERFECT_WINDOW)
	b.shots.spawn(p.position + Vector2(40, 0), Vector2.ZERO, 5.0)
	_step(1)
	_check("late parry while dashing is NOT perfect (dash-parry no longer upgrades it) (aim %s, perfect %s, boost %s)" % [p.aim_phase, p.aim_perfect, p.aim_boost], p.aim_phase and not p.aim_perfect and p.aim_boost)
	var normal_reach: float = p.PARRY_DASH_SPEED * p.NORMAL_DRIVE_TIME
	_check("normal reverse drive has limited range (reach %.0f)" % p.parry_dash_reach(), p.parry_dash_reach() < 1300.0)
	p.dash_cd = 0.5
	p.charge_cd = 0.8
	p.aim = Vector2.RIGHT
	p.launch_parry_dash()
	_check("dash-parry drive: dash and charge cooldowns come back at once (dash %.2f, charge %.2f)" % [p.dash_cd, p.charge_cd], p.power_boost and p.dash_kind == "power" and p.dash_cd <= 0.0 and p.charge_cd <= 0.0)
	var x0: float = p.position.x
	_step(int(0.9 / DT))
	_check("normal drive stops near its range (%.0f px)" % (p.position.x - x0), p.position.x - x0 < normal_reach * 1.6)
	_check("boost ends with the dash", not p.power_boost)
	p.parry_release()
	p.aim_phase = false
	p.reset(Vector2(-700, -1000), false)               # PERFECT 패리 드라이브는 사거리 무제한
	main.hitstop = 0.0
	main.slowmo = 0.0
	b.shots.clear()
	p.parry_press()
	b.shots.spawn(p.position + Vector2(40, 0), Vector2.ZERO, 5.0)
	_step(1)
	_check("parry right on time is PERFECT and its drive range is unlimited (perfect %s, reach %.0f)" % [p.aim_perfect, p.parry_dash_reach()], p.aim_phase and p.aim_perfect and p.parry_dash_reach() >= p.UNLIMITED_REACH)
	p.aim = Vector2.RIGHT
	p.launch_parry_dash()
	x0 = p.position.x
	var far_x := x0
	var after_v := 0.0                                  # 드라이브가 끝난 뒤 남은 속도 (빠른 드라이브가 끝나고 튕겨 날아가지 않게)
	for k in int(0.9 / DT):
		_step(1)
		far_x = maxf(far_x, p.position.x)
		if p.dash_kind == "":
			after_v = maxf(after_v, p.vel.length())
	_check("and goes farther (%.0f px)" % (far_x - x0), far_x - x0 > normal_reach * 1.15 or far_x >= p.WALL_R - 20.0)
	_check("PERFECT drive leaves no runaway speed after it ends (%.0f)" % after_v, after_v < 2000.0)
	p.parry_release()
	p.aim_phase = false
	# 돌진하지 않으면 같은 늦은 패리는 보통 판정
	p.reset(Vector2(-700, -1000), false)
	main.hitstop = 0.0
	main.slowmo = 0.0
	b.shots.clear()
	p.parry_press()
	_step(6)
	_check("not dashing: no dash-parry", not p.is_dash_parry())
	b.shots.spawn(p.position + Vector2(25, 0), Vector2.ZERO, 5.0)
	_step(1)
	_check("same late parry without a dash is normal (not perfect, no boost)", p.aim_phase and not p.aim_perfect and not p.aim_boost)
	p.parry_release()
	p.aim_phase = false
	# 차지 강습·리버스 드라이브 중에는 해당 없음 (일반 돌진만)
	p.reset(Vector2(-700, -1000), false)
	_dash_dir("charge", Vector2.RIGHT)
	_check("charge assault counts as a dash for dash-parry", p.is_dash_parry())
	p.dash_kind = "power"
	p.dash_t = 0.2
	_check("reverse drive does not", not p.is_dash_parry())
	p.dash_t = 0.0
	p.dash_kind = ""
	# 차지 강습 중 패리: 돌진패리 (늦게 누른 패리는 PERFECT 아님)
	p.reset(Vector2(-700, -1000), false)
	main.hitstop = 0.0
	main.slowmo = 0.0
	b.shots.clear()
	p.parry_press()
	_step(6)
	_dash_dir("charge", Vector2.RIGHT)
	b.shots.spawn(p.position + Vector2(40, 0), Vector2.ZERO, 5.0)
	_step(1)
	_check("parry during a charge assault is a dash-parry, timing decides PERFECT (aim %s, perfect %s, boost %s)" % [p.aim_phase, p.aim_perfect, p.aim_boost], p.aim_phase and not p.aim_perfect and p.aim_boost)
	p.parry_release()
	p.aim_phase = false
	# 돌진이 끝난 직후 잠깐은 인정, 곧 끝난다. 맞으면 사라진다
	p.reset(Vector2(-700, -1000), false)
	main.hitstop = 0.0
	_dash_dir("dash", Vector2.RIGHT)
	_step(int(0.3 / DT))
	_check("just after the dash: still counts (%.2f)" % p.dash_parry_t, p.dash_t <= 0.0 and p.is_dash_parry())
	_step(int(0.2 / DT))
	_check("grace ends shortly after (%.2f)" % p.dash_parry_t, not p.is_dash_parry())
	p.reset(Vector2(-700, -1000), false)
	_dash_dir("dash", Vector2.RIGHT)
	_step(int(0.3 / DT))
	p.on_hurt(Vector2.RIGHT)
	_check("being hit ends it", not p.is_dash_parry())
	main.start_stage(0)


## v0.39: 근접공격 예고 통일 (melee_warning), 돌진패리 사거리
func _v039_test() -> void:
	main.start_stage(0)
	var b = main.boss
	_air(Vector2(-700, -1500))
	for ph in ["set", "warn"]:
		_swing(ph, 0.2, 1.0, 2.0)
		_check("arm %s phase is a melee warning" % ph, b.melee_warning())
	for ph in ["rise", "swing", "recoil", "return"]:                  # v0.124: 날아오르는 준비 동작(rise)엔 경고가 없다 (멈춘 뒤에만)
		_swing(ph, 0.2, 1.0, 2.0)
		_check("arm %s phase is not" % ph, not b.melee_warning())
	b.atk = null
	_check("no attack, no melee warning", not b.melee_warning())
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	var pr = b.Press.new()
	b.start_attack(pr)
	_check("press warn is a melee warning", b.melee_warning())
	pr.set_phase("drop")
	_check("press drop is too", b.melee_warning())
	pr.set_phase("hold")
	_check("press hold is not", not b.melee_warning())
	b.atk = null
	b.start_attack(b.Fan.new(0, b.battery_tip(0), Vector2(0, -1500)))
	_check("bullet attacks are not melee warnings", not b.melee_warning())
	b.atk = null
	main.start_stage(0)


## v0.42: 과열 정도(heat_level)는 맞을수록 오르고 식어 가면서 연속으로 줄어든다 (HUD 셀의 금·기체 달아오름 용)
func _v042_test() -> void:
	main.heat = 0
	_check("no heat: level 0", main.heat_level() == 0.0)
	main.heat = 1
	main.heat_t = main.HEAT_COOL
	_check("one hit: 0.5 (%.2f)" % main.heat_level(), absf(main.heat_level() - 0.5) < 0.01)
	main.heat = 2
	main.heat_t = main.HEAT_COOL
	_check("two hits: 1.0 (%.2f)" % main.heat_level(), absf(main.heat_level() - 1.0) < 0.01)
	main.heat_t = 0.0
	_check("fully cooled second notch = one hit's level (%.2f)" % main.heat_level(), absf(main.heat_level() - 0.5) < 0.01)
	main.heat = 1
	main.heat_t = 0.0
	_check("about to be cold: 0 (%.2f)" % main.heat_level(), main.heat_level() < 0.01)
	main.heat = 0

	# 다른 공격(주탄·융해 지대)으로 셀을 잃으면 쌓인 과열은 사라진다
	main.start_stage(1)
	var b = main.boss
	var p = main.player
	b.next_t = 99.0
	p.reset(Vector2(-700, -1500), false)
	p.invuln = 0.0
	main.heat = 2
	main.heat_t = main.HEAT_COOL
	b.shots.spawn(p.position + Vector2(5, 0), Vector2.ZERO, 5.0)
	var lv: int = main.lives
	_step(1)
	_check("cell lost to a main bolt clears the heat (lives %d->%d, heat %d)" % [lv, main.lives, main.heat], main.lives == lv - 1 and main.heat == 0)
	main.start_stage(1)
	main.heat = 2
	main.heat_t = main.HEAT_COOL
	lv = main.lives
	main.on_lava(Vector2(0, 0))
	_check("cell lost to lava clears the heat (lives %d->%d, heat %d)" % [lv, main.lives, main.heat], main.lives == lv - 1 and main.heat == 0)
	main.start_stage(0)


## v0.44: 적중 직후 잠깐 시작한 일반 돌진은 표적과 충돌하지 않는다, 차지 자동 발사 0.9초, 차지 쿨다운 1.7초
func _v044_test() -> void:
	main.start_stage(0)
	var b = main.boss
	var p = main.player
	_check("charge still needs a 0.6s hold and auto-fires after 0.9s", is_equal_approx(p.stats.charge_time, 0.6) and p.CHARGE_AUTO == 0.9)
	var pp: Vector2 = b.part_pos(0)
	_air(pp + Vector2(-160, 0))
	_dash_dir("charge", Vector2.RIGHT)
	_step(6)
	var hp1: int = b.part_hp[0]
	_check("charge hit: cooldown refunded, pass-through window open (hp %d, cd %.2f, pass %.2f)" % [hp1, p.dash_cd, p.strike_pass_t], hp1 == b.PART_HP - 3 and p.dash_cd <= 0.0 and p.strike_pass_t > 0.0)
	main.hitstop = 0.0
	p.position = pp + Vector2(-30, 0)                  # 아직 표적 안쪽 (부위 반지름 안)
	p.vel = Vector2.ZERO
	_dash_dir("dash", Vector2.RIGHT)
	_step(6)
	_check("dash right after the hit slips out of the target circle (hp %d, pass %s, still dashing %s)" % [b.part_hp[0], p.dash_pass, p.dash_t > 0.0], b.part_hp[0] == hp1 and p.dash_kind == "dash" and p.dash_t > 0.0)
	_step(int(0.6 / DT))
	_check("window closes (%.2f)" % p.strike_pass_t, p.strike_pass_t <= 0.0)
	p.position = pp + Vector2(-90, 0)
	p.vel = Vector2.ZERO
	p.dash_cd = 0.0
	_dash_dir("dash", Vector2.RIGHT)
	_step(6)
	_check("later dashes hit as usual (hp %d)" % b.part_hp[0], b.part_hp[0] == hp1 - 1)
	# 원 안쪽에서만 통과: 맞힌 직후라도 원 밖에서 뒤돌아 돌진하면 다시 맞는다
	_air(pp + Vector2(-160, 0))
	_dash_dir("charge", Vector2.RIGHT)
	_step(6)
	hp1 = b.part_hp[0]
	main.hitstop = 0.0
	p.position = pp + Vector2(150, 0)                   # 원(부위 반지름 + 기체) 바깥
	p.vel = Vector2.ZERO
	_dash_dir("dash", Vector2.LEFT)
	_check("pass window is open but only inside the circle (pass %s)" % p.dash_pass, p.dash_pass and p.strike_pass_t > 0.0)
	_step(6)
	_check("turning around right after a hit: the dash hits again (hp %d -> %d)" % [hp1, b.part_hp[0]], b.part_hp[0] == hp1 - 1 and not p.dash_pass)
	# 패리는 차지를 멈추지 않는다
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(-700, -1500), false)
	main.hitstop = 0.0
	p.stats.breakthrough = false
	main._dash_input(true)
	_step(int(0.3 / DT))
	main._parry_input(true)
	_check("pressing parry does not cancel the charge (charging %s, t %.2f)" % [p.charging, p.charge_t], p.charging and p.charge_t > 0.1)
	main._parry_input(false)
	_step(int(0.5 / DT))
	_check("charge completes after the parry (charged %s)" % p.is_charged(), p.is_charged())
	# 패리에 성공하면 차지는 끊긴다: 리버스 드라이브 뒤에 차지 강습이 따로 나가지 않는다
	main.hitstop = 0.0
	main._parry_input(true)
	b.shots.spawn(p.position + Vector2(25, 0), Vector2.ZERO, 5.0)
	_step(1)
	_check("parry success ends the charge (aim %s, charging %s)" % [p.aim_phase, p.charging], p.aim_phase and not p.charging and p.pending_kind == "")
	main._parry_input(false)                            # 떼면 패리 돌진 발사
	_step(int(0.5 / DT))
	main._dash_input(false)
	var fired := false
	for k in int(2.0 / DT):
		_step(1)
		if p.dash_kind == "charge":
			fired = true
	_check("no charge assault follows the reverse drive (fired %s)" % fired, not fired)
	main.start_stage(0)


## v0.50: 크라켄 표적은 방어막에 싸인 외눈(코어) 하나. 돌진·차지는 막히고 리버스 드라이브만 뚫는다, 방어막 동안 코어 하한,
## 촉수를 다 끊으면 방어막이 깨진다, 연타 3종, 첫 타 예고 여유, 빠른 차지, 차지 완료 슬로우
func _kraken_shield_test() -> void:
	main.start_stage(2)
	var b = main.boss
	var p = main.player
	b.next_t = 99.0
	_check("kraken: tentacles are not strike targets", b.strike_hit(b.part_pos(0), 20.0).is_empty())
	var sh: Dictionary = b.strike_hit(b.CORE_POS + Vector2(0, b.SHIELD_R + 10.0), 20.0)
	_check("kraken: the shield around the core is the only target", sh.get("kind", "") == "shield")
	_check("kraken shield: charges bounce, reverse drives and full-sync charges get through",
		b.blocks_strike(sh, "charge", false, false) and b.blocks_strike(sh, "dash", false, false) and not b.blocks_strike(sh, "power", false, false) and not b.blocks_strike(sh, "charge", false, true))
	_check("kraken: assist sees only the core (no tentacle targets)", b.assist_targets(Vector2(0, -1500)).size() == 1)
	for kind in ["tips", "ring", "ink"]:               # 탄막 3종: 발사점이 사방에 있고, 끝까지 돌아 탄을 쏜다
		b.reset()
		b.next_t = 99.0
		b._ppos = Vector2(300, -700)
		b.start_attack(b.Barrage.new(kind, b.emitters(), b._ppos) if kind in ["tips", "ring"] else b._fire(kind, b._ppos, false))
		var spawned := 0
		for k in 600:
			b.step(DT, b._ppos)
			spawned = maxi(spawned, b.shots.size())
			if b.atk == null:
				break
		_check("kraken barrage %s finishes and fires (%d shots)" % [kind, spawned], b.atk == null and spawned >= 4)
	b.reset()
	b.next_t = 99.0
	b._start("ring", [0, 1, 2, 3, 4, 5] as Array[int], Vector2(300, -700), false)   # 탄막에는 저격 유도탄이 섞여 날아온다
	_check("kraken barrage starts alone, with a golden shot still owed", b.atk != null and b.atk.kind == "ring" and not b.is_lingering("snipe") and b.shot_due)
	b.atk = null
	for k in b.CROWD_CAP + 5:
		b.shots.spawn(Vector2(300, -900), Vector2.ZERO, 10.0)
	b._choose(Vector2(300, -700))
	_check("kraken: the golden shot fills the wait while the barrage clears", b.atk == null and b.is_lingering("snipe") and not b.shot_due)
	_check("kraken melee waits while the sniper is still aiming", not b._shots_clear(Vector2(300, -700)))
	_kraken_snipe_test(b)
	_intercept_mark_test(b)
	b.reset()
	for k in b.CROWD_CAP + 5:                                # 화면에 탄이 많으면 다음 공격을 미룬다
		b.shots.spawn(Vector2(300, -900), Vector2(0, 0), 10.0)
	b._choose(Vector2(300, -700))
	_check("kraken holds the next attack while the screen is crowded", b.atk == null and b.lingering.is_empty())
	var rot: int = b.rot_k
	for k in 12:
		if b.atk == null:
			b._choose(Vector2(300, -700))
	_check("kraken: a long crowd turns the barrage turn into a melee (%s)" % b.attack_kind(), b.attack_kind() == "pound" and b.rot_k == rot)
	# 눈알 쓸기: 광선이 닿을 때를 알고, 도는 동안 금색 한 발이 광선과 겹치지 않게 끼어든다
	b.reset()
	b.shots.clear()
	b.next_t = 99.0
	var ep := Vector2(300, -700)
	b._ppos = ep
	b._start("eye_beam", [] as Array[int], ep, false)
	var eye = b.atk
	var due: Array = eye.answer_times(ep)
	var hit_t := -1.0
	var gold_t := -1.0
	var god_was: bool = main.debug.god
	main.debug.god = true
	for k in int(8.0 / DT):
		b.step(DT, ep)
		if b.atk != eye:
			break
		if gold_t < 0.0 and b.is_lingering("snipe"):
			gold_t = k * DT + b.SNIPE_LEAD
		if hit_t < 0.0 and eye.phase == "fire" and absf(angle_difference(eye._angle(0), (ep - eye.origin).angle())) < absf(eye.spin) * DT * 1.5:
			hit_t = k * DT
	main.debug.god = god_was
	_check("eye sweep tells when the beam arrives (%s, seen %.2f)" % [due, hit_t], due.size() == 1 and absf(float(due[0]) - hit_t) < 0.1)
	_check("eye sweep: one golden shot joins, away from the beam (%.2f vs %.2f)" % [gold_t, hit_t], gold_t > 0.0 and absf(gold_t - hit_t) >= b.ANSWER_GAP - 0.1)
	b.shots.clear()
	b.reset()
	b.next_t = 99.0
	_check("kraken emitters: siphon + tentacle tips + legs", b.emitters().size() == 9)
	var fixed_a: Array = []                                 # 고정 탄막: 플레이어가 어디 있든 같은 방향으로 쏜다
	for pp in [Vector2(-150, -300), Vector2(120, -500), Vector2(-1000, -1200)]:   # 같은 구역(바로 아래) 두 곳 + 왼쪽
		b.reset()
		b.next_t = 99.0
		b.start_attack(b._fire("ink", pp, false))
		for k in 80:
			b.step(DT, pp)
		fixed_a.append(b.shots.vel[0].angle() if b.shots.size() > 0 else 99.0)
	_check("ink fires in fixed directions: same within a sector, another sector picks another (%s)" % str(fixed_a), absf(fixed_a[0] - fixed_a[1]) < 0.001 and absf(fixed_a[0] - fixed_a[2]) > 0.3)
	var lsw = b.Lash.new(4, true)                           # 고정 휩쓸기: 바깥 수평 → 아래
	lsw.boss = b
	lsw.aim_at(Vector2(900, -300))
	_check("fixed sweep: left-low tentacle sweeps from outer horizontal to straight down (%.2f -> %.2f)" % [lsw.th0, lsw.th1], lsw.th0 > PI and lsw.th1 < PI * 0.5)
	main.debug.god = true
	p.reset(b.CORE_POS + Vector2(0, b.SHIELD_R + 200.0), false)
	var a0: int = b.core.armor_hp
	_dash_dir("charge", Vector2.UP)
	var bounced := false
	for k in 30:
		main.hitstop = 0
		main._physics_process(DT)
		if p.vel.y > 0.0 and b.shield_flash > 0.0:
			bounced = true
	_check("charge into the shield: blocked, no core damage, bounced out (core %d)" % b.core.armor_hp, b.core.armor_hp == a0 and bounced)
	main.on_strike(sh, 12, p.position, Vector2.UP, "power", false, false)
	_check("reverse drive pierces a full shield only partly and leaves the panels alone (core %d -> %d, shield %.2f)" % [a0, b.core.armor_hp, b.shield_frac()],
		b.core.armor_hp == a0 - int(round(12 * b.SHIELD_PASS_MIN)) and b.shield_frac() == 1.0)
	for j in 5:
		b.panel_gone[j] = true
	var a1: int = b.core.armor_hp
	b.damage(sh, 12)
	_check("a worn shield lets more through (pass %.2f, core %d -> %d)" % [b.shield_pass(), a1, b.core.armor_hp], a1 - b.core.armor_hp > int(round(12 * b.SHIELD_PASS_MIN)) and b.pierce > 0.0)
	for k in 30:
		if b.phase == 1:
			b.damage(sh, 16)
	for k in 60:
		if b.phase == 1:
			b.damage(sh, 16)
	_check("drives alone grind the core to the floor and the shield breaks (core %d, phase %d)" % [b.core.armor_hp, b.phase], b.core.armor_hp == b.CORE_FLOOR and not b.core.broken and b.phase == 2)
	main.debug.god = false
	main.reset_run()
	b.next_t = 99.0
	var c1: int = b.core.armor_hp
	b.damage_part(0, 8)
	_check("one intercept wounds a tentacle and hurts the core through the shield (%d -> %d)" % [c1, b.core.armor_hp], b.part_alive(0) and b.part_hp[0] == b.PART_HP - 8 and b.core.armor_hp < c1 and not b.panel_gone[0])
	b.damage_part(0, 8)
	_check("the second intercept cuts it and its shield panel drops (%.2f left)" % b.shield_frac(), not b.part_alive(0) and b.panel_gone[0] and absf(b.shield_frac() - 5.0 / 6.0) < 0.01 and b.phase == 1)
	b.damage_part(1, 16)
	_check("a strong intercept cuts at once and drops that tentacle's panel", not b.part_alive(1) and b.panel_gone[1] and not b.panel_gone[2])
	var a2: int = b.core.armor_hp
	b.damage(sh, 12)
	_check("fewer panels let more through (pass %.2f, core %d -> %d)" % [b.shield_pass(), a2, b.core.armor_hp], a2 - b.core.armor_hp > int(round(12 * b.SHIELD_PASS_MIN)))
	_check("each cut tentacle adds 25%%p: two cuts = full damage through the shield (pass %.2f, took %d of 12)" % [b.shield_pass(), a2 - b.core.armor_hp], absf(b.shield_pass() - 1.0) < 0.01 and a2 - b.core.armor_hp == 12)
	b.phase = 3
	var a3: int = b.core.armor_hp
	b._feed_core(8)
	_check("the shattered core takes SHIELD_PASS_MAX (x%.1f) damage (%d -> %d)" % [b.SHIELD_PASS_MAX, a3, b.core.armor_hp], a3 - b.core.armor_hp == int(round(8 * b.SHIELD_PASS_MAX)))
	b.phase = 1
	for k in 600:
		b.next_t = 99.0
		b.step(DT, Vector2(0, -700))
	_check("a cut tentacle never regrows (grown %.2f)" % b.grown[0], not b.part_alive(0) and not b.tent_ready(0) and b.grown[0] == 0.0)
	_check("hunting tentacles cannot be cut: an intercept only hurts the core", not b.damage_part(6, 99) and b.part_alive(6) and b.tent_ready(6))
	for i in range(2, 6):
		b.damage_part(i, 16)
	_check("all six panels gone -> the shield breaks (phase %d)" % b.phase, b.shield_frac() == 0.0 and b.phase == 2)
	main.reset_run()                                          # 한 패턴에 하나만 끊긴다 / 연타를 다 요격하면 마지막 타는 반드시
	b.next_t = 99.0
	var rd6: Array[int] = [0, 1, 2, 3, 4, 5]
	var cb = b._pound(rd6, Vector2(300, -1200))
	b.start_attack(cb)
	b.step(DT, Vector2(300, -1200))
	var ks: Array = cb.kids
	b.damage_part(ks[0].tents[0], 16)
	b.damage_part(ks[1].tents[0], 16)
	_check("one cut per pattern: a strong intercept cuts the first, the second only wounds (%s, %s)" % [b.part_alive(ks[0].tents[0]), b.part_alive(ks[1].tents[0])],
		not b.part_alive(ks[0].tents[0]) and b.part_alive(ks[1].tents[0]) and b.part_hp[ks[1].tents[0]] == 1)
	main.reset_run()
	b.next_t = 99.0
	cb = b._pound(rd6, Vector2(300, -1200))
	b.start_attack(cb)
	b.step(DT, Vector2(300, -1200))
	ks = cb.kids
	for kd in ks:
		b.damage_part(kd.tents[0], 8)
	var alive_n := 0
	for kd in ks:
		if b.part_alive(kd.tents[0]):
			alive_n += 1
	_check("intercepting every hit of a combo cuts the last one (and only it)", ks.size() == 3 and alive_n == 2 and not b.part_alive(ks[2].tents[0]))
	var attack_refs := _kraken_restart_refs(b, rd6)
	_check("restart releases the Kraken combo and its child", attack_refs[0].get_ref() == null and attack_refs[1].get_ref() == null)
	_check("restart releases an intercepted standalone Kraken attack", attack_refs[2].get_ref() == null)

	# 첫 타 여유: 단독 내려치기는 판정까지 LEAD_K 배, 연타의 두 번째부터는 원래 박자
	main.reset_run()
	b.next_t = 99.0
	var h = b.Hammer.new(1)
	b.start_attack(h)
	h.claim()
	var t_first := _frames_to_strike(h, Vector2(300, -1300))
	main.reset_run()
	b.next_t = 99.0
	h = b.Hammer.new(1)
	h.lead = false
	b.start_attack(h)
	h.claim()
	var t_plain := _frames_to_strike(h, Vector2(300, -1300))
	_check("first hit telegraphs longer (%d vs %d frames)" % [t_first, t_plain], absf(float(t_first) / t_plain - h.LEAD_K) < 0.08)

	# 연타 3종: 서로 다른 촉수가 처음부터 함께 올라오고, 또렷한 예고는 한 번에 하나, 순서대로 친다
	for kind in ["pound"]:                                  # 연속 내려치기 (내려치기·소용돌이·행진을 하나로)
		main.reset_run()
		b.next_t = 99.0
		var ready: Array[int] = [0, 1, 2, 3, 4, 5]
		var c = b._pound(ready, Vector2(300, -1300))
		b.start_attack(c)
		var bright := 0
		var raised := 0
		for k in 900:
			main.hitstop = 0
			p.position = Vector2(300, -1300)
			p.vel = Vector2.ZERO
			p.invuln = 99.0
			main._physics_process(DT)
			if k == 2:
				for a in c.kids:
					if b.busy[a.tents[0]] == a:
						raised += 1
			var n := 0
			for a in b.lingering:
				if a.melee_warning() and not a.queued():
					n += 1
			bright = maxi(bright, n)
			if b.atk == null:
				break
		var same_spot: bool = c.kids.size() >= 2
		for j in range(1, c.kids.size()):
			if absf(c.kids[j].cx - c.kids[0].cx) > 0.5 or absf(c.kids[0].cx - 300.0) > 1.0:
				same_spot = false
		_check("pound: the first hit aims at the player, the rest fall on the same spot (%s)" % str(c.kids.map(func(a): return a.cx)), same_spot)
		var want_n: int = b.COMBO_HITS
		var ordered: bool = c.kids.size() == want_n
		for j in range(1, c.kids.size()):
			if c.kids[j].fired_t <= c.kids[j - 1].fired_t:
				ordered = false
		_check("%s combo: %d tentacles raised together, one bright warning at a time (%d), strikes in order, ends" % [kind, raised, bright], b.atk == null and raised == want_n and bright == 1 and ordered)

	# 차지 완료 순간 짧은 슬로우
	main.reset_run()
	p.reset(Vector2(0, -1300), false)
	main.slowmo = 0.0
	p.press_dash()
	for k in int(p.charge_need() / DT) + 3:
		main.hitstop = 0
		main._physics_process(DT)
		if main.slowmo > 0.0:
			break
	_check("charge complete -> brief slow-mo (%.2f)" % main.slowmo, main.slowmo > 0.0 and main.slowmo <= main.CHARGED_SLOW)
	p.release_dash()
	main.reset_run()


## 내려치기가 판정을 낼 때까지 프레임 수 (플레이어는 무적으로 고정)
func _kraken_restart_refs(b, ready: Array[int]) -> Array[WeakRef]:
	main.reset_run()
	b.next_t = 99.0
	var combo = b._pound(ready, Vector2(300, -1200))
	b.start_attack(combo)
	b.step(DT, Vector2(300, -1200))
	var refs: Array[WeakRef] = [weakref(combo), weakref(combo.kids[0])]
	main.reset_run()
	var solo = b.Hammer.new(1)
	b.start_attack(solo)
	solo.claim()
	b.damage_part(1, 8)
	refs.append(weakref(solo))
	main.reset_run()
	return refs


func _frames_to_strike(h, at: Vector2) -> int:
	for k in 600:
		main.hitstop = 0
		main.player.position = at
		main.player.vel = Vector2.ZERO
		main.player.invuln = 99.0
		main._physics_process(DT)
		if h.phase == "strike":
			return k
	return -1


## v0.47: 크라켄(촉수 요격·구동부·조이기·방전 그물·소용돌이), 강습 코어, 코어가 열리는 중에도 맞음 + 코어 안에 박히지 않음
func _v047_test() -> void:
	main.start_stage(2)
	var b = main.boss
	var p = main.player
	_check("stage 3 is the kraken (%s, parts %d, hp %d)" % [b.get_script().resource_path.get_file(), b.part_count(), b.part_hp[0]],
		b.get_script().resource_path.ends_with("kraken.gd") and b.part_count() == 6 and b.part_hp[0] == 16 and b.phase == 1)
	b.next_t = 99.0

	# 몸통 내려치기: 들어 올려 멈춘 동안(set) 차지 강습으로 요격 → 그 촉수 구동부 -8, 부딪힌 방향으로 크게 튕겨 나감
	p.reset(Vector2(300, -1300), false)
	var s = b.Hammer.new(1)
	b.start_attack(s)
	s.claim()
	for k in 200:
		main.hitstop = 0
		p.position = Vector2(300, -1300)
		p.vel = Vector2.ZERO
		p.invuln = 1.0
		main._physics_process(DT)
		if s.phase == "set":
			break
	_check("hammer raises a horizontal bar above the player (cx %.0f, top %.0f, stop %.0f)" % [s.cx, s.y_top, s.y_stop],
		s.phase == "set" and absf(s.cx - 300.0) < 1.0 and absf(s.y_top - (-1820.0)) < 1.0 and absf(s.y_stop - (-920.0)) < 1.0)
	_check("hammer: no hitbox while raised, but interceptable", b.hitboxes(p.position).filter(func(h): return h["id"] == "arm").is_empty() and not b.clash_box(p.position).is_empty())
	var bar_mid: Vector2 = b.spines[1][8]
	var tip0: Vector2 = b.spines[1][b.N - 1]
	p.invuln = 0.0
	p.reset(bar_mid + Vector2(0, 150), false)
	var hp1: int = b.part_hp[1]
	var core1: int = b.core.armor_hp
	p.aim = Vector2.UP
	var lock_up: bool = p._intercept_on_path(790.0)
	p.aim = Vector2.DOWN
	_check("intercept lock: a charge aimed at an interceptable tentacle locks onto it (up %s, down %s)" % [lock_up, p._intercept_on_path(790.0)], lock_up and not p._intercept_on_path(790.0))
	var line_down: float = p.aim_line_reach()
	p.aim = Vector2.UP
	var line_up: float = p.aim_line_reach()
	p.aim_phase = true
	p.aim_perfect = false
	var drive_up: float = p.aim_line_reach()
	p.aim_phase = false
	_check("aim line: as long as the dash really goes, unlimited on an interceptable attack (charge %.0f, drive %.0f, away %.0f)" % [line_up, drive_up, line_down],
		line_up == p.UNLIMITED_REACH and drive_up == p.UNLIMITED_REACH and line_down == p.charge_reach() and line_down < p.UNLIMITED_REACH)
	_dash_dir("charge", Vector2.UP)
	for k in 6:
		main.hitstop = 0
		main._physics_process(DT)
	_check("hammer intercept: the tentacle is wounded, not yet cut (hp %d -> %d, %d pieces)" % [hp1, b.part_hp[1], b.debris.size()], b.part_hp[1] == hp1 - 8 and b.debris.is_empty())
	_check("intercept also hurts the shielded core, with a zap to it (core %d -> %d, zaps %d)" % [core1, b.core.armor_hp, b.zaps.size()], b.core.armor_hp == core1 - int(round(8 * b.SHIELD_PASS_MIN)) and b.zaps.size() == 1)
	_check("intercept gives a quick charge (need %.2f)" % p.charge_need(), p.quick_t > 0.0 and absf(p.charge_need() - p.stats.charge_time * 0.5) < 0.001)

	# 내려치기 판정: 막대가 지나가는 곳은 맞고(근접 = 회피 불가), 막대 끝 밖은 안전
	main.reset_run()
	b.next_t = 99.0
	p.reset(Vector2(-200, -1200), false)
	s = b.Hammer.new(4)
	b.start_attack(s)
	s.claim()
	var hit_in := false
	var hit_out := false
	for k in 300:
		main.hitstop = 0
		p.position = Vector2(-200, -1200)
		p.vel = Vector2.ZERO
		p.invuln = 1.0
		main._physics_process(DT)
		if s.phase == "strike":
			for h in b.hitboxes(Vector2(-200, -1200)):
				if h["id"] == "arm" and h["melee"] and b.overlaps(h, Vector2(-200, -1200), 12.0):
					hit_in = true
			for h in b.hitboxes(Vector2(s.cx + s.HALF_LEN + 80.0, -1200)):
				if h["id"] == "arm" and b.overlaps(h, Vector2(s.cx + s.HALF_LEN + 80.0, -1200), 12.0):
					hit_out = true
		if b.atk == null:
			break
	_check("hammer bar sweeps down through the player (melee)", hit_in)
	_check("hammer: beyond the bar's end is safe", not hit_out)

	# 그냥 패리: 튕겨나기만 하고 구동부 피해 없음 (회색 튕김 피드백)
	main.reset_run()
	b.next_t = 99.0
	p.reset(Vector2(-200, -1200), false)
	s = b.Hammer.new(4)
	b.start_attack(s)
	s.claim()
	for k in 300:
		main.hitstop = 0
		p.position = Vector2(-200, -1200)
		p.vel = Vector2.ZERO
		p.invuln = 1.0
		main._physics_process(DT)
		if s.phase == "strike" and s.y_bar > -1290.0:
			break
	var hp4: int = b.part_hp[4]
	p.invuln = 0.0
	p.position = Vector2(-200, -1200)
	p.vel = Vector2.ZERO
	p.parry_press()
	for k in 8:
		main.hitstop = 0
		main._physics_process(DT)
		if p.vel.length() > 600.0:
			break
	p.parry_release()
	_check("hammer parry: pushed away, no damage, no life lost (hp %d, |v| %.0f)" % [b.part_hp[4], p.vel.length()], b.part_hp[4] == hp4 and main.lives == p.stats.shield_cells and p.vel.length() > 600.0)

	# 추적 감아치기: 따라다니다 멈춰 부채꼴로 감아친다
	main.reset_run()
	b.next_t = 99.0
	p.reset(Vector2(100, -1300), false)
	var ch = b.Chase.new(3)
	b.start_attack(ch)
	ch.claim()
	var whipped := false
	var follow_hurt := false
	for k in 400:
		main.hitstop = 0
		p.position = Vector2(400 + sin(k * 0.03) * 200.0, -1200)
		p.vel = Vector2.ZERO
		p.invuln = 99.0
		main._physics_process(DT)
		var hs: Array = b.hitboxes(p.position).filter(func(h): return h["id"] == "arm")
		if ch.phase == "follow" and not hs.is_empty():
			follow_hurt = true
		if ch.phase == "whip":
			whipped = true
		if b.atk == null:
			break
	_check("chase follows without a hitbox, then whips and ends", whipped and not follow_hurt and b.atk == null)

	# 어시스트: 요격할 수 있는 촉수가 조준 범위 안이면 구동부보다 먼저 잡는다
	main.reset_run()
	b.next_t = 99.0
	p.reset(Vector2(300, -1300), false)
	s = b.Hammer.new(1)
	b.start_attack(s)
	s.claim()
	for k in 200:
		main.hitstop = 0
		p.position = Vector2(300, -1300)
		p.vel = Vector2.ZERO
		p.invuln = 1.0
		main._physics_process(DT)
		if s.phase == "warn":
			break
	var its: Array = b.assist_targets(p.position).filter(func(a): return a.get("intercept", false))
	_check("an interceptable tentacle gives an intercept assist target", its.size() == 1)
	var to_bar: Vector2 = (its[0]["pos"] - p.position).normalized()
	var aimed: Vector2 = p._assisted(to_bar.rotated(0.15), 790.0, 0.0)
	_check("assist prefers the intercept target (off by %.2f rad)" % absf(aimed.angle_to(its[0]["pos"] - p.position)), absf(aimed.angle_to(its[0]["pos"] - p.position)) < 0.05)

	# 촉수가 끊기면 뿌리째 떨어져 나가고(토막이 빠르게 날아감), 그 촉수를 쓰던 보조 공격도 끊긴다
	main.reset_run()
	b.next_t = 99.0
	var side = b.Hammer.new(5, false, 0.5)
	b.start_side(side)
	side.claim()
	_check("second hammer is a side attack holding its tentacle", b.lingering.has(side) and b.busy[5] == side)
	b.damage_part(5, 99)
	_check("breaking a tentacle cuts its side attack", not b.lingering.has(side))
	_check("broken tentacle detaches: 3 fast pieces, only the root left (grown %.1f, speed %.0f)" % [b.grown[5], b.debris[0]["vel"].length() if b.debris.size() > 0 else 0.0],
		b.grown[5] == 0.0 and b.debris.size() == 3 and b.debris[0]["vel"].length() > 900.0 and b.spines[5][b.N - 1].distance_to(b.ROOTS[5]) < 1.0)
	main.hitstop = 0
	main._physics_process(DT)
	_check("broken tentacle is not ready", not b.tent_ready(5) and b.busy[5] == null)

	# 표적 표시: 평소엔 가운데 점만, 차지·조준 중에만 강조 (모든 콜로서스 공통 — 그리기 오류 없이 도는지만)
	b.focus_glow = 0.0
	b.queue_redraw()
	main.hitstop = 0
	main._physics_process(DT)

	# 휩쓸기: 겨눈 플레이어 위를 쓸고 지나간다
	main.reset_run()
	b.next_t = 99.0
	var lash = b.Lash.new(1)
	b.start_attack(lash)
	lash.claim()
	var pp := Vector2(900, -700)
	var swept := false
	for k in 400:
		main.hitstop = 0
		p.position = pp
		p.vel = Vector2.ZERO
		p.invuln = 99.0
		main._physics_process(DT)
		for h in b.hitboxes(pp):
			if h["id"] == "arm" and b.overlaps(h, pp, 12.0):
				swept = true
		if b.atk == null:
			break
	_check("sweep passes over the player it aimed at", swept)

	# 조이기: 고리가 만들어지면 판정이 생기고, 한쪽을 요격해도 다른 쪽은 남는다.
	main.reset_run()
	b.next_t = 99.0
	var con = b.Constrict.new(0, 1)
	b.start_attack(con)
	con.claim()
	_check("constrict: prep has no target markers", not con._warning_pos(0).is_finite() and not con._warning_pos(1).is_finite())
	for k in 200:
		main.hitstop = 0
		p.position = Vector2(0, -1300)
		p.vel = Vector2.ZERO
		p.invuln = 99.0
		main._physics_process(DT)
		if con.phase == "set":
			break
	var c0: Vector2 = con.center
	var ring_hb: Array = b.hitboxes(c0).filter(func(h): return h["id"] == "arm")
	_check("constrict: ring of two arcs around the player (centre untouched)", ring_hb.size() == 2 and not b.overlaps(ring_hb[0], c0, 12.0) and not b.overlaps(ring_hb[1], c0, 12.0))
	for tent in con.tents:
		var marker: Vector2 = con._warning_pos(tent)
		var target: Dictionary = con.clash_box(marker) if marker.is_finite() else {}
		_check("constrict: marker points to a reachable segment of tentacle %d" % tent, target.get("tent", -1) == tent and b.overlaps(target, marker, 12.0))
	var on_ring: Vector2 = c0 + Vector2(-con.r, 0)
	var ring_hb2: Array = b.hitboxes(on_ring).filter(func(h): return h["id"] == "arm")
	_check("constrict: touching the ring hurts", ring_hb2.size() == 2 and (b.overlaps(ring_hb2[0], on_ring, 12.0) or b.overlaps(ring_hb2[1], on_ring, 12.0)))
	var top_gap: Vector2 = c0 + Vector2(0, -con.r)
	var ring_hb3: Array = b.hitboxes(top_gap).filter(func(h): return h["id"] == "arm")
	_check("constrict: no gap, the top is closed too", b.overlaps(ring_hb3[0], top_gap, 12.0) or b.overlaps(ring_hb3[1], top_gap, 12.0))
	var hb0: Dictionary = b.clash_box(on_ring)
	var hp0: int = b.part_hp[con.tents[0]] + b.part_hp[con.tents[1]]
	p.dash_kind = "charge"
	p.dash_t = 0.1
	p.vel = Vector2.LEFT * 3000.0
	main._clash(hb0, on_ring)
	var hpc: int = b.part_hp[con.tents[0]] + b.part_hp[con.tents[1]]
	_check("constrict: the first intercept frees only that tentacle, the other still squeezes (hp %d->%d)" % [hp0, hpc], hpc == hp0 - 8 and b.atk != null and b.atk._harmful() and b.atk._active_tents().size() == 1)
	var remaining: Array[int] = con._active_tents()
	_check("constrict: only the unblocked tentacle keeps a marker", remaining.size() == 1 and con._warning_pos(remaining[0]).is_finite() and not con._warning_pos(int(hb0["tent"])).is_finite())
	var hb1: Dictionary = b.clash_box(c0 + Vector2(con.r, 0))
	main._clash(hb1, c0 + Vector2(con.r, 0))
	_check("constrict: the second intercept on the other tentacle frees the player", b.atk == null or not b.atk._harmful())
	_check("constrict: markers disappear after both intercepts", not con._warning_pos(0).is_finite() and not con._warning_pos(1).is_finite())

	# 코어 페이즈 (피해 누적으로 방어막이 깨진 경우): 남은 촉수가 계속 싸운다. 소용돌이는 동시에 예고하는 촉수가 최대 2개
	main.reset_run()
	b.next_t = 99.0
	for i in 6:
		b._cut(i)
	_check("every tentacle cut -> mantle opens", b.phase == 2)
	main.reset_run()
	b.next_t = 99.0
	for i in [0, 1, 4, 5]:
		b._cut(i)
	var shd := {"kind": "shield", "n": Vector2.DOWN}
	for k in 200:
		if b.phase == 1:
			b.damage(shd, 16)
	for k in int((b.open_time + 0.3) / DT):
		b.next_t = 99.0
		b.step(DT, Vector2(0, -700))
	_check("kraken core phase with tentacles 2 and 3 left (phase %d, busy %s)" % [b.phase, str(b.busy)], b.phase == 3 and b.tent_ready(2) and b.tent_ready(3))
	b.next_t = 99.0
	b.atk = null
	var rr: Array[int] = [2, 3]
	var vx = b._pound(rr, Vector2(300, -1200))
	b.start_attack(vx)
	var most := 0
	for k in 600:
		main.hitstop = 0
		p.position = Vector2(sin(k * 0.05) * 500.0, -1200)
		p.vel = Vector2.ZERO
		p.invuln = 99.0
		main._physics_process(DT)
		var warn := 0
		for a in b.lingering:
			if a.melee_warning():
				warn += 1
		most = maxi(most, warn)
		if b.atk == null:
			break
	_check("vortex finishes with at most 2 tentacles telegraphing at once (max %d)" % most, b.atk == null and most >= 1 and most <= 2)
	_check("core phase: the core is the target", not b.strike_hit(b.CORE_POS, 10.0).is_empty() and b.strike_hit(b.CORE_POS, 10.0)["kind"] == "core")
	var ca: int = b.core.armor_hp
	_check("core phase: intercepting a tentacle wounds it and hurts the core (%d)" % ca, not b.intercept_core(2, 8) and b.core.armor_hp == ca - 8 and b.part_alive(2))
	b.intercept_core(2, 8)
	_check("core phase: the second intercept cuts it", not b.part_alive(2))
	b.atk = null
	b.lingering.clear()
	var es = b.EyeSweep.new(b.CORE_POS)
	b.start_attack(es)
	var ring_seen := false
	var max_rot := 0.0
	var ring_during := false
	var beam_ok := false
	for k in int((es.WIND + es.SWEEP + 0.5) / DT):
		b.step(DT, Vector2(0, -700))
		max_rot = maxf(max_rot, absf(es.rot))
		if es.phase == "fire" and es.t < es.SWEEP * 0.7:
			var bp: Vector2 = b.CORE_POS + Vector2.from_angle(es._angle(0)) * 600.0
			beam_ok = beam_ok or es.beam_hit(bp, 10.0) != Vector2.ZERO
		for m in b.lingering:
			if m.kind == "rings":
				ring_seen = true
				ring_during = ring_during or b.atk == es
	_check("eye sweep: one beam turns around the arena, then a ring follows once it is done (rot %.2f, ring %s, overlapping %s)" % [max_rot, ring_seen, ring_during],
		ring_seen and not ring_during and max_rot > PI and beam_ok)
	b.atk = null
	b.lingering.clear()
	b.events.clear()

	var eye = b.Rings.new(b.CORE_POS)                      # 코어 단계: 눈알 동심원 (패리 불가)
	eye.count = 3
	b.start_attack(eye)
	var ringed := false
	for k in 300:
		b.step(DT, Vector2(0, -900))
		if b.beam_hit(Vector2(0, -900), 12.0) != Vector2.ZERO:
			ringed = true
	_check("eye rings reach the player (unparryable)", ringed)
	b.lingering.clear()
	b.atk = null

	_kraken_shield_test()
	b = main.boss
	p = main.player

	# 기본 시스템: 요격에 성공하면 차지 쿨다운이 바로 초기화된다 (코어 없이도). 강습 코어는 연쇄 요격 피해 +2 씩 (최대 +6)
	p.reset(Vector2(300, -1000), false)
	p.stats.assault = false
	p.charge_cd = 1.5
	p.on_intercept()
	_check("base: intercept clears the charge cooldown without any core", p.charge_cd == 0.0 and p.chain == 0)
	p.dash_kind = "charge"
	_check("base: intercept damage is the plain 8 without the core", p.intercept_damage() == 8)
	p.stats.assault = true
	p.dash_kind = "charge"
	var dm := []
	for k in 5:
		dm.append(p.intercept_damage())
		p.on_intercept()
	_check("assault core: chain +2 per intercept, capped at +6 (%s)" % str(dm), dm == [8, 10, 12, 14, 14])
	p.chain_t = 0.01
	p.step(0.05)
	_check("assault core: chain breaks after the time runs out", p.chain == 0)
	p.on_intercept()
	p.on_hurt(Vector2.RIGHT)
	_check("assault core: being hit breaks the chain", p.chain == 0)
	p.stats.assault = false

	# 리버스 드라이브 성공 = 잔탄 긁힘(과열) 한 칸 치료
	main.reset_run()
	b.next_t = 99.0
	main.heat = 2
	main.heat_t = 1.0
	main._cure_heat(Vector2(0, -1500))
	_check("reverse drive cures one graze (heat %d, timer %.1f)" % [main.heat, main.heat_t], main.heat == 1 and main.heat_t == main.HEAT_COOL)
	main._cure_heat(Vector2(0, -1500))
	main._cure_heat(Vector2(0, -1500))
	_check("cure never goes below 0", main.heat == 0)
	main.heat = 2
	b.phase = 1
	p.reset(Vector2(0, -1500), false)
	var hit_p := {"kind": "part", "idx": 0, "n": Vector2.UP}
	main.on_strike(hit_p, 1, p.position, Vector2.UP, "dash", false, false)
	_check("a normal dash hit does not cure", main.heat == 2)
	main.on_strike(hit_p, 12, p.position, Vector2.UP, "power", false, false)
	_check("a reverse drive hit cures one graze (heat %d)" % main.heat, main.heat == 1)
	main.on_strike(hit_p, 3, p.position, Vector2.UP, "charge", false, false)
	_check("a charge assault hit does not cure", main.heat == 1)
	main.heat = 0

	# 처치: 강습 코어 획득
	var old = main.profile
	var mp = main.Profile.new()
	mp.persist = false
	main.profile = mp
	main._core_destroyed(b.core.center)
	_check("kraken clear gives the assault core", mp.cores.has("assault") and mp.cleared.has("kraken"))
	main.profile = old

	# 보조 시스템을 다 부수면 코어 포대가 늘 열려 있다 (주포 차례가 끝나도 닫히지 않는다)
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	_step(int(1.0 / DT))
	var shut_before: bool = not b.gun_exposed
	for i in b.part_count():
		if i != b.BIG:
			b.damage_part(i, 9999)
	_step(int(1.0 / DT))
	var open_aux: bool = b.gun_exposed and b.gun_open >= 1.0 and b.phase == 1
	var bg2 = b.BigGun.new()
	b._pick("big_gun", bg2)
	bg2._close()
	_step(int(1.0 / DT))
	_check("all aux systems broken: the core battery stays open (before %s, after %s, after a gun turn %s)" % [shut_before, open_aux, b.gun_exposed],
		shut_before and open_aux and b.gun_exposed and b.core_damageable())

	# 코어가 열리는 중(페이즈 2)엔 무적이라 돌진이 튕기고(v0.125), 다 열린 뒤 한 번에 터진다. 아래에서 맞혀도 코어 안으로 솟구치지 않는다
	main.start_stage(1)
	b = main.boss
	p = main.player
	b.next_t = 99.0
	b.gun_exposed = true                     # 닫힌 주포문은 피해를 안 받는다: 열고 부순다
	for i in b.part_count():
		b.damage_part(i, 9999)
	_check("fortress opening (phase 2)", b.phase == 2)
	main.debug.god = true
	main.hitstop = 0
	main._physics_process(DT)
	_check("the core behind the broken big gun is bare (no armour)", b.core.broken and b.core.armor_hp == 0 and b.core.center == b.gun_center())
	p.reset(b.REACTOR_POS + Vector2(0, 520), false)
	_dash_dir("dash", Vector2.UP)
	for k in 40:
		main.hitstop = 0
		main._physics_process(DT)
	_check("v0.125: while the core is being revealed it is invulnerable — a dash bounces off (state %d, dead %s)" % [main.state, b.dead], main.state != main.State.WON and not b.dead)
	for k in int((b.open_time + 0.2) / DT):
		main.hitstop = 0
		main._physics_process(DT)
	p.reset(b.REACTOR_POS + Vector2(0, 520), false)
	_dash_dir("dash", Vector2.UP)
	for k in 40:
		main.hitstop = 0
		main._physics_process(DT)
	main.debug.god = false
	_check("after the reveal one dash into the bare core destroys it (phase %d, state %d)" % [b.phase, main.state], main.state == main.State.WON)

	# 잔탄 체력 링: 평소엔 안 보이고, 잔탄 하나에 2칸, 5초 뒤 3칸으로 돌아오고 잠시 뒤 사라진다
	main.reset_run()
	b.next_t = 99.0
	p.reset(Vector2(300, -1500), false)
	_step(2)
	_check("heat ring hidden at first", p.heat_vis <= 0.0 and p.heat_cells == 0)
	p.invuln = 0.0
	p.small_guard = 0.0
	b.shots.spawn(p.position, Vector2.ZERO, 5.0, 1.0, 0.0, b.shots.Kind.SMALL)
	main.hitstop = 0
	main._physics_process(DT)
	main._physics_process(DT)
	_check("one small hit: ring fills 1 of 3 (heat %d, cells %d)" % [main.heat, p.heat_cells], main.heat == 1 and p.heat_cells == 1 and p.heat_vis > 0.0)
	for k in int((main.HEAT_COOL + 0.2) / DT):
		p.position = Vector2(300, -1500)
		p.vel = Vector2.ZERO
		main.hitstop = 0
		main._physics_process(DT)
	_check("cooled after 5 s: ring empty again and still shown", main.heat == 0 and p.heat_cells == 0 and p.heat_vis > 0.0)
	for k in int((p.HEAT_RING_HOLD + p.HEAT_RING_FADE + 0.2) / DT):
		p.position = Vector2(300, -1500)
		p.vel = Vector2.ZERO
		main.hitstop = 0
		main._physics_process(DT)
	_check("then the ring disappears", p.heat_vis <= 0.0)
	main.start_stage(0)


## 번역: 소스에서 Loc.t("...") 로 감싼 한글 문자열은 모두 영어 표에 있어야 한다 (누락이 영어 화면에 한글로 남지 않게)
func _i18n_test() -> void:
	var Loc = load("res://scripts/loc.gd")
	var rx := RegEx.new()
	rx.compile("Loc\\.t\\(\"((?:[^\"\\\\]|\\\\.)*)\"\\)")
	var han := RegEx.new()
	han.compile("[\uac00-\ud7a3]")
	var missing := []
	var total := 0
	var dir := DirAccess.open("res://scripts")
	for f in dir.get_files():
		if not f.ends_with(".gd") or f == "loc.gd":                      # loc.gd 의 머리 주석에 사용 예가 있다
			continue
		var text := FileAccess.get_file_as_string("res://scripts/" + f)
		for m in rx.search_all(text):
			var key: String = m.get_string(1).c_unescape()
			if han.search(key) == null:
				continue
			total += 1
			if not Loc.EN.has(key):
				missing.append(f + ": " + key.substr(0, 30))
	_check("every translated Korean string has an English entry (%d checked, missing %s)" % [total, str(missing)], missing.is_empty() and total > 100)
	Loc.lang = "en"
	_check("English lookup works and falls back to the source text", Loc.t("종료") == "Quit" and Loc.t("표에 없는 문장") == "표에 없는 문장")
	var bad := []
	for k in Loc.EN:
		var kp: int = k.count("%s") + k.count("%d") + k.count("%.1f")
		var ep: int = String(Loc.EN[k]).count("%s") + String(Loc.EN[k]).count("%d") + String(Loc.EN[k]).count("%.1f")
		if kp != ep:
			bad.append(k.substr(0, 20))
	_check("translations keep the same number of format placeholders (%s)" % str(bad), bad.is_empty())
	Loc.lang = "ko"


## 메인 화면: 열기·언어 전환·새 게임 확인·이어하기 비활성·항로도 뒤로가기
func _title_test() -> void:
	var Loc = load("res://scripts/loc.gd")
	var TitleMenu = load("res://scripts/title_menu.gd")
	main.start_stage(0)
	var t = TitleMenu.new()
	main.add_child(t)
	var pr = main.Profile.new()
	pr.persist = false
	t.profile = pr
	t.open()
	_check("title opens", t.visible)
	var started := [0]
	var cont := [0]
	t.start_requested.connect(func() -> void: started[0] += 1)
	t.continue_requested.connect(func() -> void: cont[0] += 1)
	var texts := []
	for b in t.root.find_children("*", "Button", true, false):
		texts.append(b.text)
	_check("fresh title: Start / Continue / How to Play / Options / Quit (%s)" % str(texts), texts.size() == 5 and texts[0] == "시작" and texts[3] == "옵션")
	var cb: Button = t.root.find_children("*", "Button", true, false)[1]
	_check("Continue is disabled without progress", cb.disabled)
	t.can_resume = true                                       # ESC 메뉴에서 왔을 때: 이어하기(멈춘 판으로) + 스테이지 선택이 따로
	t._build()
	var rt := []
	for bb in t.root.find_children("*", "Button", true, false):
		rt.append(bb.text)
	_check("from the pause menu: Continue (resume) and Stage Select are separate (%s)" % str(rt), rt.size() == 6 and rt[1] == "이어하기" and rt[2] == "스테이지 선택 (항로도)")
	t.can_resume = false
	t._build()
	t._on_flag("en")
	var en_texts := []
	for b in t.root.find_children("*", "Button", true, false):
		en_texts.append(b.text)
	_check("flag switches the language and rebuilds (%s)" % str(en_texts), Loc.lang == "en" and en_texts[0] == "Start" and en_texts[3] == "Options" and en_texts[4] == "Quit")
	var flags: Array = t.root.find_children("*", "Control", true, false).filter(func(c): return c.get_script() != null and c.get("lang") != null)
	_check("two flag buttons, English one selected", flags.size() == 2 and flags[0].lang == "en" and flags[1].lang == "ko" and Loc.lang == flags[0].lang)   # 켜진 국기는 Loc.lang 을 보고 그린다
	t._on_new()
	_check("Start begins a new game at once when there is no progress", started[0] == 1)
	pr.cleared.append("observer")
	t.open()
	var cb2: Button = t.root.find_children("*", "Button", true, false)[1]
	_check("Continue is enabled with progress", not cb2.disabled)
	t._on_new()
	_check("with progress New Game asks to confirm first (started %d, confirm %s)" % [started[0], t._confirm_new], started[0] == 1 and t._confirm_new)
	t._on_new()
	_check("second press starts the new game", started[0] == 2)
	t.open()
	t._on_flag("ko")
	_check("flag back to Korean", Loc.lang == "ko")
	t.free()

	# 항로도의 "뒤로": 타이틀에서 연 경우에만 보이고, 누르면 타이틀이 열린다
	main.world.profile = main.profile
	main.open_world(true)
	_check("route map opened from the title shows Back", main.world.visible and main.world.back_button.visible)
	main.world.back()
	_check("Back closes the map and reopens the title, unpaused", not main.world.visible and main.title.visible and not main.get_tree().paused)
	main.title.close()
	main.open_world(false)
	_check("route map opened otherwise has no Back", main.world.visible and not main.world.back_button.visible)
	main.world.close()
	main.get_tree().paused = false
	main.start_stage(0)


## 패턴 고르기 원칙: 구역 가중치, 근접은 날아오는 탄이 걷힌 뒤에만
func _zone_test() -> void:
	main.start_stage(2)
	var k = main.boss
	var firsts := {}
	for r in 12:                                                     # 첫 근접은 언제나 연속 내려치기 (연속 요격 튜토리얼)
		k.reset()
		k.shots.clear()
		k.lingering.clear()
		k.rot_k = k.ROTATION - 1
		k.since_special = 0
		k._choose(Vector2(200, -1300))
		firsts[k.attack_kind() if k.attack_kind() != "" else k.want] = true
	_check("kraken: the first melee is always the triple pound (%s)" % str(firsts.keys()), firsts.keys() == ["pound"])
	k.reset()
	_check("kraken: floor sweep is likely when low, rare when high (%.2f vs %.2f)" % [k._zone_w("sweep", Vector2(0, -300)), k._zone_w("sweep", Vector2(0, -2300))],
		k._zone_w("sweep", Vector2(0, -300)) > 1.0 and k._zone_w("sweep", Vector2(0, -2300)) < 0.1)
	_check("kraken: siphon barrages are rare when the player is above the body", k._zone_w("ink", Vector2(0, -2400)) < 0.3 and k._zone_w("ink", Vector2(0, -600)) >= 1.0)
	main.observer_woken = false
	main.profile.reset()
	main.start_stage(0)
	var o = main.boss
	var pp: Vector2 = o.SHOULDERS[1] + Vector2(300, 500)
	# 튜토리얼 보스: 잠든 동안은 공격하지 않고, 심장에 피해가 쌓이면 깨어나 INTRO 순서로 한 번씩 보여 준다
	o.shots.clear()
	for i in 5:
		o.atk = null
		o._choose(pp)
	_check("observer: asleep at the start, no patterns (awake %s, atk %s)" % [o.awake, o.attack_kind()], not o.awake and o.attack_kind() == "")
	o.damage_core(o.WAKE_DMG - 1)
	o.step(DT, pp)
	var still_asleep: bool = not o.awake
	o.damage_core(1)
	o.step(DT, pp)
	_check("observer: wakes once the heart has taken WAKE_DMG (asleep at -%d %s, awake now %s)" % [o.WAKE_DMG - 1, still_asleep, o.awake], still_asleep and o.awake)
	# 움찔: 큰 일격이면 진행 중인 패턴이 잠깐 느려진다 (끊기지 않는다), 쿨다운 안에는 다시 움찔하지 않는다
	o.flinch_t = 0.0
	o.flinch_cd = 0.0
	o.start_attack(o.HaloShot.new())
	var ht0: float = o.atk.t
	o.damage({"kind": "core"}, 8)
	var slow_dt: float = o.pattern_scale()
	o.step(0.1, Vector2(0, -900))
	var adv: float = o.atk.t - ht0 if o.atk != null else -1.0
	var cd_left: float = o.flinch_cd
	o.flinch_t = 0.0
	o.damage({"kind": "core"}, 16)
	_check("big hit flinches the boss: attack keeps going but slower (scale %.2f, +%.3fs in 0.1s), no re-flinch during cooldown (cd %.2f, flinch %.2f)" % [slow_dt, adv, cd_left, o.flinch_t],
		o.atk != null and absf(slow_dt - o.FLINCH_SLOW) < 0.01 and adv > 0.0 and adv < 0.06 and cd_left > 0.0 and o.flinch_t == 0.0)
	o.damage({"kind": "core"}, 4)
	_check("small hits never flinch", o.flinch_t == 0.0)
	var order := []
	for i in 3:
		o.atk = null
		o.shots.clear()
		o.lingering.clear()
		o._choose(pp)
		order.append(o.attack_kind())
	_check("observer: first lessons are sniper, rings and sword (%s)" % str(order), order == ["snipe", "rings", "sword"])
	o.atk = null
	o.lingering.clear()
	o.shots.clear()
	var seen := {}
	o.bag.clear()
	for i in 6:
		o.atk = null
		o._choose(pp)
		seen[o.atk.kind] = int(seen.get(o.atk.kind, 0)) + 1
	_check("observer: each signature comes once per cycle", seen.size() == 3 and seen.values().all(func(v): return v == 2))
	var first_n := {"near": 0, "far": 0}                     # 한 바퀴의 순서는 플레이어 자리로 기운다
	for spot in {"near": Vector2(0, -1500), "far": Vector2(800, -500)}:
		var at: Vector2 = Vector2(0, -1500) if spot == "near" else Vector2(800, -500)
		if o.zone(at) != spot:
			_check("observer zones: %s is %s" % [spot, o.zone(at)], false)
		for i in 300:
			o.atk = null
			o.shots.clear()
			o.lingering.clear()
			o.last = "rings"
			o.bag.assign(["snipe", "rings", "sword"])
			o._choose(at)
			first_n[spot] += 1 if o.atk != null and o.atk.kind == "snipe" else 0
	_check("observer: from afar the sniper comes first more often (%s of 300)" % [first_n], first_n["far"] > first_n["near"] + 25 and first_n["near"] > 40)
	o.shots.clear()
	o.lingering.clear()
	o.last = ""
	o.atk = null
	o.bag.assign(["snipe"])
	o.shots.spawn(pp + Vector2(0, 150), Vector2.DOWN * 360.0, 5.0, 0.3, 0.0, o.shots.Kind.BOLT, o.shots.STRAY)
	o._choose(pp)
	_check("observer: placement gold can coexist with a sniper telegraph", o.attack_kind() == "snipe" and o.shots.size() == 1)
	o.placement_t = 0.0
	o.placement_homing = false
	o._step_placement(DT, pp)
	_check("observer: placement can start during a signature", o.attack_kind() == "snipe" and o.is_lingering("halo"))
	var sniper_part: int = o.atk.part
	o.damage_part(sniper_part, 999)
	_check("observer: destroying the shoulder cancels its sniper shot", o.atk == null and not o.shots.grp.has(o.shots.SNIPE))
	o.lingering.clear()
	o.start_side(o.Rings.new(o.shield_center()))
	o.bag.assign(["sword"])
	o._choose(pp)
	_check("observer: a lingering purple ring blocks another signature", o.atk == null)
	o.lingering.clear()
	o.shots.clear()
	_snipe_beat_test(o, 1 - sniper_part)
	o.shots.clear()
	o.atk = null
	main.reset_run()


## 요새 연발 저격 + 대형 탄막
func _volley_start(b, count: int, spot: Vector2):
	b.atk = null
	b.lingering.clear()
	b.shots.clear()
	b.next_t = 99.0
	b.player_driving = false
	var s = b.Snipe.new(b.sniper_muzzles()[0], count)
	b.start_attack(s)
	s.start(spot)
	return s


## 이번 발이 끝난 뒤 다음 1박이 시작될 때까지의 틱 (-1 = 시작 안 함)
func _volley_wait(b, s, spot: Vector2, limit := 200) -> int:
	for frame in range(1, limit):
		b.step(DT, spot)
		if s.beat_t >= 0.0:
			return frame
	return -1


func _volley_resolve(b, s, spot: Vector2) -> void:
	for frame in 200:
		if s.beat_t < 0.0 or b.atk != s:
			return
		b.step(DT, spot)


## 저격 끊기: PERFECT 드라이브·완전 동조 일격이 준비 중인 포구에 꽂힐 때만 끊긴다
func _snipe_jam_test() -> void:
	var god: bool = main.debug.god
	main.debug.god = false
	var p = main.player
	var spot := Vector2(100, -1200)
	var at := Vector2(0, -1700)
	# [이름, 맞은 부위, 돌진 종류, PERFECT, 동조, 완전 동조, 끊기는가]
	var cases := [
		["dash", 0, "dash", false, false, false, false],
		["charge", 0, "charge", false, false, false, false],
		["normal drive", 0, "power", false, false, false, false],
		["sync charge", 0, "charge", false, true, false, false],
		["perfect drive on the other cannon", 1, "power", true, false, false, false],
		["perfect drive", 0, "power", true, false, false, true],
		["full sync", 0, "charge", false, true, true, true],
	]
	for stage in [0, 1]:                                # 관측자 단발, 요새 3연발
		for c in cases:
			main.start_stage(stage)
			var b = main.boss
			var s = _snipe_start(b, 0, spot) if stage == 0 else _volley_start(b, 3, spot)
			_snipe_to_beat(b, s, spot)
			p.perfect_dash = c[3]
			main.on_strike({"kind": "part", "idx": c[1], "n": Vector2.UP}, 1, at, Vector2.RIGHT, c[2], c[4], c[5])
			p.perfect_dash = false
			_check("snipe jam, stage %d: %s -> cancelled %s" % [stage + 1, c[0], c[6]], (b.atk != s) == c[6])
			if c[6]:
				b.shots.clear()
				b.next_t = 99.0
				_check("snipe jam, stage %d: no shot follows (%s)" % [stage + 1, c[0]], _snipe_contact(b, spot) == -1)
	# 이미 쏜 탄은 끊기지 않는다
	main.observer_woken = false
	main.profile.reset()
	main.start_stage(0)
	var o = main.boss
	var late = _snipe_start(o, 0, spot)
	_snipe_to_beat(o, late, spot)
	for frame in 120:
		if late.fired: break
		o.step(DT, spot)
	_check("snipe jam: a shot already fired stays", late.fired and o.jam_snipe({"kind": "part", "idx": 0}) == Vector2.INF and o.shots.size() > 0)
	# 연발: 패리한 순간 다음 포구가 겨누기 시작하고, 드라이브로 그 포구를 치면 남은 발이 끊긴다
	main.start_stage(1)
	var f = main.boss
	var v = _volley_start(f, 3, spot)
	_snipe_to_beat(f, v, spot)
	_snipe_contact(f, spot)
	f.player_driving = true
	f.step(DT, spot)
	_check("volley jam: the next muzzle waits while the bullet still flies", v.shot_i == 0)
	f.shots.clear()
	f.step(DT, spot)
	_check("volley jam: a parry brings the next muzzle at once (%d)" % v.part, v.shot_i == 1 and v.part == 1 and not v.fired and v.beat_t < 0.0)
	_check("volley jam: hitting it ends the volley", f.jam_snipe({"kind": "part", "idx": 1}) != Vector2.INF and f.atk != v)
	f.player_driving = false
	# 크라켄: 부술 시스템이 없어 저격을 끊을 수 없다
	main.start_stage(2)
	var k = main.boss
	_kraken_snipe_start(k, Vector2(300, -700))
	var cut := false
	for kind in ["shield", "core", "part"]:
		for i in 8:
			cut = cut or k.jam_snipe({"kind": kind, "idx": i}) != Vector2.INF
	_check("kraken jam: nothing ends its snipe", not cut and k.is_lingering("snipe"))
	# 모함: 편대장을 치면 저격이 끊기고 편대도 자리를 비운다
	main.start_stage(4)
	var c5 = main.boss
	_carrier_front(c5, 0, spot)
	var gun = c5.SquadGun.new(0, "snipe")
	c5.start_attack(gun)
	for frame in int(0.9 / DT):
		c5.step(DT, spot)
	var aimed: bool = c5.is_lingering("snipe")
	var cut_shot = gun.shot                             # 뒤에 새 패턴으로 저격이 또 나올 수 있어, 끊은 그 저격만 본다
	var jammed: bool = c5.jam_snipe({"kind": "part", "idx": 0}) != Vector2.INF
	c5.next_t = 99.0
	for frame in 60:
		c5.step(DT, spot)
	_check("carrier jam: hitting the leader ends its snipe and the squad's turn", aimed and jammed and not c5.lingering.has(cut_shot) and c5.atk != gun)
	main.debug.god = god


func _volley_test() -> void:
	var god: bool = main.debug.god
	main.debug.god = false
	main.start_stage(1)
	var b = main.boss
	var spot := Vector2(100, -1200)
	var want: int = roundi(b.Snipe.CONTACT_AT / DT)
	var gap: int = roundi(0.25 / DT)
	# 2발·3발이 끝까지, 매 발 같은 박자
	for count in [2, 3]:
		var s = _volley_start(b, count, spot)
		var contacts: Array[int] = []
		var muzzles: Array[int] = []
		var waits: Array[int] = []
		_snipe_to_beat(b, s, spot)
		for n in count:
			muzzles.append(s.part)
			contacts.append(_snipe_contact(b, spot))
			b.shots.clear()
			if n < count - 1:
				_volley_resolve(b, s, spot)
				waits.append(_volley_wait(b, s, spot))
		for frame in 30:
			b.step(DT, spot)
		_check("volley %d: every shot reaches parry range on the beat (%s)" % [count, str(contacts)], contacts.all(func(v): return absi(v - want) <= 2) and contacts.size() == count)
		_check("volley %d: a missed shot is followed 0.25s later (%s)" % [count, str(waits)], waits.all(func(v): return absi(v - gap) <= 1))
		_check("volley %d: batteries take turns and the volley ends (%s)" % [count, str(muzzles)], muzzles == ([0, 1] if count == 2 else [0, 1, 0]) and b.atk != s)
	# 드라이브 중에는 다음 1박이 시작되지 않고, 끝난 뒤 0.25초에 시작한다. 마지막 발도 드라이브가 끝나야 끝난다
	var s = _volley_start(b, 2, spot)
	_snipe_to_beat(b, s, spot)
	_snipe_contact(b, spot)
	b.shots.clear()
	b.player_driving = true
	_volley_resolve(b, s, spot)
	var held := _volley_wait(b, s, spot, 180)
	for frame in 10:                                    # 잠깐 끝났다 다시 돌진하면 처음부터 센다
		b.player_driving = false
		b.step(DT, spot)
	b.player_driving = true
	b.step(DT, spot)
	b.player_driving = false
	var resumed := _volley_wait(b, s, spot)
	_check("volley: no first beat during aim or drive (%d)" % held, held == -1)
	_check("volley: the next beat starts 0.25s after the drive ends (%d)" % resumed, absi(resumed - gap) <= 1)
	b.player_driving = true
	for frame in 150:
		b.step(DT, spot)
	var stays: bool = b.atk == s
	b.player_driving = false
	b.step(DT, spot)
	_check("volley: the last shot holds the turn until the drive ends (%s)" % stays, stays and b.atk != s)
	# 쏘던 포탑을 부숴도 연발은 이어지고 다른 포구가 이어받는다
	for broken in [[0], [0, 1]]:
		main.start_stage(1)
		b = main.boss
		s = _volley_start(b, 3, spot)
		_snipe_to_beat(b, s, spot)
		for i in broken:
			b.damage_part(i, 9999)
		var contact := _snipe_contact(b, spot)
		_check("volley: another muzzle takes over when %s break (muzzle %d, contact %d)" % [str(broken), s.part, contact],
			b.atk == s and not broken.has(s.part) and absi(contact - want) <= 2 and s.origin.distance_to(b.cannon_origin(s.part)) < 80.0)
	b.gun_exposed = true
	b.damage_part(b.BIG, 9999)
	_check("volley: the core opening clears it", b.atk == null and b.lingering.is_empty())
	# 고르기: 다섯 박이 한 바퀴(가벼운 탄막 → 잇는 수 → 큰 탄막 → 잇는 수 → 대구경 포), 잇는 수는 연발 하나와 특수기 하나. 연발엔 옅은 탄막이 곁들여진다
	main.start_stage(1)
	b = main.boss
	var counts: Array[int] = []
	var sided := true
	var bad: Array[String] = []
	var firsts := {}
	for lap in 12:
		var laps: Array[String] = []
		for n in 5:
			b.atk = null
			b.lingering.clear()
			b.shots.clear()
			b._choose(spot)
			laps.append(b.attack_kind())
			if b.attack_kind() == "snipe":
				counts.append(b.atk.shots_total)
				sided = sided and b.is_lingering("drizzle")
		var pair := [laps[1], laps[3]]
		var fits: bool = laps[0] in ["fan", "homing", "spiral"] and laps[2] in ["fan", "spiral"] and laps[4] == "big_gun" \
			and pair.count("snipe") == 1 and (pair.has("press") or pair.has("rings"))
		if not fits:
			bad.append(" ".join(laps))
		firsts[laps[1] == "snipe"] = true
	_check("fortress: every lap is light, link, heavy, link, big gun with one volley and one special (%s)" % str(bad), bad.is_empty())
	_check("fortress: which link comes first is not fixed", firsts.size() == 2)
	_check("fortress: phase 1 volley is two shots with a drizzle (%s)" % str(counts), sided and counts.all(func(v): return v == 2))
	b.atk = null
	b.lingering.clear()
	b.shots.clear()
	b.beat = 1
	b.links = ["snipe"]
	b.want = ""
	b.start_side(b.BigGun.new())
	for n in 40:
		b._choose(spot)
	_check("fortress: no volley while the big gun is out (%s)" % b.attack_kind(), b.atk == null)
	# 옅은 탄막: 주황 잔탄만, 성기게. 연발이 끝나면 함께 빠진다
	b.lingering.clear()
	b.shots.clear()
	b._choose(spot)
	s = b.atk
	var golds := 0
	var smalls := 0
	for frame in 60 * 3:
		b.player_driving = true
		var before: int = b.shots.size()
		b.step(DT, spot)
		for i in range(before, b.shots.size()):
			if b.shots.kind[i] == b.shots.Kind.SMALL:
				smalls += 1
			elif b.shots.kind[i] != b.shots.Kind.HOMING:
				golds += 1
	_check("drizzle: only a few orange shots (%d small, %d gold)" % [smalls, golds], golds == 0 and smalls >= 10 and smalls <= 30)
	b.player_driving = false
	for frame in 600:
		b.next_t = 99.0
		b.step(DT, spot)
		if b.atk != s:
			break
	for frame in 90:
		b.next_t = 99.0
		b.step(DT, spot)
	_check("drizzle: leaves with the volley", not b.is_lingering("drizzle"))
	_volley_absorb_test()
	_volley_flow_test()
	_big_barrage_test()
	main.debug.god = god


## 연발 중 잔탄을 흡수해도 이어서 저격 패리가 된다
func _volley_absorb_test() -> void:
	main.start_stage(1)
	var b = main.boss
	var p = main.player
	var spot := Vector2(0, -1200)
	_air(spot)
	main.hitstop = 0.0
	var s = _volley_start(b, 2, spot)
	_snipe_to_beat(b, s, spot)
	var pressed := false
	var absorbed := false
	for frame in 90:
		if not pressed and s.beat_t >= s.FIRE_AT - 0.06:
			p.parry_press()
			pressed = true
			b.shots.spawn(spot, Vector2.ZERO, 1.0, 0.0, 0.0, b.shots.Kind.SMALL)
		p.position = spot
		p.vel = Vector2.ZERO
		p.step(DT)
		p.position = spot
		b.step(DT, spot)
		main._check_attacks()
		if pressed and not absorbed and p.parry_active:
			absorbed = true                            # 흡수 = 적의 잔탄이 남지 않는다 (지워지거나, 반격 코어면 내 탄이 된다)
			for i in b.shots.size():
				if b.shots.kind[i] == b.shots.Kind.SMALL and b.shots.mine[i] == 0:
					absorbed = false
		if p.aim_phase:
			break
	_check("volley: absorbing a small keeps the sniper parry (absorbed %s, parried %s)" % [absorbed, p.aim_phase], absorbed and p.aim_phase)


## 실제 흐름: 패리 → 리버스 드라이브를 세 번 연달아
func _volley_flow_test() -> void:
	main.start_stage(1)
	var b = main.boss
	var p = main.player
	var spot := Vector2(0, -1200)
	_air(spot)
	main.hitstop = 0.0
	var s = _volley_start(b, 3, spot)
	b.start_side(b.Drizzle.new(s))
	var parries := 0
	var drives := 0
	var early_beats := 0
	var was_aim := false
	var aim_frames := 0
	var was_beat := false
	var pressed := false
	var lives: int = main.lives
	for frame in 1200:
		if s.beat_t < 0.0:
			pressed = false
		elif not pressed and s.beat_t >= s.FIRE_AT - DT * 0.5:
			p.parry_press()
			pressed = true
		if not p.aim_phase and p.dash_kind != "power":
			p.position = spot                                   # 드라이브 뒤에는 같은 자리로 되돌린다
			p.vel = Vector2.ZERO
			p.bouncing = false
		main._physics_process(DT)
		if p.parry_active:
			p.parry_release()
		if p.aim_phase:
			if not was_aim:
				parries += 1
				aim_frames = 0
			aim_frames += 1
			if aim_frames >= 20:
				p.aim = Vector2.RIGHT
				p.launch_parry_dash()
				drives += 1
		was_aim = p.aim_phase
		var beating: bool = s.beat_t >= 0.0
		if beating and not was_beat and (p.aim_phase or p.dash_kind == "power"):
			early_beats += 1
		was_beat = beating
		if b.atk != s:
			break
	_check("volley flow: three parries and three drives in a row (parry %d, drive %d, early %d, lives %d->%d)" % [parries, drives, early_beats, lives, main.lives],
		parries == 3 and drives == 3 and early_beats == 0 and main.lives == lives)


## 대형 탄막: 좌우 번갈아 넓은 부채, 넓은 나선, 고리 10번. 탄 사이 틈은 그대로
func _big_barrage_test() -> void:
	main.start_stage(1)
	var b = main.boss
	var spot := Vector2(0, -1200)
	var seen := {}
	for n in 80:
		b.atk = null
		b.lingering.clear()
		b.shots.clear()
		b.beat = 2                                         # 큰 탄막 박
		b._choose(spot)
		seen[b.attack_kind()] = b.atk
	var f = seen.get("fan")
	var sp = seen.get("spiral")
	_check("fortress fan: four waves of 12 over 2.1 (v0.250 eased density)", f != null and f.wave_n == 4 and f.count == 12 and is_equal_approx(f.spread, 2.1))
	_check("fortress fan: left and right emitters take turns", f != null and f.pair.size() == 2 and f.pair[0][1].x < 0.0 and f.pair[1][1].x > 0.0)
	_check("fortress spiral: wider and longer", sp != null and is_equal_approx(sp.sweep, 1.05) and is_equal_approx(sp.duration, 3.4))
	if f != null:
		b.atk = null
		b.lingering.clear()
		b.shots.clear()
		b.next_t = 99.0
		f.pair = [[0, b.battery_tip(0), PI * 0.5], [-6, b.BG_GUNS[1], PI * 0.5]]
		f.t = 0.0
		f.waves = 0
		b.start_attack(f)
		b.damage_part(0, 9999)
		var left := 0
		var right := 0
		for frame in 240:
			var before: int = b.shots.size()
			b.step(DT, spot)
			for i in range(before, b.shots.size()):
				if b.shots.pos[i].x < 0.0:
					left += 1
				else:
					right += 1
			b.next_t = 99.0
		_check("fortress fan: a broken battery silences its side only (left %d, right %d)" % [left, right], left == 0 and right == 24)
	var ov = b.Overload.new(b.REACTOR_POS)
	b.gun_exposed = true                     # 닫힌 주포문은 피해를 안 받는다: 열고 부순다
	for i in b.part_count():
		b.damage_part(i, 9999)
	for frame in int((b.OPEN_TIME + 0.2) / DT):
		b.next_t = 99.0
		b.step(DT, spot)
	_check("fortress: the core phase is reached for the barrage check (phase %d)" % b.phase, b.phase == 3)
	var found = null
	var hard_vol := 0
	for n in 120:
		b.atk = null
		b.lingering.clear()
		b.shots.clear()
		b._choose(spot)
		if b.attack_kind() == "overload":
			found = b.atk
		if b.attack_kind() == "snipe":
			hard_vol = b.atk.shots_total
	_check("core phase: ten overload rings, three-shot volley (%d)" % hard_vol, found != null and found.rings_n == 10 and hard_vol == 3)


## 저격 하나를 실제 보스 갱신으로 돌리도록 준비한다 (배치탄·다음 패턴 없이)
func _snipe_start(o, cannon: int, target: Vector2):
	o.atk = null
	o.lingering.clear()
	o.shots.clear()
	o.flinch_t = 0.0
	o.next_t = 99.0
	o.placement_t = 99.0
	var attack = o.Snipe.new(cannon)
	o.start_attack(attack)
	attack.start(target)
	return attack


## 1박이 시작될 때까지 따라오는 조준을 돌린다
func _snipe_to_beat(o, attack, target: Vector2) -> void:
	for frame in 400:
		if attack.beat_t >= 0.0:
			return
		o.step(DT, target)


## 저격탄이 패리 범위에 닿는 틱 (1박부터 센 프레임 수, 없으면 -1)
func _snipe_contact(o, target: Vector2) -> int:
	for frame in range(1, 90):
		o.step(DT, target)
		for hb in o.hitboxes(target):
			if hb["id"] == "bolt" and hb["homing"] and o.overlaps(hb, target, 42.0):
				return frame
	return -1


## 실제 판정 경로(main._check_attacks)로 저격을 맞는다. press = 누를 시각(1박 기준 초, 음수 = 안 누름), dash = 돌진할 시각.
## 돌려주는 값: "perfect" / "parry" / "hit" / "pass"
func _snipe_play(o, cannon: int, press: float, dash := -1.0) -> String:
	var p = main.player
	var target := Vector2(0, -1200)
	_air(target)
	main.hitstop = 0.0
	var attack = _snipe_start(o, cannon, target)
	_snipe_to_beat(o, attack, target)
	var clock := 0.0
	var pressed := false
	var dashed := false
	for frame in 90:
		clock += DT
		if press >= 0.0 and not pressed and clock >= press - DT * 0.5:
			p.parry_press()
			pressed = true
		if dash >= 0.0 and not dashed and clock >= dash - DT * 0.5:
			_dash_dir("dash", Vector2.RIGHT)
			dashed = true
		p.position = target                                   # 판정 시각만 본다: 기체는 제자리
		p.step(DT)
		p.position = target
		o.step(DT, target)
		main._check_attacks()
		if p.aim_phase:
			return "perfect" if p.aim_perfect else "parry"
		if p.stun > 0.0:
			return "hit"
	return "pass"


func _snipe_beat_test(o, cannon: int) -> void:
	var god: bool = main.debug.god
	main.debug.god = false
	var muzzle: Vector2 = o.cannon_origin(cannon)
	# 조준: 선은 항상 기체를 가리키고, 두 번째 박자에서 번쩍인 뒤 쏜다
	var spot := Vector2(100, -900)
	var attack = _snipe_start(o, cannon, spot)
	o.step(DT, spot + Vector2(200, 0))
	_check("snipe: the aim line points straight at the ship", attack.direction.is_equal_approx(muzzle.direction_to(spot + Vector2(200, 0))))
	_snipe_to_beat(o, attack, spot)
	var flashes_early: bool = attack.prefire_warning()
	while attack.beat_t < attack.BEAT:
		o.step(DT, spot)
	var flashes: bool = attack.prefire_warning()
	_check("snipe: the bright warning comes on the second beat", not flashes_early and flashes and not attack.fired)
	o.events.clear()
	while not attack.fired:
		o.step(DT, spot)
	_check("snipe: the shot sound comes on the third beat (%.3f)" % attack.beat_t, absf(attack.beat_t - 2.0 * attack.BEAT) < DT * 1.01 and o.events.any(func(e): return e["type"] == o.Ev.BOLT and e.get("sniper", false)))
	# 거리가 달라도 같은 박자에 닿는다
	var arrivals: Array[int] = []
	for distance in [380.0, 550.0, 1400.0, 2600.0]:
		var target: Vector2 = muzzle + Vector2(-signf(muzzle.x) * 0.35, 1.0).normalized() * distance
		var shot = _snipe_start(o, cannon, target)
		_snipe_to_beat(o, shot, target)
		arrivals.append(_snipe_contact(o, target))
	var want: int = roundi((attack.CONTACT_AT) / DT)
	_check("snipe: every distance reaches parry range on the beat (%s, want %d)" % [str(arrivals), want],
		arrivals.all(func(v): return absi(v - want) <= 2) and arrivals.max() - arrivals.min() <= 1)
	# 가까워도 느릿하게 날아오지 않는다: 발사하자마자 튀어나온다
	for distance in [260.0, 380.0, 550.0]:
		var target: Vector2 = muzzle + Vector2(-signf(muzzle.x) * 0.35, 1.0).normalized() * distance
		var shot = _snipe_start(o, cannon, target)
		_snipe_to_beat(o, shot, target)
		while not shot.fired:
			o.step(DT, target)
		var top := 0.0
		while shot.beat_t < shot.CONTACT_AT - DT:
			o.step(DT, target)
			top = maxf(top, o.shots.vel[0].length())
		_check("snipe: a close shot (%d) bursts out fast (top %d)" % [distance, top], top > 2600.0)
	# 보스가 사나워지거나 움찔해도 박자 간격은 같다
	var paced: Array[int] = []
	var armor: int = o.core.armor_hp
	for case in ["calm", "fury", "flinch"]:
		o.core.armor_hp = 1 if case == "fury" else armor
		var target := Vector2(0, -900)
		var shot = _snipe_start(o, cannon, target)
		_snipe_to_beat(o, shot, target)
		if case == "flinch":
			o.flinch_t = o.FLINCH_TIME
		paced.append(_snipe_contact(o, target))
	o.core.armor_hp = armor
	_check("snipe: fury and flinch keep the same beat (%s)" % str(paced), paced.max() - paced.min() <= 1)
	# 기본 이동으로는 빗나가지 않는다: 낙하, 활공, 발사 전후의 옆 이동과 방향 전환
	var misses: Array[String] = []
	var moves := {"still": Vector2.ZERO, "fall": Vector2(0, 620), "glide": Vector2(500, 140),
		"side": Vector2(-900, 0), "climb": Vector2(0, -900), "turn": Vector2(900, 0)}
	for name in moves:
		for start in [Vector2(-700, -1500), Vector2(500, -1100)]:
			var pos: Vector2 = start
			var shot = _snipe_start(o, cannon, pos)
			var hit := false
			var after := 0.0
			for frame in 200:
				var v: Vector2 = moves[name]
				if shot.fired:
					after += DT
					if name == "turn" and after > 0.1:
						v = -v
				pos = (pos + v * DT).clamp(Vector2(-1130, -2600), Vector2(1130, -60))   # 경기장 안에서만
				o.step(DT, pos)
				for hb in o.hitboxes(pos):
					hit = hit or (hb["id"] == "bolt" and hb["homing"] and o.overlaps(hb, pos, 12.0))
				if hit:
					break
			if not hit:
				misses.append("%s %s" % [name, start])
	_check("snipe: ordinary movement never makes it miss (misses %s)" % str(misses), misses.is_empty())
	# 박자에 맞춘 패리 판정
	var beat: float = 2.0 * attack.BEAT
	var on_beat := _snipe_play(o, cannon, beat)
	var early := _snipe_play(o, cannon, beat - 0.05)
	var too_early := _snipe_play(o, cannon, beat - 0.24)
	var late := _snipe_play(o, cannon, beat + 0.2)
	# 3박 = 발사음("빵!"): 그 소리에 맞춰, 또는 살짝 뒤에 눌러도 모두 PERFECT
	var around: Array[String] = []
	for shift in [0.0, 0.03, 0.06, 0.1]:
		around.append(_snipe_play(o, cannon, beat + shift))
	_check("snipe: pressing on the shot sound or just after is PERFECT (%s)" % str(around), around.all(func(r): return r == "perfect"))
	_check("snipe: pressing on the beat is PERFECT (%s)" % on_beat, on_beat == "perfect")
	_check("snipe: a little early is a normal parry (%s)" % early, early == "parry")
	_check("snipe: far too early or late gets hit (%s, %s)" % [too_early, late], too_early == "hit" and late == "hit")
	var dodge := _snipe_play(o, cannon, -1.0, beat - 0.02)
	_check("snipe: only a timed dash gets through, and the passed shot never returns (%s)" % dodge, dodge == "pass")
	_check("snipe: gold snipe dash passes cleanly without triggering purple-only sync", not main.player.evade_rewarded)
	# 1박부터 도착까지는 새 배치탄을 쏘지 않는다
	var calm_spot := Vector2(0, -900)
	var quiet = _snipe_start(o, cannon, calm_spot)
	_snipe_to_beat(o, quiet, calm_spot)
	o.placement_t = 0.0
	o._step_placement(DT, calm_spot)
	_check("snipe: no new placement volley during the beats", not o.is_lingering("halo") and not o.is_lingering("homing"))
	main.debug.god = god


## 크라켄 저격: 탄막마다 한 발, 탄이 걷히는 동안 치켜든 두 촉수가 번갈아 한 발. 박자는 관측자와 같다
func _kraken_snipe_test(b) -> void:
	var spot := Vector2(300, -700)
	var muzzles: Array[int] = []
	var brought: Array[bool] = []
	b.reset()
	for n in 4:
		b.atk = null
		b.lingering.clear()
		b.next_t = 99.0
		b._start("ring" if n % 2 == 0 else "tips", [0, 1, 2, 3, 4, 5] as Array[int], spot, false)
		var early: bool = _kraken_sniper(b) != null
		b.atk = null
		b._golden_shot(spot)
		var side = _kraken_sniper(b)
		b._golden_shot(spot)
		brought.append(side != null and not early and b.lingering.size() == 1)
		if side != null:
			muzzles.append(side.part)
	_check("kraken snipe: every barrage owes exactly one, after it ends (%s)" % str(brought), brought == [true, true, true, true])
	_check("kraken snipe: the two raised tentacles take turns (%s)" % str(muzzles), muzzles == [0, 1, 0, 1])
	# 박자: 촉수 끝에서 쏴도 같은 시각에 닿고, 한 발만 쏘고 스스로 빠진다
	for target in [Vector2(300, -700), Vector2(-900, -2100)]:
		var shot = _kraken_snipe_start(b, target)
		_snipe_to_beat(b, shot, target)
		var contact := _snipe_contact(b, target)
		var want: int = roundi((shot.CONTACT_AT) / DT)
		_check("kraken snipe: reaches parry range on the beat from the tentacle tip (%d, want %d)" % [contact, want], absi(contact - want) <= 2)
		var fired_n: int = b.shots.size()
		for frame in 30:
			b.step(DT, target)
		_check("kraken snipe: a single shot, then it leaves (%d)" % fired_n, fired_n == 1 and not b.is_lingering("snipe"))
	# 쏘던 촉수가 끊기면 다른 발사점이 박자를 이어받는다
	for broken in [[0], [0, 1], [0, 1, 6, 7]]:
		var shot = _kraken_snipe_start(b, spot)
		_snipe_to_beat(b, shot, spot)
		for i in broken:
			if i < b.PANELS:
				b._cut(i)
			else:
				b.grown[i] = 0.0                           # 사냥 촉수를 못 쓰는 상태
		var contact := _snipe_contact(b, spot)
		var want: int = roundi((shot.CONTACT_AT) / DT)
		_check("kraken snipe: another muzzle takes over when %s drop out (muzzle %d, contact %d)" % [str(broken), shot.part, contact],
			not broken.has(shot.part) and absi(contact - want) <= 2 and shot.origin.distance_to(b.cannon_origin(shot.part)) < 80.0)
	b.reset()


## 요격 표적 조준경: 차지 완료·패리 조준 중에만, 요격할 수 있는 지점 전부에 (연타의 대기 타는 빼고)
func _intercept_mark_test(b) -> void:
	var p = main.player
	var spot := Vector2(300, -700)
	_air(spot)                                                   # 전투를 되돌리므로 공격을 올리기 전에
	b.reset()
	b.shots.clear()
	var first = b.Lash.new(0, true)
	var second = b.Lash.new(5, true)
	second.after = first
	second.lead = false
	for a in [first, second]:
		b.start_side(a)
		a.claim()
	first.phase = "warn"
	second.phase = "set"
	var idle: Array = p.intercept_marks()
	_check("intercept mark: nothing outside charge and aim", idle.is_empty())
	p.charging = true
	p.charge_t = 99.0
	p.assist_lock = false
	var charged: Array = p.intercept_marks()
	var on_arm: bool = charged.size() == 1 and charged[0]["pos"].distance_to(first._hb(0, p.position)["pos"]) < 1.0
	_check("intercept mark: a full charge marks only the next strike (%d)" % charged.size(), on_arm and not charged[0]["locked"])
	if on_arm:
		p.assist_lock = true
		p.assist_pos = charged[0]["pos"] + Vector2(20, 0)         # 한 틱 움직인 만큼 어긋나도 같은 표적
		_check("intercept mark: the assisted one is marked as locked", p.intercept_marks()[0]["locked"])
	first.fired_t = b.t                                          # 첫 타가 내려쳤다 = 다음 타의 차례
	p.charging = false
	p.assist_lock = false
	p.aim_phase = true
	_check("intercept mark: parry aim shows it too, and the next strike once its turn comes", p.intercept_marks().size() == 2)
	p.aim_phase = false
	b.reset()


func _kraken_sniper(b):
	for a in b.lingering:
		if a.kind == "snipe":
			return a
	return null


## 탄막에 딸려 나온 저격만 남기고 돌린다 (탄막·다음 패턴 없이)
func _kraken_snipe_start(b, target: Vector2):
	b.reset()
	b.flinch_t = 0.0
	b.next_t = 99.0
	b._ppos = target
	b._start("ring", [0, 1, 2, 3, 4, 5] as Array[int], target, false)
	b.atk = null
	b._golden_shot(target)
	b.next_t = 99.0
	b.shots.clear()
	return _kraken_sniper(b)


## 결계 위성 (4스테이지): 결계는 완전 동조 차지·PERFECT 리버스 드라이브만 열고, 열리면 금색 탄막, OPEN_TIME 뒤 닫힌다. 보라 공격은 퍼펙트 회피로 완전 동조
func _satellite_test() -> void:
	main.start_stage(3)
	var b = main.boss
	var p = main.player
	main.debug.god = true
	b.next_t = 99.0
	_check("satellite: stage 4 is the barrier satellite on the orbit stage", main.Stages.LIST[3]["id"] == "satellite" and main.bg.orbit and main.lava.orbit)
	var sh: Dictionary = b.strike_hit(b.CORE_POS + Vector2(0, b.BARRIER_R + 10.0), 20.0)
	_check("satellite: closed barrier is the target (shield)", sh.get("kind", "") == "shield")
	_check("satellite: dash, charge and a normal drive bounce off the barrier",
		b.blocks_strike(sh, "dash", false, false) and b.blocks_strike(sh, "charge", false, false) and b.blocks_strike(sh, "power", false, false))
	var hp0: int = b.core.armor_hp
	b.damage(sh, 5)                                           # 반사탄처럼 blocks_strike 를 거치지 않은 결계 적중
	_check("satellite: reflected shots do not open the barrier", not b.barrier_open and b.core.armor_hp == hp0)
	_check("satellite: a fully synced charge gets through the barrier", not b.blocks_strike(sh, "charge", false, true))
	b.start_attack(b.RadialBurst.new(b.CORE_POS, 8))
	b.damage(sh, 12)
	var at0: float = b.atk.t if b.atk != null else -1.0
	b.step(0.1, Vector2(0, -900))
	_check("satellite: a crack only flinches it (attack keeps running, slowed: +%.3fs in 0.1s)" % [b.atk.t - at0 if b.atk != null else -1.0],
		b.atk != null and b.flinch_t > 0.0 and b.atk.t - at0 < 0.06 and b.atk.t - at0 > 0.0)
	_check("satellite: the first two strikes only crack it (cracks %d, open %s, hp %d)" % [b.cracks, b.barrier_open, b.core.armor_hp], b.cracks == 1 and not b.barrier_open and b.core.armor_hp == hp0)
	b.blocks_strike(sh, "power", true, false)
	b.damage(sh, 16)
	b.blocks_strike(sh, "charge", false, true)
	b.damage(sh, 12)
	_check("satellite: the third strike opens it and damages the core (hp %d -> %d)" % [hp0, b.core.armor_hp], b.barrier_open and b.core.armor_hp == hp0 - 12 and b.atk != null and b.atk.kind == "open")
	var mains := 0
	for k in int(2.0 / DT):
		b.step(DT, Vector2(300, -1300))
	for k in b.shots.size():
		if b.shots.kind[k] == b.Projectiles.Kind.BOLT and b.shots.mine[k] == 0:
			mains += 1
	_check("satellite: open barrier pours out gold main bolts to parry (%d)" % mains, mains >= 12)
	_check("satellite: open = the core is the target", b.strike_hit(b.CORE_POS, 10.0).get("kind", "") == "core")
	for k in int(b.OPEN_TIME / DT):
		b.step(DT, Vector2(300, -1300))
	_check("satellite: the barrier closes after OPEN_TIME, cracks reset", not b.barrier_open and b.cracks == 0)
	_check("satellite: right after closing the barrier is sealed (leftover gold bolts cannot reopen it)", b.blocks_strike(sh, "power", true, false) and b.blocks_strike(sh, "charge", false, true))
	for k in int((b.SEAL_GUARD + 0.1) / DT):
		b.step(DT, Vector2(300, -1300))
	_check("satellite: after the seal, a PERFECT reverse drive cracks it too", not b.blocks_strike(sh, "power", true, false))
	b.pending_open = false
	b.reset()                                                 # 아래에서 완전 동조 차지로 결계를 때리면: 긴 무적 + 아래로 충분히 떨어져 나온다
	b.next_t = 99.0
	p.reset(b.CORE_POS + Vector2(0, b.BARRIER_R + 140.0), false)
	p.buffed = true
	p.buff_strong = true
	p.buff_t = 9.0
	_dash_dir("charge", Vector2.UP)
	var hit_at := Vector2.INF
	for k in 30:
		main._physics_process(DT)
		if p.dash_kind == "" and p.shield_t > 0.0:
			hit_at = p.position
			break
	var sh0: float = p.shield_t
	var guard := 0
	while main.hitstop > 0.0 and guard < 60:               # 타격 히트스톱(멈춤) 동안은 움직이지 않는다
		main._physics_process(DT)
		guard += 1
	for k in int(0.5 / DT):
		main._physics_process(DT)
	_check("full-sync hit on the barrier from below: long invulnerability (%.2f) and clear of it 0.5s after the hit-stop (%.0f px)" % [sh0, p.position.distance_to(hit_at) if hit_at.is_finite() else -1.0],
		hit_at.is_finite() and sh0 >= p.STRONG_SHIELD - 0.05 and p.position.distance_to(hit_at) > 260.0 and p.position.y > hit_at.y)
	main.debug.god = true
	# 보라 공격: 궤도 광선 · 결계면 · 노드 분사가 돌고, 광선·벽은 패리 불가 판정
	b.reset()
	b.shots.clear()
	var seen := {}
	var beam_hit := false
	var pp := Vector2(200, -900)
	seed(11)                                                         # 무작위 고르기: 앞 테스트의 난수 소비에 따라 가끔 한 종류가 안 나오지 않게
	for k in int(80.0 / DT):
		b.step(DT, pp)
		for a in b.active_attacks():
			seen[a.kind] = true
		if b.beam_hit(pp, 12.0) != Vector2.ZERO:
			beam_hit = true
	_check("satellite: closed patterns cycle with small side attacks (%s)" % str(seen.keys()), seen.has("burst") and seen.has("lattice") and seen.has("orbit") and seen.has("wall") and seen.has("spray") and not seen.has("open"))
	var bz = b.RadialBurst.new(b.CORE_POS, 10)
	bz.boss = b
	bz.phase = "fire"
	var on_beam: Vector2 = b.CORE_POS + Vector2.from_angle(bz._angle(0)) * 800.0
	var between: Vector2 = b.CORE_POS + Vector2.from_angle(bz._angle(0) + PI / 10.0) * 800.0
	_check("barrier storm: only the thin beam core hurts, the space between beams is safe", bz.beam_hit(on_beam, 12.0) != Vector2.ZERO and bz.beam_hit(between, 12.0) == Vector2.ZERO)
	bz.mark_dodged(on_beam, 12.0)
	_check("barrier storm: a dodged beam no longer hits, others still do", bz.beam_hit(on_beam, 12.0) == Vector2.ZERO and bz.dodged_beams == [0])
	_check("satellite: purple attacks reach the player", beam_hit)
	var lt = b.Lattice.new()
	lt.boss = b
	var cnt := func(at_t: float) -> int:
		lt.t = at_t
		var n := 0
		for i in lt.lines.size():
			if lt.t >= lt._on_at(i):
				n += 1
		return n
	var c1: int = cnt.call(lt.WARN + 0.01)
	var c4: int = cnt.call(lt.WARN + lt.STEP_T * 3 + 0.01)
	_check("lattice: lines stay lit and keep adding up (first %d -> last %d), the first step is vertical only" % [c1, c4], c1 > 0 and c4 > c1 * 2 and lt.lines[0]["vert"])
	lt.t = lt.WARN + 0.1
	var lx: float = lt.lines[0]["at"]
	_check("lattice: a lit line still hurts later in the pattern", lt.beam_hit(Vector2(lx, -900), 12.0) != Vector2.ZERO)
	lt.mark_dodged(Vector2(lx, -900), 12.0)
	_check("lattice: an absorbed line disappears (only that line)", lt.beam_hit(Vector2(lx, -900), 12.0) == Vector2.ZERO and lt.absorbed.size() == 1)
	# 보라 공격: 일반 무적 회피는 통과만 (흡수 안 됨), 퍼펙트 회피(완전 동조)만 흡수
	b.reset()
	b.shots.clear()
	var wl = b.BarrierWall.new(Vector2(500, -900))
	b.start_attack(wl)
	wl.phase = "move"
	wl.x = -300.0
	wl.x_prev = -300.0
	p.reset(Vector2(-300, -900), false)
	_dash_dir("dash", Vector2.RIGHT)
	p.evade_window = 0.0                                      # 퍼펙트 회피 판정 시간은 지났다 (무적만)
	p.dash_age = 0.05
	main._check_attacks()
	_check("purple: a plain invulnerable dash just passes, the wall is not absorbed", not wl.dodged and not p.buff_strong)
	p.reset(Vector2(-300, -900), false)
	_dash_dir("dash", Vector2.RIGHT)
	main._check_attacks()
	_check("purple: a perfect evade gives full sync and absorbs the wall (it vanishes)", wl.dodged and p.buffed and p.buff_strong)
	b.atk = null
	# 완전 동조 차지: PERFECT 드라이브처럼 빠르고 사거리는 같다 / 반작용은 공격 세기 순
	p.reset(Vector2(-700, -1500), false)
	p.buffed = true
	p.buff_strong = true
	_dash_dir("charge", Vector2.RIGHT)
	_check("full-sync charge follows PERFECT drive rules: near-instant (speed %.0f), unlimited reach" % p.vel.length(), p.sync_charge and p.vel.length() >= p.PARRY_DASH_SPEED_PERFECT - 1.0 and p._unlimited() and p.charge_reach() >= p.UNLIMITED_REACH)
	# 역추진: 돌진 뒤 남은 관성은 반대쪽 조준으로 빨리 멈추지만, 평소 비행 속도 아래로는 줄이지 않는다
	var drift := func(aim_back: bool) -> float:
		p.reset(Vector2(-700, -1500), false)
		p.vel = Vector2(1100, 0)
		main.aim_test = (Vector2(-1, 0) if aim_back else Vector2.ZERO) * 160.0
		for k in 20:
			main._physics_process(DT)
		main.aim_test = Vector2.ZERO
		return p.vel.x
	p.reset(Vector2(-700, -1500), false)                    # 적중 직후 튕겨 나올 때: 마우스가 표적(반대쪽)을 가리켜도 BOUNCE_FREE 까지는 브레이크 없음
	p.bounce_off(Vector2.RIGHT, "charge")
	var vx0: float = p.vel.x
	main.aim_test = Vector2(1, 0) * 160.0
	for k in 6:
		main._physics_process(DT)
	main.aim_test = Vector2.ZERO
	_check("bounce after a hit is not braked right away (vx %.0f -> %.0f, %.0f px)" % [vx0, p.vel.x, p.position.distance_to(p.bounce_from)], p.vel.x < vx0 * 0.6 and p.position.distance_to(p.bounce_from) < p.BOUNCE_FREE)
	var v_brake: float = drift.call(true)
	var v_free: float = drift.call(false)
	_check("reverse thrust brakes leftover dash speed quickly (%.0f vs %.0f)" % [v_brake, v_free], v_brake < v_free - 250.0 and v_brake >= p.BRAKE_FROM - 600.0)
	main.start_stage(0)                                       # 완전 동조 차지 적중: 차지 쿨다운 즉시 회복 + 잔탄 긁힘 한 칸 치료
	var ob = main.boss
	ob.wake()                                                    # 잠든 관측자는 어깨포가 꺼져 있다
	ob.next_t = 99.0
	var tpp: Vector2 = ob.part_pos(0)
	p = main.player
	p.reset(tpp + Vector2(-160, 0), false)
	p.invuln = 99.0
	main.heat = 2
	p.buffed = true
	p.buff_strong = true
	_dash_dir("charge", Vector2.RIGHT)
	p.charge_cd = 1.0
	for k in 10:
		main._physics_process(DT)
		if p.last_hit_strong:
			break
	_check("full-sync charge hit refunds the charge cooldown and cures one heat (cd %.2f, heat %d)" % [p.charge_cd, main.heat], p.last_hit_strong and p.charge_cd <= 0.0 and main.heat == 1)
	main.heat = 0
	main.start_stage(3)
	b = main.boss
	p = main.player
	p.reset(Vector2(-700, -1500), false)
	_check("recoil grows with the strike: dash < charge < normal drive < PERFECT / full sync",
		p._recoil("dash", false) < p._recoil("charge", false) and p._recoil("charge", false) < p._recoil("power", false) and p._recoil("power", false) < p._recoil("charge", true))
	var w = b.BarrierWall.new(Vector2(500, -900))
	w.boss = b
	_check("barrier wall starts on the far side from the player", w.x0 < 0.0 and w.x1 > 0.0)
	main.debug.god = false
	main.start_stage(0)


## 모함 도우미: 처음부터 다시 시작해 편대 s 를 앞에 세운다 (공격은 멈춘 채)
func _carrier_front(b, s: int, pp: Vector2) -> void:
	b.reset()
	b.view_c = pp + Vector2(0, -250)
	b.hold_attacks = false
	_carrier_quiet(b, 0.3, pp)
	b.set_front(s)
	_carrier_quiet(b, 1.6, pp)
	b.shots.clear()


## 〃 다음 패턴이 시작되지 않게 하며 sec 초 진행
func _carrier_quiet(b, sec: float, pp: Vector2) -> void:
	for k in int(sec / DT):
		b.next_t = 99.0
		b.step(DT, pp)


## 〃 앞에 나온 편대를 결판낸다. lead: 편대장을 먼저 (충돌), 아니면 편대원 둘을 먼저 (달아남)
func _carrier_resolve(b, lead: bool, pp: Vector2) -> void:
	for k in 600:
		if b.front >= 0 and b.part_targetable(b.leader_of(b.front)):
			break
		b.next_t = 99.0
		b.step(DT, pp)
	var l: int = b.leader_of(b.front)
	if lead:
		b.damage_part(l, 999)
	else:
		b.damage_part(l + 1, 999)
		b.damage_part(l + 2, 999)


## 〃 결승까지 간다. leads[k] = k 번째로 나온 편대를 편대장부터 잡는가
func _carrier_final(b, leads: Array, pp: Vector2) -> void:
	b.reset()
	b.hold_attacks = false
	for lead in leads:
		_carrier_resolve(b, lead, pp)
	for k in 900:
		if b.act == 2 and b.enter_t >= b.ENTER_TIME:
			break
		b.next_t = 99.0
		b.step(DT, pp)
	b.shots.clear()


## 〃 드론을 모두 잡아 코어가 나오는 순간까지
func _carrier_clear(b, pp: Vector2) -> void:
	_carrier_final(b, [true, false, true], pp)
	for s in b.SQUADS:
		b.damage_part(b.leader_of(s), 999)


## 5스테이지 모함: 편대 셋의 차륜전(앞에 나온 편대만 맞는다), 두 갈래 결판, 편대장 셋의 결승, 패턴 판정, 부서진 드론이 모함으로, 마지막 코어, 호위기 코어
func _carrier_test() -> void:
	main.start_stage(4)
	var b = main.boss
	var p = main.player
	main.debug.god = true
	b.hold_attacks = false
	b.next_t = 99.0
	var pp := Vector2(150, -1450)
	p.reset(pp, false)
	_check("carrier: stage 5 is the carrier with nine drones in three squads (leaders %d, wings %d, total %d)" % [b.part_max_hp(0), b.part_max_hp(1), b.ARMOR_HP],
		main.Stages.LIST[4]["id"] == "carrier" and b.part_count() == 9 and b.part_max_hp(0) == b.LEADER_HP and b.part_max_hp(1) == b.WING_HP and b.part_max_hp(3) == b.LEADER_HP
		and b.LEADER_HP > b.WING_HP and b.ARMOR_HP == 3 * (b.LEADER_HP + 2 * b.WING_HP + b.FINAL_FLED) and b.hp_left() == b.ARMOR_HP)
	_carrier_quiet(b, 4.0, pp)
	var up := 0
	var shut := 0
	for i in 9:
		if i < 3:
			up += 1 if b.part_targetable(i) and b.part_pos(i).y < pp.y - 100.0 and b.part_pos(i).distance_to(pp) < 1000.0 else 0
		else:
			var hp_r: int = b.part_hp[i]
			b.damage_part(i, 999)
			shut += 1 if not b.part_targetable(i) and b.strike_hit(b.part_pos(i), 40.0).get("idx", -1) != i and b.part_hp[i] == hp_r else 0
	var aimed_rear := 0
	for tg in b.assist_targets(pp):
		for i in range(3, 9):
			aimed_rear += 1 if tg["pos"].distance_to(b.part_pos(i)) < 1.0 else 0
	var nearest: Vector2 = b.target_pos(b.part_pos(4))
	_check("carrier: the gun squad fights first, above the player; the two squads behind cannot be hit or aimed at (%d up front, %d shut, %d aimed)" % [up, shut, aimed_rear],
		b.front == 0 and up == 3 and shut == 6 and aimed_rear == 0 and nearest.distance_to(b.part_pos(4)) > 1.0)
	var hp0: int = b.part_hp[1]
	b.damage({"kind": "part", "idx": 1}, 3)
	var chip: int = hp0 - b.part_hp[1]
	b.damage({"kind": "part", "idx": 1}, 8)
	_check("carrier: a dash or charge only chips a drone, a reverse drive bites (chip %d, drive %d)" % [chip, hp0 - chip - b.part_hp[1]], chip == b.CHIP and hp0 - chip - b.part_hp[1] == 8)
	# 앞에 나온 편대는 플레이어가 멀리 옮겨도 따라와 다시 머리 위에 선다. 편대원은 편대장을 번갈아 가릴 뿐 늘 막지는 않는다
	var pp2 := pp + Vector2(-700, -500)
	b.view_c = pp2
	_carrier_quiet(b, 4.0, pp2)
	var above := 0
	for i in 3:
		above += 1 if b.part_pos(i).y < pp2.y - 100.0 and b.part_pos(i).distance_to(pp2) < 1000.0 else 0
	var blocked := 0
	for k in 600:
		b.next_t = 99.0
		b.step(DT, pp2)
		for w in [1, 2]:
			if b.seg_closest(b.part_pos(w), pp2, b.part_pos(0)).distance_to(b.part_pos(w)) < b.WING_R + 20.0:
				blocked += 1
				break
	_check("carrier: the front squad follows the player and keeps above (%d of 3); its wingmen cover the leader only part of the time (%.0f%%)" % [above, blocked / 6.0], above == 3 and blocked > 60 and blocked < 390)
	# 차례: 앞에 나온 편대 ↔ 모함. 편대마다 패턴 셋, 같은 패턴이 연달아 오지 않는다. 겹침 규칙과 빈 시간
	seed(5)
	var turns := {}
	var modes := {}
	var overlaps := {}
	var idle := 0.0
	var empty := 0.0
	var repeat := ""
	var bad_overlap := ""
	var harassed := [0, 0, 0]
	for s in 3:
		_carrier_front(b, s, pp)
		b.next_t = 0.1
		var prev = null
		var clash := 0
		var last := ""
		for k in int(80.0 / DT):
			b.step(DT, pp)
			var kd: String = b.attack_kind()
			if kd == "" and b.lingering.is_empty():
				idle += DT
				if b.shots_near(pp, 2000.0) == 0:
					empty += DT
			for la in b.lingering:
				turns[la.kind] = true
				if kd != "":
					overlaps[kd + "+" + str(la.kind)] = true
			if kd == "squad_rush" and (not b.lingering.is_empty() or b.unparry_points(pp).size() > 0):
				bad_overlap = "rush with " + str(b.lingering)
			if s == 2 and (kd == "cannon" or b.is_lingering("cannon")):
				bad_overlap = "cannon with the veil squad"
			if b.harass_i >= 0:
				harassed[s] += 1
				if b.squad_state[b.squad_of(b.harass_i)] != b.REAR:
					bad_overlap = "support fire from the front squad"
				clash += 1 if kd == "squad_rush" or b.melee_warning() else 0
				if clash > 1:                                     # 돌격이 시작된 그 프레임 다음에는 거둔다
					bad_overlap = "support fire during melee"
			else:
				clash = 0
			if b.atk != null and b.atk != prev:
				turns[kd] = true
				if kd.begins_with("squad_"):
					if b.atk.mode == last or b.atk.squad != s:
						repeat = last
					last = b.atk.mode
					modes[last] = true
			prev = b.atk
	_check("carrier: the front squad and the ship take turns, never the same squad pattern twice in a row (%s) %s" % [str(turns.keys()), repeat],
		turns.has("squad_gun") and turns.has("squad_rush") and turns.has("squad_veil") and turns.has("big_shell") and turns.has("cannon") and repeat == "")
	_check("carrier: each squad has three patterns incl. a leader pattern (%s)" % str(modes.keys()), modes.size() == 9)
	_check("carrier: little dead time between patterns (%.0f%% no pattern running, %.0f%% with an empty screen)" % [100.0 * idle / 240.0, 100.0 * empty / 240.0], idle / 240.0 < 0.15 and empty / 240.0 < 0.03)
	_check("carrier: ship patterns overlap only with compatible squads, never with melee (%s) %s" % [str(overlaps.keys()), bad_overlap],
		not overlaps.is_empty() and bad_overlap == "" and not overlaps.has("squad_rush+big_shell") and not overlaps.has("squad_rush+cannon") and not overlaps.has("squad_veil+cannon"))
	_check("carrier: the squads behind give supporting fire for every squad in front (%s frames)" % str(harassed), harassed[0] > 0 and harassed[1] > 0 and harassed[2] > 0)
	# 지원 사격은 화면 좌우 끝에서, 플레이어와 떨어져서만 쏜다 (뒤에서 갑자기 나타나는 탄 금지)
	var posts := 0
	var near_post := INF
	var in_post := INF
	var out_post := 0.0
	for s in 3:
		_carrier_front(b, s, pp)
		var shot_was := false
		for k in int(30.0 / DT):
			var q := Vector2(500.0 * sin(k * DT * 0.8), -1450.0 + 250.0 * cos(k * DT * 0.6))
			b.view_c = Vector2(clampf(q.x, -67.0, 67.0), q.y - 100.0)
			b.step(DT, q)
			var now: bool = b.harass_i >= 0 and b.harass_shot
			if now and not shot_was:
				posts += 1
				near_post = minf(near_post, b.dpos[b.harass_i].distance_to(q))
				in_post = minf(in_post, absf(b.dpos[b.harass_i].x - b.view_c.x))
				out_post = maxf(out_post, absf(b.dpos[b.harass_i].x - b.view_c.x))
			shot_was = now
	_check("carrier: supporting fire comes only from the screen's side edges, well away from the player (%d shots, player >= %.0f, sideways %.0f~%.0f)" % [posts, near_post, in_post, out_post],
		posts >= 6 and near_post >= 700.0 and in_post >= 1050.0 and out_post <= 1333.0)
	# 모함 패턴은 번갈아. 탄막 편대가 앞에 없으면 대형 포탄이 한 번 더 이어질 수 있고, 결계 편대 앞에서는 포탄만
	_carrier_front(b, 0, pp)
	b.last_ship = ""
	var ships := []
	for k in 6:
		ships.append(b._next_ship(pp))
		b._use_ship(ships[k])
	_check("carrier: the ship alternates shell and cannon (%s)" % str(ships), ships == ["big_shell", "cannon", "big_shell", "cannon", "big_shell", "cannon"])
	_carrier_front(b, 1, pp)
	var shells := 0
	var bad_run := 0
	ships.clear()
	for k in 200:
		ships.append(b._next_ship(pp))
		b._use_ship(ships[k])
		shells += 1 if ships[k] == "big_shell" else 0
		if k >= 1 and ships[k] == "cannon" and ships[k - 1] == "cannon" or k >= 2 and ships[k] == "big_shell" and ships[k - 1] == "big_shell" and ships[k - 2] == "big_shell":
			bad_run += 1
	_check("carrier: without the gun squad shells come more often, never three in a row (%d of 200)" % shells, shells > 105 and bad_run == 0)
	_carrier_duel_test(b, pp)
	_carrier_final_test(b, pp)
	# 탄막 편대는 플레이어를 노린다: 부채의 가운데 탄이 플레이어 쪽으로
	_carrier_front(b, 0, pp)
	b.start_attack(b.SquadGun.new(0, "fan"))
	var guard := 0
	while b.shots.size() == 0 and guard < 400:
		b.step(DT, pp)
		guard += 1
	var aimed := 0
	for k in b.shots.size():
		if b.shots.kind[k] == b.shots.Kind.BOLT and b.shots.vel[k].normalized().dot((pp - b.shots.pos[k]).normalized()) > 0.97:
			aimed += 1
	_check("carrier gun squad: the fan's gold shots fly straight at the player (%d aimed)" % aimed, aimed >= 2)
	_carrier_front(b, 0, pp)
	b.start_attack(b.SquadGun.new(0, "snipe"))
	var fired_at := -1
	var snipe_shots := 0
	for k in int(5.5 / DT):
		b.next_t = 99.0
		b.step(DT, pp)
		if b.shots.grp.has(b.shots.SNIPE):
			if fired_at < 0:
				fired_at = k
			snipe_shots = maxi(snipe_shots, b.shots.grp.count(b.shots.SNIPE))
	_check("carrier gun leader: 2-shot sniper volley from leader, no homing missiles (first %d, done %s)" % [fired_at, not b.is_lingering("snipe") and b.attack_kind() != "squad_gun"],
		fired_at > 0 and snipe_shots >= 1 and not b.is_lingering("snipe") and b.attack_kind() != "squad_gun")
	_carrier_front(b, 0, pp)
	b.start_attack(b.SquadGun.new(0, "snipe"))
	for k in int(0.9 / DT):
		b.step(DT, pp)
	_check("carrier gun leader: the sniper telegraph is running (%s)" % str(b.is_lingering("snipe")), b.is_lingering("snipe") and b.shots.size() == 0)
	_check("carrier jam: a wingman hit does not end the leader's snipe", b.jam_snipe({"kind": "part", "idx": 1}) == Vector2.INF and b.is_lingering("snipe"))
	var lp: Vector2 = b.part_pos(0)
	var w1: Vector2 = b.part_pos(1)
	var w2: Vector2 = b.part_pos(2)
	var fwd: Vector2 = (pp - lp).normalized()
	_check("carrier leader pattern: the leader steps forward and its wingmen flank it (%.0f / %.0f from the leader, behind %s)" % [lp.distance_to(w1), lp.distance_to(w2), (w1 - lp).dot(fwd) < 0.0 and (w2 - lp).dot(fwd) < 0.0],
		lp.distance_to(w1) < 320.0 and lp.distance_to(w2) < 320.0 and (w1 - lp).dot(fwd) < 30.0 and (w2 - lp).dot(fwd) < 30.0 and (w1 - lp).dot(fwd.orthogonal()) * (w2 - lp).dot(fwd.orthogonal()) < 0.0)
	b.damage_part(b.leader_of(0), 999)
	for k in 3:
		b.step(DT, pp)
	_check("carrier gun leader: losing the leader cancels its sniper shot", not b.is_lingering("snipe") and b.atk == null)
	# 자리는 허공에 잡는다: 플레이어가 조금 움직여도 겨누는 편대장은 따라오지 않는다
	_carrier_front(b, 0, pp)
	b.start_attack(b.SquadGun.new(0, "stream"))
	for k in int(0.9 / DT):
		b.step(DT, pp)
	var stood: Vector2 = b.part_pos(0)
	for k in int(0.5 / DT):
		b.step(DT, pp + Vector2(minf(k * DT * 500.0, 200.0), 0))
	_check("carrier: an attacking drone holds its own place in the sky instead of tracking the player (moved %.0f of 200)" % (b.part_pos(0).x - stood.x), absf(b.part_pos(0).x - stood.x) < 100.0)
	_carrier_front(b, 2, pp)
	var pv = b.SquadVeil.new(2, "pulse")
	b.start_attack(pv)
	for k in int(2.6 / DT):
		b.step(DT, pp + Vector2(sin(k * 0.05) * 400.0, 0))      # 플레이어가 움직여도
	_check("carrier veil leader: both ring pulses come from the same spot (%d pulses)" % pv.pulses.size(), pv.pulses.size() == 2 and Vector2(pv.pulses[0]["o"]).distance_to(pv.pulses[1]["o"]) < 1.0)
	# 돌격 편대: 일렬 동시 돌격(v0.246) — 대장기 자동 조준, 대장기 요격 시 편대 전체가 함께 튕겨 나가고 편대원 2기에도 소량 충격 피해
	_carrier_front(b, 1, pp)
	var rs = b.SquadRush.new(1, "line")
	b.start_attack(rs)
	guard = 0
	var warn_seen := false
	while guard < 400:
		b.step(DT, pp)
		guard += 1
		if rs.runs.size() == 3 and rs.runs[0]["phase"] == "warn":
			warn_seen = b.melee_warning()
			break
	var line_targets: Array[Dictionary] = []
	rs.assist_targets(pp, line_targets)
	var hb: Dictionary = b.clash_box(pp)
	var first: int = int(hb.get("part", -1))
	var lead_id: int = b.leader_of(1)
	var hp1: int = b.part_hp[first] if first >= 0 else 0
	var wing_hp_before: int = b.part_hp[lead_id + 1]
	main._clash(hb, pp)
	var knocked_all := 0
	for r in rs.runs:
		knocked_all += 1 if r["phase"] == "knocked" else 0
	_check("carrier rush line: auto-aims leader; intercepting breaks whole formation and splashes wings (lead %d/%d hp %d->%d, wing %d->%d, knocked %d)" % [first, lead_id, hp1, b.part_hp[first] if first >= 0 else -1, wing_hp_before, b.part_hp[lead_id + 1], knocked_all],
		warn_seen and first == lead_id and line_targets.size() == 1 and b.part_hp[first] < hp1 and b.part_hp[lead_id + 1] < wing_hp_before and knocked_all == 3)
	# 결계 편대 v0.246: cross(3박자 저격 보라 광선) & swarm(보라 유도탄 산개) & 편대 교대 중 콤보 정지
	_carrier_front(b, 2, pp)
	var vc = b.SquadVeil.new(2, "cross")
	b.start_attack(vc)
	var saw_beats := false
	var saw_beam := false
	for k in int(3.0 / DT):
		b.step(DT, pp)
		if not vc.lances.is_empty() and vc.lances[0]["phase"] == "beats":
			saw_beats = true
		if vc.beam_hit(pp, 12.0) != Vector2.ZERO:
			saw_beam = true
			break
	_check("carrier veil cross: 3-beat purple snipe laser locks and fires through player (beats %s, beam %s)" % [saw_beats, saw_beam], saw_beats and saw_beam)
	_carrier_front(b, 2, pp)
	var vs = b.SquadVeil.new(2, "swarm")
	b.start_attack(vs)
	var purples := 0
	for k in int(2.5 / DT):
		b.step(DT, pp)
		for idx in b.shots.size():
			if b.shots.kind[idx] == b.shots.Kind.PURPLE:
				purples += 1
		if purples > 0:
			break
	_check("carrier veil swarm: fires homing purple bullets (%d)" % purples, purples >= 4)
	b.enter_t = 0.0
	main.combo = 5
	main.combo_t = 2.0
	main._step_combo(0.5)
	_check("carrier combo pause: combo timer freezes during squad transition (%.2f)" % main.combo_t, b.combo_paused() and is_equal_approx(main.combo_t, 2.0))
	_carrier_front(b, 1, pp)
	var rc = b.SquadRush.new(1, "chain")
	b.start_attack(rc)
	var overlap := false
	for k in int(4.0 / DT):
		b.step(DT, pp)
		var striking := 0
		var ready := 0
		for r in rc.runs:
			striking += 1 if r["phase"] == "strike" else 0
			ready += 1 if r["phase"] == "warn" else 0
		overlap = overlap or (striking >= 1 and ready >= 1)
	_check("carrier rush chain: the next drone already waits, stopped and warned, while the previous one rams", overlap)
	# 결계 편대: 밖에서 그물을 엮고(무해) 플레이어를 따라가며 조인다. 선만 맞고, 퍼펙트 회피한 선은 사라진다
	_carrier_front(b, 2, pp)
	var vl = b.SquadVeil.new(2, "net")
	b.start_attack(vl)
	b.step(DT, pp)
	var harmless: bool = b.beam_hit((vl._edges()[0][0] + vl._edges()[0][1]) * 0.5, 12.0) == Vector2.ZERO
	guard = 0
	while vl.phase != "fire" and guard < 400:
		b.step(DT, pp)
		guard += 1
	var c0: Vector2 = vl.c
	for k in int(0.6 / DT):
		b.step(DT, pp + Vector2(300, 0))
	var es: Array = vl._edges()
	var on_edge: Vector2 = (es[0][0] + es[0][1]) * 0.5
	_check("carrier veil net: woven outside first (harmless), then tightens while following the player (centre moved %.0f)" % vl.c.distance_to(c0), harmless and vl.c.distance_to(c0) > 100.0)
	_check("carrier veil net: only the thin line hurts", es.size() == 3 and b.beam_hit(on_edge, 12.0) != Vector2.ZERO and b.beam_hit(vl.c, 12.0) == Vector2.ZERO)
	b.mark_beam_dodged(on_edge, 12.0)
	_check("carrier veil net: a perfect-evaded line vanishes", vl.beam_hit(on_edge, 12.0) == Vector2.ZERO and vl.dodged_edges.size() == 1)
	# 주포: 플레이어를 따라오다 멈추고 아주 굵은 광선 한 줄기
	_carrier_front(b, 0, pp)
	var cn = b.CarrierCannon.new()
	b.start_attack(cn)
	guard = 0
	while cn.phase != "fire" and guard < 400:
		b.step(DT, pp)
		guard += 1
	var side: Vector2 = pp + cn.dir.orthogonal() * (cn.HALF - 20.0)
	_check("carrier main cannon: tracks the player then fires one very thick beam (hits %.0f px off-centre)" % (cn.HALF - 20.0), b.beam_hit(pp, 12.0) != Vector2.ZERO and b.beam_hit(side, 12.0) != Vector2.ZERO and cn.HALF >= 100.0)
	# 부서진 드론은 모함으로 날아가 꽂힌다
	_carrier_front(b, 0, pp)
	b.damage_part(2, 999)
	var flying: int = b.flung.size()
	for k in int(1.5 / DT):
		b.step(DT, pp)
	_check("carrier: a destroyed drone flies back into the carrier and burns there (flying %d, burns %d)" % [flying, b.burns.size()], flying == 1 and b.flung.is_empty() and b.burns.size() == 1)
	# 결승의 편대장 셋까지 다 잡으면 코어가 내려오고, 리버스 드라이브 한 방만 들어간다
	_carrier_clear(b, pp)
	_check("carrier: the last three leaders down opens the core (phase %d)" % b.phase, b.phase == 2 and b.parts_left() == 0)
	for k in int((b.open_time + 1.5) / DT):
		b.step(DT, pp)
	var ch: Dictionary = b.strike_hit(b.CORE_POS, 20.0)
	_check("carrier: last stand — the core sprays a gold barrage and is bare (phase %d, attack %s, broken %s)" % [b.phase, b.attack_kind(), b.core.broken],
		b.phase == 3 and b.attack_kind() == "open" and b.core.broken and ch.get("kind", "") == "core")
	_check("carrier: dash and charge bounce off the last core, a reverse drive does not", b.blocks_strike(ch, "dash", false, false) and b.blocks_strike(ch, "charge", false, true) and not b.blocks_strike(ch, "power", false, false))
	_check("carrier: one reverse drive kills the last core", b.damage(ch, 8))
	# 호위기 코어: 전투 참여 중 상시 지원, PERFECT 패리 → 강화 사격(주탄급)
	main.start_stage(4)
	b = main.boss
	b.next_t = 99.0
	_carrier_front(b, 0, pp)
	p = main.player
	p.reset(pp, false)
	p.stats.wingman = true
	main.tele.counts.erase("wingman_boost_shot")
	main._parry_feedback(pp, true, {"pos": pp})
	for k in int(1.0 / DT):
		main.hitstop = 0.0
		main._physics_process(DT)
	var shots0: int = main.tele.counts.get("wingman_boost_shot", 0)
	_check("wingman core: a PERFECT parry empowers the wingman to fire boosted shots (%.1fs left, %d shots in 1s)" % [main.wingman_t, shots0], main.wingman_t > 2.0 and shots0 >= 2)
	p.stats.wingman = false
	main.wingman_t = 0.0
	main.wingman_engage_t = 0.0
	main.debug.god = false
	main.start_stage(0)


## 모함: 편대의 두 갈래 결판. 편대장 먼저 = 튕겨 나가 편대원을 다 터뜨리고 모함에 처박힌다(지원 없음). 편대원 먼저 = 편대장이 달아나 지원한다
func _carrier_duel_test(b, pp: Vector2) -> void:
	_carrier_front(b, 0, pp)
	b.next_t = 0.0
	b.start_attack(b.SquadGun.new(0, "stream"))
	for k in 30:
		b.step(DT, pp)
	var g0: float = b.gauge_values().x
	var tempo0: float = b.pattern_scale()
	var bolt0: float = b.bolt_mult()
	_carrier_resolve(b, true, pp)
	var again: bool = b.damage_part(1, 999) or b.damage_part(0, 999)      # 튕겨 나가는 동안에는 더 맞지 않는다
	var cleared: bool = b.attack_kind() != "squad_gun" and b.front == -1
	var g_up := false
	var g: float = g0
	for k in int(2.0 / DT):
		b.next_t = 99.0
		b.step(DT, pp)
		g_up = g_up or b.gauge_values().x > g
		g = b.gauge_values().x
	_check("carrier duel: breaking the leader first throws it into its wingmen; the squad is gone and the leader lies burning in the ship (%s, hp %d)" % [str(b.part_hp.slice(0, 3)), b.part_hp[0]],
		not again and cleared and b.squad_state[0] == b.CRASHED and b.part_hp[0] == b.FINAL_HURT and b.part_hp[1] <= 0 and b.part_hp[2] <= 0 and b.wreck[0].is_finite())
	_check("carrier duel: a crashed leader gives no supporting fire and cannot be hit", not b.support_ids().has(0) and not b.part_targetable(0) and not b.damage_part(0, 999))
	_check("carrier duel: a settled squad makes the rest fiercer (tempo %.2f -> %.2f, bullets %.2f -> %.2f)" % [tempo0, b.pattern_scale(), bolt0, b.bolt_mult()], b.pattern_scale() > tempo0 + 0.1 and b.bolt_mult() > bolt0 + 0.05)
	_check("carrier duel: the ship lists and sinks a step (%.1f deg, %.0f)" % [rad_to_deg(b.tilt), b.ship_drop], absf(b.tilt) > 0.01 and b.ship_drop > 5.0)
	_carrier_resolve(b, false, pp)
	var s2: int = b.squad_order[1]
	var l2: int = b.leader_of(s2)
	again = b.damage_part(l2, 999)
	_check("carrier duel: with both wingmen down first the leader escapes unhurt and joins the supporting fire (hp %d)" % b.part_hp[l2],
		not again and b.squad_state[s2] == b.FLED and b.part_hp[l2] == b.FINAL_FLED and not b.part_targetable(l2) and b.support_ids().has(l2))
	for k in int(2.0 / DT):
		b.next_t = 99.0
		b.step(DT, pp)
		g_up = g_up or b.gauge_values().x > g
		g = b.gauge_values().x
	_check("carrier duel: the boss gauge never climbs back and the core stays shut", not g_up and b.phase == 1)
	var hows := []
	for e in b.squad_log:
		hows.append(e["how"])
	_check("carrier duel: each squad is settled once and logged (%s)" % str(hows), hows == ["crash", "flee"] and b.squads_lost() == 2 and b.front == b.squad_order[2])
	# 편대원 하나만 남았을 때 둘이 같은 순간에 부서져도 결판은 한 번
	for lead_first in [true, false]:
		_carrier_front(b, 1, pp)
		b.damage_part(4, 999)
		b.damage_part(3 if lead_first else 5, 999)
		b.damage_part(5 if lead_first else 3, 999)
		_carrier_quiet(b, 1.5, pp)
		_check("carrier duel: leader and last wingman broken in the same frame settle the squad once (%s)" % str(b.squad_log),
			b.squad_log.size() == 1 and b.squad_log[0]["how"] == ("crash" if lead_first else "flee") and b.part_hp[3] == (b.FINAL_HURT if lead_first else b.FINAL_FLED) and b.part_hp[5] <= 0)
	b.reset()
	_check("carrier duel: a restart puts every squad back", b.squad_state == [b.REAR, b.REAR, b.REAR] and b.act == 1 and b.squad_log.is_empty() and b.crash.is_empty() and b.tilt == 0.0 and b.ship_drop == 0.0 and b.hp_left() == b.ARMOR_HP)


## 모함: 결승은 어떻게 왔든 편대장 셋이다. 체력만 다르고, 플레이어를 둘러싸되 아래쪽 체력바 자리는 비운다
func _carrier_final_test(b, pp: Vector2) -> void:
	var ok := true
	var hps := []
	for bits in 8:
		var leads := [bits & 1 == 1, bits & 2 == 2, bits & 4 == 4]
		_carrier_final(b, leads, pp)
		var want := 0
		for lead in leads:
			want += b.FINAL_HURT if lead else b.FINAL_FLED
		var n := 0
		for i in 9:
			n += 1 if b.part_targetable(i) and b.is_leader(i) else 0
		ok = ok and b.act == 2 and b.phase == 1 and n == 3 and b.parts_left() == 3 and b.hp_left() == want
		hps.append(b.hp_left())
	_check("carrier final: whichever way the squads fell, three leaders come back, crashed ones hurt (total hp %s)" % str(hps), ok)
	_carrier_quiet(b, 2.0, pp)
	var angs := []
	for s in 3:
		angs.append((b.part_pos(b.leader_of(s)) - pp).angle())
	angs.sort()
	var widest: float = maxf(maxf(angs[1] - angs[0], angs[2] - angs[1]), TAU - angs[2] + angs[0])
	_check("carrier final: the leaders surround the player (widest opening %.0f deg)" % rad_to_deg(widest), widest < deg_to_rad(200.0))
	seed(9)
	b.next_t = 0.1
	var seen := []
	var prev = null
	var ship := false
	var low := 0.0
	for k in int(40.0 / DT):
		b.step(DT, pp)
		ship = ship or b._ship_firing()
		if b.atk != prev and b.atk != null:
			seen.append(b.atk.mode)
		prev = b.atk
		if b.attack_kind() == "squad_rush" and not b.atk.runs.is_empty() and ["aim", "wait", "warn"].has(b.atk.runs[0]["phase"]):
			low = maxf(low, b.part_pos(3).y - pp.y)
	var order_ok: bool = seen.size() >= 6
	for k in range(3, seen.size()):
		order_ok = order_ok and seen[k] == seen[k - 3] and seen[k] != seen[k - 1]
	_check("carrier final: snipe, lance and ring pulse follow one another, the ship holds fire (%s)" % str(seen.slice(0, 6)), order_ok and not ship)
	_check("carrier final: a leader steps back above the bottom HP bar to charge (dir %s, lowest %.0f under the player)" % [str(b.upper_dir(Vector2.DOWN)), low], b.upper_dir(Vector2.DOWN).y <= 0.51 and low < 640.0)
	b.damage_part(0, 999)
	b.damage_part(3, 999)
	var shut: bool = b.phase == 1
	b.damage_part(6, 999)
	_check("carrier final: the core opens only after the third leader falls, and the finale is logged once (%d entries)" % b.squad_log.size(), shut and b.phase == 2 and b.squad_log.size() == 4 and b.squad_log[3]["squad"] == "final")


## 모함: 남은 드론 조합마다 (1막 = 앞 편대가 온전하거나 편대원 하나를 잃음, 결승 = 편대장 하나~셋) 패턴이 멈추지 않고,
## 편대원이 필요한 패턴(그물)은 편대원이 모자랄 때 나오지 않으며, 겹침 규칙(돌격+다른 패턴, 보라 둘)을 지킨다
func _carrier_combo_test() -> void:
	main.start_stage(4)
	var b = main.boss
	main.debug.god = true
	# 이름 -> [1막의 앞 편대 (결승은 -1), 부술 기체]
	var combos := {
		"gun squad": [0, []], "rush squad": [1, []], "veil squad": [2, []],
		"gun, one wing lost": [0, [1]], "rush, one wing lost": [1, [4]], "veil, one wing lost": [2, [8]],
		"final": [-1, []], "final gun+rush": [-1, [6]], "final gun+veil": [-1, [3]], "final rush+veil": [-1, [0]],
		"final gun": [-1, [3, 6]], "final rush": [-1, [0, 6]], "final veil": [-1, [0, 3]],
	}
	seed(11)
	for name in combos:
		var fr: int = combos[name][0]
		if fr >= 0:
			_carrier_front(b, fr, Vector2(150, -1450))
		else:
			_carrier_final(b, [true, false, true], Vector2(150, -1450))
		for i in combos[name][1]:
			b.damage_part(i, 999)
		b.next_t = 0.1
		var need: int = 4 if fr >= 0 else 3 - combos[name][1].size()     # 1막: 편대 패턴 둘 이상 + 모함 패턴, 결승: 남은 편대장마다 하나
		if fr == 2:
			need = 3                                                  # 결계 편대 앞에서는 주포가 나오지 않는다
		var gap := 0.0
		var max_gap := 0.0
		var seen := {}
		var bad := ""
		var prev = null
		for k in int(40.0 / DT):
			var tt := k * DT
			var pp := Vector2(150 + 500.0 * sin(tt * 0.7), -1450 + 300.0 * cos(tt * 0.5))
			b.step(DT, pp)
			var kinds := {}
			for a in b.active_attacks():
				kinds[a.kind] = int(kinds.get(a.kind, 0)) + 1
				if not a.kind.begins_with("squad_") and a.kind != "snipe":
					seen[a.kind] = true
			if kinds.is_empty():
				gap += DT
				max_gap = maxf(max_gap, gap)
			else:
				gap = 0.0
			if kinds.has("squad_rush") and kinds.size() > 1:
				bad = "rush overlaps " + str(kinds.keys())
			if int(kinds.get("cannon", 0)) > 1 or (kinds.has("cannon") and kinds.has("squad_veil")):
				bad = "two purple " + str(kinds)
			if b.atk != null and b.atk != prev:
				var m = b.atk.get("mode")
				var label: String = b.atk.kind + ("" if m == null else ":" + str(m))
				seen[label] = true
				if b.atk.kind.begins_with("squad_"):
					var s: int = b.atk.squad
					var n: int = b.squad_alive(s).size()
					var lead: bool = b.part_alive(b.leader_of(s))
					if not b.squad_modes(s).has(m) or (m == "net" and n < 2) or not lead or (n == 1 and m != b.SQUAD_MODES[b.SQUAD_KIND[s]][-1]):
						bad = "mode %s with %d alive (leader %s)" % [m, n, lead]
			prev = b.atk
		_check("carrier combo [%s]: keeps attacking with variety (%s, longest quiet %.1fs) %s" % [name, ",".join(seen.keys()), max_gap, bad],
			bad == "" and max_gap < 3.5 and seen.size() >= need)
	# 주포는 포가에서 겨눈다: 플레이어가 포구 가까이 있어도 포신 각도가 프레임마다 오가지 않는다 (X 자로 갈라져 보이던 버그)
	_carrier_front(b, 0, Vector2(150, -1450))
	b.start_attack(b.CarrierCannon.new())
	var near: Vector2 = b.cannon_world() + Vector2(0, 260)
	var jump := 0.0
	var prev_a: float = b.cannon_aim
	for k in int(1.5 / DT):
		b.step(DT, near + Vector2(sin(k * 0.05) * 120.0, 0))
		if k > 3:
			jump = maxf(jump, absf(angle_difference(prev_a, b.cannon_aim)))
		prev_a = b.cannon_aim
	_check("carrier: the main cannon turns smoothly even with the player at its muzzle (largest step %.3f rad)" % jump, jump < 0.08)
	# 연속 돌진: 뒤 기체들도 겨누기를 마친 뒤 멈춰(warn, 요격 가능) 잠깐 기다렸다 들이받는다
	_carrier_front(b, 1, Vector2(150, -1450))
	var rs = b.SquadRush.new(1, "chain")
	b.start_attack(rs)
	var pp0 := Vector2(150, -1450)
	var warn_t := [0.0, 0.0, 0.0]
	for k in int(4.0 / DT):
		b.step(DT, pp0)
		if b.atk != rs:
			break
		for j in rs.runs.size():
			if rs.runs[j]["phase"] == "warn":
				warn_t[j] += DT
	_check("carrier: chain rush — every drone stops ready before striking (warn %s)" % str(warn_t), rs.runs.size() == 3 and warn_t[1] > 0.3 and warn_t[2] > 0.3)
	# 근접 규칙 (v0.124): 겨누는 준비 동작 중엔 경고도 요격도 없고, 멈춘 뒤 경고가 뜨면 그 기체를 요격할 수 있다. 요격된 기체만 튕겨 나간다
	_carrier_front(b, 1, pp0)
	var rs2 = b.SquadRush.new(1, "line")
	b.start_attack(rs2)
	for k in 6:
		b.step(DT, pp0)
	var aim_ok: bool = not rs2.runs.is_empty() and rs2.runs[0]["phase"] == "aim" and not b.melee_warning() and b.clash_box(b.part_pos(int(rs2.runs[0]["i"]))).is_empty()
	for k in int(1.0 / DT):
		b.step(DT, pp0)
		if rs2.runs[0]["phase"] == "warn":
			break
	aim_ok = aim_ok and rs2.runs[0]["phase"] == "warn" and b.melee_warning()
	var dp: Vector2 = b.part_pos(int(rs2.runs[0]["i"]))
	var hbx: Dictionary = b.clash_box(dp)
	if not hbx.is_empty():
		hbx["dir"] = Vector2.UP
		b.on_parried(hbx)
	var knocked := 0
	for r in rs2.runs:
		if r["phase"] == "knocked":
			knocked += 1
	_check("carrier rush: no warning or intercept while aiming; once stopped and warned it can be intercepted (%s, clash %s, knocked %d)" % [aim_ok, not hbx.is_empty(), knocked],
		aim_ok and not hbx.is_empty() and knocked == 3)
	# 출격 전(발판 위)에는 격납고의 드론을 노리거나 칠 수 없다
	b.reset()
	b.hold_attacks = true
	for k in 10:
		b.step(DT, pp0)
	var parts_targeted := 0
	for tg in b.assist_targets(pp0):
		if tg.get("intercept", false) == false and tg["pos"] != b.core.center:
			parts_targeted += 1
	_check("carrier: hidden drones in the hangars are not targets before takeoff (%d targeted, hit %s)" % [parts_targeted, str(b.strike_hit(b.part_pos(0), 40.0))],
		parts_targeted == 0 and b.strike_hit(b.part_pos(0), 40.0).is_empty())
	b.hold_attacks = false
	b.reset()


## v0.125: 코어가 드러나는 연출 동안 코어는 무적 / 퍼펙트 회피로 빨아들인 보라 줄기의 모양이 흡수 연출로 넘어간다 / 격자가 빨라졌다
func _v0125_test() -> void:
	main.start_stage(4)
	var b = main.boss
	_carrier_clear(b, Vector2(0, -1500))
	var opening: bool = b.phase == 2
	var died: bool = b.damage({"kind": "core"}, 999)
	_check("core is invulnerable while it is being revealed (phase %d, broke %s, reflect %s)" % [b.phase, died, b.takes_reflect({"kind": "core"})],
		opening and not died and not b.dead and not b.takes_reflect({"kind": "core"}))
	for k in int((b.open_time + 0.2) / DT):
		b.step(DT, Vector2(0, -1500))
	_check("after the reveal one direct hit breaks the bare core", b.phase == 3 and b.damage({"kind": "core"}, 12))
	main.start_stage(3)
	b = main.boss
	b.hold_attacks = false
	b.next_t = 99.0
	var lt = b.Lattice.new()
	b.start_attack(lt)
	for k in int((lt.WARN + 0.1) / DT):
		b.step(DT, Vector2(0, -1500))
	var x: float = 0.0
	for ln in lt.lines:
		if ln["vert"] and int(ln["round"]) == 0:
			x = ln["at"]
			break
	var pts: PackedVector2Array = b.mark_beam_dodged(Vector2(x, -1500), 30.0)
	var on_line := true
	for q in pts:
		on_line = on_line and absf(q.x - x) < 70.0
	_check("absorbing a lattice line hands its shape to the absorb effect (%d points, all on that line %s)" % [pts.size(), on_line], pts.size() >= 8 and on_line)
	_check("lattice runs its four rounds in about four seconds (%.2f s)" % lt._end_t(), lt._end_t() <= 4.2)


## 마지막 보스 (6스테이지, 용암 흡열 발전소): 천장이 내려온다 → 달아오른 방열판을 치면 밀려 올라간다 / 네 장이 부서지면 노심이 열린다
## 양분 광선은 완전 동조 불가 / 드릴은 닿으면 아프고 돌진도 튕겨낸다 / 흡입 굴착은 드릴 아래에 묶어 두고 찌른다
func _reactor_test() -> void:
	main.start_stage(5)
	var b = main.boss
	var p = main.player
	main.debug.god = true
	b.next_t = 99.0
	var far := Vector2(700, -500)
	_check("stage 6 is the plant with four radiators", main.Stages.LIST[5]["id"] == "reactor" and b.part_count() == 4)
	# 하강: 놔두면 내려와 용암에 꽂히고, 제 힘으로 다시 올라간다
	var y0: float = b.body_y
	var jolts := 0
	var still := 0
	for k in int(6.0 / DT):
		var was: float = b.body_y
		b.events.clear()
		b.next_t = 99.0
		b.step(DT, far)
		still += 1 if b.body_y == was else 0
		jolts += b.events.filter(func(e: Dictionary) -> bool: return e["type"] == b.Ev.JOLT).size()
	_check("the ceiling drops in jolts and rests between them (%d jolts, %.0f px, still %.0f%%)" % [jolts, b.body_y - y0, still * 100.0 * DT / 6.0],
		jolts == 3 and b.body_y - y0 > 280.0 and still * DT / 6.0 > 0.7)
	b.body_y = b.LOW - 5.0
	var stabbed := false
	var lava := 0
	for k in int((b.STAB_TIME + 3.0) / DT):
		b.next_t = 99.0
		b.step(DT, far)
		stabbed = stabbed or b.stab_t >= 0.0
		lava = maxi(lava, b.shots.size())
	_check("at the bottom the drill stabs the lava, throws %d globs, and the body backs off (y %.0f)" % [lava, b.body_y],
		stabbed and lava > 0 and b.stab_t < 0.0 and b.body_y < b.LOW - 300.0)
	# 천장 = 몸
	p.reset(Vector2(700, b.wall_y_min() + 100.0), false)
	p.on_platform = false
	p.vel = Vector2(0, -1500)
	b.next_t = 99.0
	_step(int(0.4 / DT))
	_check("the hull is a moving ceiling (y %.0f, limit %.0f)" % [p.position.y, b.wall_y_min()], p.position.y >= b.wall_y_min() + p.RADIUS - 1.0)
	# 방열판: 식은 것은 밀지 않고, 달아오른 것은 밀어 올린다. 부서지면 크게
	main.start_stage(5)
	b = main.boss
	b.next_t = 99.0
	b.body_y = -900.0
	b.damage_part(0, 3)
	_check("a cool radiator takes damage but does not lift the body", b.push_left == 0.0 and b.part_hp[0] == b.RAD_HP - 3)
	b.heat[0] = 1.0
	b.hot[0] = 0
	b.damage_part(0, 8)
	_check("a hot radiator is hurt but the body does not budge until it breaks", b.push_left == 0.0 and b.part_hp[0] == b.RAD_HP - 11)
	b.start_attack(b.Fan.new(b.PORT_L, b.cannon_origin(b.PORT_L), far, false))
	b.damage_part(0, 999)
	var cut: bool = b.atk == null
	for k in int(2.0 / DT):
		b.next_t = 99.0
		b.step(DT, far)
	_check("a broken radiator cuts the attack and throws the body far up (y %.0f)" % b.body_y, cut and b.body_y < -900.0 - 700.0)
	_hull_test(b, p)
	_view_test(b)
	for i in [1, 2, 3]:
		b.damage_part(i, 999)
	for k in int(4.0 / DT):
		b.next_t = 99.0
		b.step(DT, far)
	_reactor_fury_test(b, far)
	var won := false
	for k in 1:
		won = b.damage(b.strike_hit(b.core.center, 12.0), 8)
	_check("the bare core dies to a single hit", won)
	# 두꺼운 보라: 완전 동조 불가 (양분 광선·모함 주포), 가는 보라는 된다
	main.start_stage(5)
	b = main.boss
	b.next_t = 99.0
	b.body_y = -1500.0
	var dv = b.Divide.new()
	b.start_attack(dv)
	for k in int(dv.WARN / DT) - 2:
		b.step(DT, Vector2(-600, -700))
	var quiet: bool = b.beam_hit(Vector2(0, -700), 12.0) == Vector2.ZERO
	for k in int(0.2 / DT):
		b.step(DT, Vector2(-600, -700))
	var on_beam := Vector2(0, -700)
	_check("the divider beam warns first, then hurts, and is too thick to absorb",
		quiet and b.beam_hit(on_beam, 12.0) != Vector2.ZERO and not b.beam_absorbable(on_beam, 28.0))
	_check("nobody slips over the beam through the tower", b.beam_hit(Vector2(0, b.wall_y_min() + 20.0), 12.0) != Vector2.ZERO)
	var y1: float = b.body_y
	var waves: Array = []
	var seen := {}
	for k in int((dv.ON - 0.2) / DT):
		b.step(DT, Vector2(-600, -700))
		var fresh: Array[float] = []
		for i in b.shots.size():
			if b.shots.kind[i] == b.shots.Kind.HOMING and b.shots.age[i] < DT * 1.5 and b.shots.pos[i].y > -60.0:
				fresh.append(b.shots.pos[i].x)
		if fresh.size() > 0 and not seen.has(k - 1):
			seen[k] = true
			fresh.sort()
			waves.append(fresh)
	var even := waves.size() >= 2
	for w in waves:
		even = even and w.size() == 4 and absf((w[1] - w[0]) - (w[2] - w[1])) < 8.0 and absf((w[3] - w[2]) - (w[2] - w[1])) < 8.0
	_check("while the arena is split the lava throws four evenly spaced homing shots, %d times" % waves.size(), even and absf(b.body_y - y1) < 1.0)
	b.heat[1] = 1.0
	b.damage_part(1, 999)
	_check("breaking a radiator cuts the beam", b.beam_hit(on_beam, 12.0) == Vector2.ZERO)
	var cn = load("res://scripts/attacks/carrier_cannon.gd").new()
	var lt = load("res://scripts/attacks/lattice.gd").new()
	_check("carrier main cannon and thin lattice line are both absorbable for Full Sync (%s, %s)" % [cn.absorbable(), lt.absorbable()], cn.absorbable() and lt.absorbable())
	_drill_test(far)
	main.debug.god = false
	main.start_stage(0)


func _drill_test(far: Vector2) -> void:
	main.start_stage(5)
	var b = main.boss
	var p = main.player
	b.next_t = 99.0
	b.body_y = -1300.0
	var on_drill := func() -> bool:
		return b.hitboxes(p.position).any(func(h: Dictionary) -> bool: return h["id"] == "drill")
	_check("the drill is dangerous while it turns", on_drill.call())
	# 실제로 닿으면 다친다
	main.debug.god = false
	p.reset(Vector2(150, b.body_y + 150.0), false)
	p.on_platform = false
	p.shield_t = 0.0
	var hp0: int = main.lives
	for k in int(0.5 / DT):
		p.position = Vector2(20, b.body_y + 150.0) if main.lives == hp0 else p.position
		main.hitstop = 0
		main._physics_process(DT)
	_check("touching the drill costs one life (%d -> %d)" % [hp0, main.lives], main.lives == hp0 - 1)
	main.debug.god = true
	_bore_test(far)
	_residue_test()


## 때릴 수 없는 몸은 돌진을 튕겨낸다. 방열판으로 가는 길은 열려 있다
## 마지막 보스 카메라: 어느 천장 높이에서도 기체와 방열판이 보이고, 몸통이 화면을 다 차지하지 않는다
## 모든 보스의 카메라: 바닥에서 천장까지 훑으며 화면 높이만 본다 (docs/RULES.md "카메라")
func _camera_test() -> void:
	for i in main.Stages.LIST.size():
		main.start_stage(i)
		var b = main.boss
		var id: String = main.Stages.LIST[i]["id"]
		for h in [900.0 / 0.54, 1104.0 / 0.54, 1104.0 / 0.459]:
			var tight := 0          # 플레이어 위아래에 공간이 모자란 자리
			var lost := 0           # 실제로 싸우는 높이(플레이 기록의 5~95%, -2600…-750)에서 보스 중심이 화면 밖인 자리
			var n := 0
			var back := 0           # 플레이어와 거꾸로 움직인 자리
			var jump := 0.0
			var lo := INF
			var hi := -INF
			var last := INF
			var from := -3040 if id != "reactor" else int(b.view_b) + 260      # 천장 보스는 몸통 아래만 날 수 있다
			for y in range(from, -39, 20):
				n += 1
				for lead in [-260.0, 0.0, 260.0]:       # 속도·조준으로 앞서 보기
					var c: float = b.view_y(y + lead, Vector2(0, y), h)
					var top: float = c - h * 0.5
					var bottom: float = c + h * 0.5
					# 전장 끝 너머까지 보여줄 필요는 없다
					if top > maxf(y - h * 0.15, -3240.0) or bottom < minf(y + h * 0.15, 85.0) or top < -3251.0 or bottom > float(b.view_floor()) + 1.0:
						tight += 1
					if lead != 0.0:
						continue
					var f: float = b.view_focus()
					if y <= -750 and y >= -2600 and (f < top + 100.0 or f > bottom - 100.0):
						lost += 1
					if last != INF:
						jump = maxf(jump, absf(c - last))
						if c < last - 0.5:
							back += 1
					last = c
					lo = minf(lo, c)
					hi = maxf(hi, c)
			var tag := "%s camera %d" % [id, int(h)]
			_check("%s: room above and below the ship everywhere (%d)" % [tag, tight], tight == 0)
			if id != "reactor":     # 천장 보스는 따로 (_view_test)
				_check("%s: the boss stays in the picture (%d of %d heights lost)" % [tag, lost, n], lost == 0)
				_check("%s: follows smoothly, never backwards (%.0f per 20, %d)" % [tag, jump, back], jump <= 21.0 and back == 0)
				_check("%s: moves less than the ship (%.0f of 3000)" % [tag, hi - lo], hi - lo < 2000.0)


func _view_test(b) -> void:
	var keep: float = b.view_b
	var hidden := 0
	var no_rad := 0
	var worst := 0.0
	var jump := 0.0
	var low := -INF
	for h in [900.0 / 0.54, 1104.0 / 0.54, 1104.0 / 0.459]:
		for py in [-60.0, -250.0, 0.0]:                     # 0 = 천장 바로 아래
			var last := INF
			for k in range(-1900, -349, 10):
				b.view_b = float(k)
				var y: float = py if py < 0.0 else k + 60.0
				var c: float = b.view_y(y, Vector2(0, y), h)
				var top: float = c - h * 0.5
				low = maxf(low, c + h * 0.5)
				if y < top + 40.0 or y > c + h * 0.5 - 60.0:
					hidden += 1
				if k >= -900:
					worst = maxf(worst, (k - top) / h)
					if top > k + b.RAD_Y * b.D - 140.0:
						no_rad += 1
				if last != INF:
					jump = maxf(jump, absf(c - last))
				last = c
	b.view_b = keep
	_check("the ship never leaves the picture under the ceiling (%d)" % hidden, hidden == 0)
	_check("a low ceiling keeps its radiators in the picture (%d)" % no_rad, no_rad == 0)
	_check("a low ceiling never fills half of the screen (%.2f)" % worst, worst < 0.5)
	_check("the picture moves smoothly with the ceiling (%.0f per 10)" % jump, jump <= 21.0)
	_check("the view stays above the end of the lava (%.0f)" % low, low <= float(b.view_floor()))


## 방열판을 다 부순 뒤: 몸은 멈추고, 멎은 드릴을 쳐 껍질을 깨면 탑이 열려 노심이 한 방에 끝난다
func _reactor_fury_test(b, far: Vector2) -> void:
	_check("four broken radiators seize the drill and bare its shell (phase %d, spin %.1f)" % [b.phase, b.drill_spin],
		b.phase == 3 and b.drill_spin == 0.0 and not b.drill_harmful() and b.open == 0.0 and not b.core_sealed())
	var side := Vector2(75.0, b.body_y + 120.0)
	var hit: Dictionary = b.strike_hit(side, 12.0)
	_check("the seized drill can be struck from the side", hit.get("kind", "") == "core" and hit["n"].x > 0.5)
	_check("the core is not reachable while the drill stands", b.strike_hit(Vector2(0.0, b.body_y + 20.0 * b.D + 400.0), 12.0).is_empty())
	var y0: float = b.body_y
	var kinds := {}
	var most := 0
	b.next_t = 0.0
	seed(7)
	for k in int(55.0 / DT):
		b.step(DT, far)
		for a in b.active_attacks():
			kinds[a.kind] = true
		most = maxi(most, b.active_attacks().size())
	_check("the ceiling never comes down again (%.0f)" % (b.body_y - y0), absf(b.body_y - y0) < 1.0 and y0 <= b.REST + 1.0)
	_check("the last stand uses rows, fans, snipes, lava, divide, purple_snipe and purple_volley: %s" % [kinds.keys()],
		kinds.has("rows") and kinds.has("fan") and kinds.has("snipe") and kinds.has("geyser") and kinds.has("divide") and kinds.has("purple_snipe") and kinds.has("purple_volley") and not kinds.has("bore"))
	# 양분 광선은 드릴 끝에서 나온다: 그동안에도 드릴 옆을 칠 수 있다
	b.lingering.clear()
	b.start_attack(b.Divide.new())
	for k in int((b.Divide.WARN + 0.3) / DT):
		b.step(DT, far)
	_check("the last stand's beam leaves the drill's flank open", b.open == 0.0 and b.beam_hit(side, 12.0) == Vector2.ZERO
		and not b.strike_hit(side, 12.0).is_empty() and b.beam_hit(Vector2(100.0, b.drill_tip() + 80.0), 12.0) != Vector2.ZERO)
	var hits := 0
	while not b.core.broken and hits < 60:
		b.damage(b.strike_hit(side, 12.0), 8)
		hits += 1
	_check("the drill's shell takes %d hits, cuts the beam and stays sealed until the tower opens" % hits,
		hits == ceili(b.ARMOR_HP / 8.0) and b.core_sealed() and (b.atk == null or b.atk.phase == "fade"))
	_check("the hidden core shrugs off a hit while the tower opens", not b.damage({"kind": "core"}, 8) and b.core.core_hp == 1)
	for k in int(1.4 / DT):
		b.next_t = 99.0
		b.step(DT, far)
	_check("the tower opens on the core and it can be struck where it is drawn", b.open >= 1.0 and not b.core_sealed()
		and b.strike_hit(b.core.center, 12.0).get("kind", "") == "core" and absf(b.core.center.y - b.body_y - b.ORB.y * b.D) < 1.0)


func _hull_test(b, p) -> void:
	b.body_y = -1500.0
	b.push_left = 0.0
	b.atk = null
	for kind in ["dash", "charge"]:
		for x in [-755.0, -230.0, 230.0, 1050.0]:
			var skip := false
			for i in 4:
				skip = skip or (b.part_alive(i) and absf(b.part_pos(i).x - x) < b.RAD_R + 20.0)
			if skip:
				continue
			p.reset(Vector2(x, b.hull_y(x) + 160.0), false)
			p.on_platform = false
			p.aim = Vector2.UP
			p._dash(kind)
			var top := INF
			var low := false
			for k in int(0.35 / DT):
				b.next_t = 99.0
				b.jolt_t = 9.0
				main.hitstop = 0.0
				main._physics_process(DT)
				top = minf(top, p.position.y)
				low = low or p.vel.y > 300.0
			_check("a %s into the bare hull at x %.0f bounces back down (top %.0f, hull %.0f)" % [kind, x, top, b.hull_y(x)], low and top > b.hull_y(x) - 4.0)
	p.reset(Vector2(300, b.body_y + 200.0), false)
	p.on_platform = false
	p.aim = Vector2.LEFT
	p._dash("dash")
	for k in int(0.3 / DT):
		b.next_t = 99.0
		main.hitstop = 0.0
		main._physics_process(DT)
	_check("a dash cannot cross the drill (x %.0f)" % p.position.x, p.position.x > 60.0)
	for i in range(1, 4):                       # 0번은 이미 부서졌다: 비스듬히 와도 방열판은 맞는다
		for off in [Vector2(0, 320), Vector2(260, 260), Vector2(-260, 260)]:
			var from: Vector2 = b.part_pos(i) + off
			if absf(from.x) > 1100.0 or absf(from.x) < 150.0 or signf(from.x) != signf(b.part_pos(i).x):
				continue
			var hp: int = b.part_hp[i]
			p.reset(from, false)
			p.on_platform = false
			p.aim = (b.part_pos(i) - from).normalized()
			p._dash("charge")
			for k in int(0.25 / DT):
				b.next_t = 99.0
				main.hitstop = 0.0
				main._physics_process(DT)
			_check("a charge reaches radiator %d from %s" % [i, str(off)], b.part_hp[i] < hp)


## 흡입 굴착: 어디 있었든 드릴 아래로 끌려가 묶이고, 탄은 사라지고, 요격하지 않으면 찔린다
func _bore_test(far: Vector2) -> void:
	for low in [-1300.0, 0.0]:
		for start in [Vector2(1100, -120), Vector2(-1100, -900), Vector2(60, -420)]:
			for answer in [true, false]:
				main.start_stage(5)
				var b = main.boss
				var p = main.player
				main.debug.god = false
				b.next_t = 99.0
				b.body_y = low if low < 0.0 else b.BORE_LOW
				p.reset(start, false)
				p.on_platform = false
				p.shield_t = 0.0
				for q in 12:
					b.shots.spawn(Vector2(-980 + q * 160, -250), Vector2(0, -60), 9.0)
				var bo = b.Bore.new()
				b.start_attack(bo)
				var lives: int = main.lives
				var why := ""
				var held_shots := -1
				var gap := 0.0
				var fired := false
				for k in int(6.5 / DT):
					b.next_t = 99.0
					main.hitstop = 0.0
					if b.atk == bo and bo.phase == "pull" and bo.t > 0.8:
						p.aim = Vector2.RIGHT
						p._fire("dash")
						if p.dash_t > 0.0:
							why = "dashed out"
					if b.atk == bo and bo.phase == "warn":
						if held_shots < 0:
							held_shots = b.shots.size()
							gap = p.position.distance_to(bo.hold_point())
						if answer and not fired and bo.t > 0.5:
							fired = true
							p.aim = Vector2.UP
							p._fire("charge")
					main._physics_process(DT)
					if b.atk == null:
						p.position.y = minf(p.position.y, -100.0) if p.stun <= 0.0 else p.position.y
				var label := "bore from %s, body %.0f" % [str(start), low]
				_check("%s: the player is dragged under the drill and held (gap %.0f, shots %d) %s" % [label, gap, held_shots, why], gap < 30.0 and held_shots == 0 and why == "")
				if answer:
					_check("%s: a charge from the hold stops the drill, no life lost (%d)" % [label, main.lives], main.lives == lives and b.atk == null)
				else:
					_check("%s: unanswered, the stab costs exactly one life (%d -> %d)" % [label, lives, main.lives], main.lives == lives - 1)
	main.debug.god = true
	main.start_stage(5)
	var b = main.boss
	b.next_t = 99.0
	b.body_y = -1300.0
	var bo = b.Bore.new()
	b.start_attack(bo)
	var silent := true
	for k in int((bo.SPIN + bo.PULL) / DT) - 3:
		b.step(DT, far)
		silent = silent and not b.melee_warning() and b.clash_box(far).is_empty()
	_check("suction shows for %.1f s before the warning" % bo.PULL, silent)
	var same := true
	for k in int((bo.WARN + bo.STAB + bo.STUCK) / DT) + 3:
		b.step(DT, far)
		same = same and b.melee_warning() == not b.clash_box(far).is_empty()
	_check("whenever the warning shows it can be intercepted, and only then", same)
	b.start_attack(b.Bore.new())
	for k in int((bo.SPIN + bo.PULL + 0.3) / DT):
		b.step(DT, far)
	b.on_parried(b.clash_box(far))
	_check("an intercept stops the drill: it is safe to touch, and the body does not rise", b.atk == null and not b.drill_harmful() and b.push_left == 0.0)
	for k in int((b.JAM_TIME + 0.2) / DT):
		b.next_t = 99.0
		b.step(DT, far)
	_check("the drill starts again after a while", b.drill_harmful())


## 잔류 에너지: 퍼펙트 패리·보라 공격 퍼펙트 회피 5연속 = 실드 셀 하나. 일반 패리는 그대로, 맞으면 사라진다
func _residue_test() -> void:
	main.start_stage(5)
	var p = main.player
	var at := Vector2(0, -700)
	var hb := {"id": "bolt", "pos": at, "push": Vector2.UP}
	main.lives = 2
	for i in 4:
		if i % 2 == 0:
			main._parry_feedback(at, true, hb)
		else:
			main.on_perfect_evade(at, true)
	main._parry_feedback(at, false, hb)
	main.on_perfect_evade(at, false)
	_check("four perfects charge four cells; plain parries and evades keep them (%d)" % main.residue, main.residue == 4 and main.lives == 2)
	main._parry_feedback(at, true, hb)
	_check("the fifth gives one life back and empties the gauge", main.residue == 0 and main.lives == 3)
	for i in 7:
		main._parry_feedback(at, true, hb)
	_check("at full lives the gauge waits full (%d, lives %d)" % [main.residue, main.lives], main.residue == main.RESIDUE_MAX and main.lives == p.stats.shield_cells)
	main.lives = 2
	main._parry_feedback(at, true, hb)
	_check("a full gauge pays out on the next perfect", main.residue == 0 and main.lives == 3)
	main._parry_feedback(at, true, hb)
	main.debug.god = false
	p.reset(Vector2(700, -700), false)
	p.on_platform = false
	p.shield_t = 0.0
	main.hurt_player(Vector2.RIGHT)
	_check("a hit empties the gauge", main.residue == 0 and main.lives == 2)
	main.debug.god = true


## 배치탄 밀도와 패리 불가 고리의 2연속을 확인한다.
func _observer_pair_test() -> void:
	var target := Vector2(200,-1500)
	for kind in ["homing","halo","rings"]:
		var boss = load("res://scripts/colossi/observer.gd").new()
		root.add_child(boss)
		boss.wake()
		var attack
		if kind == "rings":
			boss.intro.assign(["rings"])
			boss._choose(target)
			attack = boss.atk
		else:
			boss.intro.clear()
			boss.placement_t = 0.0
			boss.placement_homing = kind == "homing"
			boss._step_placement(DT, target)
			attack = boss.lingering[0]
			boss._stepping_linger = attack
		var batches: Array[int] = []
		var times: Array[float] = []
		var count := 0
		for frame in 270:
			attack.t = (frame+1)*DT
			var before: int = boss.shots.size() if kind != "rings" else attack.started
			attack.step(DT,target)
			var after: int = boss.shots.size() if kind != "rings" else attack.started
			if after > before:
				batches.append(after-before)
				times.append(attack.t)
				count += after-before
			if kind == "rings" and attack.started == 2: break
			if kind != "rings" and boss.lingering.is_empty(): break
		if kind == "homing":
			_check("observer homing placement: one missile per shoulder", batches == [2])
		elif kind == "halo":
			_check("observer halo placement: two gold bullets and two small bullets", count == 4 and boss.shots.kind.count(boss.shots.Kind.BOLT) == 2 and boss.shots.kind.count(boss.shots.Kind.SMALL) == 2)
		else:
			_check("observer rings: two separate waves before yielding", batches == [1,1] and times[1]-times[0] > 0.4 and times[1]-times[0] < 0.5 and boss.atk == null and boss.lingering.has(attack))
		boss.free()
	# 공용 공격 모듈을 쓰는 다른 보스는 기존 1회가 기본이다.
	_check("shared attacks retain single-volley defaults", load("res://scripts/attacks/homing.gd").new().bursts == 1 and load("res://scripts/attacks/halo_shot.gd").new().bursts == 1 and load("res://scripts/attacks/rings.gd").new(Vector2.ZERO).count == 1)


## 닫힌 주포문 = 완전 통과 (v0.250): 닫혀 있는 동안은 충돌·튕김 없이 자유 통과, 열리거나 보조 시스템이 다 부서지면 타격·반사탄 가능
func _test_fortress_door() -> void:
	main.start_stage(1)
	var b = main.boss
	b.next_t = 99.0
	var hit_closed: Dictionary = b.strike_hit(b.gun_center(), 40.0)
	_check("closed door is pass-through (no collision hit)", hit_closed.is_empty())
	var has_door := func() -> bool:
		for tg in b.assist_targets():
			if tg["pos"].distance_to(b.gun_center()) < 1.0:
				return true
		return false
	_check("aim assist skips the closed door but keeps the sub-systems (%d targets)" % b.assist_targets().size(), not has_door.call() and b.assist_targets().size() == 4)
	var side: Dictionary = b.strike_hit(b.part_pos(0), 20.0)
	_check("sub-systems are not blocked", not b.blocks_strike(side, "dash", false, false) and b.takes_reflect(side))
	b.gun_exposed = true
	var hit: Dictionary = b.strike_hit(b.gun_center(), 40.0)
	_check("open door: strikes and reflected shots land, aim assist finds it", not hit.is_empty() and not b.blocks_strike(hit, "dash", false, false) and b.takes_reflect(hit) and has_door.call())
	b.gun_exposed = false
	for i in 4:
		b.damage_part(i, 999)
	for k in int(2.0 / DT):
		b.step(DT, Vector2(300, -1300))
	var hit_open: Dictionary = b.strike_hit(b.gun_center(), 40.0)
	_check("all sub-systems down: the door stays open and takes damage", b.gun_exposed and not hit_open.is_empty() and not b.blocks_strike(hit_open, "dash", false, false))
	# 포신 조준: 발사점이 있는 포대는 겨눈 방향의 포구에서 쏜다
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	var tip: Vector2 = b.aim_cannon(0, PI * 0.5, 1.0)
	_check("aiming a battery turns its barrel and returns the muzzle", absf(angle_difference(b.battery_aim[0], PI * 0.5)) < 0.01 and tip.distance_to(b.battery_tip(0)) < 1.0)
	for k in 6:
		b.aim_cannon(0, PI * 0.5, 1.0)
		b.step(DT, Vector2(900, -2230))
	_check("an aiming barrel is not pulled back toward the player", absf(angle_difference(b.battery_aim[0], PI * 0.5)) < 0.05)
	for id in [-1, -5, -6, -7]:
		var o: Vector2 = b.aim_cannon(id, 1.0, 1.0)
		_check("fixed emitter %d keeps its muzzle and records the aim" % id, o == b.cannon_origin(id) and absf(angle_difference(b.emitter_angle(id), 1.0)) < 0.01)
	var f = b.Fan.new(0, b.battery_tip(0), Vector2(300, -1300), false)
	f.fixed = true
	f.pair = [[0, b.battery_tip(0), PI * 0.25], [1, b.battery_tip(1), PI * 0.75]]
	b.shots.clear()
	b.start_attack(f)
	for k in int((f.wind + 0.05) / DT):
		b.step(DT, Vector2(300, -1300))
	var muzzle: Vector2 = b.battery_tip(0)
	_check("alternating fan fires from the aimed barrel", b.shots.size() > 0 and absf(angle_difference(b.battery_aim[0], PI * 0.25)) < 0.12 and b.shots.pos[0].distance_to(muzzle) < 60.0)
	b.shots.clear()


## 코어 리워크 2.0: 7종 코어 효과와 조합 안전장치 검증
func _core_rework_test() -> void:
	var Up = main.Upgrades
	var base = main.Player.BASE_STATS
	var p = main.player

	# 1. 스테이지 이름 및 7종 코어 정의
	_check("stage 6 renamed to Core Driller and bird gives gale core",
		main.Stages.LIST[5]["name"] == "지핵 굴착기" and main.Stages.LIST[5]["core"] == "thermal" and main.Stages.LIST[6]["core"] == "gale")
	_check("seven cores defined", Up.CORES.size() == 7)

	# 2. 반사 코어: 일반 드라이브 최대 6발, PERFECT 드라이브 최대 12발
	main.start_stage(1)
	var b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(-300, -1300), false)
	p.stats = Up.build(base, ["reflect"])
	p.aim_phase = true
	p.aim_perfect = false
	p.launch_parry_dash()
	b.shots.clear()
	for i in 10:
		b.shots.spawn(p.position + Vector2(10 + i, 0), Vector2.ZERO, 5.0)
	main._reflect()
	_check("reflect core: normal drive reflects up to 6 bullets (left %d, mine %d)" % [p.reflect_left, b.shots.mine.count(1)],
		p.reflect_left == 0 and b.shots.mine.count(1) == 6)
	p.aim_phase = true
	p.aim_perfect = true
	p.launch_parry_dash()
	b.shots.clear()
	for i in 15:
		b.shots.spawn(p.position + Vector2(10 + i, 0), Vector2.ZERO, 5.0)
	main._reflect()
	_check("reflect core: PERFECT drive reflects up to 12 bullets (left %d, mine %d)" % [p.reflect_left, b.shots.mine.count(1)],
		p.reflect_left == 0 and b.shots.mine.count(1) == 12)

	# 3. 강습 코어: 차지 적중 0.18초 뒤 2단 충격파(+3/+5), 콤보 미증가, 닫힌 결계/봉인 코어/죽은 보스 방어
	main.start_stage(0)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(-300, -1300), false)
	p.stats = Up.build(base, ["assault"])
	main.aftershocks.clear()
	main.combo = 0
	var hp0: int = b.part_hp[0]
	main.on_strike({"kind": "part", "idx": 0, "n": Vector2.DOWN}, 3, p.position, Vector2.UP, "charge", false, false)
	_check("assault core: charge hit queues aftershock", main.aftershocks.size() == 1)
	var combo_before: int = main.combo
	main._step_aftershocks(0.2)
	_check("assault core: aftershock deals +3 without raising combo (hp %d->%d, combo %d->%d)" % [hp0, b.part_hp[0], combo_before, main.combo],
		b.part_hp[0] == hp0 - 6 and main.combo == combo_before)
	# 죽은 보스에는 충격파 미발동
	main.on_strike({"kind": "part", "idx": 0, "n": Vector2.DOWN}, 3, p.position, Vector2.UP, "charge", false, false)
	b.dead = true
	var hp_dead: int = b.part_hp[0]
	main._step_aftershocks(0.2)
	_check("assault core: aftershock skips dead boss", b.part_hp[0] == hp_dead)
	# 결계 위성 닫힌 결계에는 충격파 예약 안 됨
	main.start_stage(3)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(0, -1500), false)
	p.stats = Up.build(base, ["assault"])
	main.aftershocks.clear()
	main.on_strike({"kind": "shield", "n": Vector2.DOWN}, 3, p.position, Vector2.UP, "charge", false, false)
	_check("assault core: closed barrier does not queue aftershock", main.aftershocks.is_empty())

	# 4. 동조 코어: 지속 6초, 동조 적중 시 잔탄만 소거
	main.start_stage(1)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(-300, -1300), false)
	p.stats = Up.build(base, ["sync"])
	_check("sync core: sync_time extended to 6.0", absf(p.stats.sync_time - 6.0) < 0.01)
	b.shots.clear()
	b.shots.spawn(p.position + Vector2(40, 0), Vector2.ZERO, 5.0, 0.0, 0.0, b.shots.Kind.SMALL)
	b.shots.spawn(p.position + Vector2(50, 0), Vector2.ZERO, 5.0, 0.0, 0.0, b.shots.Kind.BOLT)
	main.on_strike({"kind": "part", "idx": 0, "n": Vector2.DOWN}, 6, p.position, Vector2.UP, "charge", true, false)
	_check("sync core: buffed hit clears nearby small bullets and keeps gold bolts (left %d, kind %d)" % [b.shots.size(), b.shots.kind[0] if b.shots.size() > 0 else -1],
		b.shots.size() == 1 and b.shots.kind[0] == b.shots.Kind.BOLT)

	# 5. 호위기 코어: 발판 위·비전투·닫힌 결계·추격전 미발사, 전투 참여 중 일반 사격
	main.start_stage(0)
	b = main.boss
	b.next_t = 99.0
	p.reset(main.SPAWN, true)
	p.stats = Up.build(base, ["wingman"])
	main.wingman_t = 0.0
	main.wingman_engage_t = 5.0
	main.tele.counts.erase("wingman_shot")
	main._wingman(1.2)
	_check("wingman core: does not fire while waiting on platform", main.tele.counts.get("wingman_shot", 0) == 0)
	p.on_platform = false
	b.hold_attacks = false
	main.wingman_engage_t = 0.0
	main._wingman(1.2)
	_check("wingman core: does not fire while idle out of combat", main.tele.counts.get("wingman_shot", 0) == 0)
	main.wingman_engage_t = 5.0
	main.wingman_cd = 0.0
	main._wingman(0.05)
	_check("wingman core: fires support shot during active combat", main.tele.counts.get("wingman_shot", 0) >= 1)
	main.start_stage(3)
	b = main.boss
	b.hold_attacks = false
	_check("wingman core: blocked by closed satellite barrier", not b.wingman_can_fire(Vector2(0, -1500)))
	main.start_stage(6)
	b = main.boss
	b.hold_attacks = false
	b.run = 1
	_check("wingman core: does not fire during bird chase", not b.wingman_can_fire(Vector2(0, -1000)))

	# 6. 축열 코어: 풀피 + 잔류 에너지 만충 → 추가 피해 +8 + 잔탄 소각 + 방전 / 닫힌 결계 미소모
	main.start_stage(0)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(-300, -1300), false)
	p.stats = Up.build(base, ["thermal"])
	main.lives = p.stats.shield_cells
	main.residue = main.RESIDUE_MAX
	_check("thermal core: ready at full shields and max residue", main.thermal_ready())
	b.shots.clear()
	b.shots.spawn(p.position + Vector2(40, 0), Vector2.ZERO, 5.0, 0.0, 0.0, b.shots.Kind.SMALL)
	b.shots.spawn(p.position + Vector2(50, 0), Vector2.ZERO, 5.0, 0.0, 0.0, b.shots.Kind.BOLT)
	var thp0: int = b.part_hp[0]
	main.on_strike({"kind": "part", "idx": 0, "n": Vector2.DOWN}, 3, p.position, Vector2.UP, "charge", false, false)
	_check("thermal core: adds +8 dmg, clears smalls (keeps bolt), consumes residue (hp %d->%d, res %d, shots %d)" % [thp0, b.part_hp[0], main.residue, b.shots.size()],
		b.part_hp[0] == thp0 - 11 and main.residue == 0 and b.shots.size() == 1 and b.shots.kind[0] == b.shots.Kind.BOLT)
	main.start_stage(3)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(0, -1500), false)
	p.stats = Up.build(base, ["thermal"])
	main.lives = p.stats.shield_cells
	main.residue = main.RESIDUE_MAX
	main.on_strike({"kind": "shield", "n": Vector2.DOWN}, 8, p.position, Vector2.UP, "power", false, false)
	_check("thermal core: closed barrier does not waste residue", main.residue == main.RESIDUE_MAX)

	# 7. 질풍 코어: 드라이브 적중 시 잔탄 밀어내고 quick_t 부여, 일반 차지 적중 시 밀어내기만
	main.start_stage(0)
	b = main.boss
	b.next_t = 99.0
	p.reset(Vector2(-300, -1300), false)
	p.stats = Up.build(base, ["gale"])
	p.quick_t = 0.0
	b.shots.clear()
	b.shots.spawn(p.position + Vector2(40, 0), Vector2(-100, 0), 5.0, 0.0, 0.0, b.shots.Kind.SMALL)
	b.shots.spawn(p.position + Vector2(50, 0), Vector2(-100, 0), 5.0, 0.0, 0.0, b.shots.Kind.BOLT)
	main.on_strike({"kind": "part", "idx": 0, "n": Vector2.DOWN}, 3, p.position, Vector2.UP, "charge", false, false)
	_check("gale core: charge pushes free small bullet away, keeps bolt, no quick charge (vx %.0f, qt %.2f)" % [b.shots.vel[0].x, p.quick_t],
		b.shots.vel[0].x > 0.0 and b.shots.vel[1].x < 0.0 and p.quick_t == 0.0)
	main.on_strike({"kind": "part", "idx": 0, "n": Vector2.DOWN}, 8, p.position, Vector2.UP, "power", false, false)
	_check("gale core: reverse drive hit grants quick charge", p.quick_t > 0.0)
	# 저격탄(SNIPE)은 밀어내지 않는다
	b.shots.clear()
	b.shots.spawn(p.position + Vector2(40, 0), Vector2(-100, 0), 5.0, 0.0, 0.0, b.shots.Kind.SMALL, b.shots.SNIPE)
	b.shots.push_small_near(p.position, 220.0)
	_check("gale core: snipe shot is untouched by wind push", b.shots.vel[0].x < 0.0)

	main.start_stage(0)


## v0.250 2단계 중간 보스(요새·크라켄·위성) 보라 패턴 개편 검증
func _midboss_purple_test() -> void:
	# 1. 스테이지 2 탄막 요새: 2P 진입 첫 공격 purple_barrage 보장 + 보라 유도탄 생성 + overload 보라탄 혼재
	main.start_stage(1)
	var b = main.boss
	b.phase = 3
	b.p2_debut = false
	b.atk = null
	b.next_t = 0.01
	b.step(0.02, Vector2(0, -1100))
	_check("fortress 2P debuts purple_barrage (kind %s)" % [b.atk.kind if b.atk != null else "none"],
		b.atk != null and b.atk.kind == "purple_volley" and b.last_was_purple)
	b.shots.clear()
	for _k in int(1.0 / DT):
		b.step(DT, Vector2(0, -1100))
	_check("fortress purple_barrage spawns purple homing bullets (%d)" % b.shots.kind.count(b.shots.Kind.PURPLE),
		b.shots.kind.count(b.shots.Kind.PURPLE) >= 4)
	b.shots.clear()
	b.start_attack(b.Overload.new(b.REACTOR_POS))
	for _k in int(3.0 / DT):
		b.step(DT, Vector2(0, -1100))
	_check("fortress overload mixes purple homing bullets on even rings (%d)" % b.shots.kind.count(b.shots.Kind.PURPLE),
		b.shots.kind.count(b.shots.Kind.PURPLE) >= 2)

	# 2. 스테이지 3 크라켄: 코어 페이즈 첫 공격 1발 저격 보라 광선 보장 + 촉수 보라 유도탄
	main.start_stage(2)
	b = main.boss
	b.phase = 3
	b.p2_debut = false
	b.atk = null
	b.next_t = 0.01
	b.step(0.02, Vector2(0, -1000))
	_check("kraken core phase debuts 1-shot purple_snipe (kind %s, shots %d)" % [b.atk.kind if b.atk != null else "none", b.atk.shots_total if b.atk != null and b.atk.kind == "purple_snipe" else 0],
		b.atk != null and b.atk.kind == "purple_snipe" and b.atk.shots_total == 1 and b.last_was_purple)
	b.shots.clear()
	b._start("purple_tent", b.fighters_ready(), Vector2(0, -1000), true)
	for _k in int(1.0 / DT):
		b.step(DT, Vector2(0, -1000))
	_check("kraken purple_tent spawns purple homing bullets (%d)" % b.shots.kind.count(b.shots.Kind.PURPLE),
		b.shots.kind.count(b.shots.Kind.PURPLE) >= 2)

	# 3. 스테이지 4 결계 위성: 2페이즈 조건(결계 1회 개방 또는 체력 60% 이하) + 2연발 저격 보라 광선 + 궤도 보라 유도탄
	main.start_stage(3)
	b = main.boss
	_check("satellite starts in phase 1 (is_phase2 false)", not b.is_phase2())
	b.opens = 1
	_check("satellite enters phase 2 after 1 barrier open", b.is_phase2())
	b.fire_turn = true
	b.atk = null
	b.next_t = 0.01
	b.step(0.02, Vector2(0, -900))
	_check("satellite 2P debuts 2-shot purple_snipe (kind %s, shots %d)" % [b.atk.kind if b.atk != null else "none", b.atk.shots_total if b.atk != null and b.atk.kind == "purple_snipe" else 0],
		b.atk != null and b.atk.kind == "purple_snipe" and b.atk.shots_total == 2)
	b.shots.clear()
	b.start_attack(b.PurpleVolley.new(b._orbit_purple_origins, 2, 340.0, 1, 0.4, true))
	for _k in int(1.0 / DT):
		b.step(DT, Vector2(0, -900))
	_check("satellite purple_orbit spawns 5+ radial purple bullets (%d)" % b.shots.kind.count(b.shots.Kind.PURPLE),
		b.shots.kind.count(b.shots.Kind.PURPLE) >= 5)

	# 4. 스테이지 6 지핵 굴착기: 발악 코어 체력 140 + 1P 후반 보라 분출 해금 + 발악 2연발 저격 보라 광선 보장
	main.start_stage(5)
	b = main.boss
	_check("reactor fury armor raised to 140 (%d)" % b.ARMOR_HP, b.ARMOR_HP == 140)
	b.script_i = b.INTRO.size()
	_check("reactor purple_eruption locked while 3+ radiators live", not b._can("purple_eruption", Vector2(400, -900)))
	b.damage_part(0, 999)
	b.damage_part(1, 999)
	_check("reactor purple_eruption unlocks at <= 2 radiators", b._can("purple_eruption", Vector2(400, -900)))
	b.shots.clear()
	b.start_attack(b.PurpleVolley.new(b._eruption_origins.bind(false), 2, 335.0, 1, 0.45))
	for _k in int(1.0 / DT):
		b.step(DT, Vector2(400, -900))
	_check("reactor 1P purple_eruption spawns ceiling+lava purple bullets (%d)" % b.shots.kind.count(b.shots.Kind.PURPLE),
		b.shots.kind.count(b.shots.Kind.PURPLE) >= 3)
	b.damage_part(2, 999)
	b.damage_part(3, 999)
	for _k in int(3.0 / DT):
		b.step(DT, Vector2(400, -900))
	b.atk = null
	b.lingering.clear()
	b.push_left = 0.0
	b.fury_debut = false
	b.next_t = 0.01
	b.step(0.02, Vector2(400, -900))
	_check("reactor fury debuts 2-shot purple_snipe (kind %s, shots %d)" % [b.atk.kind if b.atk != null else "none", b.atk.shots_total if b.atk != null and b.atk.kind == "purple_snipe" else 0],
		b.atk != null and b.atk.kind == "purple_snipe" and b.atk.shots_total == 2 and b.last_was_purple and b.last_was_snipe)
	_check("reactor blocks gold snipe immediately after purple_snipe", not b._can("snipe", Vector2(400, -900)))
	b.last_was_snipe = false
	var ling_s = b.Snipe.new(b.PORT_R, 2)
	b.start_side(ling_s)
	_check("reactor blocks snipe and fury_purple while divide snipe2 is lingering",
		not b._can("snipe", Vector2(400, -900)) and not b._can("fury_purple", Vector2(400, -900)))
	b.lingering.clear()
	b.atk = null
	b.last_was_snipe = true
	b.fury_purple_bag.assign(["purple_snipe"])
	_check("reactor avoids purple_snipe immediately after gold snipe", b._draw_fury_purple(Vector2(400, -900)) != "purple_snipe")

	# 5. 스테이지 7 강철 새: 2페이즈에서 저격형 보라 광선(cut)과 금탄 저격(snipe)이 연달아 나오지 않음
	main.start_stage(6)
	b = main.boss
	b.phase = 3
	b.p2_opened = true
	b.shoulder_alt = 0
	var seq: Array[String] = []
	for step_i in 6:
		b.p2_step = step_i
		seq.append(b._next_pattern(true))
	_check("bird 2P separates cut and snipe and alternates purple (%s)" % str(seq),
		seq == ["rotary", "cut", "dives", "feathers", "snipe", "cross"])

	# 6. 보라 유도탄·보라 저격 광선 튜토리얼 + 웹 2스테이지 데모 모드 검증
	var ui_dots := load("res://scripts/ui_dots.gd")
	_check("tutorials include purple_bolt and purple_snipe with help icons",
		main.tutorial.ORDER.has("purple_bolt") and main.tutorial.ORDER.has("purple_snipe")
		and ui_dots.ONE.has("help_purple_bolt") and ui_dots.ONE.has("help_purple_snipe"))
	main.start_stage(1)
	b = main.boss
	b.shots.clear()
	_check("purple_bolt trigger false before spawn", not main._purple_bolt_out())
	b.shots.spawn(main.cam.position, Vector2.DOWN * 200.0, 5.0, 0.0, 0.0, b.shots.Kind.PURPLE)
	_check("purple_bolt trigger true when enemy purple bullet is on screen", main._purple_bolt_out())
	main.start_stage(2)
	b = main.boss
	b.atk = null
	_check("purple_snipe trigger false before beats", not main._purple_snipe_warn())
	var ps = b.PurpleSnipe.new(func(_i: int) -> Vector2: return b.CORE_POS, 1)
	ps.phase = "beats"
	b.start_attack(ps)
	_check("purple_snipe trigger true during lock-on beats", main._purple_snipe_warn())
	# 웹 데모 2스테이지 제한 검증
	main.Stages.force_web_demo = true
	var pr = load("res://scripts/profile.gd").new()
	pr.persist = false
	pr.record_clear(0, 60.0, 50000)
	var demo_got: Dictionary = pr.record_clear(1, 70.0, 60000)
	_check("web demo caps playable stages at 2 and flags demo_end on stage 2 clear",
		main.Stages.playable_count() == 2 and pr.can_play(0) and pr.can_play(1) and not pr.can_play(2) and demo_got.get("demo_end", false) and pr.stage == 1)
	main.Stages.force_web_demo = false

	# 7. 관측자 리트라이 빠른 기상(WAKE_DMG_RETRY = 3) + 새 게임 시 튜토리얼 초기화 검증
	main.observer_woken = false
	main.profile.reset()
	main.start_stage(0)
	b = main.boss
	_check("observer first try uses full WAKE_DMG (fast_wake false)", not b.fast_wake)
	b.damage_core(b.WAKE_DMG_RETRY)
	b.step(DT, Vector2(0, -1400))
	_check("observer stays asleep at 3 dmg on first try", not b.awake)
	main.observer_woken = true
	main.reset_run()
	_check("observer retry enables fast_wake", b.fast_wake)
	b.damage_core(b.WAKE_DMG_RETRY)
	b.step(DT, Vector2(0, -1400))
	_check("observer wakes in 2-3 hits on retry (fast_wake)", b.awake)
	main.observer_woken = false
	main.tutorial.seen["parry"] = true
	main.tutorial.reset_seen()
	_check("tutorial.reset_seen clears seen state for New Game", main.tutorial.seen.is_empty())

	# 8. 저격 3박 여유(0.42초 통일) + 차지 오토에임 축소(일반 표적 0.72배, 요격 표적 1.0배 유지)
	var SnipeSc = load("res://scripts/attacks/snipe.gd")
	var PSnipeSc = load("res://scripts/attacks/purple_snipe.gd")
	_check("gold and purple snipe share 0.42s beat cadence",
		is_equal_approx(SnipeSc.BEAT, 0.42) and is_equal_approx(PSnipeSc.BEAT, 0.42))
	main.start_stage(0)
	var pl = main.player
	pl.reset(Vector2(0, -1400), false)
	var tgt: Vector2 = main.boss.core.center
	var to_tgt: Vector2 = (tgt - pl.position).normalized()
	var edge_ang: float = pl.stats.assist_cone * 0.85 + asin(minf(1.0, (main.boss.core_assist_r + pl.RADIUS) / pl.position.distance_to(tgt)))
	var dir_edge: Vector2 = to_tgt.rotated(edge_ang)
	var drive_aim: Vector2 = pl._assisted(dir_edge, pl.UNLIMITED_REACH, pl.POWER_RADIUS, 1.0)
	var charge_aim: Vector2 = pl._assisted(dir_edge, pl.UNLIMITED_REACH, 0.0, pl.CHARGE_ASSIST_SCALE)
	_check("charge auto-aim cone is narrower than reverse drive on regular targets",
		absf(angle_difference(drive_aim.angle(), to_tgt.angle())) < absf(angle_difference(charge_aim.angle(), to_tgt.angle())))

	# 9. Phase 2 전장 폭 확장(±1450, 굴착기만 ±1150 유지) + 모함 주포 보라 거대 빔 퍼펙트 회피 완전 동조
	main.start_stage(0)
	_check("standard bosses use widened 1450 arena_half", is_equal_approx(main.boss.arena_half(), 1450.0))
	main.start_stage(5)
	_check("reactor shaft preserves 1150 arena_half", is_equal_approx(main.boss.arena_half(), 1150.0))
	main.start_stage(4)
	var cb = main.boss
	var cp = main.player
	var cc = load("res://scripts/attacks/carrier_cannon.gd").new()
	cb.start_attack(cc)
	cc.origin = Vector2(0, -2400)
	cc.dir = Vector2.DOWN
	cc.phase = "fire"
	cc.t = 0.05
	cp.reset(Vector2(0, -1400), false)
	cp.on_platform = false
	cp.buffed = false
	cp.buff_strong = false
	_dash_dir("dash", Vector2.RIGHT)
	main._check_attacks()
	_check("carrier giant purple cannon beam grants Full Sync and dissolves on Perfect Evade",
		cp.buffed and cp.buff_strong and cc.dodged and cb.beam_hit(cp.position, cp.RADIUS) == Vector2.ZERO)

	# 10. Phase 4 탄막 미학 + 확장 경기장 탄 경계 + 페이즈 진입 보라·금탄 저격 겹침 방지
	_check("projectiles KILL_X covers widened 1450 arena", main.boss.shots.KILL_X >= 1550.0)
	main.start_stage(2)
	var kb = main.boss
	kb.phase = 3
	kb.p2_debut = false
	kb.atk = null
	kb.lingering.clear()
	kb.start_side(kb.Snipe.new(0, 1))
	kb.next_t = 0.01
	kb.step(0.02, Vector2(0, -1000))
	_check("kraken delays p2_debut purple_snipe while gold snipe is lingering",
		kb.atk == null and not kb.p2_debut)
	main.start_stage(5)
	var rb = main.boss
	rb.phase = 3
	rb.fury_debut = false
	rb.push_left = 0.0
	rb.atk = null
	rb.lingering.clear()
	rb.start_side(rb.Snipe.new(rb.PORT_R, 1))
	rb.next_t = 0.01
	rb.step(0.02, Vector2(400, -900))
	_check("reactor delays fury_debut purple_snipe while gold snipe is lingering",
		rb.atk == null and not rb.fury_debut)

	# 11. 디버그 F9 데미지 5배 토글
	_check("debug dmg_mult defaults to 1", main.debug.dmg_mult() == 1)
	main.debug.dmg5x = true
	_check("debug dmg_mult scales to 5 when dmg5x is enabled", main.debug.dmg_mult() == 5)
	main.debug.dmg5x = false

	main.start_stage(0)
