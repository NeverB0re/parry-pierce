extends RefCounted
## 탄 시스템: 탄을 딕셔너리 대신 배열 묶음(위치·속도·수명·나이·중력·종류·주인)으로 들고 한꺼번에 움직이고 그린다.
## 탄 하나 = 같은 인덱스의 값들. 지울 때도 순서를 지킨다(먼저 쏜 탄이 먼저 판정된다).
## 주탄과 잔탄은 색·모양·크기를 모두 다르게 해서 한눈에 구별한다:
##  - 주탄(BOLT·LAVA): 둥근 금색과 밝은 심. HOMING은 주황 테두리와 작은 반사광의 구형. 패리하면 리버스 드라이브 (금색 = 보상이 있는 패리)
##  - 잔탄(SMALL): 작고 뾰족한 주황빛(붉은 기가 도는 노랑) 별, 번짐 없음, 짧게 깜빡임. 맞으면 아프지만 패리해도 흡수될 뿐 (조준 없음).
##    패리할 수 있으니 금색 계열이지만, 붉은 기와 별 모양으로 둥근 금색 주탄과 구별한다
## 반사 코어·반격 코어로 되돌린 탄은 플레이어 것(mine)이 되어 청백색으로 바뀌고, 표적에 닿으면 피해를 준다.

enum Kind { BOLT, LAVA, SMALL, HOMING, SHELL }   # 일반 주탄 / 용융물 덩어리(포물선) / 잔탄 / 유도탄(크고 느리게 쫓아옴) / 대구경 포탄(크고 느린 주탄, 규칙은 주탄과 같다)
const CombatArt := preload("res://scripts/combat_art.gd")

const R := 16.0                       # 주탄 판정 반지름
const RADII := [16.0, 16.0, 10.0, 24.0, 40.0]  # 종류별 판정 반지름
const WARMUP := 0.3                   # 발사 직후 50% 속도에서 출발해 이 시간 동안 100%까지
const WARMUP_FLOOR := 0.5
const HOMING_TIME := 3.6              # 유도탄은 발사 후 이 시간 동안만 방향을 튼다
const HOMING_TURN := 2.0              # 초당 회전 (라디안)
const STEER_CONE := 1.75              # steer 를 준 유도탄이 쫓는 앞쪽 범위 (반각, 약 100도)
const END_BLINK := 0.6                # 적 주탄(잔탄 제외)은 수명이 이만큼 남으면 빠르게 몇 번 점멸한다 (곧 사라진다는 표시)
const END_BLINK_HZ := 7.0
const SHELL_HOME := 9.0               # 대구경 포탄: 이 시간 동안 플레이어 쪽으로 천천히 방향을 튼다 (중요한 탄이 엉뚱한 데로 지나가지 않게)
const SHELL_TURN := 1.1
const STRAY := -1                     # 묶음 번호 대신: 견제 사격 같은 외톨이 탄 — 근접공격 시작을 막지 않는다 (shots_clear 가 건너뛴다)
const SNIPE := -2                    # 저격 전용 이동과 연속 충돌 판정
const SNIPE_STEER_TIME := 0.43        # 먼 거리에서도 도착 직전까지 자연 낙하를 추적한다
const SNIPE_WAKE_LENGTH := 148.0
const SNIPE_DRAW_SCALE := 1.15        # 저격탄 그림과 꼬리 폭만 키운다
const SNIPE_CONE := 0.45
const SNIPE_MAX_BEND := 0.27          # 발사 축에서 벗어나는 각도 상한. 옆 돌진을 따라 크게 휘지 않는다
const SNIPE_TRACK_WIDTH := 245.0      # 옆 돌진으로 궤도에서 멀어지면 다시 따라붙지 않는다
const ORBIT_SPIN := 1.3               # 호위탄이 포탄 둘레를 도는 속도 (rad/s)
const REFLECT_SPEED := 1500.0         # 반사된 탄 속도
const REFLECT_DMG := [1.0, 1.0, 0.5, 3.0, 3.0]   # 반사된 탄의 피해: 주탄 1 · 용융물 1 · 잔탄 0.5 · 유도탄 3 · 대구경 3 (main.gd 가 소수점을 모은다)
const KILL_X := 1250.0                # 이 밖으로 나가면 사라진다 (벽 너머 / 용암 / 천장 위)
const KILL_FLOOR := -6.0
const KILL_TOP := -3100.0
const C_BOLT := Color(1.0, 0.88, 0.35)
const C_MINE := Color(0.7, 0.95, 1.0)  # 반사된(플레이어) 탄
const C_HOMING := Color(0.95, 0.51, 0.24)  # 유도탄: 금색 구체 뒤의 차분한 주황 꼬리
const C_SMALL := Color(1.0, 0.58, 0.12)  # 잔탄: 붉은 기가 도는 노랑(주황) — 패리 가능 = 금색 계열, 주탄 금색보다 붉게

