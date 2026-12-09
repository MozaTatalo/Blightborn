extends Control
## Tela de morte: escurece, conta linha por linha o que ficou com os mortos
## (cinzas, ataduras, provisões), o que a vela salvou e, no ataque, devolve
## o herói ao Refúgio.
##
## Só lê o que o [code]RunRecord[/code] fechou: quem decide o que se perde é
## ele (e, online, o servidor com a mesma conta).

const FONT := preload("res://assets/fonts/GermaniaOne.ttf")
const TITLE := Color(0.74, 0.10, 0.08)
const TEXT := Color(0.74, 0.70, 0.63)
const DIM := Color(0.52, 0.49, 0.45)
const LOST := Color(0.86, 0.24, 0.18)
const KEPT := Color(0.86, 0.72, 0.38)
## Quando (s) a conta começa a aparecer, e o intervalo entre as linhas.
const ROWS_START := 1.1
const ROW_GAP := 0.45
## Quanto (s) um número leva para chegar ao valor final.
const COUNT_TIME := 0.6
## Espera (s) depois da última linha antes de aceitar a volta.
const RESTART_DELAY := 0.7
## Largura (px) da coluna da conta.
const COLUMN := 250.0

@export var hero: Hero
@export var director: WaveDirector

var _time: float = -1.0
var _place: String = ""
var _kills: int = 0
## A conta: cada linha é {text, value, amount, color}; "amount" > 0 conta
## até lá, senão "value" aparece inteiro.
var _lost: Array[Dictionary] = []
var _kept: Array[Dictionary] = []
var _ticked: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if hero:
		hero.died.connect(_on_hero_died)


func _process(delta: float) -> void:
	if _time < 0.0:
		return
	_time += delta
	# Um toque seco a cada linha que entra na conta.
	var shown := _rows_shown()
	if shown > _ticked:
		_ticked = shown
		Sfx.play(&"ui_move")
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _time >= _ready_time() and event.is_action_pressed(&"attack"):
		SceneFlow.go_to_lobby()


func _on_hero_died() -> void:
	var was_in_run := RunRecord.in_run
	_place = WorldAtlas.title_of(WorldState.room_id) if director == null else ""
	_kills = director.kills if director else WorldState.kills
	if director:
		RunRecord.finish(director.wave, director.kills, false)
	# A sala fecha a conta no mesmo sinal; lê depois que ela fechar.
	_open.call_deferred(was_in_run)


## Abre a tela com a conta da última incursão ([param counted] = havia uma).
func _open(counted: bool = true) -> void:
	_lost.clear()
	_kept.clear()
	if counted:
		if RunRecord.last_ashes_lost > 0:
			_lost.append(_row("Cinzas", RunRecord.last_ashes_lost, "", LOST))
		if RunRecord.last_bandages_lost > 0:
			_lost.append(_row("Ataduras", RunRecord.last_bandages_lost, "", LOST))
		for id: StringName in RunRecord.last_supplies_lost:
			var supply := SupplyCatalog.find(id)
			_lost.append(_row(supply.title if supply else String(id), 0, "queimada", LOST))
		if RunRecord.last_ashes_kept > 0:
			_kept.append(_row("Cinzas que a vela guardou", RunRecord.last_ashes_kept, "", KEPT))
	_ticked = 0
	_time = 0.0


func _row(text: String, amount: int, value: String, color: Color) -> Dictionary:
	return {"text": text, "amount": amount, "value": value, "color": color}


## Quantas linhas da conta já entraram.
func _rows_shown() -> int:
	return clampi(floori((_time - ROWS_START) / ROW_GAP) + 1, 0, _lost.size() + _kept.size())


## A partir de quando o ataque leva de volta.
func _ready_time() -> float:
	return ROWS_START + ROW_GAP * (_lost.size() + _kept.size()) + RESTART_DELAY


