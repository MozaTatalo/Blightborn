class_name ParticleBurst
extends Node2D
## Rajada de partículas de pixel, simulada à mão.
##
## Cada partícula tem posição no chão e altura: ela voa, cai e some (ou mancha
## o chão). É simples de propósito: dá o visual "pixel" sem texturas e respeita
## a perspectiva isométrica. Remove a si mesmo quando acaba.

## Se true, ignora a luz da cena (faíscas e brasas brilham no escuro).
var unshaded: bool = false:
	set(value):
		unshaded = value
		if value:
			var mat := CanvasItemMaterial.new()
			mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			material = mat
## Se definido (alpha > 0), partículas mancham o chão ao pousar.
var stain_color: Color = Color(0, 0, 0, 0)

var _color: Color
var _gravity: float = 0.0
var _ground: PackedVector2Array = []
var _velocity: PackedVector2Array = []
var _height: PackedFloat32Array = []
var _rise: PackedFloat32Array = []
var _life: PackedFloat32Array = []
var _life_max: PackedFloat32Array = []


## Solta [param count] partículas.
## [param direction]: direção em tela (zero = todas as direções).
## [param spread]: abertura em radianos para cada lado.
## [param speed]/[param rise]/[param life]: faixas (mín, máx).
## [param gravity]: negativa faz subir (brasas).
func emit(
	count: int, color: Color, direction: Vector2, spread: float,
	speed: Vector2, rise: Vector2, gravity: float, life: Vector2,
) -> void:
	_color = color
	_gravity = gravity
	var base_angle := direction.angle() if not direction.is_zero_approx() else 0.0
	for i: int in count:
		var angle := base_angle + randf_range(-spread, spread)
		var dir := Vector2.from_angle(angle)
		dir.y *= 0.5  # achata para o plano iso
		_ground.append(Vector2.ZERO)
		_velocity.append(dir * randf_range(speed.x, speed.y))
		_height.append(randf_range(6.0, 16.0) if gravity > 0.0 else 2.0)
		_rise.append(randf_range(rise.x, rise.y))
		var lifetime := randf_range(life.x, life.y)
		_life.append(lifetime)
		_life_max.append(lifetime)


func _process(delta: float) -> void:
	var i := _life.size() - 1
	while i >= 0:
		_life[i] -= delta
		_ground[i] += _velocity[i] * delta
		_velocity[i] *= maxf(1.0 - 3.0 * delta, 0.0)
		_height[i] += _rise[i] * delta
		_rise[i] -= _gravity * delta
		var landed := _gravity > 0.0 and _height[i] <= 0.0
		if landed and stain_color.a > 0.0:
			Vfx.stain(global_position + _ground[i], randf_range(1.0, 2.5), stain_color)
		if landed or _life[i] <= 0.0:
			_remove(i)
		i -= 1
	if _life.is_empty():
		queue_free()
	queue_redraw()


func _draw() -> void:
	for i: int in _life.size():
		var color := _color
		color.a *= clampf(_life[i] / _life_max[i] * 2.0, 0.0, 1.0)
		var pos := (_ground[i] + Vector2(0.0, -_height[i])).round()
		draw_rect(Rect2(pos, Vector2(1, 1) if i % 3 else Vector2(2, 2)), color)


func _remove(index: int) -> void:
	_ground.remove_at(index)
	_velocity.remove_at(index)
	_height.remove_at(index)
	_rise.remove_at(index)
	_life.remove_at(index)
	_life_max.remove_at(index)
