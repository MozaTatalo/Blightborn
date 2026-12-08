class_name WorldMapScreen
extends Control
## A tela de mapa: a carta da região ([WorldChart]) com as salas que o
## jogador já conhece, as passagens entre elas, onde ele está e como a
## região vai (praga, evento, chefe global).
##
## Cada sala é um retângulo pequeno, na proporção do tamanho dela (sala
## maior, retângulo maior). Sala em que ele nunca pisou não aparece: só a
## passagem que leva a ela, com um "?". Quem lembra das salas
## conhecidas é a conta ([code]Profile.has_explored[/code]).
##
## Controles: as setas escolhem uma sala (os detalhes dela aparecem
## embaixo); a tecla do mapa, Esc ou esquivar fecham. Levar um golpe fecha
## o mapa sozinho.

signal closed

## Mostra o mundo inteiro desde o começo, sem precisar explorar.
const REVEAL_ALL := false
## Gesto que o herói faz enquanto o mapa está aberto ([member EmoteData.id]).
const MAP_EMOTE := &"map"
const EMOTE_RETRY := 0.3
## Quanto da área a carta ocupa (1 = enche): as salas ficam pequenas, todas
## na mesma escala, com sobra em volta para o mundo crescer.
const FILL := 0.45

## Fundo da carta: meio transparente, para o herói aparecer olhando o mapa por trás.
## Mais fechado que antes (o cenário competia com as salas), mas ainda deixa
## ver o herói olhando o mapa.
const PANEL := Color(0.05, 0.04, 0.05, 0.80)
## Quanto o resto da tela escurece atrás da carta.
const DIM := Color(0, 0, 0, 0.40)
## Placa ainda mais escura logo atrás das salas, para elas saltarem do fundo.
const PLATE := Color(0.02, 0.015, 0.02, 0.70)
const IRON_DARK := Color(0.13, 0.12, 0.13)
const IRON := Color(0.36, 0.34, 0.35)
const IRON_LIGHT := Color(0.56, 0.54, 0.54)
const TEXT := Color(0.82, 0.78, 0.70)
const TEXT_DIM := Color(0.55, 0.52, 0.48)
const EMBER := Color(0.85, 0.52, 0.22)
const BLOOD := Color(0.70, 0.12, 0.10)
const ROOM_BACK := Color(0.10, 0.09, 0.11)
const ROOM_SKY := Color(0.12, 0.12, 0.16)
const STONE := Color(0.30, 0.28, 0.28)
const LINK := Color(0.50, 0.45, 0.38)

## O que a sala tem, para a cor e o ícone no mapa (pedido do Italo, 2026-12-08).
enum Kind { COMMON, REFUGE, GLOBAL_BOSS, RAID }
## Cor de cada tipo: moldura e ícone. Brasa = abrigo, sangue = chefe global,
## roxo de luto = raid. Roxo e não verde-praga: verde e vermelho se confundem
## para quem não enxerga cor; além disso cada tipo tem um ícone próprio.
const KIND_COLOR := {
	Kind.REFUGE: Color(0.90, 0.58, 0.24),
	Kind.GLOBAL_BOSS: Color(0.82, 0.18, 0.14),
	Kind.RAID: Color(0.62, 0.48, 0.84),
}
## Fundo da sala de cada tipo: a mesma cor, bem apagada.
const KIND_FILL := {
	Kind.REFUGE: Color(0.22, 0.13, 0.06),
	Kind.GLOBAL_BOSS: Color(0.22, 0.06, 0.06),
	Kind.RAID: Color(0.13, 0.09, 0.20),
}
## Estado da raid para quem olha o mapa (pedido do Italo, 2026-12-08):
## feita = ✓, liberada e ainda não feita = cadeado aberto, trancada = fechado.
enum RaidState { DONE, OPEN, LOCKED }
const RAID_LEGEND := {
	RaidState.DONE: "feita",
	RaidState.OPEN: "liberada",
	RaidState.LOCKED: "trancada",
}
## ✓ em osso claro; cadeados em ferro (o aberto mais claro, chama o olho).
const RAID_BADGE := {
	RaidState.DONE: Color(0.86, 0.82, 0.70),
	RaidState.OPEN: Color(0.80, 0.76, 0.66),
	RaidState.LOCKED: Color(0.50, 0.48, 0.47),
}
const KIND_LEGEND := {
	Kind.REFUGE: "Refúgio",
	Kind.GLOBAL_BOSS: "Chefe global",
	Kind.RAID: "Entrada de raid",
}

