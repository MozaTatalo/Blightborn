class_name RefugeMurmur
extends Node2D
## As vozes de fundo do Refúgio: de tempos em tempos uma frase curta sobe
## de algum canto do acampamento e some. O que se ouve depende do estado
## da região ([method RefugeTalk.murmur]). É só clima: não se interage.

const TEXT := Color(0.74, 0.70, 0.62)
## Segundos entre uma voz e outra, e quanto cada uma fica na tela.
const GAP := Vector2(7.0, 13.0)
const SHOWN := 4.5

## Pontos (globais) de onde as vozes saem: tendas, fogueira, provisões.
var spots: Array[Vector2] = []

var _font: Font
var _text: String = ""
var _at: Vector2
var _left: float = 0.0
var _wait: float = 3.0


func _ready() -> void:
	_font = ThemeDB.fallback_font
	z_index = 20
	# Lido de longe e no escuro, como o contorno dos pontos de interação.
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		queue_redraw()
		return
	_wait -= delta
	if _wait <= 0.0 and not spots.is_empty():
		_wait = randf_range(GAP.x, GAP.y)
		_text = RefugeTalk.murmur()
		_at = to_local(spots.pick_random())
		_left = SHOWN if _text != "" else 0.0
		queue_redraw()


func _draw() -> void:
	if _left <= 0.0 or _text == "":
		return
	var alpha := clampf(_left / 0.8, 0.0, 1.0) * clampf((SHOWN - _left) / 0.5, 0.0, 1.0)
	var rise := (SHOWN - _left) * 2.0
	var origin := _at + Vector2(-110.0, -46.0 - rise)
	draw_string(_font, origin + Vector2.ONE, _text, HORIZONTAL_ALIGNMENT_CENTER, 220.0, 8, Color(0, 0, 0, alpha * 0.8))
	draw_string(_font, origin, _text, HORIZONTAL_ALIGNMENT_CENTER, 220.0, 8, Color(TEXT, alpha * 0.9))
