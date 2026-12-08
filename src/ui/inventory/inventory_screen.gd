class_name InventoryScreen
extends Control
## O inventário do herói: quem ele é, o que veste, o que leva e as cinzas.
##
## Em cima, à esquerda, a ficha (nome, classe, nível e os números do herói
## já com os bônus). No meio a figura de corpo inteiro, com as casas de
## equipamento ([enum GearData.Slot]) nas duas laterais. Embaixo a mochila
## em grade larga (provisões e peças soltas) e, no rodapé, o nome do que
## está escolhido e a bolsa de cinzas: as guardadas no Refúgio e, fora dele,
## as que o herói carrega (e perde se morrer).
##
## A figura é opcional ([method PortraitCatalog.body]): sem o arquivo, o vão
## fica vazio.
##
## Quem guarda tudo é a conta ([AccountState]); online a do servidor manda.
## Trocar de equipamento só no Refúgio ou no Pátio de Treino.
##
## Controles: as setas escolhem; atacar ou interagir veste ou tira a peça;
## a tecla do inventário, Esc ou esquivar fecham. Levar um golpe fecha sozinho.

signal closed

const PANEL := Color(0.05, 0.04, 0.05, 0.95)
const BORDER := Color(0.32, 0.27, 0.22)
const TEXT := Color(0.82, 0.78, 0.70)
const TEXT_DIM := Color(0.55, 0.52, 0.48)
const TEXT_OFF := Color(0.36, 0.34, 0.32)
const EMBER := Color(0.85, 0.52, 0.22)
const BLOOD := Color(0.75, 0.25, 0.2)
const HIGHLIGHT := Color(0.85, 0.52, 0.22, 0.14)
const CARD := Color(0.09, 0.075, 0.08, 0.95)
const CARD_EDGE := Color(0.22, 0.19, 0.17)
const SOCKET := Color(0.03, 0.025, 0.03)
## Fundo do vão da figura: de cima para baixo.
const STAGE_TOP := Color(0.10, 0.085, 0.10)
const STAGE_BOTTOM := Color(0.03, 0.025, 0.03)

const PANEL_SIZE := Vector2(500, 342)
const TITLE_HEIGHT := 28.0
## Faixa de cima: ficha à esquerda, figura e casas à direita.
const TOP_HEIGHT := 160.0
const SHEET_WIDTH := 168.0
## Casas de equipamento: lado do engaste e vão entre eles.
const SLOT := 30.0
const SLOT_GAP := 8.0
## Casas de cada lado da figura, de cima para baixo.
const LEFT_SLOTS: Array[int] = [GearData.Slot.HEAD, GearData.Slot.BODY, GearData.Slot.HANDS, GearData.Slot.FEET]
const RIGHT_SLOTS: Array[int] = [GearData.Slot.WEAPON, GearData.Slot.AMULET, GearData.Slot.RING]
## Mochila: grade de engastes.
const BAG_COLUMNS := 14
const BAG_ROWS := 3
const CELL := 30.0
const CELL_GAP := 4.0

enum Pane { SLOTS, BAG }

var _font: Font
var _hero: Node
var _side: Pane = Pane.BAG
## Casa escolhida ([enum GearData.Slot]).
var _slot: int = GearData.Slot.HEAD
var _cell: int = 0
## O que há na mochila agora (refeito a cada quadro aberto): { "kind":
## "supply" | "gear", "id", "title", "count", "note" }.
var _bag: Array[Dictionary] = []
## Aviso curto no rodapé ("só no Refúgio") e quanto tempo ainda fica.
var _notice: String = ""
var _notice_left: float = 0.0


func _ready() -> void:
	_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# O ferro e o retrato são arte fina, reduzida: precisam de filtro liso.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	visible = false


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	visible = true
	_notice_left = 0.0
	_rebuild_bag()
	_cell = 0
	_slot = GearData.Slot.HEAD
	_side = Pane.BAG if not _bag.is_empty() else Pane.SLOTS
	add_to_group(Interactable.MODAL_GROUP)
	_hero = get_tree().get_first_node_in_group(&"hero")
	if _hero != null:
		_hero.set(&"velocity", Vector2.ZERO)
		# Parado, mas ainda com chão sob os pés (ver [method _physics_process]).
		_hero.set(&"disable_mode", CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE)
		_hero.process_mode = Node.PROCESS_MODE_DISABLED
		var health: Node = _hero.get(&"health")
		if health != null and not health.is_connected(&"damaged", _on_hero_damaged):
			health.connect(&"damaged", _on_hero_damaged)
	Sfx.play(&"step", -4.0)


