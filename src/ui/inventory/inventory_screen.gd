class_name InventoryScreen
extends Control
## O inventário do herói: as cinzas, o que ele veste e o que leva na mochila.
##
## À esquerda as casas de equipamento ([enum GearData.Slot]); à direita a
## mochila (provisões e peças soltas) e, embaixo dela, a ficha do que está
## escolhido. As cinzas ficam na bolsa do canto: as guardadas no Refúgio e,
## fora dele, as que o herói carrega (e perde se morrer).
##
## Quem guarda tudo é a conta ([AccountState]); online a do servidor manda.
## Trocar de equipamento só no Refúgio ou no Pátio de Treino.
##
## Controles: as setas escolhem; atacar ou interagir veste ou tira a peça;
## a tecla do inventário, Esc ou esquivar fecham. Levar um golpe fecha sozinho.

signal closed

const PANEL := Color(0.05, 0.04, 0.05, 0.94)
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

const PANEL_SIZE := Vector2(448, 256)
const BODY_TOP := 70.0
## Pedaço do ferro da HUD que serve de medalhão (pixels da arte).
const MEDALLION := Rect2(0, 0, 104, 122)
## Coluna das casas de equipamento.
const SLOT_WIDTH := 150.0
const SLOT_HEIGHT := 22.0
const SLOT_GAP := 1.0
## Mochila: grade de engastes.
const BAG_COLUMNS := 8
const BAG_ROWS := 2
const CELL := 28.0
const CELL_GAP := 4.0

enum Pane { SLOTS, BAG }

var _font: Font
var _hero: Node
var _side: Pane = Pane.BAG
var _slot: int = 0
var _cell: int = 0
## O que há na mochila agora (refeito a cada quadro aberto): { "kind":
## "supply" | "gear", "id", "title", "count", "tag", "description", "note" }.
var _bag: Array[Dictionary] = []
## Aviso curto na ficha ("só no Refúgio") e quanto tempo ainda fica.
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
	_slot = 0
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
			_bag.append({"kind": "supply", "id": supply.id, "title": supply.title, "count": count, "tag": "Provisão",
				"description": supply.description, "note": note})
	for gear: GearData in GearCatalog.all():
		var free := Profile.state.gear_free(gear.id)
		if free > 0:
			_bag.append(_gear_entry(gear, free))
	_cell = clampi(_cell, 0, BAG_COLUMNS * BAG_ROWS - 1)


func _gear_entry(gear: GearData, count: int) -> Dictionary:
	return {"kind": "gear", "id": gear.id, "title": gear.title, "count": count,
		"tag": "Equipamento   ·   %s" % GearData.slot_title(gear.slot), "description": gear.description,
		"note": gear.stats_line()}


func _equipped(slot: int) -> GearData:
	return GearCatalog.find(Profile.state.equipped_in(Profile.selected_hero, slot))


## O que a ficha mostra agora ({} = casa ou engaste vazio).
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


func _step(direction: Vector2i) -> void:
	var before := [_side, _slot, _cell]
	if _side == Pane.SLOTS:
		if direction.y != 0:
			_slot = wrapi(_slot + direction.y, 0, GearData.Slot.size())
		elif direction.x > 0:
			_side = Pane.BAG
			@warning_ignore("integer_division")
			_cell = (_cell / BAG_COLUMNS) * BAG_COLUMNS
	else:
		var column := _cell % BAG_COLUMNS
		@warning_ignore("integer_division")
		var row := _cell / BAG_COLUMNS
		if direction.x < 0 and column == 0:
			_side = Pane.SLOTS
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
	_header(panel)
	var body := Rect2(panel.position + Vector2(14, BODY_TOP), Vector2(panel.size.x - 28.0, panel.size.y - BODY_TOP - 22.0))
	_draw_slots(body.position)
	var bag_at := body.position + Vector2(SLOT_WIDTH + 12.0, 0.0)
	_draw_bag(bag_at)
	var bag_height := BAG_ROWS * (CELL + CELL_GAP)
	_sheet(Rect2(bag_at.x, bag_at.y + bag_height + 2.0, body.end.x - bag_at.x, body.size.y - bag_height - 2.0))
	_text("%s %s %s %s escolher   ·   %s vestir ou tirar   ·   %s fechar" % [Controls.key(&"move_left"),
		Controls.key(&"move_right"), Controls.key(&"move_up"), Controls.key(&"move_down"), Controls.key(&"attack"),
		Controls.key(&"inventory")], Vector2(panel.position.x, panel.end.y - 8.0), panel.size.x, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT_DIM)


