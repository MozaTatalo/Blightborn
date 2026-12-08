class_name TreeMenu
extends ListMenu
## A evolução do herói escolhido, aos pés da santa, em três abas:
## Habilidades (as quatro da classe e a Brasa), Golpes (o combo do Z, os
## golpes que nascem trancados, o Quarto Golpe e o Pulo Duplo). A aba
## defesa e a Estrada). Dentro da aba, uma coluna por ramo, um nó por linha.
## Cada grau pede um nível do herói, gasta pontos (ganhos por nível, os
## mesmos para as três abas) e é pago em cinzas. A última linha refaz tudo.
##
## Usa do [ListMenu] só o abrir e fechar (o herói parado, o grupo modal); a
## navegação e o desenho são daqui.
## Desenho em docs/04_Sistemas/Niveis e Arvore de Habilidades.md.

const TREE_PANEL := Vector2(620, 318)
const TABS_TOP := 31.0
const TAB_HEIGHT := 15.0
const COLUMNS_TOP := 66.0
## Altura da faixa do combo, no alto da aba Combos.
const COMBO_BAND := 44.0
const NODE_HEIGHT := 25.0
## Recuo (px) do nó que exige outro do mesmo ramo.
const INDENT := 7.0
const DETAIL_HEIGHT := 50.0
const GOOD := Color(0.62, 0.74, 0.42)
const TAB_HELP: Dictionary[StringName, String] = {
	TalentData.TAB_SKILLS: "As quatro habilidades da classe sobem de nível aqui, e a Brasa ganha casas para atiçar.",
	TalentData.TAB_COMBOS: "Os golpes do meio do combo e o mergulho nascem trancados: libere na ordem que quiser. A técnica dá o quarto golpe e o pulo duplo.",
	TalentData.TAB_ATTRIBUTES: "Vida, Ataque e Defesa, dez graus cada; a Estrada cuida de esquiva, pulo e sobrevivência.",
}
const NODE_BACK := Color(0.10, 0.08, 0.09)

## Onde está o cursor: na fila de abas, num nó ou na linha de refazer.
enum Focus { TABS, NODES, RESPEC }

var _tab: int = 0
var _focus: Focus = Focus.NODES
## Ramos da aba aberta, na ordem em que aparecem; cada um com os seus nós.
var _branches: Array[String] = []
var _columns: Array[Array] = []
var _column: int = 0
var _row: int = 0
var _hero_data: HeroData
var _hero_class: ClassData
## Por aba: há algum grau que dá para pegar agora.
var _tab_ready: Array[bool] = []


func open() -> void:
	_tab = 0
	_column = 0
	_row = 0
	_focus = Focus.NODES
	super()


## Abre já na aba [param tab] ([constant TalentData.TABS]).
func open_tab(tab: StringName) -> void:
	open()
	_tab = maxi(TalentData.TABS.find(tab), 0)
	refresh()


func _build() -> void:
	_hero_data = HeroRoster.find(Profile.selected_hero)
	_hero_class = _hero_data.find_class(Profile.selected_class(_hero_data.id))
	var tab_id := TalentData.TABS[_tab]
	_branches.clear()
	_columns.clear()
	_tab_ready.assign(TalentData.TABS.map(func(_id: StringName) -> bool: return false))
	for node: TalentData in _hero_data.tree(_hero_class):
		if HeroProgress.blocker(_hero_data.id, node) == AccountState.Blocker.NONE:
			_tab_ready[TalentData.TABS.find(node.tab)] = true
		if node.tab != tab_id:
			continue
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
	if _focus != Focus.NODES or _columns.is_empty():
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
		_move_rows(-1)
	elif event.is_action_pressed(&"move_down", true):
		_move_rows(1)
	elif event.is_action_pressed(&"move_left", true):
		_move_columns(-1)
	elif event.is_action_pressed(&"move_right", true):
		_move_columns(1)
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"attack"):
		_buy()
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"dodge"):
		close()


