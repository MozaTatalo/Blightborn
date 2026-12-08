class_name DialogueBox
extends Control
## Caixa de diálogo no pé da tela: retrato de quem fala, nome e a fala
## aparecendo letra a letra.
##
## Uso: [code]box.play([DialogueBox.line(&"collector", "...")])[/code] e
## escutar [signal finished]. Enquanto está aberta, o herói fica parado e
## ninguém interage com o cenário (mesmo grupo modal dos menus).
##
## Controles: atacar ou interagir completam a fala ou passam para a próxima;
## Esc pula tudo.

signal finished

const PANEL := Color(0.05, 0.04, 0.05, 0.94)
const BORDER := Color(0.32, 0.27, 0.22)
const TEXT := Color(0.86, 0.82, 0.74)
const TEXT_DIM := Color(0.55, 0.52, 0.48)
const PANEL_SIZE := Vector2(440, 84)
const MARGIN_BOTTOM := 22.0
const CHARS_PER_SECOND := 48.0

## Herói que fica parado enquanto a caixa está aberta.
@export var hero: Hero

var _lines: Array[Dictionary] = []
var _index: int = 0
var _shown: float = 0.0
var _time: float = 0.0
var _font: Font


## Monta uma fala. [param speaker] é o id de [SpeakerCatalog] / [PortraitCatalog].
static func line(speaker: StringName, text: String) -> Dictionary:
	return {"speaker": speaker, "text": text}


func _ready() -> void:
	_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func is_open() -> bool:
	return visible


## Abre a caixa com as falas dadas, em ordem.
func play(lines: Array[Dictionary]) -> void:
	if visible or lines.is_empty():
		return
	_lines = lines
	_index = 0
	_shown = 0.0
	visible = true
	add_to_group(Interactable.MODAL_GROUP)
	if hero:
		hero.velocity = Vector2.ZERO
		hero.process_mode = Node.PROCESS_MODE_DISABLED
	Sfx.play(&"ui_open", -8.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_shown = minf(_shown + CHARS_PER_SECOND * delta, float(_text().length()))
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction):
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"ui_cancel"):
		_close()
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"attack"):
		_advance()


func _advance() -> void:
	if _shown < float(_text().length()):
		_shown = float(_text().length())
		return
	_index += 1
	_shown = 0.0
	if _index >= _lines.size():
		_close()
	else:
		Sfx.play(&"ui_move", -10.0)


func _close() -> void:
	visible = false
	remove_from_group(Interactable.MODAL_GROUP)
	# Solta o herói só no quadro seguinte: o aperto que fechou a caixa não
	# pode virar golpe.
	await get_tree().process_frame
	if hero and is_instance_valid(hero) and get_tree().get_nodes_in_group(Interactable.MODAL_GROUP).is_empty():
		hero.process_mode = Node.PROCESS_MODE_INHERIT
	finished.emit()


func _text() -> String:
	return str(_lines[_index]["text"]) if _index < _lines.size() else ""


func _draw() -> void:
	if _index >= _lines.size():
		return
	var speaker: StringName = _lines[_index]["speaker"]
	var accent := SpeakerCatalog.color(speaker)
	var panel := Rect2(Vector2(roundf((size.x - PANEL_SIZE.x) * 0.5), size.y - PANEL_SIZE.y - MARGIN_BOTTOM), PANEL_SIZE)
	draw_rect(panel, PANEL)
	draw_rect(panel, BORDER, false, 1.0)
	var portrait := Rect2(panel.position + Vector2(10, 10), Vector2.ONE * PortraitCatalog.SIZE)
	PortraitFrame.draw(self, portrait, speaker, accent)
	var left := portrait.end.x + 12.0
	var width := panel.end.x - left - 12.0
	_string(SpeakerCatalog.display_name(speaker).to_upper(), Vector2(left, panel.position.y + 20.0), width, 8, accent)
	draw_line(Vector2(left, panel.position.y + 25.0), Vector2(left + width, panel.position.y + 25.0), BORDER)
	var visible_text := _text().substr(0, int(_shown))
	draw_multiline_string(_font, Vector2(left + 1, panel.position.y + 39.0), visible_text, HORIZONTAL_ALIGNMENT_LEFT, width, 8, 4, Color(0, 0, 0, 0.8))
	draw_multiline_string(_font, Vector2(left, panel.position.y + 38.0), visible_text, HORIZONTAL_ALIGNMENT_LEFT, width, 8, 4, TEXT)
	if _shown >= float(_text().length()):
		var blink := 0.5 + 0.5 * sin(_time * 5.0)
		var hint := "%s  %s" % [Controls.key(&"attack"), "continuar" if _index < _lines.size() - 1 else "fechar"]
		draw_string(_font, Vector2(left, panel.end.y - 7.0), hint, HORIZONTAL_ALIGNMENT_RIGHT, width, 8, Color(TEXT_DIM, 0.5 + 0.5 * blink))


func _string(text: String, at: Vector2, width: float, font_size: int, color: Color) -> void:
	draw_string(_font, at + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, Color(0, 0, 0, 0.8))
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, color)
