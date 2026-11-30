class_name ArenaGate
extends Area2D
## A Brecha: passagem do Refúgio para a arena.
##
## Fica no ponto [code]&"arena_gate"[/code] do mapa. Com o herói perto, a ação
## [code]interact[/code] começa a incursão. A HUD escuta
## [signal hero_near_changed] para mostrar o convite.

signal hero_near_changed(is_near: bool)
signal crossed

@export var map: ArenaMap
@export var marker: StringName = &"arena_gate"
## Raio (px em tela) em que o herói alcança a passagem.
@export var reach: float = 30.0

var hero_near: bool = false

var _spore_left: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2  # hero_body
	monitorable = false
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = reach
	shape.shape = circle
	# Achatado como tudo que está deitado no chão isométrico.
	shape.scale = Vector2(1.0, 0.6)
	add_child(shape)
	if map:
		global_position = map.marker_position(marker)
	body_entered.connect(_on_body_changed.unbind(1))
	body_exited.connect(_on_body_changed.unbind(1))


func _process(delta: float) -> void:
	# Esporos subindo da passagem: a praga respira do outro lado.
	_spore_left -= delta
	if _spore_left <= 0.0:
		_spore_left = randf_range(0.15, 0.5)
		Vfx.spores(global_position + Vector2(randf_range(-16.0, 16.0), randf_range(-34.0, -10.0)))


func _unhandled_input(event: InputEvent) -> void:
	if hero_near and event.is_action_pressed(&"interact") and not SceneFlow.is_busy():
		get_viewport().set_input_as_handled()
		Sfx.play(&"bell", -6.0)
		crossed.emit()
		SceneFlow.go_to_arena()


func _on_body_changed() -> void:
	var near := false
	for body: Node2D in get_overlapping_bodies():
		if body is Hero:
			near = true
	if near != hero_near:
		hero_near = near
		hero_near_changed.emit(hero_near)