func close() -> void:
	if not visible:
		return
	visible = false
	remove_from_group(Interactable.MODAL_GROUP)
	closed.emit()
	var hero := _hero
	_hero = null
	if not is_instance_valid(hero):
		return
	hero.call(&"take_requested_buttons")
	var health: Node = hero.get(&"health")
	if health != null and health.is_connected(&"damaged", _on_hero_damaged):
		health.disconnect(&"damaged", _on_hero_damaged)
	# Solta o herói só no quadro seguinte: o aperto que fechou o inventário
	# não pode virar esquiva ou golpe.
	await get_tree().process_frame
	if is_instance_valid(hero) and not visible:
		hero.process_mode = Node.PROCESS_MODE_INHERIT


## Herói sem servidor (ainda conectando): parado ninguém o move, então quem
## dá os passos dele, sem tecla nenhuma, é esta tela. Online é a rede.
func _physics_process(delta: float) -> void:
	if not visible or not is_instance_valid(_hero) or not _hero.get(&"local_control"):
		return
	var input := HeroInput.new()
	input.buttons = _hero.call(&"take_requested_buttons")
	_hero.call(&"tick", input, delta)


func _process(delta: float) -> void:
	if not visible:
		return
	_notice_left = maxf(_notice_left - delta, 0.0)
	_rebuild_bag()
	queue_redraw()


func _on_hero_damaged(_amount: int, _source: Node) -> void:
	close()


## Dá para trocar de equipamento aqui? Só no Refúgio e no Pátio de Treino.
func _can_change() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path in [SceneFlow.LOBBY, SceneFlow.TRAINING]


# --- Mochila -----------------------------------------------------------------------

func _rebuild_bag() -> void:
	_bag.clear()
	for supply: SupplyData in SupplyCatalog.all():
		var stock := Profile.supply_count(supply.id)
		var count := stock
		var note := "no estoque do Refúgio  %d/%d" % [stock, supply.max_count]
		if supply.id == SupplyCatalog.BANDAGE:
			if RunRecord.in_run:
				count = RunRecord.bandages
				note = "levando %d   ·   no estoque do Refúgio %d   ·   %s usa" % [count, stock, Controls.key(&"use_item")]
			else:
				note += "   ·   leva até %d por saída" % WorldState.bandage_carry()
		elif RunRecord.in_run and RunRecord.has_supply(supply.id):
			count = 1
			note = "valendo nesta saída"
		if count > 0:
			_bag.append({"kind": "supply", "id": supply.id, "title": supply.title, "count": count, "note": note})
	for gear: GearData in GearCatalog.all():
		var free := Profile.state.gear_free(gear.id)
		if free > 0:
			_bag.append(_gear_entry(gear, free))
	_cell = clampi(_cell, 0, BAG_COLUMNS * BAG_ROWS - 1)


func _gear_entry(gear: GearData, count: int) -> Dictionary:
	return {"kind": "gear", "id": gear.id, "title": gear.title, "count": count,
		"note": "%s   ·   %s" % [GearData.slot_title(gear.slot), gear.stats_line()]}


func _equipped(slot: int) -> GearData:
	return GearCatalog.find(Profile.state.equipped_in(Profile.selected_hero, slot))


## O que está escolhido agora ({} = casa ou engaste vazio).
func _current() -> Dictionary:
	if _side == Pane.SLOTS:
		var gear := _equipped(_slot)
		return _gear_entry(gear, 1) if gear != null else {}
	return _bag[_cell] if _cell < _bag.size() else {}


# --- Entrada -------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction):
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"inventory") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"dodge"):
		close()
	elif event.is_action_pressed(&"move_left", true):
		_step(Vector2i.LEFT)
	elif event.is_action_pressed(&"move_right", true):
		_step(Vector2i.RIGHT)
	elif event.is_action_pressed(&"move_up", true):
		_step(Vector2i.UP)
	elif event.is_action_pressed(&"move_down", true):
		_step(Vector2i.DOWN)
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"attack"):
		_confirm()


