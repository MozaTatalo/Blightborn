class_name TreeMenu
extends ListMenu
## A árvore do herói escolhido, aos pés da santa: uma coluna por ramo, um nó
## por linha. Cada grau pede um nível do herói, gasta pontos (ganhos por
## nível) e é pago em cinzas. A última linha refaz a árvore.
##
## Usa do [ListMenu] só o abrir e fechar (o herói parado, o grupo modal); a
## navegação em colunas e o desenho são daqui.
## Desenho em docs/04_Sistemas/Niveis e Arvore de Habilidades.md.

const TREE_PANEL := Vector2(620, 318)
const COLUMNS_TOP := 46.0
const NODE_HEIGHT := 25.0
## Recuo (px) do nó que exige outro do mesmo ramo.
const INDENT := 7.0
const DETAIL_HEIGHT := 50.0
const GOOD := Color(0.62, 0.74, 0.42)
const NODE_BACK := Color(0.10, 0.08, 0.09)

## Ramos na ordem em que aparecem; cada um com os seus nós.
var _branches: Array[String] = []
var _columns: Array[Array] = []
var _column: int = 0
var _row: int = 0
## O cursor está na linha "refazer a árvore", abaixo das colunas.
var _on_respec: bool = false
var _hero_data: HeroData


func open() -> void:
	_column = 0
	_row = 0
	_on_respec = false
	super()


func _build() -> void:
	_hero_data = HeroRoster.find(Profile.selected_hero)
	var hero_class := _hero_data.find_class(Profile.selected_class(_hero_data.id))
	_branches.clear()
	_columns.clear()
	for node: TalentData in _hero_data.tree(hero_class):
		var index := _branches.find(node.branch)
		if index < 0:
			_branches.append(node.branch)
			_columns.append([])
			index = _branches.size() - 1
		_columns[index].append(node)
	_column = clampi(_column, 0, maxi(_columns.size() - 1, 0))
	_row = clampi(_row, 0, maxi(_column_size(_column) - 1, 0))


func _column_size(column: int) -> int:
	return _columns[column].size() if column < _columns.size() else 0


func _current() -> TalentData:
	if _on_respec or _columns.is_empty():
		return null
	return _columns[_column][_row]


# --- Entrada -------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction):
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"move_up", true):
		_move(0, -1)
	elif event.is_action_pressed(&"move_down", true):
		_move(0, 1)
	elif event.is_action_pressed(&"move_left", true):
		_move(-1, 0)
	elif event.is_action_pressed(&"move_right", true):
		_move(1, 0)
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"attack"):
		_buy()
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"dodge"):
		close()


func _move(columns: int, rows: int) -> void:
	if _columns.is_empty():
		return
	if columns != 0:
		_on_respec = false
		_column = wrapi(_column + columns, 0, _columns.size())
		_row = mini(_row, _column_size(_column) - 1)
	elif _on_respec:
		_on_respec = false
		_row = _column_size(_column) - 1 if rows < 0 else 0
	elif _row + rows < 0 or _row + rows >= _column_size(_column):
		_on_respec = true
	else:
		_row += rows
	Sfx.play(&"step", -10.0)
	queue_redraw()


func _buy() -> void:
	var done := HeroProgress.respec(_hero_data.id) if _on_respec else HeroProgress.buy(_hero_data.id, _current())
	Sfx.play(&"bell" if done else &"deny", -8.0 if done else -6.0)
	if done:
		refresh()


# --- Desenho ---------------------------------------------------------------------

