class_name InputBuffer
extends Node
## Guarda por alguns instantes as ações apertadas pelo jogador.
##
## Combate técnico depende disso: apertar "atacar" um pouco antes do fim do
## golpe atual encadeia o combo, em vez de o input se perder.
##
## Não lê teclado nem relógio: o dono avisa os apertos com [method press] e
## conta o tempo com [method tick], uma vez por passo de física. Assim o
## mesmo buffer funciona com entrada local ou vinda da rede, e pode ser
## salvo e restaurado ([method save_state]).

## Por quanto tempo (s) um aperto continua válido.
@export var buffer_window: float = 0.2

## ação -> passos de física que o aperto ainda vale.
var _ticks_left: Dictionary[StringName, int] = {}


## Um passo de física passou.
func tick() -> void:
	for action: StringName in _ticks_left.keys():
		_ticks_left[action] -= 1
		if _ticks_left[action] <= 0:
			_ticks_left.erase(action)


## [param action] foi apertada neste passo.
func press(action: StringName) -> void:
	_ticks_left[action] = roundi(buffer_window * Engine.physics_ticks_per_second) + 1


## [code]true[/code] se [param action] foi apertada dentro da janela.
func is_buffered(action: StringName) -> bool:
	return _ticks_left.has(action)


## Passos de física desde o aperto de [param action] (0 no próprio passo);
## -1 se não está no buffer.
func age(action: StringName) -> int:
	if not _ticks_left.has(action):
		return -1
	return roundi(buffer_window * Engine.physics_ticks_per_second) + 1 - _ticks_left[action]


## Consome a ação: retorna [code]true[/code] uma única vez por aperto.
func consume(action: StringName) -> bool:
	if is_buffered(action):
		_ticks_left.erase(action)
		return true
	return false


func clear() -> void:
	_ticks_left.clear()


func save_state() -> Dictionary:
	return _ticks_left.duplicate()


func load_state(state: Dictionary) -> void:
	_ticks_left.assign(state)
