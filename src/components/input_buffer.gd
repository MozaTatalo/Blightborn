class_name InputBuffer
extends Node
## Guarda por alguns instantes as ações apertadas pelo jogador.
##
## Combate técnico depende disso: apertar "atacar" um pouco antes do fim do
## golpe atual encadeia o combo, em vez de o input se perder.

## Por quanto tempo (s) um aperto continua válido.
@export var buffer_window: float = 0.2
## Ações acompanhadas.
@export var tracked_actions: Array[StringName] = [&"attack", &"dodge", &"jump", &"skill_1", &"skill_2", &"skill_3", &"skill_4"]

var _pressed_at_msec: Dictionary = {}  # StringName -> int
var _last_press_from_mouse: Dictionary = {}  # StringName -> bool


func _unhandled_input(event: InputEvent) -> void:
	for action: StringName in tracked_actions:
		if event.is_action_pressed(action):
			_pressed_at_msec[action] = Time.get_ticks_msec()
			_last_press_from_mouse[action] = event is InputEventMouseButton


## [code]true[/code] se [param action] foi apertada dentro da janela.
func is_buffered(action: StringName) -> bool:
	if not _pressed_at_msec.has(action):
		return false
	return Time.get_ticks_msec() - int(_pressed_at_msec[action]) <= int(buffer_window * 1000.0)


## [code]true[/code] se o último aperto de [param action] veio do mouse.
## Continua valendo depois de [method consume] (serve para decidir a mira).
func was_last_press_from_mouse(action: StringName) -> bool:
	return bool(_last_press_from_mouse.get(action, false))


## Consome a ação: retorna [code]true[/code] uma única vez por aperto.
func consume(action: StringName) -> bool:
	if is_buffered(action):
		_pressed_at_msec.erase(action)
		return true
	return false


func clear() -> void:
	_pressed_at_msec.clear()
