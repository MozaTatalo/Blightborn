class_name StageForeground
extends CanvasLayer
## Primeiro plano do palco: mato e estacas quase pretos na beira de baixo da
## tela, andando mais rápido que a câmera. Dá profundidade e esconde a queda
## do chão. Fica acima do mundo e abaixo da HUD.

const TEXTURE := preload("res://assets/stage/fore.png")
## Quanto anda em relação à câmera (> 1 = mais perto que os atores).
const SCROLL := 1.35

var _painter: Node2D


func _ready() -> void:
	layer = 2
	_painter = Node2D.new()
	_painter.name = "Painter"
	_painter.draw.connect(_paint)
	add_child(_painter)


func _process(_delta: float) -> void:
	_painter.queue_redraw()


func _paint() -> void:
	var viewport := get_viewport()
	var camera := viewport.get_camera_2d()
	var size := viewport.get_visible_rect().size
	var center := camera.get_screen_center_position() if camera else size * 0.5
	var width := float(TEXTURE.get_width())
	var x := -fposmod(roundf(center.x * SCROLL), width)
	while x < size.x:
		_painter.draw_texture(TEXTURE, Vector2(x, size.y - TEXTURE.get_height()))
		x += width
