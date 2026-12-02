class_name Interactable
extends Area2D
## Ponto do cenário com que o herói interage (ação [code]interact[/code]).
##
## Fica "em foco" quando o herói está perto, o ponto está ligado e não há
## menu aberto. A HUD ([code]InteractPrompt[/code]) mostra o convite de quem
## está em foco; quem quer reagir escuta [signal interacted].

signal interacted
signal focus_changed(focused: bool)

const GROUP := &"interactable"
## Menus abertos entram neste grupo: enquanto houver um, ninguém interage.
const MODAL_GROUP := &"modal_menu"

## Linha grande do convite (ex.: "Atravessar a Brecha").
@export var prompt_title: String = "Interagir"
## Linha pequena, de clima.
@export var prompt_detail: String = ""
@export var prompt_color: Color = Color(0.82, 0.78, 0.70)
## Raio (px em tela) em que o herói alcança o ponto.
@export var reach: float = 30.0
@export var enabled: bool = true

var focused: bool = false

var _hero_inside: bool = false
## Contornos brancos dos sprites que representam este ponto no cenário.
var _outlines: Array[InteractOutline] = []


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = 0
	collision_mask = 2  # hero_body
	monitorable = false
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = reach
	shape.shape = circle
	# Achatado como tudo que está deitado no chão.
	shape.scale = Vector2(1.0, 0.6)
	add_child(shape)
	body_entered.connect(_on_body_changed.unbind(1))
	body_exited.connect(_on_body_changed.unbind(1))


func _process(_delta: float) -> void:
	var now := enabled and _hero_inside and get_tree().get_nodes_in_group(MODAL_GROUP).is_empty()
	if now != focused:
		focused = now
		focus_changed.emit(focused)
	for outline: InteractOutline in _outlines:
		outline.visible = enabled
		outline.strong = focused


func _unhandled_input(event: InputEvent) -> void:
	if focused and event.is_action_pressed(&"interact") and not SceneFlow.is_busy():
		get_viewport().set_input_as_handled()
		interacted.emit()


func _on_body_changed() -> void:
	_hero_inside = false
	for body: Node2D in get_overlapping_bodies():
		if body is Hero:
			_hero_inside = true


## Dá contorno branco a [param sprite], a peça do cenário (ou o personagem)
## com que se interage aqui. Todo ponto interativo deve marcar o seu.
func mark(sprite: Sprite2D) -> void:
	if sprite != null:
		_outlines.append(InteractOutline.attach(sprite))
