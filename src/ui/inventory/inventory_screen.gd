class_name InventoryScreen
extends Control
## O inventário do herói: quem ele é, o que veste, o que leva e as cinzas.
##
## Duas janelas lado a lado (referência do Italo, 2026-12-08):
## - à esquerda o HERÓI: placa com nível, nome e classe; duas abas
##   (Equipamentos e Acessórios); a figura de corpo inteiro com as casas da
##   aba nas duas laterais; embaixo a casa grande (arma ou colar) e a ficha
##   dos nove atributos em duas colunas, com o bônus do equipamento em verde
##   ("12 + 3");
## - à direita a MOCHILA em grade (rola se passar do que cabe), o nome do que
##   está escolhido e a bolsa de cinzas (guardadas e, fora do Refúgio, as que
##   o herói carrega e perde se morrer).
##
## Casa vazia mostra a silhueta do que vai nela ([method _draw_silhouette]);
## um PNG em assets/ui/slots/<casa>.png toma o lugar (hoje todas têm, do
## PixelLab, via tools/art/slot_icons.py).
## A figura é opcional ([method PortraitCatalog.body]).
##
## Quem guarda tudo é a conta ([AccountState]); online a do servidor manda.
## Trocar de equipamento só no Refúgio ou no Pátio de Treino.
##
## Controles: as setas escolhem; atacar ou interagir veste ou tira a peça;
## a tecla de usar item troca de aba; a do inventário, Esc ou esquivar
## fecham. Levar um golpe fecha sozinho.

signal closed

const PANEL := Color(0.05, 0.04, 0.05, 0.96)
const BORDER := Color(0.32, 0.27, 0.22)
const TEXT := Color(0.82, 0.78, 0.70)
const TEXT_DIM := Color(0.55, 0.52, 0.48)
const TEXT_OFF := Color(0.36, 0.34, 0.32)
const EMBER := Color(0.85, 0.52, 0.22)
const BLOOD := Color(0.75, 0.25, 0.2)
const BONUS := Color(0.42, 0.78, 0.32)
const HIGHLIGHT := Color(0.85, 0.52, 0.22, 0.14)
const CARD := Color(0.09, 0.075, 0.08, 0.95)
const CARD_EDGE := Color(0.22, 0.19, 0.17)
const SOCKET := Color(0.03, 0.025, 0.03)
const SILHOUETTE := Color(0.20, 0.18, 0.17)
## Barra de título das janelas (vinho escuro).
const BAR := Color(0.20, 0.07, 0.06)
const BAR_EDGE := Color(0.42, 0.16, 0.12)
## Coluna das casas, atrás dos engastes (vinho bem apagado).
const COLUMN := Color(0.11, 0.05, 0.05, 0.9)
## Fundo do vão da figura: de cima para baixo.
const STAGE_TOP := Color(0.10, 0.085, 0.10)
const STAGE_BOTTOM := Color(0.03, 0.025, 0.03)

## Janela do herói e janela da mochila, lado a lado.
const HERO_SIZE := Vector2(300, 318)
const BAG_SIZE := Vector2(228, 318)
const WINDOW_GAP := 10.0
const BAR_HEIGHT := 22.0
const TAB_HEIGHT := 14.0
const STAGE_HEIGHT := 150.0
## Casas de equipamento: lado do engaste e vão entre eles.
const SLOT := 30.0
const SLOT_GAP := 6.0
## Pixels da arte da silhueta por ponto da tela do jogo.
const SLOT_ART_SCALE := 3.0
## Casa grande de baixo (arma ou colar).
const BIG_SLOT := Vector2(44, 70)
const TAB_TITLES: Array[String] = ["EQUIPAMENTOS", "ACESSÓRIOS"]
## Por aba: casas da esquerda e da direita (de cima para baixo) e a grande.
const TAB_LEFT: Array[Array] = [
	[GearData.Slot.HEAD, GearData.Slot.BODY, GearData.Slot.HANDS, GearData.Slot.FEET],
	[GearData.Slot.EARRING, GearData.Slot.BRACELET, GearData.Slot.RING],
]
const TAB_RIGHT: Array[Array] = [
	[GearData.Slot.SHOULDERS, GearData.Slot.CAPE, GearData.Slot.BELT, GearData.Slot.LEGS],
	[GearData.Slot.EARRING_2, GearData.Slot.BRACELET_2, GearData.Slot.RING_2],
]
const TAB_BIG: Array[int] = [GearData.Slot.WEAPON, GearData.Slot.AMULET]
## Mochila: grade de engastes; rola de linha em linha.
const BAG_COLUMNS := 7
const BAG_VISIBLE_ROWS := 7
const CELL := 26.0
const CELL_GAP := 4.0

