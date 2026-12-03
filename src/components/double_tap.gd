class_name DoubleTap
extends Node
## Detecta dois toques rápidos na mesma direção.
##
## É o gatilho da corrida e dos golpes direcionais do combo: o segundo
## toque, dentro da janela, emite [signal tapped] com a direção (-1 esquerda,
## +1 direita, ou outro código que o dono escolher para cima e baixo).
##
## Não lê teclado nem relógio: o dono avisa cada toque com [method tap] e
## conta o tempo com [method tick], uma vez por passo de física.

## Dois toques para a mesma direção dentro da janela.
signal tapped(side: int)

## Tempo máximo (s) entre os dois toques.
@export var window: float = 0.28

var _last_side: int = 0
## Passos de física em que o segundo toque ainda vale.
var _ticks_left: int = 0


func tick() -> void:
	if _ticks_left > 0:
		_ticks_left -= 1
		if _ticks_left == 0:
			_last_side = 0


## O direcional foi apertado para [param side] neste passo.
func tap(side: int) -> void:
	if side == _last_side and _ticks_left > 0:
		_last_side = 0  # um terceiro toque começa a contagem de novo
		_ticks_left = 0
		tapped.emit(side)
		return
	_last_side = side
	_ticks_left = roundi(window * Engine.physics_ticks_per_second) + 1


func save_state() -> Dictionary:
	return {"side": _last_side, "ticks": _ticks_left}


func load_state(state: Dictionary) -> void:
	_last_side = state["side"]
	_ticks_left = state["ticks"]
