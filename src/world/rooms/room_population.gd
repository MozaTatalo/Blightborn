class_name RoomPopulation
extends Node
## Povoa a sala com os moradores do [RoomLayout] que o [code]WorldState[/code]
## ainda dá como vivos, e avisa o mundo quando um deles cai.
##
## Não decide nada sozinho: só transforma o estado do mundo em nós. Com o
## jogo ligado a um servidor ([code]Net[/code]), quem existe e quem morreu
## é ele que diz: aqui só se instanciam os bonecos ([method spawn_puppet])
## e se entrega a recompensa ([method puppet_died]).

signal boss_fell(title: String)

const GROUP := &"room_population"

## Tipo de morador -> cena.
const SCENES: Dictionary[StringName, PackedScene] = {
	&"husk": preload("res://src/actors/enemies/husk/husk_roamer.tscn"),
	# Vigia: ex-guarda da muralha, atira lascas de osso de longe.
	&"watcher": preload("res://src/actors/enemies/husk/watcher.tscn"),
	&"colossus": preload("res://src/actors/enemies/husk/husk_colossus.tscn"),
	&"colossus_gate": preload("res://src/actors/enemies/husk/colossus_gate.tscn"),
	&"raider": preload("res://src/actors/enemies/raider/raider.tscn"),
	&"plague_mother": preload("res://src/actors/enemies/husk/plague_mother.tscn"),
	# Missões: o chefe provisório do ossário e as carcaças das ondas de defesa.
	&"warden": preload("res://src/actors/enemies/husk/husk_warden.tscn"),
	# Raid 1: o Coveiro. Corpo PROVISÓRIO (o do Colosso, escurecido) até a
	# arte dele no PixelLab ser aprovada.
	&"gravedigger": preload("res://src/actors/enemies/husk/gravedigger.tscn"),
	# Raid 2: o Carrasco.
	&"executioner": preload("res://src/actors/enemies/husk/executioner.tscn"),
	&"husk_swarm": preload("res://src/actors/enemies/husk/husk.tscn"),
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
	add_to_group(GROUP)
	if map == null or spawn_parent == null:
		return
	if not map.is_node_ready():
		await map.ready
	# Online, os moradores são do servidor e chegam pelos retratos da sala.
	if Net.is_online() or OS.has_environment(ServerRoom.CALM):
		return
	var layout := map.layout
	var state := WorldState.room_state(layout.id)
	for spawn: RoomSpawn in layout.spawns:
		# Os Saqueadores dependem do estado da região: só o servidor os põe de pé.
		if spawn.kind == RoomSpawn.RAIDER or spawn.global_boss or spawn.summon:
			continue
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
	enemy.fall_floor = map.to_global(Vector2(0.0, RoomLayout.DEPTH)).y
	enemy.died.connect(_on_enemy_died.bind(layout.id, spawn))
	spawn_parent.add_child(enemy)
	if spawn.is_boss:
		boss = enemy
		boss_title = spawn.title


# --- Sala do servidor ---------------------------------------------------------------

## O servidor confirmou a sala. [param boss_left]: segundos até o chefe
## se erguer de novo (0 = está de pé).
func go_online(boss_left: float) -> void:
	var state := WorldState.room_state(map.layout.id)
	state.boss_defeated_at = -1.0
	if boss_left > 0.0:
		state.boss_defeated_at = Time.get_unix_time_from_system() - (WorldState.BOSS_RESPAWN - boss_left)


## Monta o boneco do morador de número [param index] da planta.
func spawn_puppet(index: int) -> Enemy:
	var layout := map.layout
	if index >= layout.spawns.size():
		return null
	var spawn := layout.spawns[index]
	var scene: PackedScene = SCENES.get(spawn.kind)
	if scene == null:
		return null
	var enemy := scene.instantiate() as Enemy
	enemy.name = String(spawn.id)
	enemy.make_puppet()
	enemy.position = spawn_parent.to_local(map.to_global(spawn.at))
	spawn_parent.add_child(enemy)
	if spawn.is_boss:
		boss = enemy
		boss_title = spawn.title
	return enemy


## O servidor avisou que o morador [param index] caiu. A experiência e as
## cinzas quem dá é ele; aqui fica o registro e o aviso do chefe.
func puppet_died(index: int) -> void:
	var layout := map.layout
	if index >= layout.spawns.size():
		return
	var spawn := layout.spawns[index]
	if spawn.global_boss:
		# Não tem hora para se erguer de novo: quem sabe é a região.
		boss = null
		WorldState.note_deed(&"boss")
		boss_fell.emit(spawn.title)
	elif spawn.is_boss:
		boss = null
		WorldState.report_boss_defeated(layout.id)
		boss_fell.emit(spawn.title)
	else:
		WorldState.report_kill(layout.id, spawn.id)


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