const PANEL_MARGIN := Vector2(20.0, 14.0)
const HEADER := 32.0
const DETAILS := 78.0
const REFUGE_SUBTITLE := "o pouco de calor que sobrou"

var _chart: WorldChart
var _font: Font
var _selected: StringName = WorldAtlas.REFUGE
var _hero: Node
## Segundos até pedir de novo o gesto do mapa (se o herói ainda não pôde fazer).
var _emote_wait: float = 0.0
var _time: float = 0.0
## Onde a carta cabe na tela e em que escala (refeitos a cada desenho).
var _area: Rect2
var _scale: float = 0.1
var _chart_bounds: Rect2


func _ready() -> void:
	_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Herói sem servidor (ainda conectando): com o mapa aberto ele está parado
## e ninguém o move, então quem dá os passos dele, sem tecla nenhuma, é o
## mapa. Online quem faz isso é a rede.
func _physics_process(delta: float) -> void:
	if not visible or not is_instance_valid(_hero) or not _hero.get(&"local_control"):
		return
	_step_local(_hero, delta)


static func _set_visual_mode(hero: Node, mode: Node.ProcessMode) -> void:
	var visual := hero.get_node_or_null(^"Visual")
	if visual != null:
		visual.process_mode = mode


func _step_local(hero: Node, delta: float) -> void:
	var input := HeroInput.new()
	input.buttons = hero.call(&"take_requested_buttons")
	hero.call(&"tick", input, delta)


## Com o mapa aberto o herói olha o mapa dele: pede o gesto assim que ele
## estiver parado no chão (abrir o mapa correndo ou no ar espera ele parar).
func _hold_map_emote(delta: float) -> void:
	_emote_wait -= delta
	if _emote_wait > 0.0 or not is_instance_valid(_hero) or _hero.call(&"is_emoting", MAP_EMOTE):
		return
	var state_machine: Node = _hero.get(&"state_machine")
	var state: StringName = state_machine.call(&"get_current_state_name")
	if state == &"Idle" or state == &"Emote":
		_hero.call(&"request_emote", MAP_EMOTE)
		_emote_wait = EMOTE_RETRY


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	if _chart == null:
		_chart = WorldChart.build()
		_chart_bounds = _chart.bounds()
	visible = true
	_time = 0.0
	_emote_wait = 0.0
	_selected = _current_room()
	add_to_group(Interactable.MODAL_GROUP)
	_hero = get_tree().get_first_node_in_group(&"hero")
	if _hero != null:
		_hero.set(&"velocity", Vector2.ZERO)
		# Parado, mas ainda com chão sob os pés: ele segue dando passos (sem
		# tecla nenhuma) para poder fazer o gesto do mapa.
		_hero.set(&"disable_mode", CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE)
		_hero.process_mode = Node.PROCESS_MODE_DISABLED
		# O desenho dele continua vivo: é o que anima o gesto do mapa.
		_set_visual_mode(_hero, Node.PROCESS_MODE_ALWAYS)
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
	# O herói continua olhando o mapa dele até o jogador se mexer, como no
	# gesto da tecla. Só um pedido que ainda não saiu é esquecido.
	hero.call(&"take_requested_buttons")
	var health: Node = hero.get(&"health")
	if health != null and health.is_connected(&"damaged", _on_hero_damaged):
		health.disconnect(&"damaged", _on_hero_damaged)
	# Solta o herói só no quadro seguinte: o aperto que fechou o mapa não
	# pode virar esquiva.
	await get_tree().process_frame
	if is_instance_valid(hero) and not visible:
		hero.process_mode = Node.PROCESS_MODE_INHERIT
		_set_visual_mode(hero, Node.PROCESS_MODE_INHERIT)


