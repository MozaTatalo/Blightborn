extends Control
## Convite de interação na parte de baixo da tela: mostra o texto do
## [Interactable] que está em foco (o herói perto dele).

const TEXT_DIM := Color(0.55, 0.52, 0.48)

var _alpha: float = 0.0
var _time: float = 0.0
var _title: String = ""
var _detail: String = ""
var _color: Color = Color.WHITE
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font


func _process(delta: float) -> void:
	_time += delta
	var target: Interactable = null
	for node: Node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var candidate := node as Interactable
		if candidate != null and candidate.focused:
			target = candidate
			break
	if target != null:
		_title = target.prompt_title
		_detail = target.prompt_detail
		_color = target.prompt_color
	_alpha = move_toward(_alpha, 1.0 if target != null else 0.0, delta * 6.0)
	queue_redraw()


func _draw() -> void:
	if _alpha <= 0.0:
		return
	var pulse := 0.75 + 0.25 * sin(_time * 4.0)
	_text("[%s]  %s" % [Controls.key(&"interact"), _title], size.y - 62, 16, Color(_color, _alpha * pulse))
	if _detail != "":
		_text(_detail, size.y - 50, 8, Color(TEXT_DIM, _alpha))


func _text(text: String, y: float, font_size: int, color: Color) -> void:
	draw_string(_font, Vector2(1, y + 1), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color(0, 0, 0, color.a * 0.8))
	draw_string(_font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)
