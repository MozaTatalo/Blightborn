class_name AshGhostFx
extends Node2D
## S · Passo de Cinza: o vulto que fica onde o herói sumiu e se desfaz em
## cinza (ver ash_ghost.gdshader). Recebe o quadro que ele mostrava na hora
## ([method HeroSpriteVisual.ghost_frame]). Só efeito; some sozinho.

const SHADER := preload("res://src/vfx/ash_ghost.gdshader")
const LIFE := 0.42

## Folha do herói, o retângulo do quadro e se ele olhava para a esquerda.
var texture: Texture2D
var region: Rect2
var left: bool = false
## Pivô (pés) e tamanho do quadro na tela.
var pivot: Vector2
var size: Vector2
## Cor da brasa na borda do que some.
var ember: Color = Color(1.0, 0.50, 0.14)

var _time: float = 0.0
var _material: ShaderMaterial


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter(&"ember", ember)
	if texture != null:
		var sheet := texture.get_size()
		_material.set_shader_parameter(&"region", Vector4(region.position.x / sheet.x, region.position.y / sheet.y,
			region.size.x / sheet.x, region.size.y / sheet.y))
	material = _material
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_time += delta
	if _time >= LIFE:
		queue_free()
		return
	_material.set_shader_parameter(&"progress", _time / LIFE)
	queue_redraw()


func _draw() -> void:
	if texture == null:
		return
	var at := -pivot
	var target := Rect2(at, size)
	if left:
		target = Rect2(at.x + 2.0 * pivot.x - size.x, at.y, -size.x, size.y)
	draw_texture_rect_region(texture, target, region)
