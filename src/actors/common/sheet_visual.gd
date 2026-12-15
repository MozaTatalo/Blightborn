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
## Sombra de contato: escura e achatada sob os pés. O PixelLab desenha a vista
## lateral com um pouco de profundidade e o pé de trás fica uns pixels acima do
## da frente; a sombra assenta os dois no chão, como nos jogos do gênero.
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.62)
## Linhas da sombra (relativas aos pés) e a fração da largura de cada uma.
const SHADOW_ROWS := [[-2, 0.6], [-1, 0.85], [0, 1.0], [1, 0.85], [2, 0.55]]
## Até quantos px abaixo dos pés ainda conta como "no chão" (no ar, sem sombra).
const SHADOW_REACH := 6.0
## Folga dos lados da sombra, além da largura dos pés.
const SHADOW_MARGIN := 10.0
const FLOOR_MASK := 1 | SideView.PLATFORM_LAYER
## O piso tem uma faixa de pedra de ~4 px vista de cima: o desenho afunda até
## o meio dela, para o pé pisar NA faixa e não na borda de cima (Italo,
## 2026-12-07). Só visual; colisão e pivô não mudam.
const FOOT_SINK := 2.0

static var _feet_cache: Dictionary = {}

## Caminho da folha, sem extensão (PNG + JSON).
@export_file var sheet_path: String
## Largura da sombra de contato em px do quadro: -1 = medida dos pés no
## desenho parado, 0 = sem sombra.
@export var contact_shadow: float = -1.0

var sheet: ActorSheet
var body: Sprite2D
var overlay: CanvasOverlay

## Deformação atual do corpo; volta sozinha para (1, 1).
var squash: Vector2 = Vector2.ONE
var squash_recovery: float = 12.0
## O ator está olhando para a esquerda (quadro espelhado).
var facing_left: bool = false

var _flash: float = 0.0
var _grounded: bool = true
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
	body.position = Vector2(0.0, FOOT_SINK)
	_material = ShaderMaterial.new()
	_material.shader = FLASH_SHADER
	body.material = _material
	# Camada de luz própria dos atores: a lanterna do herói não os acende.
	body.light_mask = SideView.LIGHT_ACTORS
	add_child(body)
	overlay = CanvasOverlay.new()
	overlay.name = "Overlay"
	overlay.painter = _draw_overlay
	add_child(overlay)
	if contact_shadow < 0.0:
		contact_shadow = _feet_width() + SHADOW_MARGIN


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta / FLASH_TIME, 0.0)
	_material.set_shader_parameter(&"flash", _flash)
	squash = squash.lerp(Vector2.ONE, 1.0 - exp(-squash_recovery * delta))
	body.scale = squash * sheet.scale
	if contact_shadow > 0.0:
		_grounded = _on_ground()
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
	_material.set_shader_parameter(&"facing", -1.0 if facing_left else 1.0)
	body.offset = Vector2(sheet.pivot.x - sheet.frame_size.x if facing_left else -sheet.pivot.x, -sheet.pivot.y)


## Marcador da folha no quadro, relativo aos pés e já do lado certo.
func marker_at(marker_name: StringName, animation: StringName, frame: int) -> Vector2:
	var point := sheet.marker(marker_name, animation, frame)
	return Vector2(-point.x, point.y) if facing_left else point


func _draw() -> void:
	draw_contact_shadow()


## Sombra de contato em degraus de pixel sob os pés; some no ar.
## Subclasses que têm [method _draw] próprio chamam esta primeiro.
func draw_contact_shadow() -> void:
	if contact_shadow <= 0.0 or not _grounded:
		return
	var width := contact_shadow * sheet.scale
	for row: Array in SHADOW_ROWS:
		var span := roundf(width * float(row[1]) * 0.5) * 2.0
		draw_rect(Rect2(-span * 0.5, FOOT_SINK + float(row[0]), span, 1.0), SHADOW_COLOR)


func _on_ground() -> bool:
	if not is_inside_tree():
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -2.0),
			global_position + Vector2(0.0, SHADOW_REACH), FLOOR_MASK)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Largura dos pés no primeiro quadro parado (as 6 linhas de baixo), medida
## uma vez por folha.
func _feet_width() -> float:
	if _feet_cache.has(sheet_path):
		return _feet_cache[sheet_path]
	var width := 16.0
	var image := sheet.texture.get_image() if sheet.texture else null
	if image != null:
		if image.is_compressed():
			image.decompress()
		var region := sheet.region(&"idle", 0) if sheet.has_animation(&"idle") else Rect2(Vector2.ZERO, sheet.frame_size)
		var bottom := int(region.position.y + sheet.pivot.y)
		var left := INF
		var right := -INF
		for y in range(maxi(bottom - 6, int(region.position.y)), mini(bottom, int(region.end.y))):
			for x in range(int(region.position.x), int(region.end.x)):
				if image.get_pixel(x, y).a > 0.5:
					left = minf(left, x)
					right = maxf(right, x)
		if right >= left:
			width = right - left + 1.0
	_feet_cache[sheet_path] = width
	return width


## Sombra elíptica no chão. Chame de dentro de [method _draw].
func draw_shadow(radius: float, alpha: float = 0.5) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, radius, Color(0, 0, 0, alpha))
	draw_set_transform(Vector2.ZERO)


## Para as subclasses: desenha por cima do sprite, usando [param canvas].
func _draw_overlay(_canvas: CanvasItem) -> void:
	pass