## Cima e baixo: abas, nós da coluna, refazer, e de volta às abas.
func _move_rows(rows: int) -> void:
	var last := _column_size(_column) - 1
	match _focus:
		Focus.TABS:
			_focus = Focus.NODES if rows > 0 else Focus.RESPEC
			_row = 0
		Focus.RESPEC:
			_focus = Focus.NODES if rows < 0 else Focus.TABS
			_row = maxi(last, 0)
		Focus.NODES:
			if _row + rows < 0:
				_focus = Focus.TABS
			elif _row + rows > last:
				_focus = Focus.RESPEC
			else:
				_row += rows
	if _focus == Focus.NODES and last < 0:
		_focus = Focus.TABS
	Sfx.play(&"ui_move", -10.0)
	queue_redraw()


## Lados: troca de coluna e, passando da última, de aba. Na fila de abas
## (ou em refazer) troca de aba direto.
func _move_columns(columns: int) -> void:
	var target := _column + columns
	if _focus == Focus.NODES and target >= 0 and target < _columns.size():
		_column = target
		_row = mini(_row, _column_size(_column) - 1)
	else:
		_tab = wrapi(_tab + columns, 0, TalentData.TABS.size())
		_build()
		if _focus == Focus.NODES:
			# Entra pela coluna do lado de onde veio.
			_column = 0 if columns > 0 else maxi(_columns.size() - 1, 0)
			_row = mini(_row, maxi(_column_size(_column) - 1, 0))
	Sfx.play(&"ui_move", -10.0)
	queue_redraw()


func _buy() -> void:
	if _focus == Focus.TABS:
		_move_rows(1)
		return
	var done := HeroProgress.respec(_hero_data.id) if _focus == Focus.RESPEC else HeroProgress.buy(_hero_data.id, _current())
	Sfx.play(&"ui_confirm" if done else &"deny", -8.0 if done else -6.0)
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
	_draw_tabs(Vector2(left, top + TABS_TOP), width)

	var columns_top := top + COLUMNS_TOP
	if TalentData.TABS[_tab] == TalentData.TAB_COMBOS:
		_draw_combo(Rect2(left, top + TABS_TOP + TAB_HEIGHT + 5.0, width, COMBO_BAND - 6.0))
		columns_top += COMBO_BAND
	var column_width := floorf(width / maxi(_columns.size(), 1))
	for column: int in _columns.size():
		_draw_column(column, Vector2(left + column_width * column, columns_top), column_width - 6.0)

	var detail_top := panel.end.y - DETAIL_HEIGHT - 14.0
	draw_line(Vector2(left, detail_top - 15.0), Vector2(left + width, detail_top - 15.0), BORDER)
	_draw_respec(Rect2(left, detail_top - 12.0, width, 11.0))
	_draw_detail(Vector2(left, detail_top + 10.0), width)
	_text("%s %s trocam de coluna e de aba   ·   %s %s escolhem   ·   %s pegar   ·   %s fechar" % [
		Controls.key(&"move_left"), Controls.key(&"move_right"), Controls.key(&"move_up"), Controls.key(&"move_down"),
		Controls.key(&"attack"), Controls.key(&"dodge")],
		Vector2(left, panel.end.y - 6.0), width, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT_DIM)


## A fila de abas: a aberta fica acesa e emenda no painel; um ponto verde
## marca a aba onde há grau para pegar agora.
func _draw_tabs(at: Vector2, width: float) -> void:
	var tab_width := 96.0
	var base := at.y + TAB_HEIGHT
	draw_line(Vector2(at.x, base), Vector2(at.x + width, base), BORDER)
	for index: int in TalentData.TABS.size():
		var rect := Rect2(at.x + (tab_width + 3.0) * index, at.y, tab_width, TAB_HEIGHT)
		var open_tab_here := index == _tab
		draw_rect(rect, NODE_BACK if open_tab_here else Color(NODE_BACK, 0.5))
		if open_tab_here:
			draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2.0)), EMBER)
			if _focus == Focus.TABS:
				draw_rect(rect, HIGHLIGHT)
		draw_rect(rect, EMBER if open_tab_here and _focus == Focus.TABS else BORDER, false, 1.0)
		if open_tab_here:
			# Sem base: a aba aberta continua no painel.
			draw_line(Vector2(rect.position.x + 1.0, base), Vector2(rect.end.x - 1.0, base), PANEL)
		_text(TalentData.TAB_TITLES[TalentData.TABS[index]].to_upper(), Vector2(rect.position.x, rect.position.y + 11.0),
			rect.size.x, HORIZONTAL_ALIGNMENT_CENTER, 8, EMBER if open_tab_here else TEXT_DIM)
		if _tab_ready[index]:
			draw_rect(Rect2(rect.end.x - 7.0, rect.position.y + 5.0, 3.0, 3.0), GOOD)


