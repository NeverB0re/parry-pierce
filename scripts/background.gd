extends Node2D
const FortressStageArt := preload("res://scripts/fortress_stage_art.gd")
const ObserverStageArt := preload("res://scripts/observer_stage_art.gd")
const KrakenStageArt := preload("res://scripts/kraken_stage_art.gd")
## 실크송풍 원경. 패럴랙스 층마다 한 번만 그려 두고, 매 프레임에는 위치만 옮긴다 (모바일 성능).
## 카메라 중심(cam)에 패럴랙스 계수를 곱해 이동. 떠다니는 먼지만 매 프레임 그린다.

var cam := Vector2.ZERO
var t := 0.0
var spires: Array[Vector3] = []     # x, 폭, 높이
var chains: Array[Vector2] = []     # x, 길이
var arches: Array[Vector2] = []     # x, 폭
var motes: Array[Vector3] = []      # x, y, 속도
var orbit := false                  # 궤도 무대 (결계 위성): 폐허 대신 우주·별·행성
var fortress := false
var kraken := false
var observer := false               # 1스테이지 전용 도트 폐허. 패럴랙스·오브젝트 수는 유지한다.
var stars: Array[Vector3] = []      # x, y, 밝기 (궤도)

var sky_low: Node2D
var sky_high: Node2D
var far: Node2D                     # 첨탑 (0.15)
var mid: Node2D                     # 아치 (0.35)
var near: Node2D                    # 사슬 (0.5)
var dust: Node2D                    # 먼지 (0.7, 매 프레임)


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var x := -2200.0
	while x < 2200.0:
		spires.append(Vector3(x, rng.randf_range(60, 160), rng.randf_range(500, 1500)))
		x += rng.randf_range(90, 260)
	for i in 18:
		chains.append(Vector2(rng.randf_range(-1800, 1800), rng.randf_range(300, 1100)))
	x = -2400.0
	while x < 2400.0:
		arches.append(Vector2(x, rng.randf_range(260, 420)))
		x += rng.randf_range(500, 800)
	for i in 36:
		motes.append(Vector3(rng.randf_range(0, 1), rng.randf_range(0, 1), rng.randf_range(0.2, 1.0)))
	for i in 220:
		stars.append(Vector3(rng.randf_range(-2600, 2600), rng.randf_range(-2600, 900), rng.randf_range(0.2, 1.0)))

	sky_low = _layer_node()
	sky_high = _layer_node()
	far = _layer_node()
	mid = _layer_node()
	near = _layer_node()
	dust = _layer_node()
	sky_low.draw.connect(_draw_sky.bind(sky_low, false))
	sky_high.draw.connect(_draw_sky.bind(sky_high, true))
	far.draw.connect(_draw_far.bind(far))
	mid.draw.connect(_draw_mid.bind(mid))
	near.draw.connect(_draw_near.bind(near))
	dust.draw.connect(_draw_dust.bind(dust))
	get_viewport().size_changed.connect(_on_resized)


## 무대 바꾸기 (main.gd 가 스테이지를 시작할 때)
func set_orbit(v: bool) -> void:
	if orbit == v:
		return
	orbit = v
	for n in [sky_low, sky_high, far, mid, near]:
		n.queue_redraw()

func set_observer(v: bool) -> void:
	if observer == v: return
	observer = v
	if v: ObserverStageArt.warm()
	for n in [sky_low,sky_high,far,mid,near]:
		n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		n.queue_redraw()


func set_fortress(v: bool) -> void:
	if fortress==v: return
	fortress=v
	if v: FortressStageArt.warm()
	for n in [sky_low,sky_high,far,mid,near]:
		n.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		n.queue_redraw()


func set_kraken(enabled: bool) -> void:
	if kraken == enabled:
		return
	kraken = enabled
	if kraken:
		KrakenStageArt.warm()
	for layer in [sky_low, sky_high, far, mid, near]:
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		layer.queue_redraw()


func _layer_node() -> Node2D:
	var n := Node2D.new()
	add_child(n)
	return n


func _on_resized() -> void:
	sky_low.queue_redraw()
	sky_high.queue_redraw()


