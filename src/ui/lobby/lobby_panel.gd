extends Control
## HUD do Refúgio: nome do lugar ao chegar, resultado das incursões, dica de
## controles e o convite para atravessar a Brecha quando o herói está perto.

const TEXT := Color(0.82, 0.78, 0.70)
const TEXT_DIM := Color(0.55, 0.52, 0.48)
const EMBER := Color(0.85, 0.52, 0.22)
const BLIGHT := Color(0.74, 0.84, 0.36)
const BANNER_TIME := 4.0

@export var gate: ArenaGate

var _time: float = 0.0
var _prompt: float = 0.0
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font


func _process(delta: float) -> void:
	_time += delta
	var near := gate != null and gate.hero_near
	_prompt = move_toward(_prompt, 1.0 if near else 0.0, delta * 5.0)
	queue_redraw()


func _draw() -> void:
	var width := size.x
	if _time < BANNER_TIME:
		var alpha := clampf(_time / 0.8, 0.0, 1.0) * clampf((BANNER_TIME - _time) / 1.0, 0.0, 1.0)
		_text("O REFÚGIO", Vector2(0, 84), width, HORIZONTAL_ALIGNMENT_CENTER, 16, Color(EMBER, alpha))
		_text(_banner_sub(), Vector2(0, 98), width, HORIZONTAL_ALIGNMENT_CENTER, 8, Color(TEXT_DIM, alpha))

	if RunRecord.has_runs():
		_text("ÚLTIMA INCURSÃO  onda %d · %d abates" % [RunRecord.last_wave, RunRecord.last_kills],
			Vector2(width - 208, 14), 200, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT)
		_text("MAIS LONGE  onda %d · %d abates" % [RunRecord.best_wave, RunRecord.best_kills],
			Vector2(width - 208, 24), 200, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)

	if _prompt > 0.0:
		var pulse := 0.75 + 0.25 * sin(_time * 4.0)
		_text("[E]  Atravessar a Brecha", Vector2(0, size.y - 62), width, HORIZONTAL_ALIGNMENT_CENTER, 16, Color(BLIGHT, _prompt * pulse))
		_text("do outro lado, as carcaças não param de se erguer", Vector2(0, size.y - 50), width,
			HORIZONTAL_ALIGNMENT_CENTER, 8, Color(TEXT_DIM, _prompt))

	_text("WASD mover   ·   E interagir   ·   Clique / J atacar   ·   Espaço esquivar   ·   F11 tela cheia",
		Vector2(0, size.y - 10), width, HORIZONTAL_ALIGNMENT_CENTER, 8, Color(TEXT_DIM, 0.8))


func _banner_sub() -> String:
	return "você voltou. nem todos voltam" if RunRecord.has_runs() else "o fogo ainda resiste"


func _text(text: String, at: Vector2, width: float, align: HorizontalAlignment, font_size: int, color: Color) -> void:
	draw_string(_font, at + Vector2.ONE, text, align, width, font_size, Color(0, 0, 0, color.a * 0.8))
	draw_string(_font, at, text, align, width, font_size, color)
