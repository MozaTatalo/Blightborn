class_name RegionBoardMenu
extends ListMenu
## O retrato da região, aberto no farol da praga do Refúgio: tudo o que antes ficava escrito
## no topo da tela, num painel só. A praga (medidor, faixa e o que ela
## muda), o chamado em curso, o chefe global e as obras de pé.
##
## Não tem linhas para escolher: é só leitura. Quem manda nos números é o
## servidor ([ServerRegion]); aqui só se mostra o [code]WorldState[/code].

const BOARD_SIZE := Vector2(448, 262)
const CARD := Color(0.09, 0.075, 0.08, 0.95)
const CARD_EDGE := Color(0.22, 0.19, 0.17)
const SOCKET := Color(0.03, 0.025, 0.03)
const BLOOD := Color(0.74, 0.13, 0.10)
## O tubo de ferro da HUD (a barra de vida), usado como medidor.
## Só a metade da ponta: espelhada, vira um tubo de duas pontas.
const TUBE_TIP := Rect2(235, 34, 156, 30)
## Onde o vão do líquido fica dentro do tubo montado (px).
const TUBE_HOLE := Rect2(31, 9, 250, 12)
## O que cada faixa muda lá fora (contida, disputada, tomada).
const BAND_EFFECTS: Array[String] = [
	"os mortos demoram o dobro para se erguer de novo",
	"os mortos se erguem no passo de sempre; os saqueadores rondam",
	"os mortos se erguem duas vezes mais rápido; nem os saqueadores ficam",
]

