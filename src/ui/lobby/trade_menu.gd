extends ListMenu
## Troca com a Abigail: cinzas por provisões. O que se compra fica no
## estoque do Refúgio; ao sair, cada pessoa leva um número fixo de ataduras.
##
## Painel próprio em vez da lista padrão: o retrato dela no medalhão de ferro
## da HUD, a bolsa de cinzas no canto, as provisões em cartões à esquerda e a
## ficha da provisão escolhida à direita.
##
## Os ícones são opcionais: [code]res://assets/ui/items/<id>.png[/code] para
## cada provisão e [code]ash.png[/code] para as cinzas. Sem o arquivo, fica o
## engaste vazio.

const SPEAKER := &"collector"
const SHOP_SIZE := Vector2(448, 256)
const CARD := Color(0.09, 0.075, 0.08, 0.95)
const CARD_EDGE := Color(0.22, 0.19, 0.17)
const SOCKET := Color(0.03, 0.025, 0.03)
const CARD_HEIGHT := 36.0
const CARD_GAP := 4.0
const LIST_WIDTH := 196.0
const BODY_TOP := 70.0
const ICON_DIR := "res://assets/ui/items/"
## Pedaço do ferro da HUD que serve de medalhão (pixels da arte).
const MEDALLION := Rect2(0, 0, 104, 122)

static var _icons: Dictionary = {}


func _build() -> void:
	title = "ABIGAIL"
	subtitle = "\"cinza por coisa. coisa por cinza.\""
	for supply: SupplyData in SupplyCatalog.all():
		var count := Profile.supply_count(supply.id)
		var full := count >= supply.max_count
		add_row(supply.id, supply.title, supply.description, "cheio" if full else str(supply.cost),
			full or not Profile.can_afford(supply.cost))


func _choose(row: Dictionary) -> void:
	if Profile.buy_supply(SupplyCatalog.find(row["id"])):
		Sfx.play(&"step", -2.0)
		refresh()


