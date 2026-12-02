class_name State
extends Node
## Estado base de uma [StateMachine].
##
## Cada estado é um nó filho da máquina. Estados não trocam de estado sozinhos:
## eles emitem [signal transition_requested] e a máquina decide. Isso mantém
## cada estado isolado e testável.

## Pede à máquina para trocar para [param target_state] (nome do nó do estado).
## [param msg] carrega dados opcionais para o [method enter] do próximo estado.
signal transition_requested(target_state: StringName, msg: Dictionary)

## Nó controlado por esta máquina (ex.: o [Hero]). Atribuído pela [StateMachine].
var actor: Node


## Chamado uma única vez pela máquina, depois que [member actor] foi atribuído.
## Sobrescreva para guardar referências tipadas.
func _setup() -> void:
	pass


## Chamado ao entrar no estado.
func enter(_msg: Dictionary = {}) -> void:
	pass


## Chamado ao sair do estado. Limpe aqui tudo que o estado ligou.
func exit() -> void:
	pass


## Repassado de [method Node._unhandled_input] enquanto o estado está ativo.
func handle_input(_event: InputEvent) -> void:
	pass


## Repassado de [method Node._process] enquanto o estado está ativo.
func update(_delta: float) -> void:
	pass


## Repassado de [method Node._physics_process] enquanto o estado está ativo.
func physics_update(_delta: float) -> void:
	pass


## O que o estado guarda no meio do caminho (tempos, fase), para salvar e
## restaurar um momento do ator. Estado sem memória não precisa sobrescrever.
func save_state() -> Dictionary:
	return {}


func load_state(_state: Dictionary) -> void:
	pass


## Atalho para pedir uma transição.
func transition_to(target_state: StringName, msg: Dictionary = {}) -> void:
	transition_requested.emit(target_state, msg)
