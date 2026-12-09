class_name DamageNumber
extends Node2D
## Número de dano que salta e some, na letra gótica do jogo (GermaniaOne)
## com contorno escuro, para ler em cima de qualquer fundo.
##
## - comum: pequeno, cor de osso;
## - pesado ([member big]): maior;
## - crítico ([member crit] 1 a 3): maior a cada nível, cor do nível, estoura
##   torto, treme um instante e ganha um clarão atrás; do 2º nível em diante
##   leva a palavra "CRÍTICO" em cima.

const FONT := preload("res://assets/fonts/GermaniaOne.ttf")
const DURATION := 0.75
const CRIT_DURATION := 1.0
const OUTLINE := Color(0.06, 0.03, 0.03)
## Tamanho da letra: comum, pesado e cada nível de crítico.
const SIZE_NORMAL := 14
const SIZE_BIG := 16
const SIZE_CRIT: Array[int] = [19, 22, 26]

var amount: int = 0
var color: Color = Color.WHITE
var big: bool = false
## Nível do crítico (0 = não é crítico).
var crit: int = 0
## Mantido para quem ainda passa (antigo: pixels a mais no 3º nível).
var extra_pixel: float = 0.0

var _time: float = 0.0
var _drift: float = 0.0
var _tilt: float = 0.0


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	_drift = randf_range(-8.0, 8.0)
	_tilt = randf_range(-0.12, 0.12) if crit > 0 else 0.0
	z_index = 10 + crit


func _process(delta: float) -> void:
	_time += delta
	if _time >= _duration():
		queue_free()
	queue_redraw()


func _duration() -> float:
	return CRIT_DURATION if crit > 0 else DURATION


func _draw() -> void:
	var t := _time / _duration()
	var rise := 1.0 - pow(1.0 - t, 3.0)
	var size := SIZE_CRIT[clampi(crit, 1, 3) - 1] if crit > 0 else (SIZE_BIG if big else SIZE_NORMAL)
	# Estouro: nasce grande e assenta (o crítico estoura mais).
	var pop := 1.0 + (0.9 if crit > 0 else 0.45) * maxf(1.0 - t / 0.14, 0.0)
	var shake := Vector2.ZERO
	if crit > 0 and t < 0.25:
		shake = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).round() * float(crit)
	var at := Vector2(_drift * rise, -32.0 - 18.0 * rise) + shake
	var alpha := clampf((1.0 - t) * 3.0, 0.0, 1.0)
	draw_set_transform(at.round(), _tilt * (1.0 - rise), Vector2.ONE * pop)
	if crit > 0:
		# Estrela de faíscas atrás do número, que abre e apaga logo.
		var flare := clampf(1.0 - t / 0.35, 0.0, 1.0)
		if flare > 0.0:
			var center := Vector2(0, -size * 0.35)
			for ray: int in 8:
				var angle := ray * TAU / 8.0 + 0.2
				var reach := size * (0.9 if ray % 2 == 0 else 0.55) * (1.3 - 0.5 * flare)
				var from := center + Vector2.from_angle(angle) * size * 0.45
				draw_line(from, center + Vector2.from_angle(angle) * reach, Color(color.lightened(0.45), flare), 2.0)
		if crit >= 2:
			_label("CRÍTICO", Vector2(0, -size - 2.0), 9, Color(color.lightened(0.3), alpha), alpha)
	_label(str(amount), Vector2.ZERO, size, Color(color, alpha), alpha)
	draw_set_transform(Vector2.ZERO)


## Texto centrado em [param at] (linha de base), com contorno e sombra.
func _label(text: String, at: Vector2, size: int, ink: Color, alpha: float) -> void:
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var origin := at - Vector2(width * 0.5, 0.0)
	draw_string_outline(FONT, origin + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(0, 0, 0, 0.6 * alpha))
	draw_string_outline(FONT, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(OUTLINE, alpha))
	draw_string(FONT, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
