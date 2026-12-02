class_name InteractOutline
extends Node2D
## Contorno branco de 1 px em volta de um sprite, para dizer "dá para
## interagir com isto".
##
## Entra como filho do [Sprite2D] e desenha a silhueta dele deslocada um
## pixel para cada lado, por trás: sobra só a borda. Segue o recorte, o
## quadro e o espelhamento do sprite, então serve para peça parada e para
## personagem animado. Fica mais forte e pulsa quando [member strong].

const SHADER := preload("res://assets/shaders/silhouette.gdshader")
const OFFSETS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
const COLOR := Color(1.0, 1.0, 1.0)
## Opacidade de longe e de perto (em foco).
const FAR_ALPHA := 0.6
const NEAR_ALPHA := 1.0

## O herói está ao alcance: contorno cheio, pulsando.
var strong: bool = false

var _material: ShaderMaterial
var _time: float = 0.0


## Põe um contorno em [param sprite] (ou devolve o que já existe).
static func attach(sprite: Sprite2D) -> InteractOutline:
	for child: Node in sprite.get_children():
		if child is InteractOutline:
			return child
	var outline := InteractOutline.new()
	outline.name = "InteractOutline"
	sprite.add_child(outline)
	return outline


func _ready() -> void:
	show_behind_parent = true
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	material = _material


func _process(delta: float) -> void:
	_time += delta
	var alpha := NEAR_ALPHA * (0.8 + 0.2 * sin(_time * 6.0)) if strong else FAR_ALPHA
	_material.set_shader_parameter(&"tint", Color(COLOR, alpha))
	queue_redraw()  # o quadro do sprite pode ter mudado


func _draw() -> void:
	var sprite := get_parent() as Sprite2D
	if sprite == null or sprite.texture == null:
		return
	var source := _source(sprite)
	var texture_size := sprite.texture.get_size()
	_material.set_shader_parameter(&"region", Vector4(source.position.x / texture_size.x, source.position.y / texture_size.y,
		source.size.x / texture_size.x, source.size.y / texture_size.y))
	var at := sprite.offset - (source.size * 0.5 if sprite.centered else Vector2.ZERO)
	for shift: Vector2 in OFFSETS:
		var target := Rect2(at + shift, source.size)
		if sprite.flip_h:
			# Espelha em volta da origem do sprite, como o próprio sprite faz.
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0, 1.0))
			target.position.x = -(at.x + source.size.x) + shift.x
		draw_texture_rect_region(sprite.texture, target, source)
	draw_set_transform(Vector2.ZERO)


## Pedaço da textura que o sprite está mostrando agora.
func _source(sprite: Sprite2D) -> Rect2:
	var area := sprite.region_rect if sprite.region_enabled else Rect2(Vector2.ZERO, sprite.texture.get_size())
	if sprite.hframes > 1 or sprite.vframes > 1:
		var cell := area.size / Vector2(sprite.hframes, sprite.vframes)
		return Rect2(area.position + cell * Vector2(sprite.frame_coords), cell)
	return area
