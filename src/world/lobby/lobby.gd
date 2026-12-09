extends Node2D
## Cena do Refúgio (lobby): põe cada coisa no seu ponto do mapa e liga os
## pontos de interação aos menus. Não tem regra de jogo: quem decide é o
## servidor, os menus e o [code]Profile[/code].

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

## O retrato da região, aberto no farol da praga (ver [RegionBoardMenu]).
var region_menu: RegionBoardMenu


func _ready() -> void:
	Sfx.ground = &"stone"
	Sfx.set_ambience(&"ambience_refuge")
	if map == null or hero == null:
		return
	# O mapa já pôs o herói no ponto de partida. Chega olhando para o mural.
	hero.set_facing(hero.global_position.direction_to(map.marker_position(&"mission_board")))
	hero.play_animation(&"idle")
	# No Refúgio a mana não acaba: é onde se experimenta a classe.
	hero.mana.infinite = true
	# A hora do mundo pinta o Refúgio como pinta as salas lá fora.
	DayTint.attach(self, get_node_or_null(^"Darkness") as CanvasModulate, map)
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
		training.mark(map.prop_sprite(&"training_dummy_a", training.global_position))
	# O mural: a jornada do capítulo (as raids e as fogueiras delas).
	if trade_menu and map.layout.markers.has(&"mission_board"):
		var missions := MissionMenu.new()
		missions.name = "MissionMenu"
		missions.hero = hero
		missions.dialogue = dialogue
		trade_menu.add_sibling(missions)
		missions.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var board := Interactable.new()
		board.name = "MissionBoardPoint"
		board.prompt_title = "Ler o mural"
		board.prompt_detail = "as raids do capítulo e onde ficam as fogueiras"
		board.prompt_color = Color(0.85, 0.52, 0.22)
		add_child(board)
		board.global_position = map.marker_position(&"mission_board")
		board.mark(map.prop_sprite(&"war_board", board.global_position))
		board.interacted.connect(missions.open)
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
		site.mark(map.prop_sprite(&"crate_stack", site.global_position))
		site.interacted.connect(works_menu.open)
	# O farol da praga: além de dizer a faixa pela cor da chama, abre o
	# retrato inteiro da região (praga, chamado, chefe e obras).
	if trade_menu and map.layout.markers.has(&"beacon"):
		region_menu = RegionBoardMenu.new()
		region_menu.name = "RegionBoardMenu"
		region_menu.hero = hero
		trade_menu.add_sibling(region_menu)
		region_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var beacon := Interactable.new()
		beacon.name = "BeaconPoint"
		beacon.prompt_title = "Olhar o farol da praga"
		beacon.prompt_detail = "a praga, o chamado e o chefe do vale"
		beacon.prompt_color = Color(0.9, 0.3, 0.2)
		add_child(beacon)
		beacon.global_position = map.marker_position(&"beacon")
		beacon.mark(map.prop_sprite(&"beacon", beacon.global_position))
		beacon.interacted.connect(region_menu.open)
	# Placas das escadas: o que há em cima e embaixo.
	var signs := RoomExitSigns.new()
	signs.name = "StairSigns"
	signs.z_index = -8
	add_child(signs)
	signs.global_position = map.global_position
	if map.layout.markers.has(&"sign_deck"):
		signs.add_mark(map.layout.markers[&"sign_deck"], Vector2.UP, "Treino e obras")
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
	murmur.hero = hero
	murmur.speakers = _spawn_survivors()
	_spawn_keepers()
	if collector:
		collector.global_position = map.marker_position(&"collector")
		var talk := collector.get_node(^"Talk") as Interactable
		talk.interacted.connect(_talk_to_collector)
		talk.mark((collector.get_node(^"Visual") as SheetVisual).body)


## Os sobreviventes de fundo: os mesmos rostos dos corpos lá fora, ainda
## vivos. Cada um com o seu trecho do acampamento (x em volta do marcador).
const SURVIVORS := [
	[&"washer", &"camp_pot", -60.0, 60.0],
	[&"peasant", &"camp_tents", -110.0, 90.0],
	[&"woman", &"camp_tents", -40.0, 160.0],
	[&"elder", &"shrine", 40.0, 40.0],
	[&"guard_spear", &"stall_merchant", 70.0, 150.0],
	[&"guard_sword", &"beacon", -50.0, 50.0],
	[&"guard_bow", &"bell", 30.0, 30.0],
]

## Os lojistas que só conversam por enquanto: id (falas, retrato e folha
## em assets/sprites/npcs/<id>) e a banca de cada um.
const KEEPERS := [
	[&"tobias", &"stall_smith"],
	[&"matias", &"stall_merchant"],
]


func _spawn_survivors() -> Array[RefugeSurvivor]:
	var out: Array[RefugeSurvivor] = []
	var entities := hero.get_parent()
	for entry: Array in SURVIVORS:
		if not map.layout.markers.has(entry[1]):
			continue
		var base := map.marker_position(entry[1])
		var start := base + Vector2(randf_range(entry[2], entry[3]), 0.0)
		var span := Vector2(base.x + entry[2], base.x + entry[3])
		var survivor := RefugeSurvivor.make(entry[0], start, span)
		entities.add_child(survivor)
		out.append(survivor)
	return out


func _spawn_keepers() -> void:
	var entities := hero.get_parent()
	for entry: Array in KEEPERS:
		var who: StringName = entry[0]
		if not map.layout.markers.has(entry[1]):
			continue
		var keeper := (load("res://src/actors/npcs/%s.tscn" % who) as PackedScene).instantiate() as Node2D
		entities.add_child(keeper)
		keeper.global_position = map.marker_position(entry[1])
		var talk := keeper.get_node(^"Talk") as Interactable
		talk.interacted.connect(_talk_to_keeper.bind(who))
		talk.mark((keeper.get_node(^"Visual") as SheetVisual).body)


func _talk_to_keeper(who: StringName) -> void:
	if dialogue:
		dialogue.play(ShopkeeperTalk.lines(who))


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
