class_name AshFx
extends Node2D
## Cinza: a marca do fogo do Aurélio ("o fogo que queimou a vila"). Depois de
## todo fogo dele, flocos de cinza descem devagar, balançando e girando; no
## começo ainda têm a borda em brasa e esfriam até o cinza. Com
## [member rise] eles sobem (a carga da IV: a vila "acordando").
##
## Desenho liso (estilo liso dos efeitos, ver [ElementPalette]), com a luz
## da cena: cinza é matéria, não brilho. Some sozinho.

const EMBER := Color(1.0, 0.45, 0.12)
const ASH := Color(0.50, 0.48, 0.46)

## Quantos flocos.
var count: int = 16
## Metade da largura (px) da área onde eles nascem; altura da área.
var spread: Vector2 = Vector2(40.0, 40.0)
## Segundos parado antes de começar (deixa o fogo apagar primeiro).
var delay: float = 0.0
## Sobem em vez de cair.
var rise: bool = false
## Cor da brasa na borda, no começo (a do elemento).
var ember: Color = EMBER

var _time: float = 0.0
var _flakes: Array[PackedFloat32Array] = []


func _ready() -> void:
	for index: int in count:
		var flake := PackedFloat32Array()
		flake.resize(8)
		flake[0] = randf_range(-spread.x, spread.x)          # x
		flake[1] = -randf_range(0.0, spread.y)                # y
		flake[2] = randf_range(9.0, 22.0) * (-1.0 if rise else 1.0)  # queda (px/s)
		flake[3] = randf_range(0.0, TAU)                      # fase do balanço
		flake[4] = randf_range(-5.0, 5.0)                     # giro (rad/s)
		flake[5] = randf_range(0.9, 2.2)                      # tamanho
		flake[6] = randf_range(1.3, 2.6)                      # vida (s)
		flake[7] = randf_range(0.0, 0.5)                      # atraso próprio
		_flakes.append(flake)


func _process(delta: float) -> void:
	_time += delta
	if _time > delay + 3.2:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t0 := _time - delay
	if t0 <= 0.0:
		return
	for flake: PackedFloat32Array in _flakes:
		var age := t0 - flake[7]
		var life := age / flake[6]
		if age <= 0.0 or life >= 1.0:
			continue
		var sway := sin(age * 2.4 + flake[3]) * 5.0
		var at := Vector2(flake[0] + sway + age * 3.0, flake[1] + flake[2] * age)
		var spin := flake[3] + flake[4] * age
		# Floco achatado que vira de lado (fica fino e largo de novo).
		var wide := flake[5] * (0.55 + 0.45 * absf(cos(age * 3.0 + flake[3])))
		var tall := flake[5] * 0.5
		var tone := ember.lerp(ASH, clampf(life * 2.2, 0.0, 1.0))
		tone.a = minf(life * 8.0, 1.0) * (1.0 - life * life) * 0.85
		var ax := Vector2.from_angle(spin)
		var ay := ax.orthogonal()
		var points := PackedVector2Array([at - ax * wide, at - ay * tall, at + ax * wide, at + ay * tall])
		draw_primitive(points, PackedColorArray([tone, tone, tone, tone]), PackedVector2Array())