## Uma sala aparece no mapa?
func knows(room_id: StringName) -> bool:
	return REVEAL_ALL or room_id == _current_room() or Profile.has_explored(room_id)


func _on_hero_damaged(_amount: int, _source: Node) -> void:
	close()


func _current_room() -> StringName:
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path == SceneFlow.ROOM and _chart != null \
			and _chart.origins.has(WorldState.room_id):
		return WorldState.room_id
	return WorldAtlas.REFUGE


# --- Entrada -------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction):
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"map") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"dodge"):
		close()
	elif event.is_action_pressed(&"move_left", true):
		_step(Vector2.LEFT)
	elif event.is_action_pressed(&"move_right", true):
		_step(Vector2.RIGHT)
	elif event.is_action_pressed(&"move_up", true):
		_step(Vector2.UP)
	elif event.is_action_pressed(&"move_down", true):
		_step(Vector2.DOWN)


## Escolhe a sala conhecida mais próxima naquela direção.
func _step(direction: Vector2) -> void:
	var from := _chart.rect(_selected).get_center()
	var best: StringName = &""
	var best_cost := INF
	for room_id: StringName in _chart.rooms:
		if room_id == _selected or not knows(room_id):
			continue
		var offset := _chart.rect(room_id).get_center() - from
		var along := offset.dot(direction)
		if along <= 1.0:
			continue
		var cost := along + absf(offset.dot(direction.orthogonal())) * 2.0
		if cost < best_cost:
			best_cost = cost
			best = room_id
	if best != &"":
		_selected = best
		Sfx.play(&"step", -10.0)


# --- Desenho ---------------------------------------------------------------------

func _process(delta: float) -> void:
	if visible:
		_time += delta
		_hold_map_emote(delta)
		queue_redraw()


func _draw() -> void:
	if _chart == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), DIM)
	var panel := Rect2(PANEL_MARGIN, size - PANEL_MARGIN * 2.0)
	_draw_panel(panel)
	var left := panel.position.x + 14.0
	var width := panel.size.x - 28.0

	_text(MissionCatalog.REGION_TITLE.to_upper(), Vector2(left, panel.position.y + 21.0), width, HORIZONTAL_ALIGNMENT_LEFT, 16, EMBER)
	var plague := WorldState.plague_line()
	_text((plague if plague != "" else "sem notícia da praga").to_upper(), Vector2(left, panel.position.y + 14.0), width,
		HORIZONTAL_ALIGNMENT_RIGHT, 8, BLOOD if WorldState.plague_band == 2 and plague != "" else TEXT)
	_text("salas conhecidas %d de %d" % [_known_count(), _chart.rooms.size()], Vector2(left, panel.position.y + 24.0), width,
		HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)
	_rule(left, panel.position.y + HEADER - 3.0, width)

	_area = Rect2(left, panel.position.y + HEADER + 4.0, width, panel.size.y - HEADER - DETAILS - 8.0)
	_scale = minf(_area.size.x / _chart_bounds.size.x, _area.size.y / _chart_bounds.size.y) * FILL
	_draw_plate()
	for room_id: StringName in _chart.rooms:
		if knows(room_id):
			_draw_links(room_id)
	for room_id: StringName in _chart.rooms:
		if knows(room_id):
			_draw_room(room_id)
	# O selo do estado das raids, no canto de cima da sala, por fora, por cima de tudo.
	for room_id: StringName in _chart.rooms:
		var state := raid_state(room_id) if knows(room_id) else -1
		if state >= 0:
			var box := _room_rect(room_id)
			_raid_badge(Vector2(box.end.x + 1.0, box.position.y - 2.0), state)
	_draw_hero()

	var details_top := panel.end.y - DETAILS
	_rule(left, details_top, width)
	_draw_details(left, details_top, width)
	_text("%s %s %s %s escolher sala   ·   %s fechar" % [Controls.key(&"move_left"), Controls.key(&"move_right"),
		Controls.key(&"move_up"), Controls.key(&"move_down"), Controls.key(&"map")],
		Vector2(left, panel.end.y - 7.0), width, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)
	_draw_legend(left, panel.end.y - 7.0)