func _draw() -> void:
	if _hero_data == null:
		return
	var hero_id := _hero_data.id
	var panel := Rect2(((size - TREE_PANEL) * 0.5).round(), TREE_PANEL)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	draw_rect(panel, PANEL)
	draw_rect(panel, BORDER, false, 1.0)
	var left := panel.position.x + 10.0
	var width := panel.size.x - 20.0
	var top := panel.position.y

	_text("%s  ·  NÍVEL %d" % [_hero_data.display_name.to_upper(), HeroProgress.level(hero_id)],
		Vector2(left, top + 19.0), width, HORIZONTAL_ALIGNMENT_LEFT, 16, EMBER)
	var free := HeroProgress.points_free(hero_id)
	_text("pontos livres: %d" % free, Vector2(left, top + 13.0), width, HORIZONTAL_ALIGNMENT_RIGHT, 8, GOOD if free > 0 else TEXT_DIM)
	_text("cinzas: %d" % Profile.ashes, Vector2(left, top + 23.0), width, HORIZONTAL_ALIGNMENT_RIGHT, 8, EMBER)
	draw_line(Vector2(left, top + 28.0), Vector2(left + width, top + 28.0), BORDER)

	var column_width := floorf(width / maxi(_columns.size(), 1))
	for column: int in _columns.size():
		_draw_column(column, Vector2(left + column_width * column, top + COLUMNS_TOP), column_width - 6.0)

	var detail_top := panel.end.y - DETAIL_HEIGHT - 14.0
	draw_line(Vector2(left, detail_top - 15.0), Vector2(left + width, detail_top - 15.0), BORDER)
	_draw_respec(Rect2(left, detail_top - 12.0, width, 11.0))
	_draw_detail(Vector2(left, detail_top + 10.0), width)
	_text("%s %s %s %s escolher   ·   %s pegar   ·   %s fechar" % [
		Controls.key(&"move_left"), Controls.key(&"move_right"), Controls.key(&"move_up"), Controls.key(&"move_down"),
		Controls.key(&"attack"), Controls.key(&"dodge")],
		Vector2(left, panel.end.y - 6.0), width, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT_DIM)


func _draw_column(column: int, at: Vector2, width: float) -> void:
	_text(_branches[column].to_upper(), Vector2(at.x, at.y - 5.0), width, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER.darkened(0.15))
	var nodes: Array = _columns[column]
	for row: int in nodes.size():
		var node: TalentData = nodes[row]
		var parent_row := _row_of(nodes, node.requires)
		var indent := INDENT if parent_row >= 0 else 0.0
		var rect := Rect2(at.x + indent, at.y + NODE_HEIGHT * row, width - indent, NODE_HEIGHT - 3.0)
		var owned := HeroProgress.rank(_hero_data.id, node.id)
		var blocker := HeroProgress.blocker(_hero_data.id, node)
		var tone := _tone(owned, blocker)
		if parent_row >= 0:
			# Fio que liga o nó ao que ele exige.
			var elbow := Vector2(at.x + 2.0, rect.position.y + rect.size.y * 0.5)
			var link := EMBER.darkened(0.3) if HeroProgress.rank(_hero_data.id, node.requires) > 0 else TEXT_OFF
			draw_line(Vector2(elbow.x, at.y + NODE_HEIGHT * parent_row + NODE_HEIGHT - 3.0), elbow, link)
			draw_line(elbow, Vector2(rect.position.x, elbow.y), link)
		draw_rect(rect, NODE_BACK)
		if owned > 0:
			draw_rect(Rect2(rect.position, Vector2(2.0, rect.size.y)), EMBER)
		var current := not _on_respec and column == _column and row == _row
		if current:
			draw_rect(rect, HIGHLIGHT)
		draw_rect(rect, EMBER if current else tone.darkened(0.45), false, 1.0)
		_text(node.title, rect.position + Vector2(5.0, 9.0), rect.size.x - 8.0, HORIZONTAL_ALIGNMENT_LEFT, 8, tone)
		_text(_status(node, owned, blocker), rect.position + Vector2(5.0, 18.0), rect.size.x - 8.0, HORIZONTAL_ALIGNMENT_LEFT, 8,
			GOOD if blocker == HeroProgress.Blocker.NONE else TEXT_OFF)
		_pips(Vector2(rect.end.x - 4.0, rect.position.y + 15.0), owned, node.max_rank())


