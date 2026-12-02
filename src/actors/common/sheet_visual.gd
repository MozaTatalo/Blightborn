class_name SheetVisual
extends Node2D
## Base dos visuais de ator feitos com folha de sprites ([ActorSheet]).
##
## Monta três camadas: este nó desenha o que fica no chão (sombra, avisos), o
## filho Body mostra o quadro do sprite e o filho Overlay desenha o que fica
## por cima (rastro do golpe, barra de vida). Também cuida do clarão de dano e
## do esmaga/estica. As subclasses só escolhem animação e quadro.
##
## A folha é desenhada olhando para a direita; olhando para a esquerda, este
## nó espelha o quadro e os marcadores.

const FLASH_SHADER := preload("res://assets/shaders/sprite_flash.gdshader")
const FLASH_TIME := 0.12

## Caminho da folha, sem extensão (PNG + JSON).
@export_file var sheet_path: String

var sheet: ActorSheet
var body: Sprite2D
var overlay: CanvasOverlay

## Deformação atual do corpo; volta sozinha para (1, 1).
var squash: Vector2 = Vector2.ONE
var squash_recovery: float = 12.0
## O ator está olhando para a esquerda (quadro espelhado).
var facing_left: bool = false

var _flash: float = 0.0
var _material: ShaderMaterial


func _ready() -> void:
	add_to_group(GameFeel.FREEZE_GROUP)
	sheet = ActorSheet.load_sheet(sheet_path)
	body = Sprite2D.new()
	body.name = "Body"
	body.texture = sheet.texture
	body.region_enabled = true
	body.centered = false
	body.offset = -sheet.pivot
	body.scale = Vector2.ONE * sheet.scale
	_material = ShaderMaterial.new()
	_material.shader = FLASH_SHADER
	body.material = _material
	add_child(body)
	overlay = CanvasOverlay.new()
	overlay.name = "Overlay"
	overlay.painter = _draw_overlay
	add_child(overlay)


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta / FLASH_TIME, 0.0)
	_material.set_shader_parameter(&"flash", _flash)
	squash = squash.lerp(Vector2.ONE, 1.0 - exp(-squash_recovery * delta))
	body.scale = squash * sheet.scale
	queue_redraw()
	overlay.queue_redraw()


## Clarão branco de dano.
func flash() -> void:
	_flash = 1.0


## Mostra um quadro da folha, virado para o lado de [param facing] (só o
## sinal de x importa; sem componente horizontal, mantém o lado).
func show_frame(animation: StringName, frame: int, facing: Vector2) -> void:
	if absf(facing.x) > 0.01:
		facing_left = facing.x < 0.0
	body.region_rect = sheet.region(animation, frame)
	body.flip_h = facing_left
	body.offset = Vector2(sheet.pivot.x - sheet.frame_size.x if facing_left else -sheet.pivot.x, -sheet.pivot.y)


## Marcador da folha no quadro, relativo aos pés e já do lado certo.
func marker_at(marker_name: StringName, animation: StringName, frame: int) -> Vector2:
	var point := sheet.marker(marker_name, animation, frame)
	return Vector2(-point.x, point.y) if facing_left else point


## Sombra elíptica no chão. Chame de dentro de [method _draw].
func draw_shadow(radius: float, alpha: float = 0.5) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, radius, Color(0, 0, 0, alpha))
	draw_set_transform(Vector2.ZERO)


## Para as subclasses: desenha por cima do sprite, usando [param canvas].
func _draw_overlay(_canvas: CanvasItem) -> void:
	pass
