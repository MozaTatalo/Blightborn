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