func _draw() -> void:
	if _time < 0.0:
		return
	var fade := clampf(_time / 1.2, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.0, 0.80 * fade))
	var y := 92.0
	_center("A PRAGA TE LEVOU", y, 30, Color(TITLE, fade))
	y += 20.0
	_center(_where_line(), y, 11, Color(DIM, fade))
	y += 14.0
	var left := (size.x - COLUMN) * 0.5
	draw_line(Vector2(left, y), Vector2(left + COLUMN, y), Color(TITLE, 0.55 * fade), 1.0)
	y += 22.0
	var index := 0
	if _lost.is_empty():
		var empty := clampf((_time - ROWS_START) / 0.5, 0.0, 1.0)
		_center("Você não carregava nada. Os mortos ficaram sem o que levar.", y, 11, Color(TEXT, empty))
		y += 18.0
	else:
		_center("FICOU COM OS MORTOS", y, 11, Color(LOST, fade * 0.85))
		y += 18.0
		for row: Dictionary in _lost:
			_draw_row(row, index, left, y, "-")
			index += 1
			y += 16.0
	if not _kept.is_empty():
		y += 8.0
		_center("VOLTOU COM VOCÊ", y, 11, Color(KEPT, clampf((_time - _row_time(index)) / 0.3, 0.0, 1.0) * 0.85))
		y += 18.0
		for row: Dictionary in _kept:
			_draw_row(row, index, left, y, "+")
			index += 1
			y += 16.0
	if _time >= _ready_time():
		var since := _time - _ready_time()
		_center("O que já estava guardado no Refúgio continua lá.", y + 14.0, 10, Color(DIM, clampf(since / 0.4, 0.0, 1.0)))
		var blink := 0.55 + 0.45 * sin(since * 4.0)
		_center("%s para voltar ao Refúgio" % _attack_key(), size.y - 46.0, 12, Color(TEXT, blink))


func _row_time(index: int) -> float:
	return ROWS_START + ROW_GAP * index


## Uma linha da conta: nome à esquerda, pontilhado e o número à direita,
## que corre de zero até o valor.
func _draw_row(row: Dictionary, index: int, left: float, y: float, sign_text: String) -> void:
	var since := _time - _row_time(index)
	if since < 0.0:
		return
	var alpha := clampf(since / 0.25, 0.0, 1.0)
	var slide := (1.0 - alpha) * 6.0
	var color: Color = row["color"]
	var value: String = row["value"]
	if int(row["amount"]) > 0:
		var counted := roundi(int(row["amount"]) * clampf(since / COUNT_TIME, 0.0, 1.0))
		value = "%s%d" % [sign_text, counted]
	var name_width := FONT.get_string_size(row["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var value_width := FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var from := left + name_width + 6.0
	var to := left + COLUMN - value_width - 6.0
	var x := from
	while x < to:
		draw_rect(Rect2(x, y - 2.0, 1.0, 1.0), Color(DIM, alpha * 0.5))
		x += 4.0
	_text(row["text"], Vector2(left - slide, y), 12, Color(TEXT, alpha))
	_text(value, Vector2(left + COLUMN - value_width + slide, y), 12, Color(color, alpha))


func _where_line() -> String:
	var parts: PackedStringArray = []
	if director:
		parts.append("Onda %d" % director.wave)
	elif _place != "":
		parts.append("Onde caiu: %s" % _place)
	parts.append("%d abate%s" % [_kills, "" if _kills == 1 else "s"])
	return "   ·   ".join(parts)


## A tecla de ataque como está configurada agora.
func _attack_key() -> String:
	for event: InputEvent in InputMap.action_get_events(&"attack"):
		if event is InputEventKey:
			return (event as InputEventKey).as_text_physical_keycode().get_slice(" ", 0)
	return "Ataque"


func _text(text: String, at: Vector2, font_size: int, color: Color) -> void:
	draw_string(FONT, at + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, color.a))
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _center(text: String, y: float, font_size: int, color: Color) -> void:
	draw_string(FONT, Vector2(1, y + 1), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color(0, 0, 0, color.a))
	draw_string(FONT, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)