func _process(delta: float) -> void:
	t += delta
	var s := get_viewport_rect().size
	sky_high.modulate.a = clampf(-cam.y / 2800.0, 0.0, 1.0)   # 높이 올라갈수록 밝은 푸른 안개
	far.position = -cam * 0.15 + s * 0.5
	mid.position = -cam * 0.35 + s * 0.5
	near.position = -cam * 0.5 + s * 0.5
	dust.queue_redraw()


## 하늘 그라데이션(낮은 팔레트 위에 높은 팔레트를 알파로 겹침) + 빛줄기
func _draw_sky(n: Node2D, high: bool) -> void:
	var s := get_viewport_rect().size
	if orbit:
		if not high:
			_draw_space(n, s)
		return
	var top := Color(0.24, 0.29, 0.35) if high else Color(0.17, 0.21, 0.27)
	var bot := Color(0.14, 0.17, 0.22) if high else Color(0.08, 0.10, 0.13)
	if observer:
		top = Color("1b303c") if high else Color("102330")
		bot = Color("102330") if high else Color("0b1923")
	if fortress:
		top=Color("172f3a") if high else Color("10232d")
		bot=Color("10232d") if high else Color("0b1824")
	if kraken:
		top = Color("2a3944") if high else Color("202e39")
		bot = Color("34434e") if high else Color("293843")
	n.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]),
		PackedColorArray([top, top, bot, bot]))
	if high or kraken:
		return
	for i in 5:
		var bx := fmod(i * 410.0 + 4000.0, s.x + 600.0) - 300.0
		var w := 60.0 + 40.0 * sin(i * 1.7)
		var a := 0.04
		n.draw_polygon(PackedVector2Array([Vector2(bx, 0), Vector2(bx + w, 0), Vector2(bx + w + 380, s.y), Vector2(bx + 380, s.y)]),
			PackedColorArray([Color(0.8, 0.85, 0.9, a), Color(0.8, 0.85, 0.9, a), Color(0.8, 0.85, 0.9, 0), Color(0.8, 0.85, 0.9, 0)]))


func _draw_far(n: Node2D) -> void:
	if orbit:                                          # 먼 별 (천천히 흐른다)
		for st in stars:
			n.draw_rect(Rect2(st.x, st.y, 3, 3), Color(0.85, 0.9, 1.0, 0.25 + 0.6 * st.z))
		return
	if kraken:
		KrakenStageArt.draw(n, "recess", Rect2(-930, -950, 1860, 1270), Color(1.0, 1.0, 1.0, 0.68))
		for x in [-790.0, 395.0]:
			KrakenStageArt.draw(n, "bridge", Rect2(x, -470, 395, 65))
		return
	if fortress:
		for sp in spires:
			var size := FortressStageArt.size_at_width("factory",sp.y*4)
			FortressStageArt.draw(n,"factory",Rect2(Vector2(sp.x-size.x*0.5,350-sp.z*0.6),size),Color(0.62,0.67,0.7))
		return
	if observer:
		for sp in spires:
			var w := sp.y*0.5
			var h := sp.z*0.6
			ObserverStageArt.draw(n,"spire",Rect2(sp.x-w,350-h-110-w,w*2,h+510+w),Color(0.7,0.7,0.7))
		return
	var far_c := Color(0.2, 0.24, 0.3)
	for sp in spires:
		var base := Vector2(sp.x, 350)
		var w := sp.y * 0.5
		var h := sp.z * 0.6
		var pts := PackedVector2Array([
			base + Vector2(-w, 400), base + Vector2(-w, -h), base + Vector2(-w * 0.4, -h - 40),
			base + Vector2(0, -h - 110 - w), base + Vector2(w * 0.4, -h - 40), base + Vector2(w, -h), base + Vector2(w, 400)])
		n.draw_colored_polygon(pts, far_c)
		for j in 3:
			var wy := base.y - h * (0.3 + j * 0.2)
			n.draw_rect(Rect2(base.x - 3, wy, 6, 16), Color(0.55, 0.6, 0.62, 0.12))


