class_name ListMenu
extends Control
## Menu de lista no centro da tela (escolha de herói, talentos, troca).
##
## As subclasses só dizem o que mostrar ([method _build]) e o que fazer com a
## linha escolhida ([method _choose]). Enquanto está aberto, o herói fica
## parado e ninguém interage com o cenário.
##
## Controles (só teclado ou controle): cima/baixo escolhem, atacar ou
## interagir confirmam, Esc ou esquivar fecham.

signal closed

const PANEL := Color(0.05, 0.04, 0.05, 0.94)
const BORDER := Color(0.32, 0.27, 0.22)
const TEXT := Color(0.82, 0.78, 0.70)
const TEXT_DIM := Color(0.55, 0.52, 0.48)
const TEXT_OFF := Color(0.36, 0.34, 0.32)
const EMBER := Color(0.85, 0.52, 0.22)
const HIGHLIGHT := Color(0.85, 0.52, 0.22, 0.14)
const PANEL_SIZE := Vector2(420, 262)
const ROW_HEIGHT := 23.0
const HEADER_HEIGHT := 13.0
const ROWS_TOP := 44.0
## Largura de cada coluna de [code]cells[/code] (px).
const CELL_WIDTH := 58.0

## Herói que fica parado enquanto o menu está aberto.
@export var hero: Hero

var title: String = ""
var subtitle: String = ""
var footer: String = ""
## Linhas: { "id": Variant, "title": String, "detail": String, "right": String,
## "disabled": bool, "header": bool } e, opcionais, "cells": Array[String]
## (colunas fixas à direita) com "cell": int (a coluna marcada).
var rows: Array[Dictionary] = []
var selected: int = 0

var _font: Font
var _row_rects: Array[Rect2] = []
## Primeira linha desenhada: a lista rola quando não cabe no painel.
var _scroll: int = 0


func _ready() -> void:
	_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Por cima dos textos da HUD, que são irmãos desenhados depois.
	z_index = 50
	visible = false


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	visible = true
	add_to_group(Interactable.MODAL_GROUP)
	if hero:
		hero.velocity = Vector2.ZERO
		hero.process_mode = Node.PROCESS_MODE_DISABLED
	refresh()
	selected = _first_selectable()
	Sfx.play(&"ui_open", -6.0)


func close() -> void:
	if not visible:
		return
	visible = false
	Sfx.play(&"ui_back", -8.0)
	remove_from_group(Interactable.MODAL_GROUP)
	closed.emit()
	# Solta o herói só no quadro seguinte: o aperto que fechou o menu não
	# pode virar esquiva ou golpe.
	if hero:
		await get_tree().process_frame
		if is_instance_valid(hero) and not visible:
			hero.process_mode = Node.PROCESS_MODE_INHERIT


## Reconstrói as linhas (chame depois de qualquer mudança).
func refresh() -> void:
	rows.clear()
	_build()
	selected = clampi(selected, 0, maxi(rows.size() - 1, 0))
	queue_redraw()


## Para as subclasses: preenche título, subtítulo e [member rows].
func _build() -> void:
	pass


## Para as subclasses: o jogador confirmou [param row].
func _choose(_row: Dictionary) -> void:
	pass


func add_header(text: String) -> void:
	rows.append({"header": true, "title": text})


func add_row(id: Variant, row_title: String, detail: String = "", right: String = "", disabled: bool = false) -> void:
	rows.append({"id": id, "title": row_title, "detail": detail, "right": right, "disabled": disabled, "header": false})


# --- Entrada -------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction):
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"move_up", true):
		_step(-1)
	elif event.is_action_pressed(&"move_down", true):
		_step(1)
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"attack"):
		_confirm()
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"dodge"):
		close()


func _confirm() -> void:
	if selected < 0 or selected >= rows.size():
		return
	var row := rows[selected]
	if row.get("header", false):
		return
	if row.get("disabled", false):
		Sfx.play(&"deny", -6.0)
		return
	_choose(row)


func _step(direction: int) -> void:
	var index := selected
	for attempt: int in rows.size():
		index = wrapi(index + direction, 0, rows.size())
		if not rows[index].get("header", false):
			break
	if index != selected:
		selected = index
		Sfx.play(&"ui_move", -10.0)
		queue_redraw()


func _first_selectable() -> int:
	for index: int in rows.size():
		if not rows[index].get("header", false):
			return index
	return 0


# --- Desenho ---------------------------------------------------------------------

func _draw() -> void:
	_draw_menu()


