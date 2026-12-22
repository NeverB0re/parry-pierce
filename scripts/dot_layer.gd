extends CanvasGroup
## 전투 도트 판: 안에 든 그림(공격 예고·탄·효과·기체)을 보스와 같은 도트 격자와 공용 팔레트로 찍는다 (docs/ART_PIXEL.md)
## 옅은 색(바둑판)을 가려내려면 project.godot 의 viewport/transparent_background 가 켜져 있어야 한다: 꺼지면 화면 버퍼의 투명도가 2비트뿐이라 옅은 칸이 통째로 칠해진다


func _init() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/dot_layer.gdshader")
	m.set_shader_parameter("palette", preload("res://art/pixel/palette.png"))
	material = m