func _draw_mid(n: Node2D) -> void:
	if orbit:
		return
	if kraken:
		for x in [-760.0, -435.0, 395.0, 720.0]:
			KrakenStageArt.draw(n, "rib", Rect2(x, -1520, 52, 2120), Color(0.77, 0.81, 0.84))
		return
	if fortress:
		for ar in arches:
			var size := FortressStageArt.size_at_width("gantry",ar.y*3.5)
			FortressStageArt.draw(n,"gantry",Rect2(Vector2(ar.x-size.x*0.5,-900-ar.y*0.1),size),Color(0.72,0.76,0.78))
		return
	if observer:
		for ar in arches:
			ObserverStageArt.draw(n,"arch",Rect2(ar.x-ar.y*0.75,-900-ar.y*0.45,ar.y*1.5,2000))
		return
	var mid_c := Color(0.13, 0.16, 0.2)
	for ar in arches:
		var base := Vector2(ar.x, 500)
		var w := ar.y
		n.draw_rect(Rect2(base.x - w * 0.5, base.y - 1400, 70, 1900), mid_c)
		n.draw_rect(Rect2(base.x + w * 0.5 - 70, base.y - 1400, 70, 1900), mid_c)
		var arc := PackedVector2Array()
		for j in 17:
			var a := PI + PI * j / 16.0
			arc.append(Vector2(base.x + cos(a) * w * 0.5, base.y - 1400 + sin(a) * w * 0.45))
		arc.append(Vector2(base.x + w * 0.5, base.y - 1400 - w * 0.6))
		arc.append(Vector2(base.x - w * 0.5, base.y - 1400 - w * 0.6))
		n.draw_colored_polygon(arc, mid_c)


func _draw_near(n: Node2D) -> void:
	if orbit or kraken:
		return
	for ch in chains:
		var top_p := Vector2(ch.x, -1900)
		var end_p := top_p + Vector2(0, ch.y)
		if fortress:
			FortressStageArt.pipe(n,Vector2(ch.x,-1900),ch.y)
			continue
		if observer:
			ObserverStageArt.draw(n,"chain",Rect2(ch.x-8,-1900,16,ch.y),Color(0.65,0.65,0.65))
			continue
		n.draw_line(top_p, end_p, Color(0.1, 0.12, 0.15), 3.0)
		n.draw_circle(end_p, 10.0, Color(0.1, 0.12, 0.15))


## 우주: 짙은 남색 그라데이션 + 아래로 행성 곡면(대기 띠가 빛난다) + 먼 성운
func _draw_space(n: Node2D, s: Vector2) -> void:
	var top := Color(0.02, 0.025, 0.06)
	var bot := Color(0.05, 0.07, 0.14)
	n.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]), PackedColorArray([top, top, bot, bot]))
	for i in 3:                                        # 성운
		var c := Vector2(s.x * (0.2 + 0.3 * i), s.y * (0.25 + 0.1 * (i % 2)))
		n.draw_circle(c, s.x * 0.22, Color(0.35, 0.12, 0.4, 0.05))
		n.draw_circle(c + Vector2(40, 20), s.x * 0.12, Color(0.2, 0.35, 0.6, 0.05))
	var pr := s.x * 1.6                                # 행성: 화면 아래에 걸린 큰 원의 윗부분
	var pc := Vector2(s.x * 0.5, s.y + pr - s.y * 0.16)
	n.draw_circle(pc, pr + 26.0, Color(0.35, 0.6, 1.0, 0.18))
	n.draw_circle(pc, pr + 10.0, Color(0.5, 0.75, 1.0, 0.3))
	n.draw_circle(pc, pr, Color(0.06, 0.1, 0.18))
	n.draw_arc(pc, pr, PI * 1.25, PI * 1.75, 96, Color(0.6, 0.85, 1.0, 0.7), 3.0)


## 떠다니는 먼지 (화면 순환): 작은 사각형으로 그려 호출 비용을 줄인다
func _draw_dust(n: Node2D) -> void:
	var s := get_viewport_rect().size
	for m in motes:
		var px := fposmod(m.x * (s.x + 100) - cam.x * 0.7 * m.z + sin(t * 0.5 + m.y * 9.0) * 20.0, s.x + 100) - 50
		var py := fposmod(m.y * (s.y + 100) - cam.y * 0.7 * m.z - t * 14.0 * m.z, s.y + 100) - 50
		var d := 2.0 + m.z * 2.6
		var color := Color(0.46,0.54,0.56,0.06+0.12*m.z) if (observer or fortress) and not orbit else Color(0.85,0.9,0.95,0.12+0.25*m.z)
		n.draw_rect(Rect2(px - d * 0.5, py - d * 0.5, d, d), color)
