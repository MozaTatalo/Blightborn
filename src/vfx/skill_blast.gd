class_name SkillBlast
extends Node2D
## Clarão de habilidade: uma luz colorida que estoura no chão, um disco que
## se abre e raios curtos saindo do centro. Marca a área de um acerto.
##
## A luz é o que faz o efeito ler no escuro da arena: ela ilumina o chão e
## quem está por perto com a cor da classe por um instante.

const RAYS := 9

var color: Color = Color.WHITE
var radius: float = 30.0
var duration: float = 0.28
## Acerto pesado: mais luz e raios mais longos.
var heavy: bool = false

var _time: float = 0.0
var _light: PointLight2D
var _seed: float = 0.0


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	_seed = randf() * TAU
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color.BLACK)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	_light = PointLight2D.new()
	_light.texture = texture
	_light.color = color
	_light.position = Vector2(0, -8)
	var reach := radius * 1.9 + 24.0
	_light.scale = Vector2(reach / 32.0, reach / 32.0 * 0.62)
	add_child(_light)


func _process(delta: float) -> void:
	_time += delta
	if _time >= duration:
		queue_free()
		return
	_light.energy = (2.6 if heavy else 1.7) * pow(1.0 - _time / duration, 1.5)
	queue_redraw()


func _draw() -> void:
	var t := _time / duration
	var grow := 1.0 - pow(1.0 - t, 3.0)
	var fade := 1.0 - t
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, radius * (0.35 + 0.65 * grow), Color(color, 0.30 * fade))
	draw_arc(Vector2.ZERO, radius * (0.35 + 0.65 * grow), 0.0, TAU, 40, Color(color, 0.95 * fade), 3.0 if heavy else 2.0)
	draw_arc(Vector2.ZERO, radius * 0.6 * grow, 0.0, TAU, 28, Color(1, 1, 1, 0.5 * fade), 1.0)
	for index: int in RAYS:
		var angle := _seed + TAU * float(index) / RAYS
		var dir := Vector2.from_angle(angle)
		var from := dir * radius * (0.25 + 0.55 * grow)
		var to := dir * radius * (0.55 + (0.75 if heavy else 0.55) * grow)
		draw_line(from, to, Color(color.lerp(Color.WHITE, 0.5), 0.8 * fade), 1.0)
