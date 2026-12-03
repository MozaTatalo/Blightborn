extends Node2D
## Cena do Refúgio (lobby): põe cada coisa no seu ponto do mapa e liga os
## pontos de interação aos menus. Não tem regra de jogo: quem decide é o
## [ArenaGate], os menus e o [code]Profile[/code].

@export var map: ArenaMap
@export var hero: Hero
@export var camera: SideCamera

@export_group("Pontos de interação")
@export var campfire: Interactable
@export var shrine: Interactable
@export var collector: Node2D
@export var training: Interactable

@export_group("Menus")
@export var hero_menu: ListMenu
@export var talent_menu: ListMenu
@export var trade_menu: ListMenu
@export var dialogue: DialogueBox

## O mural da região (criado aqui; ver [RegionBoardMenu]).
var region_menu: RegionBoardMenu


func _ready() -> void:
	if map == null or hero == null:
		return
	# O mapa já pôs o herói no ponto de partida. Chega olhando para a Brecha.
	hero.set_facing(hero.global_position.direction_to(map.marker_position(&"arena_gate")))
	hero.play_animation(&"idle")
	# No Refúgio a mana não acaba: é onde se experimenta a classe.
	hero.mana.infinite = true
	if camera:
		camera.snap_to_target()
	# O Refúgio é uma sala do servidor: os outros jogadores aparecem aqui.
	var from_world := hero.global_position.x > map.to_global(Vector2(map.layout.length * 0.75, 0.0)).x
	Net.enter_room(WorldAtlas.REFUGE, hero, WorldAtlas.REFUGE_EXIT if from_world else &"")

	_place(campfire, &"campfire", hero_menu, &"campfire")
	_place(shrine, &"shrine", talent_menu, &"statue")
	if training:
		training.global_position = map.marker_position(&"training")
		training.interacted.connect(SceneFlow.go_to_training)
		training.mark(map.prop_sprite(&"stake_skull", training.global_position))
	var gate := get_node_or_null(^"ArenaGate") as ArenaGate
	if gate and trade_menu:
		var missions := MissionMenu.new()
		missions.name = "MissionMenu"
		missions.hero = hero
		missions.dialogue = dialogue
		trade_menu.add_sibling(missions)
		missions.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		gate.interacted.connect(missions.open)
	if trade_menu and map.layout.markers.has(&"works"):
		var works_menu := WorksMenu.new()
		works_menu.name = "WorksMenu"
		works_menu.hero = hero
		trade_menu.add_sibling(works_menu)
		works_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var site := Interactable.new()
		site.name = "WorksPoint"
		site.prompt_title = "Ver as obras da região"
		site.prompt_detail = "o que todos erguem juntos, com cinzas guardadas"
		site.prompt_color = Color(0.85, 0.52, 0.22)
		add_child(site)
		site.global_position = map.marker_position(&"works")
		site.mark(map.prop_sprite(&"crate", site.global_position))
		site.interacted.connect(works_menu.open)
	# O mural da região: o que antes ficava escrito no topo da tela.
	if trade_menu and map.layout.markers.has(&"region_board"):
		region_menu = RegionBoardMenu.new()
		region_menu.name = "RegionBoardMenu"
		region_menu.hero = hero
		trade_menu.add_sibling(region_menu)
		region_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var board := Interactable.new()
		board.name = "RegionBoardPoint"
		board.prompt_title = "Ler o mural da região"
		board.prompt_detail = "a praga, o chamado e o chefe do vale"
		board.prompt_color = Color(0.85, 0.52, 0.22)
		add_child(board)
		board.global_position = map.marker_position(&"region_board")
		board.mark(map.prop_sprite(&"war_board", board.global_position))
		board.interacted.connect(region_menu.open)
	# Placas das escadas: o que há em cima e embaixo.
	var signs := RoomExitSigns.new()
	signs.name = "StairSigns"
	signs.z_index = -8
	add_child(signs)
	signs.global_position = map.global_position
	if map.layout.markers.has(&"sign_deck"):
		signs.add_mark(map.layout.markers[&"sign_deck"], Vector2.UP, "Treino e obras")
	if map.layout.markers.has(&"sign_cellar"):
		signs.add_mark(map.layout.markers[&"sign_cellar"], Vector2.DOWN, "Lojistas (segure %s)" % Controls.key(&"move_down"))
	# O sino e o estandarte do pátio.
	if map.layout.markers.has(&"bell"):
		var signals := RefugeSignals.new()
		signals.name = "Signals"
		add_child(signals)
		signals.setup(map)
	# As vozes de fundo do acampamento, que mudam com o estado da região.
	var murmur := RefugeMurmur.new()
	murmur.name = "Murmur"
	add_child(murmur)
	for marker: StringName in [&"campfire", &"collector", &"camp_tents", &"camp_pot"]:
		murmur.spots.append(map.marker_position(marker))
	if collector:
		collector.global_position = map.marker_position(&"collector")
		var talk := collector.get_node(^"Talk") as Interactable
		talk.interacted.connect(_talk_to_collector)
		talk.mark((collector.get_node(^"Visual") as SheetVisual).body)


## Põe o ponto no marcador, liga o menu e contorna a peça [param prop] dali.
func _place(point: Interactable, marker: StringName, menu: ListMenu, prop: StringName) -> void:
	if point == null:
		return
	point.global_position = map.marker_position(marker)
	point.mark(map.prop_sprite(prop, point.global_position))
	if menu:
		point.interacted.connect(menu.open)


## A Coletora fala primeiro; a troca abre quando a conversa acaba.
func _talk_to_collector() -> void:
	if dialogue == null:
		trade_menu.open()
		return
	dialogue.play(CollectorTalk.lines(Profile.selected_hero))
	await dialogue.finished
	trade_menu.open()