var pos := PackedVector2Array()
var vel := PackedVector2Array()
var life := PackedFloat64Array()
var age := PackedFloat64Array()
var grav := PackedFloat64Array()
var kind := PackedByteArray()
var mine := PackedByteArray()         # 1 = 플레이어 것 (반사됨)
var dodged := PackedByteArray()       # 1 = 플레이어가 회피 무적으로 통과한 탄 (그 뒤로는 맞지 않는다)
var grp := PackedInt32Array()         # 묶음 번호 (0 = 없음). 묶음의 우두머리(orb_r 0)를 나머지가 orb_r 반지름으로 돌며 따라간다
var orb := PackedFloat64Array()       # 묶음 안의 각도. 저격탄은 발사 축 각도
var orb_r := PackedFloat64Array()
var steer := PackedFloat64Array()     # 유도탄 선회력 (0 = 기본 HOMING_TURN, 그 밖 = 이 값으로 앞쪽 목표만 쫓는다)
var wake: Array[PackedVector2Array] = []  # 유도탄만 실제 지나온 위치를 짧게 보관한다. 이동·판정에는 쓰지 않는다.
const WAKE_POINTS := 12
const WAKE_SPACING := 6.0
const WAKE_LENGTH := 72.0  # 빠른 반환탄도 꼬리를 길게 늘이지 않는다
static var _next_grp := 1
static var _textures: Array[Texture2D] = []
const DRAW_SCALE := 1.25               # 그림만 공통 확대한다. 판정·속도·꼬리 기록에는 쓰지 않는다.
const DRAW_SIZES := [Vector2(55, 55), Vector2(55, 55), Vector2(40, 40), Vector2(80, 80), Vector2(120, 120)]

func size() -> int:
	return pos.size()


func is_empty() -> bool:
	return pos.is_empty()


func clear() -> void:
	pos.clear()
	vel.clear()
	life.clear()
	age.clear()
	grav.clear()
	kind.clear()
	mine.clear()
	dodged.clear()
	grp.clear()
	orb.clear()
	orb_r.clear()
	steer.clear()
	wake.clear()


func spawn(p: Vector2, v: Vector2, lf: float, a := 0.0, g := 0.0, k := Kind.BOLT, group := 0, orbit_a := 0.0, orbit_r := 0.0, turn := 0.0) -> void:
	pos.append(p)
	vel.append(v)
	life.append(lf)
	age.append(a)
	grav.append(g)
	kind.append(k)
	mine.append(0)
	dodged.append(0)
	grp.append(group)
	orb.append(v.angle() if group == SNIPE else orbit_a)
	orb_r.append(orbit_r)
	steer.append(turn)
	wake.append(PackedVector2Array([p]) if k == Kind.HOMING else PackedVector2Array())


## 새 묶음 번호 (대구경 포탄 + 호위탄)
static func new_group() -> int:
	_next_grp += 1
	return _next_grp


func remove(i: int) -> void:
	pos.remove_at(i)
	vel.remove_at(i)
	life.remove_at(i)
	age.remove_at(i)
	grav.remove_at(i)
	kind.remove_at(i)
	mine.remove_at(i)
	dodged.remove_at(i)
	grp.remove_at(i)
	orb.remove_at(i)
	orb_r.remove_at(i)
	steer.remove_at(i)
	wake.remove_at(i)


func is_lava(i: int) -> bool:
	return kind[i] == Kind.LAVA


