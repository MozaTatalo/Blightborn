class_name ManaComponent
extends Node
## Mana: o recurso das habilidades.
##
## Não regenera sozinha. Enche batendo com o combo básico, esquivando no
## tempo certo e (pouco) apanhando: quem quer habilidade tem que se arriscar
## de perto. A barra tem quatro quartos; a habilidade do degrau N gasta N.

signal changed(current: float, maximum: float)
## Tentou gastar sem ter o bastante.
signal denied

@export var max_mana: float = 100.0
## Mana no começo da incursão.
@export var starting_mana: float = 25.0
## Treino (Refúgio): a mana não acaba.
@export var infinite: bool = false

## Modo Deus (teste): a mana não acaba, em qualquer lugar.
var god: bool = false

var current: float


func _ready() -> void:
	current = minf(starting_mana, max_mana)


## A mana não acaba agora (treino ou Modo Deus).
func is_endless() -> bool:
	return infinite or god


func can_afford(cost: float) -> bool:
	return is_endless() or current >= cost


## Gasta [param cost]. Retorna [code]false[/code] (e emite [signal denied])
## se faltar mana: habilidade não sai pela metade.
func try_spend(cost: float) -> bool:
	if not can_afford(cost):
		denied.emit()
		return false
	if not is_endless():
		current -= cost
		changed.emit(current, max_mana)
	return true


func gain(amount: float) -> void:
	if amount <= 0.0 or current >= max_mana:
		return
	current = minf(current + amount, max_mana)
	changed.emit(current, max_mana)


## Tira [param amount] sem pedir (devolução de mana ganha à toa); para em 0.
func drain(amount: float) -> void:
	if amount <= 0.0 or is_endless() or current <= 0.0:
		return
	current = maxf(current - amount, 0.0)
	changed.emit(current, max_mana)


func fill() -> void:
	gain(max_mana)