## Anda pela tela: as duas colunas de casas em cima, a mochila embaixo.
func _step(direction: Vector2i) -> void:
	var before := [_side, _slot, _cell]
	if _side == Pane.SLOTS:
		var on_left := _slot in LEFT_SLOTS
		var column := LEFT_SLOTS if on_left else RIGHT_SLOTS
		var row := column.find(_slot)
		if direction.y != 0:
			if row + direction.y >= column.size():
				# Passou da última casa: desce para a mochila, do mesmo lado.
				_side = Pane.BAG
				_cell = 0 if on_left else BAG_COLUMNS - 1
			else:
				_slot = column[maxi(row + direction.y, 0)]
		elif (direction.x > 0) == on_left:
			var other := RIGHT_SLOTS if on_left else LEFT_SLOTS
			_slot = other[mini(row, other.size() - 1)]
	else:
		var column := _cell % BAG_COLUMNS
		@warning_ignore("integer_division")
		var row := _cell / BAG_COLUMNS
		if direction.y < 0 and row == 0:
			_side = Pane.SLOTS
			@warning_ignore("integer_division")
			_slot = LEFT_SLOTS[-1] if column < BAG_COLUMNS / 2 else RIGHT_SLOTS[-1]
		else:
			column = clampi(column + direction.x, 0, BAG_COLUMNS - 1)
			row = clampi(row + direction.y, 0, BAG_ROWS - 1)
			_cell = row * BAG_COLUMNS + column
	if before != [_side, _slot, _cell]:
		Sfx.play(&"step", -10.0)


## Veste a peça escolhida na mochila, ou tira a da casa escolhida.
func _confirm() -> void:
	var entry := _current()
	if entry.is_empty() or entry["kind"] != "gear":
		return
	if not _can_change():
		_say("troque de equipamento no Refúgio")
		Sfx.play(&"deny", -6.0)
		return
	var done := Profile.unequip(_slot) if _side == Pane.SLOTS else Profile.equip(entry["id"])
	Sfx.play(&"step" if done else &"deny", -2.0 if done else -6.0)


func _say(text: String) -> void:
	_notice = text
	_notice_left = 2.5


# --- Desenho ---------------------------------------------------------------------