## 움직이고, 수명이 다했거나 경기장 밖으로 나간 탄을 지운다. 사라진 위치들을 돌려준다 (연출용).
## 유도탄은 적 것이면 player 쪽으로, 반사된 것이면 boss_target 쪽으로 방향을 튼다
func step(dt: float, player: Vector2, boss_target: Vector2) -> PackedVector2Array:
	var popped := PackedVector2Array()
	var w := 0
	for i in pos.size():
		var v := vel[i]
		v.y += grav[i] * dt
		var a := age[i] + dt
		var sniping := grp[i] == SNIPE
		if sniping and a < SNIPE_STEER_TIME:
			var to_player := player - pos[i]
			var da := angle_difference(v.angle(), to_player.angle())
			if absf(da) < SNIPE_CONE and absf(to_player.cross(v.normalized())) < SNIPE_TRACK_WIDTH:
				var bend := angle_difference(orb[i], v.angle())
				var turn := clampf(da, -steer[i] * dt, steer[i] * dt)
				v = v.rotated(clampf(bend + turn, -SNIPE_MAX_BEND, SNIPE_MAX_BEND) - bend)
		elif not sniping and kind[i] == Kind.HOMING and a < HOMING_TIME:
			var want := (boss_target if mine[i] == 1 else player) - pos[i]
			var da := wrapf(want.angle() - v.angle(), -PI, PI)
			if steer[i] <= 0.0:
				v = v.rotated(clampf(da, -HOMING_TURN * dt, HOMING_TURN * dt))
			elif absf(da) < STEER_CONE:                   # 앞쪽 목표만 세게 쫓는다 (지나치면 돌아오지 않는다)
				v = v.rotated(clampf(da, -steer[i] * dt, steer[i] * dt))
		elif kind[i] == Kind.SHELL and mine[i] == 0 and a < SHELL_HOME:
			var da2 := wrapf((player - pos[i]).angle() - v.angle(), -PI, PI)
			v = v.rotated(clampf(da2, -SHELL_TURN * dt, SHELL_TURN * dt))
		var speed_scale := 1.0 if sniping else lerpf(WARMUP_FLOOR, 1.0, minf(1.0, a / WARMUP))
		var p := pos[i] + v * speed_scale * dt
		var lf := life[i] - dt
		var bounded := mine[i] == 0 and (kind[i] == Kind.SHELL or orb_r[i] > 0.0)   # 주포 탄과 호위탄은 바닥·벽에 닿아도 사라지지 않는다 (수명으로만 사라진다)
		if bounded and kind[i] == Kind.SHELL:            # 주포 탄은 튕긴다 (호위탄은 _follow_groups 로 따라온다)
			var rr: float = RADII[kind[i]]
			if p.y > KILL_FLOOR - rr:
				p.y = KILL_FLOOR - rr
				v.y = -absf(v.y)
			if absf(p.x) > KILL_X - rr:
				p.x = signf(p.x) * (KILL_X - rr)
				v.x = -signf(p.x) * absf(v.x)
		var outside := p.y < KILL_TOP or (not bounded and (p.y > KILL_FLOOR or absf(p.x) > KILL_X))
		# 경계를 넘는 저격탄도 마지막 이동 구간은 한 틱 동안 판정한다.
		var crossing := sniping and pos[i].y >= KILL_TOP and pos[i].y <= KILL_FLOOR and absf(pos[i].x) <= KILL_X
		if lf <= 0.0 or (outside and not crossing):
			popped.append(p)
			continue
		# 저격탄은 꼬리 대신 이 틱의 출발점을 보관한다.
		var history := PackedVector2Array([pos[i]]) if sniping else wake[i]
		pos[w] = p
		vel[w] = v
		life[w] = lf
		age[w] = a
		grav[w] = grav[i]
		kind[w] = kind[i]
		mine[w] = mine[i]
		dodged[w] = dodged[i]
		grp[w] = grp[i]
		orb[w] = orb[i]
		orb_r[w] = orb_r[i]
		steer[w] = steer[i]
		wake[w] = history
		w += 1
	if w < pos.size():
		pos.resize(w)
		vel.resize(w)
		life.resize(w)
		age.resize(w)
		grav.resize(w)
		kind.resize(w)
		mine.resize(w)
		dodged.resize(w)
		grp.resize(w)
		orb.resize(w)
		orb_r.resize(w)
		steer.resize(w)
		wake.resize(w)
	_follow_groups()
	# 유도탄에만 위치열을 만든다. 호위탄 위치 보정 뒤의 실제 위치도 반영한다.
	for i in pos.size():
		if kind[i] != Kind.HOMING or grp[i] == SNIPE: continue
		var history := wake[i]
		if history.is_empty() or pos[i].distance_squared_to(history[0]) >= WAKE_SPACING * WAKE_SPACING:
			history.insert(0, pos[i])
			if history.size() > WAKE_POINTS: history.resize(WAKE_POINTS)
			var length := 0.0
			for j in range(1, history.size()):
				length += history[j - 1].distance_to(history[j])
				if length > WAKE_LENGTH:
					history.resize(j)
					break
			wake[i] = history
	return popped


