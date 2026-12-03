extends Control
## HUD do Refúgio: nome do lugar ao chegar, quem é o herói (as cinzas ficam no inventário),
## resultado das incursões, o selo da região ([RegionSeal]) e dica de controles.

const TEXT := Color(0.82, 0.78, 0.70)
const TEXT_DIM := Color(0.55, 0.52, 0.48)
const EMBER := Color(0.85, 0.52, 0.22)
const BANNER_TIME := 4.0
## Centro do selo da região, a partir do topo da tela (px).
const SEAL_TOP := 20.0

var _time: float = 0.0
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	# O ferro do selo da região é arte fina, reduzida: precisa de filtro liso.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var width := size.x
	if _time < BANNER_TIME:
		var alpha := clampf(_time / 0.8, 0.0, 1.0) * clampf((BANNER_TIME - _time) / 1.0, 0.0, 1.0)
		_text("O REFÚGIO", Vector2(0, 84), width, HORIZONTAL_ALIGNMENT_CENTER, 16, Color(EMBER, alpha))
		_text(_banner_sub(), Vector2(0, 98), width, HORIZONTAL_ALIGNMENT_CENTER, 8, Color(TEXT_DIM, alpha))

	# Retrato, nome e barras ficam com o HudBars; aqui só o alforje, logo abaixo.
	_text(_supplies_line(), Vector2(8, 84), 300, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)

	var right := width - 308.0
	if Profile.best_wave > 0:
		_text("MAIS LONGE  onda %d · %d abates" % [Profile.best_wave, Profile.best_kills],
			Vector2(right, 14), 300, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)
	if RunRecord.has_runs():
		# Incursão pelo mundo não tem onda: só a da arena mostra.
		var wave := "onda %d · " % RunRecord.last_wave if RunRecord.last_wave > 0 else ""
		_text("ÚLTIMA INCURSÃO  %s%d abates · %s" % [wave, RunRecord.last_kills, _last_ashes()],
			Vector2(right, 24), 300, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)

	# Da região, só o selo: o resto está no mural do pátio.
	RegionSeal.draw(self, Vector2(size.x * 0.5, SEAL_TOP), _font, _time, false)

	_text(Controls.hint(false) + "   ·   %s inventário   ·   Esc controles" % Controls.key(&"inventory") + "   ·   F11 tela cheia",
		Vector2(0, size.y - 10), width, HORIZONTAL_ALIGNMENT_CENTER, 8, Color(TEXT_DIM, 0.8))


func _banner_sub() -> String:
	# O estado da região fala mais alto que a última incursão.
	if WorldState.plague_lock == ServerRegion.Lock.DOMINATED and WorldState.plague_lock_minutes > 0:
		return "a praga dominou a região. o fogo é o que sobrou"
	if WorldState.plague_lock == ServerRegion.Lock.DEFEATED and WorldState.plague_lock_minutes > 0:
		return "a praga foi vencida. ninguém aqui sabe o que fazer com isso"
	if WorldState.region_event != 0:
		return "%s lá fora. o acampamento não dorme" % WorldState.event_title(WorldState.region_event).to_lower()
	if not RunRecord.has_runs():
		return "o fogo ainda resiste"
	if RunRecord.last_survived:
		return "você voltou inteiro. por enquanto"
	return "arrastaram você de volta. as cinzas ficaram lá"


func _last_ashes() -> String:
	if RunRecord.last_ashes_kept > 0:
		return "+%d cinzas" % RunRecord.last_ashes_kept
	return "%d cinzas perdidas" % RunRecord.last_ashes_lost


## O que há no estoque do Refúgio, em uma linha.
func _supplies_line() -> String:
	var parts: PackedStringArray = []
	for supply: SupplyData in SupplyCatalog.all():
		var count := Profile.supply_count(supply.id)
		if count > 0:
			parts.append("%s x%d" % [supply.title, count] if supply.max_count > 1 else supply.title)
	return "estoque: %s   ·   leva %d ataduras por saída" % [", ".join(parts), WorldState.bandage_carry()] if not parts.is_empty() else ""


func _text(text: String, at: Vector2, width: float, align: HorizontalAlignment, font_size: int, color: Color) -> void:
	if text == "":
		return
	draw_string(_font, at + Vector2.ONE, text, align, width, font_size, Color(0, 0, 0, color.a * 0.8))
	draw_string(_font, at, text, align, width, font_size, color)
