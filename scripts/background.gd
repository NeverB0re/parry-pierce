extends Node2D
## 외곽선 없는 저대비 도트 배경(4구역: 폐허·궤도·지핵·폭풍권) + 미세 패럴랙스 + 떠다니는 먼지.
## 카메라 중심(cam)에 아주 약한 패럴랙스 계수를 곱해 원경 깊이감을 주며, 탄막·보스보다 항상 낮은 명도를 유지한다.

const BG_PATHS := {
	"ruins": "res://art/pixel/bg_ruins.png",
	"orbit": "res://art/pixel/bg_orbit.png",
	"reactor": "res://art/pixel/bg_reactor.png",
	"storm": "res://art/pixel/bg_storm.png",
}

var cam := Vector2.ZERO
var t := 0.0
var motes: Array[Vector3] = []      # x, y, 속도
var orbit := false                  # 하위 호환 플래그 (궤도 무대 여부)
var biome := "ruins"
var bg_tint := Color.WHITE
var _tex_cache: Dictionary = {}
var _tex: Texture2D = null

var backdrop: Node2D                # 도트 원경 (NEAREST 필터, 미세 패럴랙스)
var dust: Node2D                    # 떠다니는 먼지·불티 (매 프레임, 극저명도)


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 36:
		motes.append(Vector3(rng.randf_range(0, 1), rng.randf_range(0, 1), rng.randf_range(0.2, 1.0)))

	backdrop = _layer_node()
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dust = _layer_node()
	backdrop.draw.connect(_draw_backdrop.bind(backdrop))
	dust.draw.connect(_draw_dust.bind(dust))
	_load_biome_tex(biome)
	get_viewport().size_changed.connect(_on_resized)


## 구역별 도트 배경 전환 (main.gd 가 스테이지를 시작할 때 호출)
func set_biome(name: String, tint := Color.WHITE) -> void:
	var next := name if BG_PATHS.has(name) else "ruins"
	if biome == next and bg_tint.is_equal_approx(tint) and _tex != null:
		return
	biome = next
	orbit = (biome == "orbit")
	bg_tint = tint
	_load_biome_tex(biome)
	if backdrop != null:
		backdrop.queue_redraw()


## 하위 호환: 기존 궤도 전환 호출 유지
func set_orbit(v: bool) -> void:
	set_biome("orbit" if v else "ruins", Color.WHITE)


func _load_biome_tex(name: String) -> void:
	if _tex_cache.has(name):
		_tex = _tex_cache[name]
		return
	var path: String = BG_PATHS.get(name, BG_PATHS["ruins"])
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null and name != "ruins" and ResourceLoader.exists(BG_PATHS["ruins"]):
		tex = load(BG_PATHS["ruins"]) as Texture2D
	_tex_cache[name] = tex
	_tex = tex


func _layer_node() -> Node2D:
	var n := Node2D.new()
	add_child(n)
	return n


func _on_resized() -> void:
	if backdrop != null:
		backdrop.queue_redraw()


func _process(delta: float) -> void:
	t += delta
	backdrop.queue_redraw()
	dust.queue_redraw()


## 도트 배경: 화면 비율에 맞춰 빈틈없이 채우고(12% 여유), 카메라 이동에 맞춰 부드럽게 패럴랙스
func _draw_backdrop(n: Node2D) -> void:
	var s := get_viewport_rect().size
	if _tex == null:
		n.draw_rect(Rect2(Vector2.ZERO, s), Color(0.06, 0.08, 0.11))
		return
	var ts := _tex.get_size()
	if ts.x <= 0.0 or ts.y <= 0.0:
		return
	var sc := maxf(s.x / ts.x, s.y / ts.y) * 1.12
	var draw_sz := ts * sc
	var max_off := (draw_sz - s) * 0.5
	var par := Vector2(
		clampf(-cam.x * 0.035, -max_off.x, max_off.x),
		clampf((-cam.y - 360.0) * 0.025, -max_off.y, max_off.y)
	)
	var pos := ((s - draw_sz) * 0.5 + par).round()
	n.draw_texture_rect(_tex, Rect2(pos, draw_sz.round()), false, bg_tint)


## 떠다니는 먼지·불티 (화면 순환): 탄보다 눈에 띄지 않게 적고 어둡게
func _draw_dust(n: Node2D) -> void:
	var s := get_viewport_rect().size
	var base_c := Color(0.60, 0.66, 0.74)
	var vx := 0.0
	var vy := -14.0
	match biome:
		"orbit":
			base_c = Color(0.62, 0.74, 0.90)
			vy = -6.0
		"reactor":
			base_c = Color(0.84, 0.54, 0.36)
			vy = -22.0
		"storm":
			base_c = Color(0.66, 0.72, 0.80)
			vx = -28.0
			vy = -10.0
	for k in range(0, motes.size(), 2):      # 절반만: 탄보다 눈에 띄지 않게 적고 어둡게
		var m: Vector3 = motes[k]
		var px := fposmod(m.x * (s.x + 100) - cam.x * 0.55 * m.z + t * vx * m.z + sin(t * 0.5 + m.y * 9.0) * 18.0, s.x + 100) - 50
		var py := fposmod(m.y * (s.y + 100) - cam.y * 0.55 * m.z + t * vy * m.z, s.y + 100) - 50
		var d := 2.0 + m.z * 2.0
		var a := (0.06 + 0.10 * m.z) if biome != "orbit" else (0.08 + 0.14 * m.z)
		n.draw_rect(Rect2(floorf(px), floorf(py), d, d), Color(base_c.r, base_c.g, base_c.b, a))
