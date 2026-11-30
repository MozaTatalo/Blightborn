class_name StaminaComponent
extends Node
## Fôlego: recurso gasto para atacar e esquivar.
##
## Regra: dá para agir com qualquer fôlego acima de zero (o gasto trava em 0),
## mas zerar custa caro: a regeneração demora mais para voltar. Isso pune
## quem aperta botão sem pensar, sem travar a ação no meio de um aperto.

signal changed(current: float, maximum: float)
## Tentou gastar sem ter fôlego.
signal denied

@export var max_stamina: float = 100.0
@export var regen_per_second: float = 34.0
## Espera (s) depois de gastar, antes de voltar a regenerar.
@export var regen_delay: float = 0.7
## Espera (s) quando o fôlego chega a zero.
@export var exhausted_delay: float = 1.4

var current: float
var _regen_wait: float = 0.0


func _ready() -> void:
	current = max_stamina


func _physics_process(delta: float) -> void:
	if _regen_wait > 0.0:
		_regen_wait -= delta
		return
	if current < max_stamina:
		current = minf(current + regen_per_second * delta, max_stamina)
		changed.emit(current, max_stamina)


func has_any() -> bool:
	return current > 0.0


## Gasta [param cost]. Retorna [code]false[/code] (e emite [signal denied]) se
## o fôlego está zerado.
func try_spend(cost: float) -> bool:
	if current <= 0.0:
		denied.emit()
		return false
	current = maxf(current - cost, 0.0)
	_regen_wait = exhausted_delay if current <= 0.0 else regen_delay
	changed.emit(current, max_stamina)
	return true


func restore(amount: float) -> void:
	current = minf(current + amount, max_stamina)
	changed.emit(current, max_stamina)
