class_name HeatHazeFx
extends Node2D
## Ar tremendo de calor (ver heat_haze.gdshader) num retângulo de
## [member size] com a base em [member origin]: entra rápido, segura e some.
## Só no estilo liso dos efeitos.

const SHADER := preload("res://src/vfx/heat_haze.gdshader")

var size: Vector2 = Vector2(60.0, 120.0)
## Segundos até sumir.
var life: float = 1.0
## Força máxima (px de tela que o ar treme).
var power: float = 3.0

var _time: float = 0.0
var _material: ShaderMaterial
var _darkness: CanvasModulate
static var _white: Texture2D


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	material = _material
	_darkness = _find_darkness()


## O CanvasModulate da cena (o escuro do dia/noite), se houver.
func _find_darkness() -> CanvasModulate:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	for node: Node in scene.find_children("*", "CanvasModulate", true, false):
		return node as CanvasModulate
	return null


func _process(delta: float) -> void:
	_time += delta
	if _time >= life:
		queue_free()
		return
	var fade := clampf(_time / 0.15, 0.0, 1.0) * clampf((life - _time) / 0.4, 0.0, 1.0)
	_material.set_shader_parameter(&"strength", power * fade)
	_material.set_shader_parameter(&"tint", _darkness.color if is_instance_valid(_darkness) and _darkness.visible else Color.WHITE)
	queue_redraw()


func _draw() -> void:
	# Textura branca só para o retângulo ter UV de 0 a 1 (o shader lê a tela).
	if _white == null:
		var image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(image)
	draw_texture_rect(_white, Rect2(Vector2(-size.x * 0.5, -size.y), size), false)