## Chapa de ferro escuro com filete claro e rebites nos cantos, como a HUD.
func _draw_panel(panel: Rect2) -> void:
	# Só a moldura é de ferro maciço: o miolo deixa ver a sala por trás.
	draw_rect(panel.grow(1.5), IRON_DARK, false, 3.0)
	draw_rect(panel.grow(3.0), Color(0, 0, 0, 0.9), false, 1.0)
	draw_rect(panel, PANEL)
	draw_rect(panel.grow(1.0), IRON, false, 1.0)
	draw_rect(panel.grow(-2.0), Color(IRON, 0.35), false, 1.0)
	for corner: Vector2 in [panel.position, Vector2(panel.end.x, panel.position.y), panel.end, Vector2(panel.position.x, panel.end.y)]:
		draw_circle(corner, 3.5, IRON_DARK)
		draw_circle(corner, 2.5, IRON)
		draw_circle(corner + Vector2(-0.5, -0.5), 1.0, IRON_LIGHT)


func _rule(left: float, y: float, width: float) -> void:
	draw_line(Vector2(left, y), Vector2(left + width, y), Color(IRON, 0.7))
	draw_line(Vector2(left, y + 1.0), Vector2(left + width, y + 1.0), Color(0, 0, 0, 0.6))


## Ponto da carta na tela (a carta fica centrada na área dela).
func _on_screen(point: Vector2) -> Vector2:
	var used := _chart_bounds.size * _scale
	return (_area.position + (_area.size - used) * 0.5 + (point - _chart_bounds.position) * _scale).round()


func _room_rect(room_id: StringName) -> Rect2:
	var chart_rect := _chart.rect(room_id)
	var from := _on_screen(chart_rect.position)
	return Rect2(from, _on_screen(chart_rect.end) - from)


func _draw_links(room_id: StringName) -> void:
	for exit: RoomExit in _chart.exits_of(room_id):
		var from := _on_screen(_chart.exit_point(room_id, exit))
		var back := _chart.find_exit(exit.to_room, exit.to_exit) if _chart.origins.has(exit.to_room) else null
		if back != null and knows(exit.to_room):
			var to := _on_screen(_chart.exit_point(exit.to_room, back))
			draw_line(from, to, Color(0, 0, 0, 0.7), 3.0)
			draw_line(from, to, LINK, 1.0)
			continue
		# Caminho que ele ainda não fez: um toco de linha e a dúvida.
		var out := _outward(exit.edge)
		draw_line(from, from + out * 6.0, LINK, 1.0)
		_text("?", from + out * 10.0 + Vector2(-10.0, 3.0), 20.0, HORIZONTAL_ALIGNMENT_CENTER, 8, EMBER)