enum Pane { TABS, SLOTS, BIG, BAG }

var _font: Font
var _hero: Node
var _side: Pane = Pane.BAG
var _tab: int = 0
## Casa escolhida ([enum GearData.Slot]).
var _slot: int = GearData.Slot.HEAD
var _cell: int = 0
## Primeira linha da mochila à mostra.
var _scroll: int = 0
## O que há na mochila agora (refeito a cada quadro aberto): { "kind":
## "supply" | "gear", "id", "title", "count", "note" }.
var _bag: Array[Dictionary] = []
## Aviso curto ("só no Refúgio") e quanto tempo ainda fica.
var _notice: String = ""
var _notice_left: float = 0.0
## Arte das silhuetas que o Italo fizer (casa -> textura ou null).
var _slot_art: Dictionary[int, Texture2D] = {}
## Ícones dos atributos da ficha (chave -> textura ou null).
var _stat_art: Dictionary[StringName, Texture2D] = {}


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
	_scroll = 0
	_tab = 0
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
	Sfx.play(&"ui_open", -6.0)


func close() -> void:
	if not visible:
		return
	visible = false
	Sfx.play(&"ui_back", -8.0)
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


## Dá para trocar de equipamento aqui? Só no Refúgio, no Pátio de Treino e
## junto de uma fogueira de acampamento acesa.
func _can_change() -> bool:
	var scene := get_tree().current_scene
	return (scene != null and scene.scene_file_path in [SceneFlow.LOBBY, SceneFlow.TRAINING]) or WorldState.at_lit_camp()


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
	_cell = clampi(_cell, 0, _bag_rows() * BAG_COLUMNS - 1)


## Linhas da mochila: as que cabem, mais uma vazia se encher.
func _bag_rows() -> int:
	@warning_ignore("integer_division")
	return maxi(BAG_VISIBLE_ROWS, (_bag.size() + BAG_COLUMNS) / BAG_COLUMNS)


func _gear_entry(gear: GearData, count: int) -> Dictionary:
	return {"kind": "gear", "id": gear.id, "title": gear.title, "count": count,
		"note": "%s   ·   %s" % [GearData.slot_title(gear.slot), gear.stats_line()]}


func _equipped(slot: int) -> GearData:
	return GearCatalog.find(Profile.state.equipped_in(Profile.selected_hero, slot))


## O que está escolhido agora ({} = casa ou engaste vazio).
func _current() -> Dictionary:
	if _side == Pane.SLOTS or _side == Pane.BIG:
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
	elif event.is_action_pressed(&"use_item"):
		_set_tab(1 - _tab)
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


## Troca de aba. Quem estava numa casa vai para a mesma linha da outra aba.
func _set_tab(tab: int) -> void:
	if tab == _tab:
		return
	var row := 0
	var on_left := true
	if _side == Pane.SLOTS:
		on_left = _slot in TAB_LEFT[_tab]
		row = (TAB_LEFT[_tab] if on_left else TAB_RIGHT[_tab]).find(_slot)
	_tab = tab
	if _side == Pane.SLOTS:
		var column: Array = TAB_LEFT[_tab] if on_left else TAB_RIGHT[_tab]
		_slot = column[mini(row, column.size() - 1)]
	elif _side == Pane.BIG:
		_slot = TAB_BIG[_tab]
	Sfx.play(&"ui_move", -6.0)


