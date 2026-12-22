extends Node2D
## 보스·기체의 그림 일부를 다른 층에 대신 그리는 판 (main.gd 의 층 순서 참고)
var main: Node
var whose := "boss"                  # main 의 어느 노드인가
var paint := "draw_front"            # 그 노드의 어느 그림인가


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(_dt: float) -> void:
	var n: Node2D = main.get(whose)
	position = n.position
	visible = n.visible
	queue_redraw()


func _draw() -> void:
	main.get(whose).call(paint, self)