func _draw_room(room_id: StringName) -> void:
	var box := _room_rect(room_id)
	var layout: RoomLayout = _chart.layouts.get(room_id)
	var here := room_id == _current_room()
	var kind := kind_of(room_id)
	var fill: Color = KIND_FILL.get(kind, ROOM_SKY if layout == null or layout.open_sky else ROOM_BACK)
	draw_rect(box, fill)
	if layout == null:
		_draw_refuge(box)
	var edge: Color = KIND_COLOR.get(kind, IRON)
	if here:
		# Onde ele está: moldura de osso por fora (não brasa, que é a cor do Refúgio).
		draw_rect(box.grow(1.0), Color(TEXT, 0.9), false, 1.0)
	draw_rect(box, edge, false, 1.0)
	# Os vãos das passagens, abertos na moldura.
	for exit: RoomExit in _chart.exits_of(room_id):
		var middle := _on_screen(_chart.exit_point(room_id, exit))
		var half := maxf((exit.to - exit.from) * _scale * 0.5, 2.0)
		var along := Vector2(0.0, half) if exit.is_side() else Vector2(half, 0.0)
		draw_line(middle - along, middle + along, LINK.lightened(0.3), 1.0)
	if room_id == _selected:
		_draw_selection(box)
	if layout != null:
		_draw_boss(room_id, layout)
		if kind == Kind.RAID:
			var mark := _on_screen(_chart.to_chart(room_id, layout.raid_fire.get("at", Vector2.ZERO))) + Vector2(0.0, -5.0)
			_icon_raid(mark.clamp(box.position + Vector2(4, 4), box.end - Vector2(4, 4)), KIND_COLOR[Kind.RAID])
	# Só a sala escolhida leva o nome: as salas são pequenas demais para todos.
	if room_id == _selected:
		var name_width := _font.get_string_size(_chart.title_of(room_id).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		# Tarja escura atrás do nome, para ele não se misturar com a sala vizinha.
		draw_rect(Rect2(box.get_center().x - name_width * 0.5 - 3.0, box.position.y - 14.0, name_width + 6.0, 10.0), Color(PLATE, 0.92))
		_text(_chart.title_of(room_id).to_upper(), Vector2(box.get_center().x - 120.0, box.position.y - 6.0), 240.0,
			HORIZONTAL_ALIGNMENT_CENTER, 8, KIND_COLOR.get(kind, EMBER if here else TEXT))


## O Refúgio: o chão, a fogueira acesa e o muro.
func _draw_refuge(box: Rect2) -> void:
	draw_line(Vector2(box.position.x, box.end.y - 1.0), Vector2(box.end.x, box.end.y - 1.0), STONE, 1.0)
	var fire := Vector2(box.position.x + RefugeLayout.CAMP * _scale, box.end.y - 3.0).round()
	var flicker := 0.75 + 0.25 * sin(_time * 9.0)
	draw_circle(fire + Vector2(0.0, -2.0), 5.0, Color(EMBER, 0.20 * flicker))
	_icon_refuge(fire + Vector2(0.0, -1.0), Color(KIND_COLOR[Kind.REFUGE], flicker))


func _draw_selection(box: Rect2) -> void:
	var grown := box.grow(2.0)
	var arm := 5.0
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var at := grown.position + grown.size * corner
		var inward := Vector2(1.0 - corner.x * 2.0, 1.0 - corner.y * 2.0)
		draw_line(at, at + Vector2(inward.x * arm, 0.0), TEXT, 1.0)
		draw_line(at, at + Vector2(0.0, inward.y * arm), TEXT, 1.0)


## Marca do chefe da sala: vermelha se ele está de pé, apagada se não.
func _draw_boss(room_id: StringName, layout: RoomLayout) -> void:
	var boss := layout.boss()
	if boss == null:
		return
	var at := _on_screen(_chart.to_chart(room_id, boss.at)) + Vector2(0.0, -5.0)
	var up := _boss_up(room_id, boss)
	var color := BLOOD.lightened(0.15) if up else Color(TEXT_DIM, 0.6)
	if boss.global_boss:
		if up:
			var pulse := 0.5 + 0.5 * sin(_time * 4.0)
			draw_arc(at, 6.0 + pulse * 3.0, 0.0, TAU, 20, Color(BLOOD.lightened(0.2), 0.9 - pulse * 0.7), 1.0)
		# O chefe global leva a caveira (o tipo da sala); os outros, o losango.
		_icon_skull(at, KIND_COLOR[Kind.GLOBAL_BOSS] if up else Color(TEXT_DIM, 0.7))
		return
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4), at + Vector2(4, 0), at + Vector2(0, 4), at + Vector2(-4, 0)]),
		Color(0, 0, 0, 0.85))
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -3), at + Vector2(3, 0), at + Vector2(0, 3), at + Vector2(-3, 0)]), color)


## O tipo da sala: Refúgio (sem planta), a do chefe global, a da fogueira de
## uma raid, ou comum.
func kind_of(room_id: StringName) -> Kind:
	var layout: RoomLayout = _chart.layouts.get(room_id)
	if layout == null:
		return Kind.REFUGE
	var boss := layout.boss()
	if boss != null and boss.global_boss:
		return Kind.GLOBAL_BOSS
	if not layout.raid_fire.is_empty():
		return Kind.RAID
	return Kind.COMMON