## Quadradinhos de grau, alinhados à direita: cheios os que o herói já tem.
func _pips(right: Vector2, owned: int, total: int) -> void:
	for index: int in total:
		var box := Rect2(right.x - 5.0 * (total - index), right.y, 4.0, 4.0)
		if index < owned:
			draw_rect(box, EMBER)
		else:
			draw_rect(box, TEXT_OFF, false, 1.0)


func _draw_respec(rect: Rect2) -> void:
	var refund := HeroProgress.respec_refund(_hero_data.id)
	var can := HeroProgress.points_spent(_hero_data.id) > 0
	if _on_respec:
		draw_rect(rect, HIGHLIGHT)
		draw_rect(Rect2(rect.position, Vector2(2.0, rect.size.y)), EMBER)
	_text("Refazer a árvore", rect.position + Vector2(5.0, 8.0), rect.size.x, HORIZONTAL_ALIGNMENT_LEFT, 8,
		TEXT if can else TEXT_OFF)
	_text("devolve todos os pontos e %d cinzas" % refund if can else "nada gasto ainda",
		rect.position + Vector2(0.0, 8.0), rect.size.x - 5.0, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM if can else TEXT_OFF)


## O nó sob o cursor por extenso: o que faz e o que falta para pegar.
func _draw_detail(at: Vector2, width: float) -> void:
	var node := _current()
	if node == null:
		_text("Refazer a árvore", at, width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT)
		_text("Tira todos os graus. Os pontos voltam inteiros; das cinzas pagas, volta a metade.",
			at + Vector2(0, 11), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
		return
	var owned := HeroProgress.rank(_hero_data.id, node.id)
	var blocker := HeroProgress.blocker(_hero_data.id, node)
	_text("%s   (grau %d de %d)" % [node.title, owned, node.max_rank()], at, width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT)
	_text(node.text(owned), at + Vector2(0, 11), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	if blocker == HeroProgress.Blocker.COMPLETE:
		_text("Completo.", at + Vector2(0, 24), width, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER)
		return
	var price := "Próximo grau: nível %d  ·  %d ponto%s  ·  %d cinzas" % [node.level_after(owned), node.cost_after(owned),
		"" if node.cost_after(owned) == 1 else "s", node.ash_cost_after(owned)]
	_text(price, at + Vector2(0, 24), width, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER)
	_text(_reason(node, blocker), at + Vector2(0, 24), width, HORIZONTAL_ALIGNMENT_RIGHT, 8,
		GOOD if blocker == HeroProgress.Blocker.NONE else TEXT_DIM)


## Cor do nó: completo, com grau, disponível ou trancado.
func _tone(owned: int, blocker: HeroProgress.Blocker) -> Color:
	if blocker == HeroProgress.Blocker.COMPLETE:
		return EMBER
	if blocker == HeroProgress.Blocker.NONE or owned > 0:
		return TEXT
	return TEXT_OFF


## Segunda linha do nó: o que falta, em poucas letras.
func _status(node: TalentData, owned: int, blocker: HeroProgress.Blocker) -> String:
	match blocker:
		HeroProgress.Blocker.COMPLETE:
			return "completo"
		HeroProgress.Blocker.LEVEL:
			return "nível %d" % node.level_after(owned)
		HeroProgress.Blocker.REQUIRES:
			return "trancado"
	return "%d pt · %d cinzas" % [node.cost_after(owned), node.ash_cost_after(owned)]


func _reason(node: TalentData, blocker: HeroProgress.Blocker) -> String:
	match blocker:
		HeroProgress.Blocker.LEVEL:
			return "falta nível"
		HeroProgress.Blocker.REQUIRES:
			return "exige %s" % _hero_data.find_talent(node.requires).title
		HeroProgress.Blocker.POINTS:
			return "faltam pontos"
		HeroProgress.Blocker.ASHES:
			return "faltam cinzas"
	return "%s para pegar" % Controls.key(&"attack")


func _row_of(nodes: Array, node_id: StringName) -> int:
	if node_id == &"":
		return -1
	for row: int in nodes.size():
		if (nodes[row] as TalentData).id == node_id:
			return row
	return -1
