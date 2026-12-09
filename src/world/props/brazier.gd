class_name Brazier
extends Node2D
## Fogo fixo do cenário (braseiro, fogueira): base do atlas de props, chama
## animada, clarão e brasas de vez em quando. A cena define a base e a
## altura da chama.
##
## O fogo é montado em camadas, de trás para a frente: a peça inteira (com
## o fundo e o miolo do recipiente), a chama, a frente do recipiente (da
## borda para baixo, ver [member rim_height]) e o clarão somado por cima.
## Assim a chama nasce de dentro, mas passa na frente do que fica atrás dela.

const FLAME_FRAMES := 12
const FLAME_FPS := 12.0

## Peça do atlas usada como base.
@export var base_prop: StringName = &"brazier"
## Altura (px) de onde saem as brasas.
@export var ember_height: float = 22.0
## Altura (px) da borda do recipiente acima do chão: dali para baixo a peça
## cobre a chama. 0 = a chama fica toda na frente da peça.
@export var rim_height: float = 0.0

## Aceso ou apagado (fogueira que a região ainda não acendeu): apagado some
## a chama, o clarão e a luz, e fica só a lenha.
var lit: bool = true:
	set(value):
		lit = value
		_show_fire()

@onready var _flame: Sprite2D = $Flame
@onready var _glow: Sprite2D = get_node_or_null(^"Glow") as Sprite2D

var _time: float = 0.0
var _ember_left: float = 0.0
var _glow_scale := Vector2.ONE
var _glow_alpha: float = 1.0


func _ready() -> void:
	_time = randf() * 10.0
	var catalog := PropCatalog.shared()
	var base := catalog.make_sprite(base_prop)
	add_child(base)
	move_child(base, 0)
	if rim_height > 0.0:
		# A frente do recipiente: a mesma peça, só da borda para baixo.
		var front := catalog.make_sprite(base_prop)
		var cut: float = maxf(catalog.prop_height(base_prop) - rim_height, 0.0)
		front.region_rect.position.y += cut
		front.region_rect.size.y -= cut
		front.offset.y += cut
		add_child(front)
		move_child(front, _flame.get_index() + 1)
	if _glow:
		_glow_scale = _glow.scale
		_glow_alpha = _glow.modulate.a
	_show_fire()


func _show_fire() -> void:
	if not is_node_ready():
		return
	_flame.visible = lit
	if _glow:
		_glow.visible = lit
	var light := get_node_or_null(^"Fire") as CanvasItem
	if light:
		light.visible = lit


func _process(delta: float) -> void:
	if not lit:
		return
	_time += delta
	_flame.frame = int(_time * FLAME_FPS) % FLAME_FRAMES
	if _glow:
		# O clarão respira com a chama, sem ritmo certo.
		var breath := 0.5 + 0.5 * sin(_time * 9.0) * sin(_time * 3.7 + 1.3)
		_glow.scale = _glow_scale * (0.92 + 0.14 * breath)
		_glow.modulate.a = _glow_alpha * (0.8 + 0.2 * breath)
	_ember_left -= delta
	if _ember_left <= 0.0:
		_ember_left = randf_range(0.25, 0.8)
		Vfx.embers(global_position + Vector2(randf_range(-3.0, 3.0), -ember_height))
