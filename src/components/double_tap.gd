class_name DoubleTap
extends Node
## Detecta dois toques rápidos na mesma direção (esquerda ou direita).
##
## É o gatilho da corrida: o segundo toque, dentro da janela, emite
## [signal tapped] com o lado (-1 ou +1). Só vê entrada que ninguém
## consumiu, então não dispara com um menu ou diálogo aberto.

## Dois toques para o mesmo lado dentro da janela. [param side]: -1 ou +1.
signal tapped(side: int)

## Tempo máximo (s) entre os dois toques.
@export var window: float = 0.28
@export var left_action: StringName = &"move_left"
@export var right_action: StringName = &"move_right"

var _last_side: int = 0
var _last_msec: int = -100000


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	var side := 0
	if event.is_action_pressed(left_action):
		side = -1
	elif event.is_action_pressed(right_action):
		side = 1
	if side == 0:
		return
	var now := Time.get_ticks_msec()
	if side == _last_side and now - _last_msec <= int(window * 1000.0):
		_last_side = 0  # um terceiro toque começa a contagem de novo
		tapped.emit(side)
		return
	_last_side = side
	_last_msec = now