func _draw() -> void:
	var panel := Rect2(((size - PANEL_SIZE) * 0.5).round(), PANEL_SIZE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
	draw_rect(panel, PANEL)
	draw_rect(panel, Color(0, 0, 0), false, 3.0)
	draw_rect(panel.grow(-2.0), BORDER, false, 1.0)
	var left := panel.position.x + 12.0
	var width := panel.size.x - 24.0
	_text("INVENTÁRIO", Vector2(left, panel.position.y + 20.0), width, HORIZONTAL_ALIGNMENT_CENTER, 16, EMBER)
	draw_line(Vector2(left, panel.position.y + TITLE_HEIGHT), Vector2(left + width, panel.position.y + TITLE_HEIGHT), BORDER)

	var top := panel.position.y + TITLE_HEIGHT + 6.0
	_draw_sheet(Rect2(left, top, SHEET_WIDTH, TOP_HEIGHT))
	_draw_stage(Rect2(left + SHEET_WIDTH + 6.0, top, width - SHEET_WIDTH - 6.0, TOP_HEIGHT))

	var bag_top := top + TOP_HEIGHT + 6.0
	_text("MOCHILA", Vector2(left, bag_top + 9.0), 100, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT)
	_text("%d de %d" % [_bag.size(), BAG_COLUMNS * BAG_ROWS], Vector2(left + 44.0, bag_top + 9.0), 100, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	_text("o que você carrega se perde se você morrer" if RunRecord.in_run else "no Refúgio tudo está a salvo",
		Vector2(left, bag_top + 9.0), width, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)
	var grid_at := Vector2(left + (width - (BAG_COLUMNS * (CELL + CELL_GAP) - CELL_GAP)) * 0.5, bag_top + 14.0)
	_draw_bag(grid_at)
	_draw_footer(Rect2(left, grid_at.y + BAG_ROWS * (CELL + CELL_GAP) + 2.0, width, 16.0))
	_text("%s %s %s %s escolher   ·   %s vestir ou tirar   ·   %s fechar" % [Controls.key(&"move_left"),
		Controls.key(&"move_right"), Controls.key(&"move_up"), Controls.key(&"move_down"), Controls.key(&"attack"),
		Controls.key(&"inventory")], Vector2(panel.position.x, panel.end.y - 7.0), panel.size.x, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT_DIM)


## A ficha: nome, classe e nível no alto; embaixo os nove atributos do herói
## como estão agora, com nível e equipamento somados.
func _draw_sheet(rect: Rect2) -> void:
	var hero := HeroRoster.find(Profile.selected_hero)
	var hero_class := hero.find_class(Profile.selected_class(hero.id))
	var stats := HeroStats.compute(hero)
	draw_rect(rect, CARD)
	draw_rect(rect, CARD_EDGE, false, 1.0)
	# Placa do nome, com o nível num círculo à esquerda.
	var plate := Rect2(rect.position + Vector2(4, 4), Vector2(rect.size.x - 8.0, 30.0))
	draw_rect(plate, Color(0.20, 0.07, 0.06))
	draw_rect(plate, Color(0.42, 0.16, 0.12), false, 1.0)
	var badge := plate.position + Vector2(15, 15)
	draw_circle(badge, 10.0, SOCKET)
	draw_arc(badge, 10.0, 0.0, TAU, 24, EMBER, 1.0, true)
	_text(str(HeroProgress.level(hero.id)), Vector2(badge.x - 10.0, badge.y + 3.0), 20, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT)
	_text(hero.display_name.to_upper(), Vector2(plate.position.x + 30.0, plate.position.y + 16.0), plate.size.x - 34.0, HORIZONTAL_ALIGNMENT_LEFT, 16, TEXT)
	_text(hero_class.title, Vector2(plate.position.x + 30.0, plate.position.y + 26.0), plate.size.x - 34.0, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER)

	# Os nove atributos que crescem (Italo, 2026-12-08), com os nomes dele.
	# O resto do herói é fixo e não aparece aqui.
	var defense := roundi(stats.value(&"defense"))
	var rows: Array[Array] = [
		["Vida Máxima", str(hero_class.max_health + roundi(stats.value(&"max_health")))],
		["Dano de Ataque", str(roundi(stats.value(&"attack_power")))],
		["Dano Especial", str(roundi(stats.value(&"special_power")))],
		["Chance Crítica", "%d%%" % roundi(stats.crit_chance() * 100.0)],
		["Dano Crítico", _percent(stats.crit_damage())],
		["Defesa", "%d  (-%d%% dano)" % [defense, roundi((1.0 - stats.damage_taken_mult()) * 100.0)] if defense > 0 else "0"],
		["Ganho de Mana", _percent(stats.mana_gain())],
		["Cooldown", _percent(stats.cooldown_divisor() - 1.0)],
		["Recuperação de HP", "%s%% /s" % String.num(stats.regen() * 100.0, 1) if stats.regen() > 0.0 else "0% /s"],
	]
	var y := plate.end.y + 13.0
	for row: Array in rows:
		var plain: bool = row[1] in ["+0%", "0%", "0", "0% /s"]
		_text(row[0], Vector2(rect.position.x + 8.0, y), rect.size.x - 16.0, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
		_text(row[1], Vector2(rect.position.x + 8.0, y), rect.size.x - 16.0, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_OFF if plain else TEXT)
		draw_line(Vector2(rect.position.x + 8.0, y + 4.0), Vector2(rect.end.x - 8.0, y + 4.0), Color(CARD_EDGE, 0.5))
		y += 13.0


static func _percent(amount: float) -> String:
	var value := roundi(amount * 100.0)
	return "%+d%%" % value if value != 0 else "+0%"


## O vão da figura: o herói de corpo inteiro no meio e as casas de
## equipamento nas duas laterais.
func _draw_stage(rect: Rect2) -> void:
	var points := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	draw_polygon(points, PackedColorArray([STAGE_TOP, STAGE_TOP, STAGE_BOTTOM, STAGE_BOTTOM]))
	draw_rect(rect, CARD_EDGE, false, 1.0)
	var body := PortraitCatalog.body(Profile.selected_hero)
	if body != null:
		var height := rect.size.y - 8.0
		var body_size := Vector2(height * body.get_width() / body.get_height(), height)
		var at := Vector2(rect.get_center().x - body_size.x * 0.5, rect.end.y - 4.0 - height)
		# Sombra no chão, sob os pés.
		draw_set_transform(Vector2(rect.get_center().x, rect.end.y - 8.0), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, body_size.x * 0.42, Color(0, 0, 0, 0.55))
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect(body, Rect2(at, body_size), false)
	for row: int in LEFT_SLOTS.size():
		_draw_slot(_slot_rect(rect, true, row), LEFT_SLOTS[row])
	for row: int in RIGHT_SLOTS.size():
		_draw_slot(_slot_rect(rect, false, row), RIGHT_SLOTS[row])


func _slot_rect(stage: Rect2, on_left: bool, row: int) -> Rect2:
	var x := stage.position.x + 8.0 if on_left else stage.end.x - 8.0 - SLOT
	return Rect2(x, stage.position.y + 8.0 + row * (SLOT + SLOT_GAP), SLOT, SLOT)


## Uma casa de equipamento: a peça vestida ou, vazia, o nome da casa.
func _draw_slot(rect: Rect2, slot: int) -> void:
	var gear := _equipped(slot)
	_socket(rect, gear.id if gear != null else &"", gear.title if gear != null else "")
	if gear == null:
		_text(GearData.slot_title(slot).to_upper(), Vector2(rect.position.x - 10.0, rect.get_center().y + 3.0), rect.size.x + 20.0,
			HORIZONTAL_ALIGNMENT_CENTER, 6, TEXT_OFF)
	if _side == Pane.SLOTS and slot == _slot:
		draw_rect(rect, HIGHLIGHT)
		draw_rect(rect.grow(1.0), EMBER, false, 1.0)


## A mochila: uma grade de engastes, com a quantidade no canto de cada um.
func _draw_bag(at: Vector2) -> void:
	for index: int in BAG_COLUMNS * BAG_ROWS:
		@warning_ignore("integer_division")
		var rect := Rect2(at.x + (index % BAG_COLUMNS) * (CELL + CELL_GAP), at.y + (index / BAG_COLUMNS) * (CELL + CELL_GAP), CELL, CELL)
		var entry: Dictionary = _bag[index] if index < _bag.size() else {}
		_socket(rect, entry.get("id", &""), entry.get("title", ""))
		if not entry.is_empty() and int(entry["count"]) > 1:
			_text(str(entry["count"]), Vector2(rect.position.x, rect.end.y - 2.0), rect.size.x - 2.0, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT)
		if _side == Pane.BAG and index == _cell:
			draw_rect(rect, HIGHLIGHT)
			draw_rect(rect.grow(1.0), EMBER, false, 1.0)


## Rodapé: à esquerda o nome do que está escolhido (uma linha, sem ficha);
## à direita as cinzas.
func _draw_footer(rect: Rect2) -> void:
	var base := rect.position.y + 11.0
	var entry := _current()
	if _notice_left > 0.0:
		_text(_notice, Vector2(rect.position.x, base), 300, HORIZONTAL_ALIGNMENT_LEFT, 8, BLOOD)
	elif entry.is_empty():
		if _side == Pane.SLOTS:
			_text("%s: nada vestido" % GearData.slot_title(_slot), Vector2(rect.position.x, base), 300, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_OFF)
	else:
		var name_width := _font.get_string_size(str(entry["title"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		_text(str(entry["title"]).to_upper(), Vector2(rect.position.x, base), 300, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER)
		_text(str(entry["note"]), Vector2(rect.position.x + name_width + 8.0, base), 300.0 - name_width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	var right := rect.end.x
	_purse(Rect2(right - 84.0, rect.position.y, 84.0, rect.size.y), "CINZAS", Profile.ashes, EMBER)
	if RunRecord.in_run:
		_purse(Rect2(right - 84.0 - 100.0, rect.position.y, 96.0, rect.size.y), "CARREGANDO", RunRecord.carried_ashes, TEXT)


## Bolsa de cinzas: ícone (se houver), rótulo e o número.
func _purse(rect: Rect2, label: String, amount: int, color: Color) -> void:
	draw_rect(rect, CARD)
	draw_rect(rect, CARD_EDGE, false, 1.0)
	var icon := ItemIcons.icon(&"ash")
	var label_at := rect.position.x + 5.0
	if icon != null:
		draw_texture_rect(icon, Rect2(rect.position + Vector2(3, 2), Vector2(12, 12)), false)
		label_at += 13.0
	_text(label, Vector2(label_at, rect.position.y + 11.0), 60, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	_text(str(amount), Vector2(rect.position.x, rect.position.y + 11.0), rect.size.x - 5.0, HORIZONTAL_ALIGNMENT_RIGHT, 8, color)


## Engaste escuro com o ícone de [param id]; sem ícone, as iniciais de
## [param title] (vazio = engaste vazio).
func _socket(rect: Rect2, id: StringName, title: String) -> void:
	draw_rect(rect, SOCKET)
	draw_rect(rect, Color(0, 0, 0), false, 1.0)
	draw_rect(rect.grow(1.0), CARD_EDGE, false, 1.0)
	var icon := ItemIcons.icon(id) if id != &"" else null
	if icon != null:
		draw_texture_rect(icon, rect.grow(-2.0), false)
	elif title != "":
		var initials := ""
		for word: String in title.split(" ", false):
			if word.length() > 2 and initials.length() < 2:
				initials += word[0].to_upper()
		_text(initials, Vector2(rect.position.x, rect.get_center().y + 3.0), rect.size.x, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT_DIM)


func _text(text: String, at: Vector2, width: float, align: HorizontalAlignment, font_size: int, color: Color) -> void:
	if text == "":
		return
	draw_string(_font, at + Vector2.ONE, text, align, width, font_size, Color(0, 0, 0, color.a * 0.8))
	draw_string(_font, at, text, align, width, font_size, color)