## 묶음: 우두머리 둘레를 돌며 따라간다. 우두머리가 사라지면(패리·수명) 마지막 속도 그대로 흩어진다
func _follow_groups() -> void:
	var lead := {}
	for i in pos.size():
		if grp[i] > 0 and orb_r[i] <= 0.0:
			lead[grp[i]] = i
	for i in pos.size():
		if grp[i] <= 0 or orb_r[i] <= 0.0:
			continue
		if not lead.has(grp[i]) or mine[i] == 1:
			grp[i] = 0
			continue
		var j: int = lead[grp[i]]
		pos[i] = pos[j] + Vector2.from_angle(orb[i] + age[i] * ORBIT_SPIN) * orb_r[i]
		vel[i] = vel[j]


## p 에서 거리 reach 안에 있는 적 탄들의 판정 상자 (탄마다 상자를 만들지 않고 가까운 것만)
func hitboxes_near(p: Vector2, reach: float, out: Array[Dictionary]) -> void:
	for i in pos.size():
		if mine[i] == 1:
			continue
		var r: float = RADII[kind[i]]
		var contact := pos[i]
		if grp[i] == SNIPE and not wake[i].is_empty() and wake[i][0] != contact:
			contact = Geometry2D.get_closest_point_to_segment(p, wake[i][0], contact)
		if contact.distance_squared_to(p) <= (reach + r) * (reach + r):
			out.append({"id": "bolt", "pos": contact, "r": r, "push": vel[i].normalized(), "idx": i,
				"lava": kind[i] == Kind.LAVA, "small": kind[i] == Kind.SMALL, "homing": kind[i] == Kind.HOMING})


## p 둘레 r 안의 적 탄을 지운다 (동조 코어). 지운 개수
func clear_near(p: Vector2, r: float) -> int:
	var n := 0
	for i in range(pos.size() - 1, -1, -1):
		if mine[i] == 0 and kind[i] != Kind.SHELL and pos[i].distance_to(p) < r:   # 주포 탄은 받아칠 기회라 남긴다
			remove(i)
			n += 1
	return n


## 반사: p 에서 reach 안의 적 탄을 플레이어 것으로 바꿔 target 쪽으로 되돌린다. 바꾼 개수
func reflect_near(p: Vector2, reach: float, target: Vector2) -> int:
	var n := 0
	for i in pos.size():
		if mine[i] == 1 or kind[i] == Kind.LAVA:
			continue
		if pos[i].distance_to(p) <= reach + RADII[kind[i]]:
			reflect_one(i, target)
			n += 1
	return n


## 탄 하나를 플레이어 것으로 바꿔 target 쪽으로 빠르게 되돌린다 (반사 코어·반격 코어)
func reflect_one(i: int, target: Vector2) -> void:
	var g := lead_group(i)                       # 묶음의 우두머리(주포 탄)를 되돌리면 호위탄은 사라진다 (호위탄 하나면 그것만 되돌린다)
	grp[i] = 0
	mine[i] = 1
	vel[i] = (target - pos[i]).normalized() * REFLECT_SPEED
	if kind[i] == Kind.HOMING: wake[i] = PackedVector2Array([pos[i]])  # 반사 전 적색 궤적은 연결하지 않는다
	grav[i] = 0.0
	age[i] = WARMUP
	life[i] = 4.0
	remove_group(g)


## 탄 i 가 묶음의 우두머리(주포 탄)면 그 묶음 번호, 호위탄이거나 묶음이 없으면 0
func lead_group(i: int) -> int:
	return grp[i] if grp[i] > 0 and orb_r[i] <= 0.0 else 0


## 묶음 g 의 탄을 모두 지운다 (주탄이 패리되면 호위탄 고리는 사라진다). g = 0 이면 아무것도 안 한다
func remove_group(g: int) -> void:
	if g <= 0:
		return
	var k := pos.size() - 1
	while k >= 0:
		if grp[k] == g:
			remove(k)
		k -= 1


## 플레이어 것(반사된 탄)이 표적에 닿으면 지우고 [{pos, hit, dmg}] 로 돌려준다
func take_hits(boss) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var i := pos.size() - 1
	while i >= 0:
		if mine[i] == 1:
			var hit: Dictionary = boss.strike_hit(pos[i], RADII[kind[i]])
			if not hit.is_empty():
				if kind[i] == Kind.SHELL:                  # 되돌린 대구경 포탄 (탄막 요새: 반격 코어로 돌려보낸 주포 탄은 크게 들어간다)
					hit["shell"] = true
				out.append({"pos": pos[i], "hit": hit, "dmg": REFLECT_DMG[kind[i]]})
				remove(i)
		i -= 1
	return out


