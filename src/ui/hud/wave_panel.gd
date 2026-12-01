extends Control
## Informações da arena: onda e abates (canto superior direito), aviso grande
## de nova onda no centro e dica de controles nos primeiros segundos.

const TEXT := Color(0.82, 0.78, 0.70)
const TEXT_DIM := Color(0.55, 0.52, 0.48)
const BLOOD := Color(0.70, 0.12, 0.10)
const EMBER := Color(0.85, 0.52, 0.22)
const BREACH := Color(0.74, 0.84, 0.36)
const BANNER_TIME := 2.4
const HINT_TIME := 14.0

@export var director: WaveDirector

var _banner_text: String = ""
var _banner_sub: String = ""
var _banner_left: float = 0.0
var _banner_color: Color = BLOOD
var _hint_left: float = HINT_TIME
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	if director:
		director.wave_started.connect(_on_wave_started)
		director.wave_cleared.connect(_on_wave_cleared)
		director.retreat_opened.connect(_on_retreat_opened)


func _process(delta: float) -> void:
	_banner_left = maxf(_banner_left - delta, 0.0)
	_hint_left = maxf(_hint_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if director == null:
		return
	var width := size.x
	_text("ONDA %d" % director.wave, Vector2(width - 108, 14), 100, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT)
	_text("ABATES %d" % director.kills, Vector2(width - 108, 24), 100, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)
	_text("CINZAS %d" % RunRecord.carried_ashes, Vector2(width - 108, 34), 100, HORIZONTAL_ALIGNMENT_RIGHT, 8, EMBER)
	_text(_carried_line(), Vector2(8, 34), 300, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	if director.is_retreat_open():
		_text("A Brecha fecha em %d s" % ceili(director.rest_left()), Vector2(0, 14), width, HORIZONTAL_ALIGNMENT_CENTER, 8, BREACH)

	if _banner_left > 0.0:
		var alpha := clampf(_banner_left / 0.6, 0.0, 1.0) * clampf((BANNER_TIME - _banner_left) / 0.2, 0.0, 1.0)
		_text(_banner_text, Vector2(0, 84), width, HORIZONTAL_ALIGNMENT_CENTER, 16, Color(_banner_color, alpha))
		_text(_banner_sub, Vector2(0, 98), width, HORIZONTAL_ALIGNMENT_CENTER, 8, Color(TEXT_DIM, alpha))

	if _hint_left > 0.0:
		_text(
			"A D mover   ·   Espaço pular   ·   Clique / J atacar   ·   Shift esquivar   ·   1 2 3 4 habilidades   ·   Q atadura   ·   E interagir",
			Vector2(0, size.y - 10), width, HORIZONTAL_ALIGNMENT_CENTER, 8,
			Color(TEXT_DIM, clampf(_hint_left / 2.0, 0.0, 1.0)),
		)


func _text(text: String, at: Vector2, width: float, align: HorizontalAlignment, font_size: int, color: Color) -> void:
	draw_string(_font, at + Vector2.ONE, text, align, width, font_size, Color(0, 0, 0, color.a * 0.8))
	draw_string(_font, at, text, align, width, font_size, color)


## O que o herói trouxe para a incursão, em uma linha.
func _carried_line() -> String:
	var parts: PackedStringArray = []
	if RunRecord.bandages > 0:
		parts.append("[Q] atadura x%d" % RunRecord.bandages)
	for supply_id: StringName in RunRecord.active_supplies:
		parts.append(SupplyCatalog.find(supply_id).title.to_lower())
	return "   ·   ".join(parts)


func _on_retreat_opened(_wave: int, _seconds: float) -> void:
	_banner_text = "A BRECHA ABRIU"
	_banner_sub = "volte ao círculo com as cinzas, ou fique e arrisque tudo"
	_banner_color = BREACH
	_banner_left = BANNER_TIME


func _on_wave_started(wave: int, enemy_count: int) -> void:
	_banner_color = BLOOD
	_banner_text = "ONDA %d" % wave
	_banner_sub = "%d carcaças se erguem" % enemy_count
	_banner_left = BANNER_TIME


func _on_wave_cleared(_wave: int) -> void:
	_banner_color = BLOOD
	_banner_text = "SILÊNCIO"
	_banner_sub = "por enquanto"
	_banner_left = BANNER_TIME