## Retrato no medalhão, quem é o herói e a bolsa de cinzas.
func _header(panel: Rect2) -> void:
	var hero := HeroRoster.find(Profile.selected_hero)
	var hero_class := hero.find_class(Profile.selected_class(hero.id))
	var at := panel.position + Vector2(6, -2)
	HudOrnate.draw_portrait(self, at, hero.id, EMBER)
	var iron: Texture2D = load("res://assets/ui/hud/hud_frame.png")
	draw_texture_rect_region(iron, Rect2(at, MEDALLION.size * HudOrnate.SCALE), MEDALLION)
	var left := panel.position.x + 66.0
	_text("INVENTÁRIO", Vector2(left, panel.position.y + 32.0), 200, HORIZONTAL_ALIGNMENT_LEFT, 16, EMBER)
	_text("%s   ·   %s   ·   NÍVEL %d" % [hero.display_name.to_upper(), hero_class.title.to_upper(), HeroProgress.level(hero.id)],
		Vector2(left, panel.position.y + 43.0), 220, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT)
	_text("o que você carrega se perde se você morrer" if RunRecord.in_run else "no Refúgio tudo está a salvo",
		Vector2(left, panel.position.y + 54.0), 220, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	_purse(Rect2(panel.end.x - 104.0, panel.position.y + 14.0, 90.0, 30.0), "CINZAS", Profile.ashes, EMBER)
	if RunRecord.in_run:
		_purse(Rect2(panel.end.x - 104.0, panel.position.y + 46.0, 90.0, 14.0), "CARREGANDO", RunRecord.carried_ashes, TEXT)
	var rule_y := panel.position.y + BODY_TOP - 7.0
	draw_line(Vector2(panel.position.x + 14.0, rule_y), Vector2(panel.end.x - 14.0, rule_y), BORDER)


## Bolsa de cinzas: a alta leva o ícone e o número grande; a baixa, uma linha.
func _purse(rect: Rect2, label: String, amount: int, color: Color) -> void:
	draw_rect(rect, CARD)
	draw_rect(rect, CARD_EDGE, false, 1.0)
	if rect.size.y < 20.0:
		_text(label, Vector2(rect.position.x + 5.0, rect.position.y + 10.0), 60, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
		_text(str(amount), Vector2(rect.position.x, rect.position.y + 10.0), rect.size.x - 4.0, HORIZONTAL_ALIGNMENT_RIGHT, 8, color)
		return
	_socket(Rect2(rect.position + Vector2(4, 4), Vector2(22, 22)), &"ash", "")
	_text(label, Vector2(rect.position.x + 30.0, rect.position.y + 11.0), 56, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)
	_text(str(amount), Vector2(rect.position.x + 30.0, rect.position.y + 25.0), 56, HORIZONTAL_ALIGNMENT_RIGHT, 16, color)


## As casas de equipamento, uma por linha: engaste, nome da casa e a peça.
func _draw_slots(at: Vector2) -> void:
	for slot: int in GearData.Slot.size():
		var rect := Rect2(at.x, at.y + slot * (SLOT_HEIGHT + SLOT_GAP), SLOT_WIDTH, SLOT_HEIGHT)
		var current := _side == Pane.SLOTS and slot == _slot
		var gear := _equipped(slot)
		draw_rect(rect, CARD)
		if current:
			draw_rect(rect, HIGHLIGHT)
			draw_rect(rect, EMBER, false, 1.0)
			draw_rect(Rect2(rect.position, Vector2(3.0, rect.size.y)), EMBER)
		else:
			draw_rect(rect, CARD_EDGE, false, 1.0)
		_socket(Rect2(rect.position + Vector2(7, 3), Vector2(16, 16)), gear.id if gear != null else &"", gear.title if gear != null else "")
		_text(GearData.slot_title(slot).to_upper(), Vector2(rect.position.x + 30.0, rect.position.y + 9.0), 110, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
		_text(gear.title if gear != null else "vazio", Vector2(rect.position.x + 30.0, rect.position.y + 18.0), 116,
			HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT if gear != null else TEXT_OFF)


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


## Ficha do que está escolhido: nome, o que é, descrição, bônus e o que
## acontece ao confirmar.
func _sheet(rect: Rect2) -> void:
	draw_rect(rect, CARD)
	draw_rect(rect, CARD_EDGE, false, 1.0)
	var left := rect.position.x + 8.0
	var width := rect.size.x - 16.0
	var entry := _current()
	if entry.is_empty():
		var empty := "%s: nada vestido" % GearData.slot_title(_slot) if _side == Pane.SLOTS else "espaço vazio"
		_text(empty, Vector2(left, rect.position.y + 16.0), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_OFF)
		if _side == Pane.SLOTS:
			_text("escolha uma peça na mochila para vestir", Vector2(left, rect.position.y + 28.0), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_OFF)
		return
	_text(str(entry["title"]).to_upper(), Vector2(left, rect.position.y + 18.0), width, HORIZONTAL_ALIGNMENT_LEFT, 16, EMBER)
	_text(str(entry["tag"]), Vector2(left, rect.position.y + 29.0), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	draw_line(Vector2(left, rect.position.y + 34.0), Vector2(left + width, rect.position.y + 34.0), CARD_EDGE)
	var text_at := Vector2(left, rect.position.y + 45.0)
	draw_multiline_string(_font, text_at + Vector2.ONE, entry["description"], HORIZONTAL_ALIGNMENT_LEFT, width, 8, 3, Color(0, 0, 0, 0.8))
	draw_multiline_string(_font, text_at, entry["description"], HORIZONTAL_ALIGNMENT_LEFT, width, 8, 3, TEXT)
	var base := rect.end.y - 6.0
	if entry["kind"] == "gear":
		_text(str(entry["note"]), Vector2(left, base - 10.0), width, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER)
		if _notice_left > 0.0:
			_text(_notice, Vector2(left, base), width, HORIZONTAL_ALIGNMENT_LEFT, 8, BLOOD)
		elif _can_change():
			_text("%s  %s" % [Controls.key(&"attack"), "tirar" if _side == Pane.SLOTS else "vestir"], Vector2(left, base), width,
				HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER)
		else:
			_text("troque de equipamento no Refúgio", Vector2(left, base), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	else:
		_text(str(entry["note"]), Vector2(left, base), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)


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
