class_name DamageNumber
extends Node2D
## Número de dano que salta e some. Usa dígitos 3x5 desenhados em código para
## ficar nítido na resolução baixa do jogo.

const DURATION := 0.7
## Cada dígito: 5 linhas de 3 bits (bit mais alto = pixel da esquerda).
const DIGITS: Array[Array] = [
	[7, 5, 5, 5, 7], [2, 6, 2, 2, 7], [7, 1, 7, 4, 7], [7, 1, 7, 1, 7], [5, 5, 7, 1, 1],
	[7, 4, 7, 1, 7], [7, 4, 7, 5, 7], [7, 1, 1, 2, 2], [7, 5, 7, 5, 7], [7, 5, 7, 1, 7],
]

var amount: int = 0
var color: Color = Color.WHITE
var big: bool = false
## Pixels a mais no tamanho (crítico de 3º nível).
var extra_pixel: float = 0.0

var _time: float = 0.0
var _drift: float = 0.0


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	_drift = randf_range(-6.0, 6.0)


func _process(delta: float) -> void:
	_time += delta
	if _time >= DURATION:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var t := _time / DURATION
	var rise := 1.0 - pow(1.0 - t, 3.0)
	var pixel := (2.0 if big else 1.0) + extra_pixel
	# Estouro inicial: nasce maior e assenta.
	if t < 0.15:
		pixel += 1.0
	var text := str(amount)
	var width := (text.length() * 4 - 1) * pixel
	var origin := Vector2(-width * 0.5 + _drift * rise, -30.0 - 16.0 * rise).round()
	var alpha := clampf((1.0 - t) * 3.0, 0.0, 1.0)
	_draw_text(text, origin + Vector2(pixel, pixel), pixel, Color(0, 0, 0, 0.8 * alpha))
	_draw_text(text, origin, pixel, Color(color, alpha))


func _draw_text(text: String, origin: Vector2, pixel: float, text_color: Color) -> void:
	for index: int in text.length():
		var rows: Array = DIGITS[text.unicode_at(index) - 48]
		for row: int in 5:
			for column: int in 3:
				if int(rows[row]) & (4 >> column):
					var pos := origin + Vector2(index * 4 + column, row) * pixel
					draw_rect(Rect2(pos, Vector2(pixel, pixel)), text_color)
