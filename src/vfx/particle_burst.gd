class_name ParticleBurst
extends Node2D
## Rajada de partículas de pixel, simulada à mão.
##
## Cada partícula tem posição no chão e altura: ela voa, cai e some (ou mancha
## o chão). É simples de propósito: dá o visual "pixel" sem texturas. Remove a
## si mesmo quando acaba.
##
## O chão é o de verdade: a rajada mede, ao nascer, quanto falta até o piso
## ou andaime logo abaixo ([method _floor_drop]). Solta no ar (o rastro de um
## cuspe, sangue de quem está num degrau alto), a partícula cai essa distância
## e só mancha onde há chão; sem chão por perto, some sem manchar.

## Camadas de chão: mundo (1) e andaimes (32).
const FLOOR_MASK := 1 | 32
## Até onde (px) procura chão abaixo.
const FLOOR_REACH := 400.0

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
## Pontos fofos lisos em vez de pixel (ver [method soft]).
var _soft: bool = false
## Distância (px) até o chão abaixo de onde a rajada nasceu; < 0 = sem chão.
var _drop: float = 0.0
var _gravity: float = 0.0
var _ground: PackedVector2Array = []
var _velocity: PackedVector2Array = []
var _height: PackedFloat32Array = []
var _rise: PackedFloat32Array = []
var _life: PackedFloat32Array = []
var _life_max: PackedFloat32Array = []


## Passa para pontos fofos e lisos pintados por [param painted] (material
## de rampa lisa de um elemento, ver [ElementPalette]). Chamar antes de emitir.
func soft(painted: Material) -> void:
	if painted == null:
		return
	_soft = true
	material = painted
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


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
	_drop = _floor_drop() if gravity > 0.0 else 0.0
	var base_angle := direction.angle() if not direction.is_zero_approx() else 0.0
	for i: int in count:
		var angle := base_angle + randf_range(-spread, spread)
		var dir := Vector2.from_angle(angle)
		dir.y *= 0.5  # achata para o plano iso
		_ground.append(Vector2.ZERO)
		_velocity.append(dir * randf_range(speed.x, speed.y))
		_height.append(randf_range(6.0, 16.0) + maxf(_drop, 0.0) if gravity > 0.0 else 2.0)
		_rise.append(randf_range(rise.x, rise.y))
		var lifetime := randf_range(life.x, life.y)
		if _drop > 0.0:
			# Tempo a mais para chegar ao chão lá embaixo.
			lifetime += sqrt(2.0 * _drop / gravity)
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
		if landed and stain_color.a > 0.0 and _drop >= 0.0:
			Vfx.stain(global_position + Vector2(_ground[i].x, _drop), randf_range(1.0, 2.5), stain_color)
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
		if _soft:
			# A brasa esfria: o cinza baixa e a rampa leva do branco ao vermelho.
			var left := clampf(_life[i] / _life_max[i], 0.0, 1.0)
			var heat := lerpf(0.35, 1.0, left)
			var spot := _ground[i] + Vector2(0.0, maxf(_drop, 0.0) - _height[i])
			var trail := Vector2(-_velocity[i].x, _rise[i]) * 0.05
			FlameSheets.streak(self, spot, spot + trail, 2.0 if i % 3 else 2.8, Color(heat, heat, heat, color.a))
			continue
		var pos := (_ground[i] + Vector2(0.0, maxf(_drop, 0.0) - _height[i])).round()
		draw_rect(Rect2(pos, Vector2(1, 1) if i % 3 else Vector2(2, 2)), color)


## Quanto falta (px) de onde a rajada nasceu até o chão logo abaixo.
## Negativo se não há chão ao alcance.
func _floor_drop() -> float:
	if not is_inside_tree():
		return 0.0
	var from := global_position + Vector2(0.0, -4.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, FLOOR_REACH), FLOOR_MASK)
	query.hit_from_inside = false
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return -1.0
	return maxf(hit["position"].y - global_position.y, 0.0)


func _remove(index: int) -> void:
	_ground.remove_at(index)
	_velocity.remove_at(index)
	_height.remove_at(index)
	_rise.remove_at(index)
	_life.remove_at(index)
	_life_max.remove_at(index)
