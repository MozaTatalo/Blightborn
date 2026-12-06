class_name RefugeBorder
extends Node2D
## A beirada do Refúgio que dá para o mundo: quem passa da ponta direita do
## acampamento sai para a primeira sala, e quem volta de lá chega por ali.
##
## Fica na cena do lobby, depois do mapa e do herói. Chegar andando ao
## Refúgio fecha a incursão com o herói vivo: as cinzas ficam guardadas e o
## mundo lá fora se refaz. Desenha também a seta da saída.

@export var map: ArenaMap
@export var hero: Hero
## Quanto além da ponta do palco o herói precisa ir para sair (px).
@export var margin: float = 34.0
## Onde aparece quem chega do mundo, medido da ponta para dentro (px).
@export var arrive_inset: float = 30.0

var _leaving: bool = false


func _ready() -> void:
	if map == null or hero == null:
		return
	var walked_in := WorldState.arrival_exit == WorldAtlas.REFUGE_EXIT
	# Da introdução chega-se pelo oeste: a incursão dela fecha do mesmo jeito.
	if RunRecord.in_run and (walked_in or WorldState.arrival_exit == WorldAtlas.REFUGE_WEST):
		WorldState.note_deed(&"returned")
		RunRecord.finish(0, WorldState.kills, true)
	WorldState.rest()
	WorldState.arrival_exit = &""
	if walked_in:
		hero.global_position = map.to_global(Vector2(map.layout.length - arrive_inset, 0.0))
	var signs := RoomExitSigns.new()
	signs.name = "ExitSigns"
	signs.z_index = -8
	add_child(signs)
	signs.global_position = map.global_position
	signs.add_mark(Vector2(map.layout.length - 12.0, -34.0), Vector2.RIGHT, WorldAtlas.refuge_exit().label)


func _physics_process(_delta: float) -> void:
	if _leaving or map == null or hero == null or SceneFlow.is_busy():
		return
	if map.to_local(hero.global_position).x > map.layout.length + margin:
		_leaving = true
		Sfx.play(&"bell", -8.0)
		WorldState.travel(WorldAtlas.refuge_exit(), hero)