## A raid da fogueira desta sala, para a conta de quem joga; -1 se não há.
func raid_state(room_id: StringName) -> int:
	var layout: RoomLayout = _chart.layouts.get(room_id)
	if layout == null or layout.raid_fire.is_empty():
		return -1
	var mission := MissionCatalog.find(StringName(str(layout.raid_fire.get("mission", ""))))
	if mission == null:
		return -1
	if Profile.state.mission_count(mission.id) > 0:
		return RaidState.DONE
	return RaidState.OPEN if mission.unlocked(Profile.state) else RaidState.LOCKED


func _raid_badge(at: Vector2, state: int) -> void:
	var color: Color = RAID_BADGE[state]
	if state == RaidState.DONE:
		_icon_check(at, color)
	else:
		_icon_lock(at, color, state == RaidState.OPEN)


## ✓ centrado em [param at].
func _icon_check(at: Vector2, color: Color) -> void:
	var points := PackedVector2Array([at + Vector2(-3, 0), at + Vector2(-1, 2), at + Vector2(3, -3)])
	draw_polyline(points, Color(0, 0, 0, 0.9), 3.0)
	draw_polyline(points, color, 1.0)


## Cadeado centrado em [param at]; aberto = a alça solta de um lado.
func _icon_lock(at: Vector2, color: Color, open: bool) -> void:
	var body := Rect2(at + Vector2(-3, -1), Vector2(6, 5))
	var lift := -2.0 if open else 0.0
	var shackle := PackedVector2Array([at + Vector2(-2, -1 + (lift if open else 0.0)), at + Vector2(-2, -3 + lift),
		at + Vector2(-1, -4 + lift), at + Vector2(1, -4 + lift), at + Vector2(2, -3 + lift), at + Vector2(2, -1)])
	if open:
		shackle = PackedVector2Array([at + Vector2(-2, -3 + lift), at + Vector2(-1, -4 + lift), at + Vector2(1, -4 + lift),
			at + Vector2(2, -3 + lift), at + Vector2(2, -1)])
	draw_rect(body.grow(1.0), Color(0, 0, 0, 0.9))
	draw_polyline(shackle, Color(0, 0, 0, 0.9), 3.0)
	draw_polyline(shackle, color, 1.0)
	draw_rect(body, color)
	draw_rect(Rect2(at + Vector2(-0.5, 1), Vector2(1, 1.5)), Color(0, 0, 0, 0.9))


## Placa escura logo atrás do bloco de salas.
func _draw_plate() -> void:
	var from := _on_screen(_chart_bounds.position)
	var plate := Rect2(from, _on_screen(_chart_bounds.end) - from).grow_individual(18.0, 26.0, 18.0, 14.0)
	for step: int in 6:
		draw_rect(plate.grow(18.0 - step * 3.0), Color(PLATE, PLATE.a * 0.12))
	draw_rect(plate, PLATE)


