extends Control
## Tela de morte: escurece, mostra o resultado, registra a incursão e, no
## ataque, devolve o herói ao Refúgio.

const TITLE := Color(0.70, 0.10, 0.08)
const TEXT := Color(0.70, 0.66, 0.60)
## Espera (s) antes de aceitar o recomeço, para ninguém pular sem querer.
const RESTART_DELAY := 1.4

@export var hero: Hero
@export var director: WaveDirector

var _time: float = -1.0
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	if hero:
		hero.died.connect(_on_hero_died)


func _process(delta: float) -> void:
	if _time < 0.0:
		return
	_time += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _time >= RESTART_DELAY and event.is_action_pressed(&"attack"):
		SceneFlow.go_to_lobby()


func _on_hero_died() -> void:
	_time = 0.0
	if director:
		RunRecord.finish(director.wave, director.kills, false)


func _draw() -> void:
	if _time < 0.0:
		return
	var fade := clampf(_time / 1.2, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.0, 0.72 * fade))
	_center("A PRAGA TE LEVOU", 150, 24, Color(TITLE, fade))
	if director:
		_center("Onda %d   ·   %d abates" % [director.wave, director.kills], 176, 8, Color(TEXT, fade))
	_center(_ashes_line(), 188, 8, Color(TEXT, fade * 0.8))
	if _time >= RESTART_DELAY:
		var blink := 0.55 + 0.45 * sin(_time * 4.0)
		_center("Ataque para voltar ao Refúgio", 210, 8, Color(TEXT, blink))


func _ashes_line() -> String:
	var parts: PackedStringArray = []
	if RunRecord.last_ashes_kept > 0:
		parts.append("a vela votiva salvou %d cinzas" % RunRecord.last_ashes_kept)
	if RunRecord.last_ashes_lost > 0:
		parts.append("%d cinzas ficaram com os mortos" % RunRecord.last_ashes_lost)
	if RunRecord.last_bandages_lost > 0:
		parts.append("%d ataduras perdidas" % RunRecord.last_bandages_lost)
	return "   ·   ".join(parts)


func _center(text: String, y: float, font_size: int, color: Color) -> void:
	draw_string(_font, Vector2(1, y + 1), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color(0, 0, 0, color.a))
	draw_string(_font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)
