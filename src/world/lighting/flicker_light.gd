class_name FlickerLight
extends PointLight2D
## Luz de chama (lanterna, braseiro): gera a própria textura radial e tremula.
## O alcance vem de [member radius]; a poça de luz é achatada para o chão iso.

## Alcance da luz em pixels.
@export var radius: float = 90.0
## Quanto a energia oscila (0 = fixa).
@export_range(0.0, 0.5, 0.01) var flicker: float = 0.1

## Luz que pega o cenário e o próprio herói, não os bichos nem os NPCs (a
## lanterna do herói: senão parece que ele acende quem chega perto).
@export var scenery_only: bool = false

var _base_energy: float = 1.0
var _time: float = 0.0


func _ready() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color.BLACK)
	gradient.add_point(0.45, Color(0.35, 0.35, 0.35))
	var gradient_texture := GradientTexture2D.new()
	gradient_texture.gradient = gradient
	gradient_texture.width = 64
	gradient_texture.height = 64
	gradient_texture.fill = GradientTexture2D.FILL_RADIAL
	gradient_texture.fill_from = Vector2(0.5, 0.5)
	gradient_texture.fill_to = Vector2(1.0, 0.5)
	texture = gradient_texture
	scale = Vector2(radius / 32.0, radius / 32.0 * 0.62)
	_base_energy = energy
	range_item_cull_mask = SideView.LIGHT_LANTERN if scenery_only else SideView.LIGHT_ALL
	_time = randf() * 10.0


## Muda a energia de base (a tremulação continua em volta dela).
func set_base_energy(value: float) -> void:
	_base_energy = value


func _process(delta: float) -> void:
	_time += delta
	var wobble := sin(_time * 11.0) * 0.5 + sin(_time * 23.7) * 0.3 + sin(_time * 5.3) * 0.2
	energy = _base_energy * (1.0 + wobble * flicker)