## Anda pela tela: abas no alto, as duas colunas de casas, a casa grande
## embaixo à esquerda e a mochila na janela da direita.
func _step(direction: Vector2i) -> void:
	var before := [_side, _slot, _cell, _tab]
	var left: Array = TAB_LEFT[_tab]
	var right: Array = TAB_RIGHT[_tab]
	match _side:
		Pane.TABS:
			if direction.x != 0:
				_set_tab(0 if direction.x < 0 else 1)
			elif direction.y > 0:
				_side = Pane.SLOTS
				_slot = left[0]
		Pane.SLOTS:
			var on_left := _slot in left
			var column: Array = left if on_left else right
			var row := column.find(_slot)
			if direction.y < 0:
				if row == 0:
					_side = Pane.TABS
				else:
					_slot = column[row - 1]
			elif direction.y > 0:
				if row + 1 >= column.size():
					_side = Pane.BIG
					_slot = TAB_BIG[_tab]
				else:
					_slot = column[row + 1]
			elif direction.x > 0:
				if on_left:
					_slot = right[mini(row, right.size() - 1)]
				else:
					_go_to_bag(row)
			elif not on_left:
				_slot = left[mini(row, left.size() - 1)]
		Pane.BIG:
			if direction.y < 0:
				_side = Pane.SLOTS
				_slot = left[-1]
			elif direction.x > 0:
				_go_to_bag(BAG_VISIBLE_ROWS - 1)
		Pane.BAG:
			var column := _cell % BAG_COLUMNS
			@warning_ignore("integer_division")
			var row := _cell / BAG_COLUMNS
			if direction.x < 0 and column == 0:
				_side = Pane.SLOTS
				_slot = right[clampi(row - _scroll, 0, right.size() - 1)]
			else:
				column = clampi(column + direction.x, 0, BAG_COLUMNS - 1)
				row = clampi(row + direction.y, 0, _bag_rows() - 1)
				_cell = row * BAG_COLUMNS + column
				_scroll = clampi(_scroll, row - BAG_VISIBLE_ROWS + 1, row)
	if before != [_side, _slot, _cell, _tab]:
		Sfx.play(&"ui_move", -10.0)


func _go_to_bag(row: int) -> void:
	_side = Pane.BAG
	_cell = (_scroll + clampi(row, 0, BAG_VISIBLE_ROWS - 1)) * BAG_COLUMNS


## Veste a peça escolhida na mochila, ou tira a da casa escolhida.
func _confirm() -> void:
	if _side == Pane.TABS:
		_set_tab(1 - _tab)
		return
	var entry := _current()
	if entry.is_empty() or entry["kind"] != "gear":
		return
	if not _can_change():
		_say("troque de equipamento no Refúgio")
		Sfx.play(&"deny", -6.0)
		return
	var done := Profile.unequip(_slot) if _side != Pane.BAG else Profile.equip(entry["id"])
	Sfx.play(&"ui_confirm" if done else &"ui_deny", -4.0 if done else -6.0)


func _say(text: String) -> void:
	_notice = text
	_notice_left = 2.5


# --- Desenho ---------------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
	var total := Vector2(HERO_SIZE.x + WINDOW_GAP + BAG_SIZE.x, HERO_SIZE.y)
	var origin := ((size - total) * 0.5 - Vector2(0, 6)).round()
	var hero_rect := Rect2(origin, HERO_SIZE)
	var bag_rect := Rect2(origin + Vector2(HERO_SIZE.x + WINDOW_GAP, 0), BAG_SIZE)
	_draw_hero_window(hero_rect)
	_draw_bag_window(bag_rect)
	_text("%s %s %s %s escolher   ·   %s vestir ou tirar   ·   %s troca de aba   ·   %s fechar" % [
		Controls.key(&"move_left"), Controls.key(&"move_right"), Controls.key(&"move_up"), Controls.key(&"move_down"),
		Controls.key(&"attack"), Controls.key(&"use_item"), Controls.key(&"inventory")],
		Vector2(0, hero_rect.end.y + 11.0), size.x, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT_DIM)


## Moldura de janela com a barra de título vinho.
func _window(rect: Rect2) -> Rect2:
	draw_rect(rect, PANEL)
	draw_rect(rect, Color(0, 0, 0), false, 3.0)
	draw_rect(rect.grow(-2.0), BORDER, false, 1.0)
	var bar := Rect2(rect.position + Vector2(4, 4), Vector2(rect.size.x - 8.0, BAR_HEIGHT))
	draw_rect(bar, BAR)
	draw_rect(bar, BAR_EDGE, false, 1.0)
	# Cantoneiras de ferro nas pontas da barra.
	for x: float in [bar.position.x, bar.end.x]:
		draw_line(Vector2(x, bar.position.y - 2.0), Vector2(x, bar.end.y + 2.0), BORDER, 1.0)
	return bar


