class_name StateMachine
extends Node
## Máquina de estados finita genérica, baseada em nós.
##
## Uso: adicione nós [State] como filhos e defina [member initial_state].
## A máquina repassa input, process e physics process só para o estado ativo.
## Ela não conhece nenhum estado concreto, então serve para heróis e inimigos.

## Emitido após cada troca. [param from] é vazio na entrada do estado inicial.
signal state_changed(from: StringName, to: StringName)

## Estado em que a máquina começa.
@export var initial_state: State
## Nó controlado pelos estados. Se vazio, usa o [member Node.owner] da cena.
@export var actor: Node

var current_state: State
var _states: Dictionary = {}  # StringName -> State


func _ready() -> void:
	if actor == null:
		actor = owner
	for child: Node in get_children():
		if child is State:
			var state := child as State
			_states[state.name] = state
			state.actor = actor
			state.transition_requested.connect(transition_to)

	# Espera o ator terminar o _ready para os estados poderem usar seus nós.
	if actor != null and not actor.is_node_ready():
		await actor.ready

	for state: State in _states.values():
		state._setup()

	assert(initial_state != null, "StateMachine '%s' sem initial_state." % get_path())
	current_state = initial_state
	current_state.enter()
	state_changed.emit(&"", current_state.name)


func _unhandled_input(event: InputEvent) -> void:
	if current_state:
		current_state.handle_input(event)


func _process(delta: float) -> void:
	if current_state:
		current_state.update(delta)


func _physics_process(delta: float) -> void:
	if current_state:
		current_state.physics_update(delta)


## Troca para o estado chamado [param target_state]. Reentrar no mesmo estado é
## permitido (sai e entra de novo), o que é útil para combos e stagger.
func transition_to(target_state: StringName, msg: Dictionary = {}) -> void:
	if not _states.has(target_state):
		push_error("StateMachine: estado '%s' não existe em %s." % [target_state, get_path()])
		return
	var previous := current_state
	if previous:
		previous.exit()
	current_state = _states[target_state]
	current_state.enter(msg)
	state_changed.emit(previous.name if previous else &"", current_state.name)


## Nome do estado ativo (útil para debug e HUD).
func get_current_state_name() -> StringName:
	return current_state.name if current_state else &""
