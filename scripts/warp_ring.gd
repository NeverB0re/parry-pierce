extends BackBufferCopy
## 투명한 왜곡 고리 판: 보스가 warp_rings() 로 알려 준 고리 자리의 그림만 살짝 밀어 보여 준다.
## 보스 바로 위, 공격 예고·탄·기체보다 아래에 두어 피해야 할 것은 일그러지지 않는다

const U := 1.0 / 0.27
const MARGIN := 8.0                  # 고리 바깥 여유 (칸): 두께와 미는 거리

var main
var _view := Node2D.new()
var _box := Rect2()


func _init() -> void:
	copy_mode = COPY_MODE_VIEWPORT       # RECT 는 gl_compatibility 에서 검게 읽힌다. 고리가 있을 때만 켜지므로 부담은 짧다
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/dot_warp.gdshader")
	m.set_shader_parameter("palette", preload("res://art/pixel/palette.png"))
	_view.material = m
	_view.draw.connect(func() -> void: _view.draw_rect(_box, Color.WHITE))
	add_child(_view)


func _process(_dt: float) -> void:
	var rings: Array[Vector4] = main.boss.warp_rings()
	visible = not rings.is_empty()
	if not visible:
		return
	var send: Array[Vector4] = []
	_box = Rect2()
	for r in rings:
		var half := Vector2.ONE * (r.z + MARGIN * U)
		var box := Rect2(Vector2(r.x, r.y) - half, half * 2.0)
		_box = box if send.is_empty() else _box.merge(box)
		send.append(Vector4(r.x / U, r.y / U, r.z / U, r.w))
	while send.size() < 2:
		send.append(Vector4.ZERO)
	_view.material.set_shader_parameter("rings", send)
	_view.queue_redraw()
