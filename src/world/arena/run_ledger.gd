extends Node
## Provisões da incursão dentro de uma sala: abre a incursão se a cena foi
## aberta direto e aplica a atadura (ação [code]use_item[/code]) quando o
## jogo roda sem servidor. As cinzas quem conta é o servidor.

@export var hero: Hero


func _ready() -> void:
	# Arena aberta direto (editor/teste): começa uma incursão vazia.
	if not RunRecord.in_run:
		RunRecord.begin_run()


func _unhandled_input(event: InputEvent) -> void:
	# Numa sala do servidor a atadura vai junto com a entrada do herói, e é
	# ele quem cura.
	if event.is_action_pressed(&"use_item") and not Net.in_server_room():
		_use_bandage()


func _use_bandage() -> void:
	if hero == null or hero.health.is_dead:
		return
	if hero.health.current_health >= hero.health.max_health or not RunRecord.use_bandage():
		Sfx.play(&"deny", -6.0)
		return
	hero.health.heal(SupplyCatalog.BANDAGE_HEAL)
	Sfx.play(&"bandage", -6.0)
	Vfx.ring(hero.global_position, Color(0.85, 0.8, 0.7), 20.0)
	Vfx.damage_number(hero.global_position, SupplyCatalog.BANDAGE_HEAL, Color(0.6, 0.85, 0.5))