var _time: float = 0.0


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _build() -> void:
	title = "A REGIÃO"
	subtitle = MissionCatalog.REGION_TITLE


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func _draw_menu() -> void:
	var panel := Rect2(((size - BOARD_SIZE) * 0.5).round(), BOARD_SIZE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
	draw_rect(panel, PANEL)
	draw_rect(panel, Color(0, 0, 0), false, 3.0)
	draw_rect(panel.grow(-2.0), BORDER, false, 1.0)
	var left := panel.position.x + 14.0
	var width := panel.size.x - 28.0
	_text(title, Vector2(left, panel.position.y + 24.0), width, HORIZONTAL_ALIGNMENT_LEFT, 16, EMBER)
	_text(subtitle.to_upper(), Vector2(left, panel.position.y + 24.0), width, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)
	draw_line(Vector2(left, panel.position.y + 31.0), Vector2(left + width, panel.position.y + 31.0), BORDER)
	if WorldState.plague < 0:
		_text("sem notícia da região (o servidor não respondeu)", Vector2(left, panel.get_center().y), width, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT_DIM)
	else:
		_plague(Rect2(left, panel.position.y + 38.0, width, 96.0))
		var half := (width - 8.0) * 0.5
		_event(Rect2(left, panel.position.y + 140.0, half, 76.0))
		_boss(Rect2(left + half + 8.0, panel.position.y + 140.0, half, 76.0))
		_works(Vector2(left, panel.position.y + 230.0), width)
	_text("%s fechar" % Controls.key(&"dodge"), Vector2(left, panel.end.y - 8.0), width, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT_DIM)


## A praga: número grande, faixa, o tubo com as marcas e o que ela muda.
func _plague(rect: Rect2) -> void:
	_card(rect, "A PRAGA")
	var band := clampi(WorldState.plague_band, 0, 2)
	var color := RegionSeal.band_color(band)
	_text(str(WorldState.plague), Vector2(rect.position.x + 10.0, rect.position.y + 46.0), 60, HORIZONTAL_ALIGNMENT_LEFT, 32, color.lightened(0.2))
	_text("de 100", Vector2(rect.position.x + 12.0, rect.position.y + 58.0), 60, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	# O tubo.
	var tube_at := Vector2(rect.position.x + 86.0, rect.position.y + 18.0)
	var hole := Rect2(tube_at + TUBE_HOLE.position, TUBE_HOLE.size)
	draw_rect(hole, SOCKET)
	var filled := hole.size.x * WorldState.plague / 100.0
	draw_rect(Rect2(hole.position, Vector2(filled, hole.size.y)), color.darkened(0.3))
	draw_rect(Rect2(hole.position + Vector2(0, 2), Vector2(filled, 3.0)), Color(color.lightened(0.3), 0.55))
	if filled > 1.0 and filled < hole.size.x - 1.0:
		draw_rect(Rect2(hole.position.x + filled - 1.0, hole.position.y, 1.0, hole.size.y), Color(1, 1, 1, 0.45 + 0.2 * sin(_time * 3.0)))
	var marks: Array[float] = [ServerRegion.CONTAINED_BELOW, ServerRegion.TAKEN_ABOVE]
	for mark: float in marks:
		draw_rect(Rect2(hole.position.x + hole.size.x * mark / 100.0 - 0.5, hole.position.y, 1.0, hole.size.y), Color(0, 0, 0, 0.75))
	var iron: Texture2D = load("res://assets/ui/hud/hud_frame.png")
	draw_texture_rect_region(iron, Rect2(tube_at + Vector2(TUBE_TIP.size.x, 0), TUBE_TIP.size), TUBE_TIP)
	# Largura negativa = a mesma peça espelhada, no lugar.
	draw_texture_rect_region(iron, Rect2(tube_at, Vector2(-TUBE_TIP.size.x, TUBE_TIP.size.y)), TUBE_TIP)
	# As três faixas, por baixo do tubo: a atual acesa.
	var edges: Array[float] = [0.0, ServerRegion.CONTAINED_BELOW, ServerRegion.TAKEN_ABOVE, 100.0]
	for index: int in 3:
		var from := hole.position.x + hole.size.x * edges[index] / 100.0
		var span := hole.size.x * (edges[index + 1] - edges[index]) / 100.0
		_text(RegionSeal.BAND_NAMES[index].to_upper(), Vector2(from, hole.end.y + 16.0), span, HORIZONTAL_ALIGNMENT_CENTER, 8,
			RegionSeal.band_color(index).lightened(0.25) if index == band else TEXT_OFF)
	var effect := BAND_EFFECTS[band]
	if WorldState.plague_lock != 0 and WorldState.plague_lock_minutes > 0:
		@warning_ignore("integer_division")
		effect = "%s: nada muda por %d h %02d" % [
			"a praga foi vencida" if WorldState.plague_lock == ServerRegion.Lock.DEFEATED else "a praga dominou a região",
			WorldState.plague_lock_minutes / 60, WorldState.plague_lock_minutes % 60]
	draw_line(Vector2(rect.position.x + 10.0, rect.end.y - 20.0), Vector2(rect.end.x - 10.0, rect.end.y - 20.0), CARD_EDGE)
	_text(effect, Vector2(rect.position.x + 10.0, rect.end.y - 8.0), rect.size.x - 20.0, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT)


## O chamado: o evento em curso com a meta e o relógio, ou o que pode vir.
func _event(rect: Rect2) -> void:
	_card(rect, "O CHAMADO")
	var left := rect.position.x + 10.0
	var width := rect.size.x - 20.0
	if WorldState.region_event == 0:
		_text("nenhum por agora", Vector2(left, rect.position.y + 34.0), width, HORIZONTAL_ALIGNMENT_LEFT, 16, TEXT_DIM)
		_text("o sino do pátio avisa quando vier", Vector2(left, rect.position.y + 50.0), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
		return
	_text(WorldState.event_title(WorldState.region_event).to_upper(), Vector2(left, rect.position.y + 34.0), width, HORIZONTAL_ALIGNMENT_LEFT, 16, BLOOD.lightened(0.2))
	var goal := maxi(WorldState.region_event_goal, 1)
	_bar(Rect2(left, rect.position.y + 42.0, width, 6.0), float(WorldState.region_event_progress) / goal, BLOOD)
	@warning_ignore("integer_division")
	_text("%d de %d abates" % [WorldState.region_event_progress, goal], Vector2(left, rect.position.y + 62.0), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT)
	@warning_ignore("integer_division")
	_text("%d:%02d" % [WorldState.region_event_seconds / 60, WorldState.region_event_seconds % 60],
		Vector2(left, rect.position.y + 62.0), width, HORIZONTAL_ALIGNMENT_RIGHT, 8, EMBER)


## O chefe global: dorme, ou está de pé com a vida que é uma só para todos.
func _boss(rect: Rect2) -> void:
	_card(rect, "O CHEFE DA REGIÃO")
	var left := rect.position.x + 10.0
	var width := rect.size.x - 20.0
	var awake := WorldState.global_boss_awake
	_text(WorldAtlas.GLOBAL_BOSS_TITLE.to_upper(), Vector2(left, rect.position.y + 34.0), width, HORIZONTAL_ALIGNMENT_LEFT, 16,
		BLOOD.lightened(0.2) if awake else TEXT_DIM)
	if not awake:
		_text("dorme. o estandarte sobe quando ela acordar", Vector2(left, rect.position.y + 50.0), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
		return
	_bar(Rect2(left, rect.position.y + 42.0, width, 6.0), WorldState.global_boss_health / 100.0, BLOOD)
	_text("desperta · %s" % WorldAtlas.build(WorldAtlas.GLOBAL_BOSS_ROOM).title, Vector2(left, rect.position.y + 62.0), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT)
	_text("vida %d%%" % WorldState.global_boss_health, Vector2(left, rect.position.y + 62.0), width, HORIZONTAL_ALIGNMENT_RIGHT, 8, EMBER)


## As obras da região em uma linha: um ponto por obra, aceso se está de pé.
func _works(at: Vector2, width: float) -> void:
	var standing := 0
	var total := 0
	for entry: Variant in WorldState.works:
		total += 1
		var up := int(entry.get("state", 0)) == ServerWorks.State.ACTIVE
		standing += int(up)
		var pip := Rect2(at.x + 46.0 + (total - 1) * 8.0, at.y - 6.0, 5.0, 5.0)
		draw_rect(pip, EMBER if up else SOCKET)
		draw_rect(pip, Color(0, 0, 0), false, 0.5)
	if total == 0:
		return
	_text("OBRAS", Vector2(at.x, at.y), 60, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	_text("%d de %d de pé   ·   o canteiro fica perto do poço" % [standing, total], Vector2(at.x, at.y), width, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)


func _card(rect: Rect2, label: String) -> void:
	draw_rect(rect, CARD)
	draw_rect(rect, CARD_EDGE, false, 1.0)
	_text(label, Vector2(rect.position.x + 10.0, rect.position.y + 13.0), rect.size.x - 20.0, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER.darkened(0.2))


func _bar(rect: Rect2, ratio: float, color: Color) -> void:
	draw_rect(rect.grow(1.0), Color(0, 0, 0))
	draw_rect(rect, SOCKET)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0.0, 1.0), rect.size.y)), color)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0.0, 1.0), 2.0)), Color(color.lightened(0.3), 0.6))
	draw_rect(rect.grow(1.0), CARD_EDGE, false, 1.0)