## 밝은 꼬리와 어두운 받침을 한 메시로 모은다. 유도탄은 실제 위치 기록을 따라 휜다.
func _draw_tails(ci: CanvasItem) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	# 잔탄이 많은 장면에서 삼각형마다 인덱스를 append하지 않도록 한 번 확보한다.
	indices.resize(pos.size() * 6 + kind.count(Kind.HOMING) * WAKE_POINTS * 12)
	var index_at := 0
	var path := PackedVector2Array()
	for i in pos.size():
		var k := kind[i]
		var d := vel[i].normalized()
		if d == Vector2.ZERO: continue
		var r: float = RADII[k]*DRAW_SCALE
		if grp[i] == SNIPE: r *= SNIPE_DRAW_SCALE
		var p0 := pos[i] - d * r * 0.65
		var half_width := r * (0.25 if k == Kind.SMALL else 0.32)
		var color := C_MINE if mine[i] == 1 else (C_SMALL if k == Kind.SMALL else (C_HOMING if k == Kind.HOMING else C_BOLT))
		color.a = 0.72 if k == Kind.SMALL else 0.82
		if k == Kind.HOMING:
			path.clear()
			path.append(pos[i])
			if grp[i] == SNIPE:
				path.append(pos[i] - d * SNIPE_WAKE_LENGTH)
			else:
				for p in wake[i]:
					if path[-1].distance_squared_to(p) > 0.25: path.append(p)
			if path.size() < 2: continue
		for layer in 2:
			var tint := Color(Color("172b3a"), 0.85) if layer == 0 else color
			var width := half_width * (1.5 if layer == 0 else 1.0)
			var base := points.size()
			if k != Kind.HOMING:
				var n := Vector2(-d.y, d.x) * width
				points.append(p0 + n)
				points.append(p0 - n)
				points.append(p0 - d * r * (1.6 if k == Kind.SMALL else 2.7))
				colors.append(tint)
				colors.append(tint)
				colors.append(Color(tint, 0.0))
				indices[index_at] = base
				indices[index_at + 1] = base + 1
				indices[index_at + 2] = base + 2
				index_at += 3
				continue
			for j in path.size():
				var t := j / float(path.size() - 1)
				var tangent := (path[mini(j + 1, path.size() - 1)] - path[maxi(j - 1, 0)]).normalized()
				var n := Vector2(-tangent.y, tangent.x) * width * (1.0 - t)
				points.append(path[j] + n)
				points.append(path[j] - n)
				var faded := Color(tint, tint.a * (1.0 - t * t))
				colors.append(faded)
				colors.append(faded)
				if j == 0: continue
				var at := base + j * 2
				indices[index_at] = at - 2
				indices[index_at + 1] = at - 1
				indices[index_at + 2] = at
				indices[index_at + 3] = at - 1
				indices[index_at + 4] = at + 1
				indices[index_at + 5] = at
				index_at += 6
	if not points.is_empty():
		indices.resize(index_at)
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), indices, points, colors)


## 잔탄 < 주탄 < 유도탄 < 패리 가능한 대구경탄. 배경 기믹 미사일은 보스 전용으로 별도 제작한다.
func draw(ci: CanvasItem) -> void:
	if pos.is_empty(): return
	if _textures.is_empty():
		for friendly in 2:
			for k in 5: _textures.append(CombatArt.projectile(k, friendly == 1))
	_draw_tails(ci)
	var blink := 0.94 + 0.06 * float(int(Time.get_ticks_msec() / 70) % 2)
	for i in pos.size():
		var k := kind[i]
		if k != Kind.SMALL and mine[i] == 0 and life[i] < END_BLINK and fmod(life[i] * END_BLINK_HZ, 1.0) < 0.45:
			continue
		var tex: Texture2D = _textures[k + (5 if mine[i] == 1 else 0)]
		var mod := Color(1, 1, 1, blink) if k == Kind.SMALL and mine[i] == 0 else Color.WHITE
		var sz: Vector2 = DRAW_SIZES[k]
		if grp[i] == SNIPE: sz *= SNIPE_DRAW_SCALE
		# 구체의 반사광은 고정하고 경로 꼬리로 진행 방향을 보여 준다.
		ci.draw_texture_rect(tex, Rect2(pos[i] - sz * 0.5, sz), false, mod)
