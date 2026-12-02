class_name ServerRoom
extends SubViewport
## Uma sala viva no servidor: o cenário (só a colisão importa) e os heróis
## oficiais de quem está nela.
##
## Cada sala tem o próprio mundo de física ([member Viewport.world_2d]),
## então salas diferentes, ou a sala do servidor embutido e a cena que o
## jogador vê, nunca se esbarram. Nada aqui é desenhado.

const HERO_SCENE := preload("res://src/actors/heroes/hero.tscn")
## Onde aparece quem chega do mundo, medido da ponta direita para dentro (px).
const ARRIVE_INSET := 30.0

var room_id: StringName
var players: Dictionary[int, ServerPlayer] = {}

var _map: ArenaMap
var _entities: Node2D


func _init(id: StringName) -> void:
	room_id = id
	name = "Room_%s" % id
	world_2d = World2D.new()
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	size = Vector2i(2, 2)
	disable_3d = true


func _ready() -> void:
	_map = ArenaMap.new()
	_map.layout_id = room_id
	_map.layout_seed = 2203
	add_child(_map)
	_map.remove_from_group(&"arena_map")
	_entities = Node2D.new()
	add_child(_entities)


## Põe o herói de [param player] na sala.
func add_player(player: ServerPlayer, arrival: int) -> void:
	players[player.id] = player
	player.room = self
	var at := _map.to_global(Vector2(_map.layout.hero_start, 0.0))
	if arrival == NetProtocol.ARRIVE_FROM_WORLD:
		at = _map.to_global(Vector2(_map.layout.length - ARRIVE_INSET, 0.0))
	_spawn_hero(player, at)


func remove_player(player: ServerPlayer) -> void:
	players.erase(player.id)
	player.room = null
	if is_instance_valid(player.hero):
		player.hero.queue_free()
	player.hero = null


## A ficha do jogador mudou (classe, árvore): refaz o herói no mesmo lugar.
func respawn_player(player: ServerPlayer) -> void:
	var at := player.hero.global_position if is_instance_valid(player.hero) else Vector2.ZERO
	if is_instance_valid(player.hero):
		player.hero.queue_free()
	_spawn_hero(player, at)


func _spawn_hero(player: ServerPlayer, at: Vector2) -> void:
	var hero := HERO_SCENE.instantiate() as Hero
	hero.loadout = player.loadout
	hero.local_control = false
	# Ainda não há o que acertar nas salas do servidor (inimigos vêm na etapa 3).
	hero.spawns_strikes = false
	# O servidor não desenha nem faz barulho.
	hero.get_node(^"Visual").process_mode = Node.PROCESS_MODE_DISABLED
	hero.animation_requested.connect(_on_animation.bind(player))
	_entities.add_child(hero)
	hero.feedback.muted = true
	hero.remove_from_group(&"hero")
	hero.global_position = at
	# No Refúgio a mana não acaba.
	hero.mana.infinite = true
	player.hero = hero
	player.animation = NetProtocol.animation_index(&"idle")
	player.animation_serial += 1


func _on_animation(animation: StringName, player: ServerPlayer) -> void:
	player.animation = NetProtocol.animation_index(animation)
	player.animation_serial = (player.animation_serial + 1) % 256
