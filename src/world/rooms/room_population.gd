class_name RoomPopulation
extends Node
## Povoa a sala com os moradores do [RoomLayout] que o [code]WorldState[/code]
## ainda dá como vivos, e avisa o mundo quando um deles cai.
##
## Não decide nada sozinho: só transforma o estado do mundo em nós. No co-op
## é este o ponto que passa a obedecer ao servidor (ele manda quem existe;
## aqui só se instancia).

signal boss_fell(title: String)

## Tipo de morador -> cena.
const SCENES: Dictionary[StringName, PackedScene] = {
	&"husk": preload("res://src/actors/enemies/husk/husk_roamer.tscn"),
	&"colossus": preload("res://src/actors/enemies/husk/husk_colossus.tscn"),
}

@export var map: RoomMap
## Onde os inimigos entram (o nó dos atores).
@export var spawn_parent: Node2D
@export var hero: Hero
## Cinzas por abate comum e pelo chefe.
@export var ashes_per_kill: float = 1.0
@export var ashes_per_boss: float = 30.0

## O chefe desta sala, enquanto estiver de pé.
var boss: Enemy
var boss_title: String = ""


func _ready() -> void:
	if map == null or spawn_parent == null:
		return
	if not map.is_node_ready():
		await map.ready
	var layout := map.layout
	var state := WorldState.room_state(layout.id)
	for spawn: RoomSpawn in layout.spawns:
		if spawn.is_boss:
			if WorldState.boss_alive(layout.id):
				_spawn(layout, spawn)
		elif not state.is_dead(spawn.id):
			_spawn(layout, spawn)


func _spawn(layout: RoomLayout, spawn: RoomSpawn) -> void:
	var scene: PackedScene = SCENES.get(spawn.kind)
	if scene == null:
		push_error("RoomPopulation: tipo de morador desconhecido '%s'" % spawn.kind)
		return
	var enemy := scene.instantiate() as Enemy
	enemy.name = String(spawn.id)
	enemy.roam_radius = spawn.roam
	enemy.position = spawn_parent.to_local(map.to_global(spawn.at))
	enemy.died.connect(_on_enemy_died.bind(layout.id, spawn))
	spawn_parent.add_child(enemy)
	if spawn.is_boss:
		boss = enemy
		boss_title = spawn.title


func _on_enemy_died(_enemy: Enemy, room_id: StringName, spawn: RoomSpawn) -> void:
	var mult := 1.0 + (hero.stats.value(&"ash_mult") if hero else 0.0)
	if spawn.is_boss:
		boss = null
		WorldState.report_boss_defeated(room_id)
		RunRecord.add_ashes(ashes_per_boss * mult)
		boss_fell.emit(spawn.title)
	else:
		WorldState.report_kill(room_id, spawn.id)
		RunRecord.add_ashes(ashes_per_kill * mult)
	if hero:
		hero.notify_kill()