func _draw_hero_window(rect: Rect2) -> void:
	var bar := _window(rect)
	var hero := HeroRoster.find(Profile.selected_hero)
	var hero_class := hero.find_class(Profile.selected_class(hero.id))
	# Nível num círculo à esquerda; nome e classe centralizados.
	var badge := bar.position + Vector2(12, bar.size.y * 0.5)
	draw_circle(badge, 8.0, SOCKET)
	draw_arc(badge, 8.0, 0.0, TAU, 24, EMBER, 1.0, true)
	_text(str(HeroProgress.level(hero.id)), Vector2(badge.x - 10.0, badge.y + 3.0), 20, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT)
	var name_text := hero.display_name.to_upper()
	var class_text := "  ·  " + hero_class.title
	var name_width := _font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var class_width := _font.get_string_size(class_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var name_x := bar.get_center().x - (name_width + class_width) * 0.5
	_text(name_text, Vector2(name_x, bar.position.y + 16.0), name_width + 4.0, HORIZONTAL_ALIGNMENT_LEFT, 16, TEXT)
	_text(class_text, Vector2(name_x + name_width, bar.position.y + 15.0), class_width + 4.0, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER)

	var inner_x := rect.position.x + 6.0
	var inner_w := rect.size.x - 12.0
	var tabs_y := bar.end.y + 4.0
	for tab: int in TAB_TITLES.size():
		var tab_rect := Rect2(inner_x + tab * (inner_w * 0.5 + 1.0), tabs_y, inner_w * 0.5 - 1.0, TAB_HEIGHT)
		var on := tab == _tab
		draw_rect(tab_rect, CARD if on else SOCKET)
		draw_rect(tab_rect, BAR_EDGE if on else CARD_EDGE, false, 1.0)
		if on:
			draw_line(tab_rect.position + Vector2(1, 0), Vector2(tab_rect.end.x - 1.0, tab_rect.position.y), EMBER, 1.0)
		_text(TAB_TITLES[tab], Vector2(tab_rect.position.x, tab_rect.position.y + 10.0), tab_rect.size.x,
			HORIZONTAL_ALIGNMENT_CENTER, 8, EMBER if on else TEXT_OFF)
		if _side == Pane.TABS and on:
			draw_rect(tab_rect, HIGHLIGHT)
			draw_rect(tab_rect.grow(1.0), EMBER, false, 1.0)

	var stage := Rect2(inner_x, tabs_y + TAB_HEIGHT + 4.0, inner_w, STAGE_HEIGHT)
	_draw_stage(stage)
	var bottom := Rect2(inner_x, stage.end.y + 4.0, inner_w, rect.end.y - 6.0 - stage.end.y - 4.0)
	draw_rect(bottom, CARD)
	draw_rect(bottom, CARD_EDGE, false, 1.0)
	var big := Rect2(bottom.position + Vector2(6, 8), BIG_SLOT)
	_draw_slot(big, TAB_BIG[_tab], _side == Pane.BIG)
	_text(GearData.slot_title(TAB_BIG[_tab]).to_upper(), Vector2(big.position.x - 6.0, big.end.y + 11.0), big.size.x + 12.0,
		HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT_DIM)
	_draw_sheet(Rect2(big.end.x + 8.0, bottom.position.y + 4.0, bottom.end.x - big.end.x - 12.0, bottom.size.y - 8.0), hero, hero_class)


## A ficha: os nove atributos em duas colunas, cada um com o valor do herói
## e, em verde, quanto vem do que ele veste.
func _draw_sheet(rect: Rect2, hero: HeroData, hero_class: Variant) -> void:
	var stats := HeroStats.compute(hero)
	var worn: Dictionary[StringName, float] = {}
	for piece: GearData in Profile.state.equipped_gear(hero.id):
		for stat: StringName in piece.stats:
			worn[stat] = worn.get(stat, 0.0) + piece.stats[stat]
	var defense := roundi(stats.value(&"defense"))
	# [nome, chave, formato: "n" número, "p" porcentagem, "r" por segundo, base extra]
	var rows: Array[Array] = [
		["Vida Máxima", &"max_health", "n", float(hero_class.max_health)],
		["Dano de Ataque", &"attack_power", "n", 0.0],
		["Dano Especial", &"special_power", "n", 0.0],
		["Defesa", &"defense", "n", 0.0],
		["Chance Crítica", &"crit_chance", "p", 0.0],
		["Dano Crítico", &"crit_damage", "p", 0.0],
		["Ganho de Mana", &"mana_gain", "p", 0.0],
		["Cooldown", &"cooldown", "p", 0.0],
		["Recuperação de HP", &"regen", "r", 0.0],
	]
	var column_w := rect.size.x * 0.5
	var row_h := rect.size.y / 5.0
	for index: int in rows.size():
		var row: Array = rows[index]
		@warning_ignore("integer_division")
		var at := rect.position + Vector2((index / 5) * column_w, (index % 5) * row_h)
		# Ícone do atributo (PixelLab, preto e branco, assets/ui/stats/<chave>.png).
		var icon := _stat_icon(row[1])
		var mark := Rect2(at + Vector2(0, 2), Vector2(16, 16))
		if icon != null:
			draw_texture_rect(icon, mark, false, Color(1, 1, 1, 0.9))
		else:
			draw_rect(mark.grow(-3.0), SOCKET)
			draw_rect(mark.grow(-3.0), CARD_EDGE, false, 1.0)
		var bonus: float = worn.get(row[1], 0.0)
		var base: float = stats.value(row[1]) - bonus + float(row[3])
		var base_text := _format(base, row[2])
		var any := base != 0.0 or bonus != 0.0
		_text(row[0], Vector2(at.x + 19.0, at.y + 9.0), column_w - 20.0, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER if any else TEXT_DIM)
		var value_at := Vector2(at.x + 19.0, at.y + 18.0)
		_text(base_text, value_at, column_w - 20.0, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT if any else TEXT_OFF)
		var x := value_at.x + _font.get_string_size(base_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		if bonus != 0.0:
			var bonus_text := " + " + _format(bonus, row[2])
			_text(bonus_text, Vector2(x, value_at.y), column_w, HORIZONTAL_ALIGNMENT_LEFT, 8, BONUS)
			x += _font.get_string_size(bonus_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		if row[1] == &"defense" and defense > 0:
			_text("  (-%d%%)" % roundi((1.0 - stats.damage_taken_mult()) * 100.0), Vector2(x, value_at.y), column_w,
				HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)


func _stat_icon(stat: StringName) -> Texture2D:
	if not _stat_art.has(stat):
		var path := "res://assets/ui/stats/%s.png" % stat
		_stat_art[stat] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _stat_art[stat]


static func _format(amount: float, kind: String) -> String:
	match kind:
		"p":
			return "%d%%" % roundi(amount * 100.0)
		"r":
			return "%s%%/s" % String.num(amount * 100.0, 1) if amount != 0.0 else "0%/s"
	return str(roundi(amount))


## O vão da figura: o herói de corpo inteiro no meio e as casas da aba nas
## duas laterais, cada coluna sobre uma faixa vinho.
func _draw_stage(rect: Rect2) -> void:
	var points := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	draw_polygon(points, PackedColorArray([STAGE_TOP, STAGE_TOP, STAGE_BOTTOM, STAGE_BOTTOM]))
	draw_rect(rect, CARD_EDGE, false, 1.0)
	var column_w := SLOT + 12.0
	for on_left: bool in [true, false]:
		var band := Rect2(rect.position.x if on_left else rect.end.x - column_w, rect.position.y, column_w, rect.size.y)
		draw_rect(band, COLUMN)
		draw_line(Vector2(band.end.x if on_left else band.position.x, band.position.y),
			Vector2(band.end.x if on_left else band.position.x, band.end.y), CARD_EDGE, 1.0)
	var body := PortraitCatalog.body(Profile.selected_hero)
	if body != null:
		var height := rect.size.y - 8.0
		var body_size := Vector2(height * body.get_width() / body.get_height(), height)
		var at := Vector2(rect.get_center().x - body_size.x * 0.5, rect.end.y - 4.0 - height)
		draw_set_transform(Vector2(rect.get_center().x, rect.end.y - 8.0), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, body_size.x * 0.42, Color(0, 0, 0, 0.55))
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect(body, Rect2(at, body_size), false)
	for on_left: bool in [true, false]:
		var column: Array = TAB_LEFT[_tab] if on_left else TAB_RIGHT[_tab]
		for row: int in column.size():
			_draw_slot(_slot_rect(rect, on_left, row, column.size()), column[row], _side == Pane.SLOTS and _slot == column[row])


## Casas de uma coluna, centradas na altura do vão.
func _slot_rect(stage: Rect2, on_left: bool, row: int, count: int) -> Rect2:
	var x := stage.position.x + 6.0 if on_left else stage.end.x - 6.0 - SLOT
	var height := count * SLOT + (count - 1) * SLOT_GAP
	var top := stage.position.y + (stage.size.y - height) * 0.5
	return Rect2(x, top + row * (SLOT + SLOT_GAP), SLOT, SLOT)


## Uma casa de equipamento: a peça vestida ou, vazia, a silhueta da casa.
func _draw_slot(rect: Rect2, slot: int, chosen: bool) -> void:
	var gear := _equipped(slot)
	_socket(rect, gear.id if gear != null else &"", gear.title if gear != null else "")
	if gear == null:
		_draw_silhouette(rect.grow(-4.0), slot)
	if chosen:
		draw_rect(rect, HIGHLIGHT)
		draw_rect(rect.grow(1.0), EMBER, false, 1.0)


## Janela da mochila: grade com rolagem, o nome do que está escolhido e a
## bolsa de cinzas no canto.
func _draw_bag_window(rect: Rect2) -> void:
	var bar := _window(rect)
	_text("MOCHILA", Vector2(bar.position.x, bar.position.y + 16.0), bar.size.x, HORIZONTAL_ALIGNMENT_CENTER, 16, TEXT)
	_text("%d" % _bag.size(), Vector2(bar.position.x, bar.position.y + 15.0), bar.size.x - 6.0, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)
	var grid_w := BAG_COLUMNS * (CELL + CELL_GAP) - CELL_GAP
	var grid_h := BAG_VISIBLE_ROWS * (CELL + CELL_GAP) - CELL_GAP
	var at := Vector2(rect.position.x + roundf((rect.size.x - grid_w) * 0.5), bar.end.y + 8.0)
	for row: int in BAG_VISIBLE_ROWS:
		for column: int in BAG_COLUMNS:
			var index := (_scroll + row) * BAG_COLUMNS + column
			var cell := Rect2(at.x + column * (CELL + CELL_GAP), at.y + row * (CELL + CELL_GAP), CELL, CELL)
			var entry: Dictionary = _bag[index] if index < _bag.size() else {}
			_socket(cell, entry.get("id", &""), entry.get("title", ""))
			if not entry.is_empty() and int(entry["count"]) > 1:
				_text(str(entry["count"]), Vector2(cell.position.x, cell.end.y - 2.0), cell.size.x - 2.0, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT)
			if _side == Pane.BAG and index == _cell:
				draw_rect(cell, HIGHLIGHT)
				draw_rect(cell.grow(1.0), EMBER, false, 1.0)
	# Barra de rolagem, ao lado da grade (só quando há mais do que cabe).
	var rows := _bag_rows()
	if rows > BAG_VISIBLE_ROWS:
		_draw_scrollbar(Rect2(at.x + grid_w + 4.0, at.y, 4.0, grid_h), rows)
	_draw_bag_info(rect, at.y + grid_h)


func _draw_scrollbar(track: Rect2, rows: int) -> void:
	draw_rect(track, SOCKET)
	draw_rect(track, CARD_EDGE, false, 1.0)
	var thumb_h := track.size.y * BAG_VISIBLE_ROWS / rows
	draw_rect(Rect2(track.position.x, track.position.y + track.size.y * _scroll / rows, track.size.x, thumb_h), BAR_EDGE)


## Embaixo da grade: o que está escolhido, o aviso do Refúgio e as cinzas.
func _draw_bag_info(rect: Rect2, grid_bottom: float) -> void:
	# O que está escolhido: nome numa linha e o detalhe embaixo.
	var info_x := rect.position.x + 8.0
	var info_w := rect.size.x - 16.0
	var y := grid_bottom + 16.0
	var entry := _current()
	if _notice_left > 0.0:
		_text(_notice, Vector2(info_x, y), info_w, HORIZONTAL_ALIGNMENT_LEFT, 8, BLOOD)
	elif _side == Pane.TABS:
		_text("aba %s" % TAB_TITLES[_tab].to_lower(), Vector2(info_x, y), info_w, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_OFF)
	elif entry.is_empty():
		if _side != Pane.BAG:
			_text("%s: nada vestido" % GearData.slot_title(_slot), Vector2(info_x, y), info_w, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_OFF)
	else:
		_text(str(entry["title"]).to_upper(), Vector2(info_x, y), info_w, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER)
		_text(str(entry["note"]), Vector2(info_x, y + 11.0), info_w, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	_text("o que você carrega se perde se morrer" if RunRecord.in_run else "no Refúgio tudo está a salvo",
		Vector2(info_x, y + 26.0), info_w, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_OFF)

	var purse_y := rect.end.y - 24.0
	_purse(Rect2(rect.end.x - 8.0 - 92.0, purse_y, 92.0, 16.0), "CINZAS", Profile.ashes, EMBER)
	if RunRecord.in_run:
		_purse(Rect2(info_x, purse_y, 112.0, 16.0), "CARREGANDO", RunRecord.carried_ashes, TEXT)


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


# --- Silhuetas das casas vazias --------------------------------------------------

## Nome do arquivo da silhueta de cada casa (as duplas usam o mesmo).
static func _slot_key(slot: int) -> String:
	match slot:
		GearData.Slot.RING_2:
			slot = GearData.Slot.RING
		GearData.Slot.BRACELET_2:
			slot = GearData.Slot.BRACELET
		GearData.Slot.EARRING_2:
			slot = GearData.Slot.EARRING
	return String(GearData.Slot.keys()[slot]).to_lower()


## Desenha a silhueta apagada do que vai na casa, dentro de [param rect].
## Com assets/ui/slots/<casa>.png, usa a arte do Italo.
func _draw_silhouette(rect: Rect2, slot: int) -> void:
	if not _slot_art.has(slot):
		var path := "res://assets/ui/slots/%s.png" % _slot_key(slot)
		_slot_art[slot] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	if _slot_art[slot] != null:
		var art: Texture2D = _slot_art[slot]
		# A arte vem com 3 px por ponto da tela (tools/art/slot_icons.py):
		# desenhada sempre nesse tamanho, em ponto inteiro, sai 1:1 em 1080p,
		# sem ampliar nem borrar.
		var art_size := Vector2(art.get_width(), art.get_height()) / SLOT_ART_SCALE
		draw_texture_rect(art, Rect2((rect.get_center() - art_size * 0.5).round(), art_size), false)
		return
	# Desenhos à mão num quadrado 0..1 (a casa grande estica na altura).
	var box := rect
	if slot != GearData.Slot.WEAPON:
		var side := minf(rect.size.x, rect.size.y)
		box = Rect2(rect.get_center() - Vector2(side, side) * 0.5, Vector2(side, side))
	var shapes: Array = []
	var lines: Array = []
	match _slot_key(slot):
		"head":
			shapes = [[0.25, 0.82, 0.25, 0.42, 0.35, 0.24, 0.5, 0.18, 0.65, 0.24, 0.75, 0.42, 0.75, 0.82, 0.58, 0.86, 0.5, 0.72, 0.42, 0.86]]
		"body":
			shapes = [[0.3, 0.18, 0.42, 0.24, 0.5, 0.3, 0.58, 0.24, 0.7, 0.18, 0.86, 0.34, 0.75, 0.46, 0.72, 0.84, 0.28, 0.84, 0.25, 0.46, 0.14, 0.34]]
		"hands":
			shapes = [[0.3, 0.86, 0.3, 0.45, 0.36, 0.45, 0.36, 0.24, 0.43, 0.24, 0.43, 0.45, 0.47, 0.45, 0.47, 0.18, 0.54, 0.18,
				0.54, 0.45, 0.58, 0.45, 0.58, 0.24, 0.65, 0.24, 0.65, 0.52, 0.78, 0.42, 0.82, 0.5, 0.68, 0.72, 0.66, 0.86]]
		"feet":
			shapes = [[0.32, 0.14, 0.58, 0.14, 0.58, 0.58, 0.82, 0.68, 0.86, 0.86, 0.3, 0.86]]
		"shoulders":
			shapes = [[0.14, 0.6, 0.2, 0.4, 0.35, 0.25, 0.6, 0.22, 0.8, 0.3, 0.88, 0.5, 0.85, 0.62, 0.7, 0.55, 0.5, 0.55, 0.3, 0.62],
				[0.25, 0.68, 0.5, 0.61, 0.75, 0.64, 0.72, 0.77, 0.5, 0.73, 0.28, 0.8]]
		"cape":
			shapes = [[0.35, 0.14, 0.65, 0.14, 0.72, 0.3, 0.84, 0.86, 0.7, 0.8, 0.6, 0.88, 0.5, 0.8, 0.4, 0.88, 0.3, 0.8, 0.16, 0.86, 0.28, 0.3]]
		"belt":
			shapes = [[0.1, 0.42, 0.9, 0.42, 0.9, 0.58, 0.1, 0.58], [0.4, 0.34, 0.6, 0.34, 0.6, 0.66, 0.4, 0.66]]
		"legs":
			shapes = [[0.3, 0.14, 0.7, 0.14, 0.73, 0.86, 0.56, 0.86, 0.5, 0.4, 0.44, 0.86, 0.27, 0.86]]
		"weapon":
			shapes = [[0.45, 0.1, 0.5, 0.03, 0.55, 0.1, 0.55, 0.68, 0.45, 0.68], [0.22, 0.68, 0.78, 0.68, 0.78, 0.73, 0.22, 0.73],
				[0.46, 0.73, 0.54, 0.73, 0.54, 0.9, 0.46, 0.9], [0.5, 0.89, 0.57, 0.93, 0.5, 0.98, 0.43, 0.93]]
		"amulet":
			lines = [_arc_points(Vector2(0.5, 0.18), Vector2(0.3, 0.36), 0.0, PI)]
			shapes = [[0.5, 0.5, 0.64, 0.66, 0.5, 0.88, 0.36, 0.66]]
		"ring":
			lines = [_arc_points(Vector2(0.5, 0.6), Vector2(0.24, 0.24), 0.0, TAU)]
			shapes = [[0.5, 0.14, 0.62, 0.26, 0.5, 0.38, 0.38, 0.26]]
		"bracelet":
			lines = [_arc_points(Vector2(0.5, 0.5), Vector2(0.34, 0.2), 0.0, TAU)]
			shapes = [[0.5, 0.22, 0.58, 0.3, 0.5, 0.38, 0.42, 0.3]]
		"earring":
			# Argola pequena com uma gota pendurada.
			lines = [_arc_points(Vector2(0.5, 0.26), Vector2(0.13, 0.13), 0.0, TAU)]
			shapes = [[0.5, 0.42, 0.64, 0.62, 0.5, 0.88, 0.36, 0.62]]
	for shape: Array in shapes:
		var points := PackedVector2Array()
		for index: int in range(0, shape.size(), 2):
			points.append(box.position + Vector2(shape[index], shape[index + 1]) * box.size)
		draw_colored_polygon(points, SILHOUETTE)
	for line: PackedVector2Array in lines:
		var points := PackedVector2Array()
		for point: Vector2 in line:
			points.append(box.position + point * box.size)
		draw_polyline(points, SILHOUETTE, maxf(box.size.x * 0.09, 1.5))


static func _arc_points(center: Vector2, radius: Vector2, from: float, to: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for step: int in 25:
		var angle := lerpf(from, to, step / 24.0)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points


func _text(text: String, at: Vector2, width: float, align: HorizontalAlignment, font_size: int, color: Color) -> void:
	if text == "":
		return
	draw_string(_font, at + Vector2.ONE, text, align, width, font_size, Color(0, 0, 0, color.a * 0.8))
	draw_string(_font, at, text, align, width, font_size, color)