func _ready() -> void:
	super()
	# O ferro e o retrato são arte fina, reduzida: precisam de filtro liso.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _draw_menu() -> void:
	var panel := Rect2(((size - SHOP_SIZE) * 0.5).round(), SHOP_SIZE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
	draw_rect(panel, PANEL)
	draw_rect(panel, Color(0, 0, 0), false, 3.0)
	draw_rect(panel.grow(-2.0), BORDER, false, 1.0)
	_header(panel)
	var body := Rect2(panel.position + Vector2(14, BODY_TOP), Vector2(panel.size.x - 28.0, panel.size.y - BODY_TOP - 22.0))
	var y := body.position.y
	for index: int in rows.size():
		_card(Rect2(body.position.x, y, LIST_WIDTH, CARD_HEIGHT), rows[index], index == selected)
		y += CARD_HEIGHT + CARD_GAP
	if selected >= 0 and selected < rows.size():
		_sheet(Rect2(body.position.x + LIST_WIDTH + 10.0, body.position.y, body.size.x - LIST_WIDTH - 10.0, body.size.y), rows[selected])
	_text(_default_footer(), Vector2(panel.position.x, panel.end.y - 8.0), panel.size.x, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT_DIM)


## Retrato no medalhão, nome, fala e a bolsa de cinzas.
func _header(panel: Rect2) -> void:
	var at := panel.position + Vector2(6, -2)
	HudOrnate.draw_portrait(self, at, SPEAKER, EMBER)
	var iron: Texture2D = load("res://assets/ui/hud/hud_frame.png")
	draw_texture_rect_region(iron, Rect2(at, MEDALLION.size * HudOrnate.SCALE), MEDALLION)
	var left := panel.position.x + 66.0
	_text(title, Vector2(left, panel.position.y + 32.0), 200, HORIZONTAL_ALIGNMENT_LEFT, 16, EMBER)
	_text("A COLETORA", Vector2(left, panel.position.y + 43.0), 200, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT)
	_text(subtitle, Vector2(left, panel.position.y + 54.0), 260, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	# Bolsa de cinzas, no canto.
	var purse := Rect2(panel.end.x - 104.0, panel.position.y + 14.0, 90.0, 30.0)
	draw_rect(purse, CARD)
	draw_rect(purse, CARD_EDGE, false, 1.0)
	_socket(Rect2(purse.position + Vector2(4, 4), Vector2(22, 22)), &"ash")
	_text("CINZAS", Vector2(purse.position.x + 30.0, purse.position.y + 11.0), 56, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)
	_text(str(Profile.ashes), Vector2(purse.position.x + 30.0, purse.position.y + 25.0), 56, HORIZONTAL_ALIGNMENT_RIGHT, 16, EMBER)
	var rule_y := panel.position.y + BODY_TOP - 7.0
	draw_line(Vector2(panel.position.x + 14.0, rule_y), Vector2(panel.end.x - 14.0, rule_y), BORDER)


## Cartão de uma provisão: ícone, nome, estoque em pontos e preço.
func _card(rect: Rect2, row: Dictionary, current: bool) -> void:
	var supply := SupplyCatalog.find(row["id"])
	var off: bool = row.get("disabled", false)
	draw_rect(rect, CARD)
	if current:
		draw_rect(rect, HIGHLIGHT)
		draw_rect(rect, EMBER, false, 1.0)
		draw_rect(Rect2(rect.position, Vector2(3.0, rect.size.y)), EMBER)
	else:
		draw_rect(rect, CARD_EDGE, false, 1.0)
	_socket(Rect2(rect.position + Vector2(8, 5), Vector2(26, 26)), supply.id, off and not current)
	var left := rect.position.x + 40.0
	_text(supply.title.to_upper(), Vector2(left, rect.position.y + 15.0), 110, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT if current or not off else TEXT_DIM)
	_pips(Vector2(left, rect.position.y + 22.0), Profile.supply_count(supply.id), supply.max_count)
	var full := Profile.supply_count(supply.id) >= supply.max_count
	if full:
		_text("CHEIO", Vector2(rect.position.x, rect.position.y + 22.0), rect.size.x - 8.0, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)
	else:
		_price(Vector2(rect.end.x - 8.0, rect.position.y + 24.0), supply.cost, Profile.can_afford(supply.cost))


## Ficha da provisão escolhida: ícone grande, descrição e o que falta.
func _sheet(rect: Rect2, row: Dictionary) -> void:
	var supply := SupplyCatalog.find(row["id"])
	var count := Profile.supply_count(supply.id)
	draw_rect(rect, CARD)
	draw_rect(rect, CARD_EDGE, false, 1.0)
	_socket(Rect2(rect.position + Vector2(10, 10), Vector2(40, 40)), supply.id)
	var left := rect.position.x + 58.0
	_text(supply.title.to_upper(), Vector2(left, rect.position.y + 26.0), rect.size.x - 66.0, HORIZONTAL_ALIGNMENT_LEFT, 16, EMBER)
	_text("no estoque  %d/%d" % [count, supply.max_count], Vector2(left, rect.position.y + 40.0), rect.size.x - 66.0, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	draw_line(Vector2(rect.position.x + 10.0, rect.position.y + 58.0), Vector2(rect.end.x - 10.0, rect.position.y + 58.0), CARD_EDGE)
	var text_at := Vector2(rect.position.x + 10.0, rect.position.y + 72.0)
	draw_multiline_string(_font, text_at + Vector2.ONE, supply.description, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20.0, 8, 6, Color(0, 0, 0, 0.8))
	draw_multiline_string(_font, text_at, supply.description, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20.0, 8, 6, TEXT)
	# Rodapé da ficha: preço e o que acontece ao confirmar.
	var base := rect.end.y - 10.0
	draw_line(Vector2(rect.position.x + 10.0, base - 16.0), Vector2(rect.end.x - 10.0, base - 16.0), CARD_EDGE)
	var verdict := "%s  comprar" % Controls.key(&"attack")
	var verdict_color := EMBER
	if count >= supply.max_count:
		verdict = "estoque cheio"
		verdict_color = TEXT_DIM
	elif not Profile.can_afford(supply.cost):
		verdict = "faltam %d cinzas" % (supply.cost - Profile.ashes)
		verdict_color = Color(0.75, 0.25, 0.2)
	_text(verdict, Vector2(rect.position.x + 10.0, base), 120, HORIZONTAL_ALIGNMENT_LEFT, 8, verdict_color)
	_price(Vector2(rect.end.x - 10.0, base + 2.0), supply.cost, Profile.can_afford(supply.cost))


## Engaste escuro com o ícone de [param id], se houver.
func _socket(rect: Rect2, id: StringName, dim: bool = false) -> void:
	draw_rect(rect, SOCKET)
	draw_rect(rect, Color(0, 0, 0), false, 1.0)
	draw_rect(rect.grow(1.0), CARD_EDGE, false, 1.0)
	var icon := _icon(id)
	if icon != null:
		draw_texture_rect(icon, rect.grow(-2.0), false, Color(1, 1, 1, 0.45 if dim else 1.0))


## Estoque em pontos: um por unidade que cabe.
func _pips(at: Vector2, count: int, maximum: int) -> void:
	for index: int in maximum:
		var pip := Rect2(at.x + index * 6.0, at.y, 4.0, 4.0)
		draw_rect(pip, EMBER if index < count else SOCKET)
		draw_rect(pip, Color(0, 0, 0), false, 0.5)


## Preço alinhado à direita em [param right], com o ícone de cinzas.
func _price(right: Vector2, cost: int, affordable: bool) -> void:
	var color := EMBER if affordable else Color(0.75, 0.25, 0.2)
	var icon := _icon(&"ash")
	var room := 12.0 if icon != null else 0.0
	_text(str(cost) if icon != null else "%d cinzas" % cost, Vector2(right.x - 80.0 - room, right.y - 4.0), 80, HORIZONTAL_ALIGNMENT_RIGHT, 16 if icon != null else 8, color)
	if icon != null:
		draw_texture_rect(icon, Rect2(right.x - 10.0, right.y - 14.0, 10.0, 10.0), false)


static func _icon(id: StringName) -> Texture2D:
	if not _icons.has(id):
		var path := "%s%s.png" % [ICON_DIR, id]
		_icons[id] = load(path) if ResourceLoader.exists(path) else null
	return _icons[id]