## Legenda dos tipos, no rodapé à esquerda.
func _draw_legend(left: float, baseline: float) -> void:
	var x := left
	for kind: Kind in [Kind.REFUGE, Kind.GLOBAL_BOSS, Kind.RAID]:
		var color: Color = KIND_COLOR[kind]
		var at := Vector2(x + 4.0, baseline - 3.0)
		draw_rect(Rect2(at - Vector2(5.0, 5.0), Vector2(10.0, 10.0)), KIND_FILL[kind])
		draw_rect(Rect2(at - Vector2(5.0, 5.0), Vector2(10.0, 10.0)), color, false, 1.0)
		match kind:
			Kind.REFUGE:
				_icon_refuge(at + Vector2(0.0, 2.0), color)
			Kind.GLOBAL_BOSS:
				_icon_skull(at, color)
			Kind.RAID:
				_icon_raid(at, color)
		var label: String = KIND_LEGEND[kind]
		_text(label, Vector2(x + 13.0, baseline), 120.0, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT)
		x += 13.0 + _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 14.0
	# Os estados da raid, logo depois.
	x += 6.0
	for state: int in [RaidState.DONE, RaidState.OPEN, RaidState.LOCKED]:
		_raid_badge(Vector2(x + 3.0, baseline - 2.0), state)
		var label: String = RAID_LEGEND[state]
		_text(label, Vector2(x + 9.0, baseline), 80.0, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
		x += 9.0 + _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 12.0


## Chama (Refúgio): base em [param base].
func _icon_refuge(base: Vector2, color: Color) -> void:
	var outline := PackedVector2Array([base + Vector2(0, -7), base + Vector2(3.5, -1.5), base + Vector2(2.5, 1),
		base + Vector2(-2.5, 1), base + Vector2(-3.5, -1.5)])
	draw_colored_polygon(outline, Color(0, 0, 0, 0.85 * color.a))
	draw_colored_polygon(PackedVector2Array([base + Vector2(0, -5.5), base + Vector2(2.5, -1.5), base + Vector2(1.5, 0),
		base + Vector2(-1.5, 0), base + Vector2(-2.5, -1.5)]), color)
	draw_colored_polygon(PackedVector2Array([base + Vector2(0, -3), base + Vector2(1, -1), base + Vector2(-1, -1)]),
		Color(1.0, 0.9, 0.6, color.a))


## Caveira (chefe global), centrada em [param at].
func _icon_skull(at: Vector2, color: Color) -> void:
	draw_circle(at + Vector2(0, -1), 4.5, Color(0, 0, 0, 0.85))
	draw_rect(Rect2(at + Vector2(-3, 1), Vector2(6, 4)), Color(0, 0, 0, 0.85))
	draw_circle(at + Vector2(0, -1), 3.5, color)
	draw_rect(Rect2(at + Vector2(-2, 1), Vector2(4, 3)), color)
	draw_rect(Rect2(at + Vector2(-2, -2), Vector2(1.5, 1.5)), Color(0, 0, 0, 0.95))
	draw_rect(Rect2(at + Vector2(0.5, -2), Vector2(1.5, 1.5)), Color(0, 0, 0, 0.95))
	draw_line(at + Vector2(0, 2), at + Vector2(0, 4), Color(0, 0, 0, 0.9), 1.0)


## Espadas cruzadas (entrada de raid), centradas em [param at].
func _icon_raid(at: Vector2, color: Color) -> void:
	for layer: int in 2:
		var ink := Color(0, 0, 0, 0.9) if layer == 0 else color
		var thick := 3.0 if layer == 0 else 1.0
		for side: float in [-1.0, 1.0]:
			var tip := at + Vector2(-4.0 * side, -4.0)
			var guard := at + Vector2(2.0 * side, 2.0)
			var across := Vector2(1.0, -side).normalized() * 2.2
			draw_line(tip, guard, ink, thick)
			draw_line(guard - across, guard + across, ink, thick)
			draw_line(guard, guard + Vector2(2.0 * side, 2.0), ink, thick)


func _boss_up(room_id: StringName, boss: RoomSpawn) -> bool:
	return WorldState.global_boss_awake if boss.global_boss else WorldState.boss_alive(room_id)


## Onde o herói está, piscando.
func _draw_hero() -> void:
	var room_id := _current_room()
	var at := _chart.rect(room_id).get_center()
	var scene := get_tree().current_scene
	var map: Node2D = scene.get(&"map") if scene != null else null
	var hero := get_tree().get_first_node_in_group(&"hero") as Node2D
	if map != null and hero != null:
		at = _chart.to_chart(room_id, map.to_local(hero.global_position))
	var point := _on_screen(at).clamp(_room_rect(room_id).position + Vector2(2, 2), _room_rect(room_id).end - Vector2(2, 2))
	point.y -= 2.0
	var pulse := fmod(_time, 1.2) / 1.2
	draw_arc(point, 2.0 + pulse * 6.0, 0.0, TAU, 20, Color(EMBER.lightened(0.3), 1.0 - pulse), 1.0)
	draw_circle(point, 2.5, Color(0, 0, 0, 0.9))
	draw_circle(point, 1.5, EMBER.lightened(0.45))


# --- Detalhes da sala escolhida e da região ----------------------------------------

func _draw_details(left: float, top: float, width: float) -> void:
	var layout: RoomLayout = _chart.layouts.get(_selected)
	_text(_chart.title_of(_selected).to_upper(), Vector2(left, top + 20.0), width, HORIZONTAL_ALIGNMENT_LEFT, 16, TEXT)
	_text(layout.subtitle if layout != null else REFUGE_SUBTITLE, Vector2(left, top + 31.0), width, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	var y := top + 43.0
	if _selected == _current_room():
		_text("VOCÊ ESTÁ AQUI", Vector2(left, y), width, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER)
		y += 10.0
	_text("passagens:  " + _exits_line(_selected), Vector2(left, y), width * 0.62, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	y += 10.0
	var boss := layout.boss() if layout != null else null
	if boss != null:
		var up := _boss_up(_selected, boss)
		_text(_boss_line(_selected, boss), Vector2(left, y), width * 0.62, HORIZONTAL_ALIGNMENT_LEFT, 8, BLOOD.lightened(0.15) if up else TEXT_DIM)
		y += 10.0
	var raid := raid_state(_selected)
	if raid >= 0:
		var mission := MissionCatalog.find(StringName(str(layout.raid_fire.get("mission", ""))))
		_text("fogueira da raid %s   ·   %s" % [mission.title, RAID_LEGEND[raid]], Vector2(left, y), width * 0.62,
			HORIZONTAL_ALIGNMENT_LEFT, 8, KIND_COLOR[Kind.RAID] if raid != RaidState.LOCKED else TEXT_DIM)

	# A região, à direita.
	var right_y := top + 14.0
	var event := WorldState.event_line()
	_text(event.to_upper() if event != "" else "sem evento na região", Vector2(left, right_y), width, HORIZONTAL_ALIGNMENT_RIGHT, 8,
		BLOOD.lightened(0.15) if event != "" else TEXT_DIM)
	right_y += 10.0
	var global_boss := WorldState.global_boss_line()
	_text(global_boss.to_upper() if global_boss != "" else "%s dorme" % WorldAtlas.GLOBAL_BOSS_TITLE, Vector2(left, right_y), width,
		HORIZONTAL_ALIGNMENT_RIGHT, 8, BLOOD.lightened(0.15) if global_boss != "" else TEXT_DIM)


func _exits_line(room_id: StringName) -> String:
	var names: PackedStringArray = []
	for exit: RoomExit in _chart.exits_of(room_id):
		names.append(_chart.title_of(exit.to_room) if _chart.origins.has(exit.to_room) and knows(exit.to_room) else "?")
	return "   ·   ".join(names)


func _boss_line(room_id: StringName, boss: RoomSpawn) -> String:
	if boss.global_boss:
		if WorldState.global_boss_awake:
			return "%s   ·   DESPERTA   ·   vida %d%%" % [boss.title, WorldState.global_boss_health]
		return "%s   ·   dorme" % boss.title
	var left := int(WorldState.boss_respawn_left(room_id))
	if left <= 0:
		return "%s   ·   de pé" % boss.title
	@warning_ignore("integer_division")
	return "%s   ·   caído, se ergue em %d:%02d" % [boss.title, left / 60, left % 60]


func _known_count() -> int:
	var count := 0
	for room_id: StringName in _chart.rooms:
		if knows(room_id):
			count += 1
	return count


static func _outward(edge: RoomExit.Edge) -> Vector2:
	match edge:
		RoomExit.Edge.LEFT:
			return Vector2.LEFT
		RoomExit.Edge.RIGHT:
			return Vector2.RIGHT
		RoomExit.Edge.TOP:
			return Vector2.UP
		_:
			return Vector2.DOWN


func _text(text: String, at: Vector2, width: float, align: HorizontalAlignment, font_size: int, color: Color) -> void:
	draw_string(_font, at + Vector2.ONE, text, align, width, font_size, Color(0, 0, 0, color.a * 0.8))
	draw_string(_font, at, text, align, width, font_size, color)
