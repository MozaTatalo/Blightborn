extends Node2D
## Cena do Refúgio (lobby): põe o herói no ponto de partida do mapa.
## O resto se monta sozinho: [ArenaMap] (layout "refuge"), [ArenaGate] e a HUD.

@export var map: ArenaMap
@export var hero: Hero
@export var camera: Camera2D


func _ready() -> void:
	if map == null or hero == null:
		return
	hero.global_position = map.ground_to_global(map.layout.hero_start)
	# Chega de costas para a fogueira, olhando para a Brecha.
	hero.set_facing(hero.global_position.direction_to(map.marker_position(&"arena_gate")))
	hero.play_animation(&"idle")
	if camera:
		camera.global_position = hero.global_position
