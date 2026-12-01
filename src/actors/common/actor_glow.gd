class_name ActorGlow
extends Node2D
## A luz que um ator carrega: clarão na lanterna, nas velas ou na pústula,
## partículas subindo dela e um brilho que cresce na arma (ou na garra)
## enquanto o golpe é carregado.
##
## Não sabe nada do ator: o visual diz a cada quadro onde estão os pontos de
## luz ([member glow_at], [member weapon_at]) e quanto a arma está carregada.

enum Particles { NONE, EMBERS, SPORES }

const EMBER_INTERVAL := Vector2(0.25, 0.7)

var color: Color = Color(1.0, 0.6, 0.2)
var weapon_color: Color = Color.WHITE
## Posição do ponto de luz e da ponta da arma, em coordenadas deste nó.
var glow_at: Vector2 = Vector2.ZERO
var weapon_at: Vector2 = Vector2.ZERO
## 0 = arma apagada; 1 = golpe pesado pronto para descer.
var charge: float = 0.0
var enabled: bool = true
## Raio do clarão, em pixels.
var radius: float = 15.0
## O que sobe do ponto de luz.
var particles: Particles = Particles.EMBERS
## Falso quando o corpo esconde a chama: sobra só um resto de claridade.
var lit: bool = true

var _time: float = 0.0
var _visibility: float = 1.0
var _ember_timer: float = 0.5
var _texture: GradientTexture2D


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	_texture = _make_glow()


func _process(delta: float) -> void:
	_time += delta
	_visibility = move_toward(_visibility, 1.0 if lit else 0.25, delta * 6.0)
	if enabled:
		_ember_timer -= delta
		if _ember_timer <= 0.0:
			_ember_timer = randf_range(EMBER_INTERVAL.x, EMBER_INTERVAL.y)
			if lit and particles == Particles.EMBERS:
				Vfx.embers(global_position + glow_at, 1)
			elif lit and particles == Particles.SPORES:
				Vfx.spores(global_position + glow_at, 1)
	queue_redraw()


func _draw() -> void:
	if not enabled:
		return
	# Chama: tremula em dois ritmos para não parecer um pulso de máquina.
	var flicker := (0.8 + 0.12 * sin(_time * 11.0) + 0.08 * sin(_time * 23.7)) * _visibility
	_glow(glow_at, radius, Color(color, 0.42 * flicker))
	_glow(glow_at, radius / 3.0, Color(color.lerp(Color.WHITE, 0.5), 0.6 * flicker))
	if charge > 0.01:
		_glow(weapon_at, 6.0 + 12.0 * charge, Color(weapon_color, 0.75 * charge))
		_glow(weapon_at, 3.0 + 3.0 * charge, Color(1, 1, 1, charge))


func _glow(at: Vector2, radius: float, tint: Color) -> void:
	draw_texture_rect(_texture, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, tint)


static func _make_glow() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.4, Color(1, 1, 1, 0.35))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 32
	texture.height = 32
	return texture