## Faixa do combo: os golpes do Z em fila e, ao lado, os direcionais (acesos
## os liberados), para o jogador ver o que a aba está abrindo.
func _draw_combo(rect: Rect2) -> void:
	var key := Controls.key(&"attack")
	var x := rect.position.x
	var mid := rect.position.y + 15.0
	_text("COMBO", Vector2(x, rect.position.y + 6.0), 60.0, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER.darkened(0.15))
	var box := Vector2(20.0, 16.0)
	for index: int in _hero_class.combo.size():
		var attack := _hero_class.combo[index]
		var cell := Rect2(Vector2(x, mid - 5.0), box)
		draw_rect(cell, NODE_BACK)
		draw_rect(cell, EMBER if attack.heavy else TEXT_DIM, false, 1.0)
		_text(key, Vector2(cell.position.x, cell.position.y + 11.0), box.x, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT)
		_text("%dº" % (index + 1), Vector2(cell.position.x, cell.end.y + 9.0), box.x, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT_DIM)
		x += box.x
		if index < _hero_class.combo.size() - 1:
			draw_line(Vector2(x + 2.0, mid + 3.0), Vector2(x + 8.0, mid + 3.0), TEXT_DIM)
			x += 10.0
	x += 16.0
	_text("golpes que se liberam:", Vector2(x, rect.position.y + 6.0), 300.0, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	var chips := 0
	for node: TalentData in _hero_data.talents:
		if node.directional != &"":
			chips += 1
	var chip_width := floorf((rect.end.x - x - 4.0 * chips) / maxi(chips, 1))
	for node: TalentData in _hero_data.talents:
		if node.directional == &"":
			continue
		var owned := HeroProgress.rank(_hero_data.id, node.id)
		var tone := (EMBER if owned > 0 else TEXT_OFF)
		var chip := Rect2(x, mid - 5.0, chip_width, box.y)
		draw_rect(chip, NODE_BACK)
		draw_rect(chip, tone.darkened(0.3), false, 1.0)
		var after := _move_keys(Vector2(chip.position.x + 4.0, chip.position.y + 11.0), node.directional, tone)
		_text(node.title, Vector2(after + 5.0, chip.position.y + 11.0), chip.end.x - after - 6.0, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT if owned > 0 else TEXT_OFF)
		_text("liberado" if owned > 0 else "trancado", Vector2(chip.position.x, chip.end.y + 9.0), chip_width, HORIZONTAL_ALIGNMENT_CENTER, 8,
			GOOD if owned > 0 else TEXT_OFF)
		x += chip_width + 4.0


## Escreve o comando do golpe [param key] (o de lado: dois toques; os
## outros: seta + ataque; o mergulho, no ar). Devolve o x onde acabou.
func _move_keys(at: Vector2, key: StringName, color: Color) -> float:
	var attack := Controls.key(&"attack")
	var label: String
	match key:
		ClassData.UP:
			label = "%s+%s" % [Controls.key(&"move_up"), attack]
		ClassData.DOWN:
			label = "%s+%s" % [Controls.key(&"move_down"), attack]
		ClassData.DOWN_AIR:
			label = "ar %s+%s" % [Controls.key(&"move_down"), attack]
		_:
			label = "%s%s" % [Controls.key(&"move_right"), Controls.key(&"move_right")]
	_text(label, at, 60.0, HORIZONTAL_ALIGNMENT_LEFT, 8, color)
	return at.x + _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x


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
		var current := _focus == Focus.NODES and column == _column and row == _row
		if current:
			draw_rect(rect, HIGHLIGHT)
		draw_rect(rect, EMBER if current else tone.darkened(0.45), false, 1.0)
		_text(node.title, rect.position + Vector2(5.0, 9.0), rect.size.x - 8.0, HORIZONTAL_ALIGNMENT_LEFT, 8, tone)
		# Quanto o nó já soma, ao lado dos quadradinhos.
		_text(node.total_text(owned), rect.position + Vector2(5.0, 9.0), rect.size.x - 10.0, HORIZONTAL_ALIGNMENT_RIGHT, 8, EMBER)
		_text(_status(node, owned, blocker), rect.position + Vector2(5.0, 18.0), rect.size.x - 8.0, HORIZONTAL_ALIGNMENT_LEFT, 8,
			GOOD if blocker == AccountState.Blocker.NONE else TEXT_OFF)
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
	if _focus == Focus.RESPEC:
		draw_rect(rect, HIGHLIGHT)
		draw_rect(Rect2(rect.position, Vector2(2.0, rect.size.y)), EMBER)
	_text("Refazer a árvore", rect.position + Vector2(5.0, 8.0), rect.size.x, HORIZONTAL_ALIGNMENT_LEFT, 8,
		TEXT if can else TEXT_OFF)
	_text("devolve todos os pontos e %d cinzas" % refund if can else "nada gasto ainda",
		rect.position + Vector2(0.0, 8.0), rect.size.x - 5.0, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM if can else TEXT_OFF)


## O nó sob o cursor por extenso: o que faz e o que falta para pegar.
func _draw_detail(at: Vector2, width: float) -> void:
	var node := _current()
	if _focus == Focus.TABS:
		_text("Aba %s" % TalentData.TAB_TITLES[TalentData.TABS[_tab]], at, width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT)
		_text(TAB_HELP[TalentData.TABS[_tab]], at + Vector2(0, 11), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
		_text("Os pontos são os mesmos para as três abas: um por nível.", at + Vector2(0, 24), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
		return
	if node == null:
		_text("Refazer a árvore", at, width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT)
		_text("Tira todos os graus das três abas. Os pontos voltam inteiros; das cinzas pagas, volta a metade.",
			at + Vector2(0, 11), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
		return
	var owned := HeroProgress.rank(_hero_data.id, node.id)
	var blocker := HeroProgress.blocker(_hero_data.id, node)
	_text("%s   (grau %d de %d)" % [node.title, owned, node.max_rank()], at, width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT)
	_text(node.text(owned), at + Vector2(0, 11), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	if blocker == AccountState.Blocker.COMPLETE:
		_text("Completo.", at + Vector2(0, 24), width, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER)
		return
	var price := "Próximo grau: nível %d  ·  %d ponto%s  ·  %d cinzas" % [node.level_after(owned), node.cost_after(owned),
		"" if node.cost_after(owned) == 1 else "s", node.ash_cost_after(owned)]
	_text(price, at + Vector2(0, 24), width, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER)
	_text(_reason(node, blocker), at + Vector2(0, 24), width, HORIZONTAL_ALIGNMENT_RIGHT, 8,
		GOOD if blocker == AccountState.Blocker.NONE else TEXT_DIM)


## Cor do nó: completo, com grau, disponível ou trancado.
func _tone(owned: int, blocker: AccountState.Blocker) -> Color:
	if blocker == AccountState.Blocker.COMPLETE:
		return EMBER
	if blocker == AccountState.Blocker.NONE or owned > 0:
		return TEXT
	return TEXT_OFF


## Segunda linha do nó: o que falta, em poucas letras.
func _status(node: TalentData, owned: int, blocker: AccountState.Blocker) -> String:
	match blocker:
		AccountState.Blocker.COMPLETE:
			return "completo"
		AccountState.Blocker.LEVEL:
			return "nível %d" % node.level_after(owned)
		AccountState.Blocker.REQUIRES:
			return "trancado"
	return "%d pt · %d cinzas" % [node.cost_after(owned), node.ash_cost_after(owned)]


func _reason(node: TalentData, blocker: AccountState.Blocker) -> String:
	match blocker:
		AccountState.Blocker.LEVEL:
			return "falta nível"
		AccountState.Blocker.REQUIRES:
			return "exige %s" % _hero_data.find_talent(node.requires).title
		AccountState.Blocker.POINTS:
			return "faltam pontos"
		AccountState.Blocker.ASHES:
			return "faltam cinzas"
	return "%s para pegar" % Controls.key(&"attack")


func _row_of(nodes: Array, node_id: StringName) -> int:
	if node_id == &"":
		return -1
	for row: int in nodes.size():
		if (nodes[row] as TalentData).id == node_id:
			return row
	return -1