## Para as subclasses que desenham um painel próprio em vez da lista padrão.
func _draw_menu() -> void:
	var panel := Rect2(((size - PANEL_SIZE) * 0.5).round(), PANEL_SIZE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
	draw_rect(panel, PANEL)
	draw_rect(panel, BORDER, false, 1.0)
	var left := panel.position.x + 14.0
	var width := panel.size.x - 28.0
	_text(title, Vector2(left, panel.position.y + 20.0), width, HORIZONTAL_ALIGNMENT_LEFT, 16, EMBER)
	_text(subtitle, Vector2(left, panel.position.y + 32.0), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	draw_line(Vector2(left, panel.position.y + 38.0), Vector2(left + width, panel.position.y + 38.0), BORDER)

	_row_rects.clear()
	var top := panel.position.y + ROWS_TOP
	var bottom := panel.end.y - 18.0
	_scroll_to_selected(bottom - top)
	var y := top
	for index: int in rows.size():
		var row := rows[index]
		var height := HEADER_HEIGHT if row.get("header", false) else ROW_HEIGHT
		if index < _scroll or y + height > bottom + 0.5:
			_row_rects.append(Rect2())
			continue
		if row.get("header", false):
			_row_rects.append(Rect2(left, y, width, HEADER_HEIGHT))
			_text(str(row["title"]).to_upper(), Vector2(left, y + 10.0), width, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER.darkened(0.2))
			y += HEADER_HEIGHT
			continue
		var rect := Rect2(left - 4.0, y, width + 8.0, ROW_HEIGHT - 1.0)
		_row_rects.append(rect)
		var off: bool = row.get("disabled", false)
		if index == selected:
			draw_rect(rect, HIGHLIGHT)
			draw_rect(Rect2(rect.position, Vector2(2.0, rect.size.y)), EMBER)
		_text(str(row["title"]), Vector2(left + 4.0, y + 10.0), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_OFF if off else TEXT)
		_text(str(row["detail"]), Vector2(left + 4.0, y + 19.0), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_OFF if off else TEXT_DIM)
		_text(str(row["right"]), Vector2(left, y + 10.0), width - 4.0, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_OFF if off else EMBER)
		_cells(row, left + width, y, index == selected)
		y += ROW_HEIGHT
	# Setas de "tem mais": acima e abaixo da lista.
	if _scroll > 0:
		_text("▲", Vector2(left, top - 1.0), width, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)
	if _rows_height(_scroll, rows.size() - 1) > bottom - top:
		_text("▼", Vector2(left, bottom + 8.0), width, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)
	_text(footer if footer != "" else _default_footer(), Vector2(left, panel.end.y - 8.0), width, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT_DIM)


## Colunas de largura fixa à direita da linha ([code]row["cells"][/code]),
## com uma moldura na que está marcada em [code]row["cell"][/code].
func _cells(row: Dictionary, right: float, y: float, current: bool) -> void:
	var cells: Array = row.get("cells", [])
	for index: int in cells.size():
		var x := right - CELL_WIDTH * (cells.size() - index)
		if current and index == int(row.get("cell", -1)):
			draw_rect(Rect2(x + 2.0, y + 2.0, CELL_WIDTH - 4.0, ROW_HEIGHT - 6.0), EMBER, false, 1.0)
		_text(str(cells[index]), Vector2(x, y + 13.0), CELL_WIDTH, HORIZONTAL_ALIGNMENT_CENTER, 8, EMBER)


## Ajusta [member _scroll] para a linha escolhida caber em [param room] px.
func _scroll_to_selected(room: float) -> void:
	_scroll = clampi(_scroll, 0, maxi(rows.size() - 1, 0))
	if selected < _scroll:
		_scroll = selected
		# Leva junto o cabeçalho logo acima, se houver.
		if _scroll > 0 and rows[_scroll - 1].get("header", false):
			_scroll -= 1
	while _scroll < selected and _rows_height(_scroll, selected) > room:
		_scroll += 1
	# Sobrou espaço embaixo: puxa a lista de volta.
	while _scroll > 0 and _rows_height(_scroll - 1, rows.size() - 1) <= room:
		_scroll -= 1


## Altura (px) das linhas de [param from] a [param to], inclusive.
func _rows_height(from: int, to: int) -> float:
	var total := 0.0
	for index: int in range(from, to + 1):
		total += HEADER_HEIGHT if rows[index].get("header", false) else ROW_HEIGHT
	return total


func _text(text: String, at: Vector2, width: float, align: HorizontalAlignment, font_size: int, color: Color) -> void:
	if text == "":
		return
	draw_string(_font, at + Vector2.ONE, text, align, width, font_size, Color(0, 0, 0, color.a * 0.8))
	draw_string(_font, at, text, align, width, font_size, color)


func _default_footer() -> String:
	return "%s %s escolher   ·   %s confirmar   ·   %s fechar" % [
		Controls.key(&"move_up"), Controls.key(&"move_down"), Controls.key(&"attack"), Controls.key(&"dodge")]
