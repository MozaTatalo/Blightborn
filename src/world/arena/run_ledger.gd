extends Node
## Conta das cinzas e das provisões da incursão, dentro da arena.
##
## Escuta o [WaveDirector] e alimenta o [code]RunRecord[/code]: cada abate
## vale cinzas e limpar uma onda vale um bônus igual ao número dela. Também
## aplica a atadura (ação [code]use_item[/code]).

@export var director: WaveDirector
@export var hero: Hero
## Cinzas por abate.
@export var ashes_per_kill: float = 1.0

var _kills_seen: int = 0


func _ready() -> void:
	# Arena aberta direto (editor/teste): começa uma incursão vazia.
	if not RunRecord.in_run:
		RunRecord.begin_run()
	if director:
		director.kills_changed.connect(_on_kills_changed)
		director.wave_cleared.connect(_on_wave_cleared)


func _unhandled_input(event: InputEvent) -> void:
	# Numa sala do servidor a atadura vai junto com a entrada do herói, e é
	# ele quem cura.
	if event.is_action_pressed(&"use_item") and not Net.in_server_room():
		_use_bandage()


func _gain(amount: float) -> void:
	var mult := 1.0 + (hero.stats.value(&"ash_mult") if hero else 0.0)
	RunRecord.add_ashes(amount * mult)


func _on_kills_changed(kills: int) -> void:
	_gain((kills - _kills_seen) * ashes_per_kill)
	_kills_seen = kills


func _on_wave_cleared(wave: int) -> void:
	_gain(float(wave))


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
