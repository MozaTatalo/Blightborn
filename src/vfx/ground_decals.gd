class_name GroundDecals
extends Node2D
## Manchas no chão (sangue, ácido, fuligem). Cada uma fica [constant LIFE]
## segundos e some aos poucos no fim (pedido do Italo: a mancha tem que
## existir, mas não ficar para sempre). Mantém no máximo [member max_stains].
##
## A mancha é vista de lado: uma poça rasa sobre o piso, desenhada linha a
## linha para ter a borda irregular de pixel art, com uns respingos ao lado.

## Quanto tempo a mancha fica no chão, do nascer ao sumir de vez.
const LIFE := 5.0
## Os últimos segundos da vida, em que ela vai ficando transparente.
const FADE := 2.0
## Altura da poça em relação ao raio (vista de lado, quase um risco).
const SQUASH := 0.22
## Manchas menores que isto são só um ponto (respingo de partícula).
const SPECK := 3.0

@export var max_stains: int = 400

var _positions: PackedVector2Array = []
var _radii: PackedFloat32Array = []
var _colors: PackedColorArray = []
var _born: PackedFloat32Array = []
var _seeds: PackedInt32Array = []
var _clock: float = 0.0


func _ready() -> void:
	add_to_group(&"ground_decals")
	set_process(not _positions.is_empty())


func add_stain(at: Vector2, radius: float, color: Color) -> void:
	_positions.append(to_local(at).round())
	_radii.append(radius)
	_colors.append(color.darkened(randf_range(0.0, 0.3)))
	_born.append(_clock)
	_seeds.append(randi())
	if _positions.size() > max_stains:
		_drop_first(1)
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	# As manchas entram em ordem de idade: as vencidas estão sempre na frente.
	var expired := 0
	while expired < _born.size() and _clock - _born[expired] >= LIFE:
		expired += 1
	if expired > 0:
		_drop_first(expired)
	if _positions.is_empty():
		set_process(false)
	queue_redraw()


func _drop_first(count: int) -> void:
	_positions = _positions.slice(count)
	_radii = _radii.slice(count)
	_colors = _colors.slice(count)
	_born = _born.slice(count)
	_seeds = _seeds.slice(count)


func _draw() -> void:
	for i: int in _positions.size():
		var age := _clock - _born[i]
		var alpha := clampf((LIFE - age) / FADE, 0.0, 1.0)
		if alpha <= 0.0:
			continue
		var color := Color(_colors[i], _colors[i].a * alpha)
		_draw_stain(_positions[i], _radii[i], color, _seeds[i])


## Uma poça: linhas de 1 px com largura de elipse e a borda mexida pelo
## sorteio da própria mancha (o mesmo desenho a vida toda), um brilho fino
## na linha de cima e dois respingos soltos ao lado.
func _draw_stain(at: Vector2, radius: float, color: Color, stain_seed: int) -> void:
	if radius < SPECK:
		draw_rect(Rect2(at.x - roundf(radius), at.y, maxf(roundf(radius * 2.0), 1.0), 1.0), color)
		return
	var half := maxi(int(roundf(radius * SQUASH)), 1)
	for row: int in range(-half, half + 1):
		var reach := radius * sqrt(maxf(1.0 - pow(float(row) / (float(half) + 0.5), 2.0), 0.0))
		var left := roundf(reach * (0.82 + 0.18 * _noise(stain_seed, row * 2)))
		var right := roundf(reach * (0.82 + 0.18 * _noise(stain_seed, row * 2 + 1)))
		draw_rect(Rect2(at.x - left, at.y + float(row), left + right, 1.0), color)
	# Brilho molhado: um risco mais claro logo abaixo da borda de cima.
	var shine := roundf(radius * 0.45)
	draw_rect(Rect2(at.x - shine + roundf(radius * 0.2 * (_noise(stain_seed, 40) - 0.5)), at.y - float(half) + 1.0, shine, 1.0),
			Color(color.lightened(0.22), color.a * 0.8))
	for drop: int in 2:
		var side := -1.0 if drop == 0 else 1.0
		var away := roundf(radius * (1.15 + 0.5 * _noise(stain_seed, 50 + drop)))
		var width := 1.0 + roundf(2.0 * _noise(stain_seed, 60 + drop))
		draw_rect(Rect2(at.x + side * away, at.y + float(half) - 1.0, width, 1.0), color)


## Número de 0 a 1 que depende só da mancha e do [param slot].
func _noise(stain_seed: int, slot: int) -> float:
	return float(absi(hash(Vector2i(stain_seed, slot))) % 1000) / 999.0
