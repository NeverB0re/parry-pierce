extends CanvasGroup
## 전투 도트 판: 안에 든 그림(공격 예고·탄·효과·기체)을 보스와 같은 도트 격자와 공용 팔레트로 찍는다 (docs/ART_PIXEL.md)
## 옅은 색(바둑판)을 가려내려면 project.godot 의 viewport/transparent_background 가 켜져 있어야 한다: 꺼지면 화면 버퍼의 투명도가 2비트뿐이라 옅은 칸이 통째로 칠해진다


var follow: Node2D = null            # 정하면 격자의 한 칸 가운데가 늘 이 노드의 위치다 (기체 둘레 고리가 기체와 한 도트도 어긋나지 않게)


func _init() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/dot_layer.gdshader")
	m.set_shader_parameter("palette", preload("res://art/pixel/palette.png"))
	material = m
	RenderingServer.frame_pre_draw.connect(func(): m.set_shader_parameter("anchor", anchor()))


## 격자에서 칸과 칸 사이 모서리 하나의 월드 위치
func anchor() -> Vector2:
	return follow.position - Vector2(0.5, 0.5) / 0.27 if follow != null else Vector2.ZERO
