class_name LagLink
extends RefCounted
## Fila que segura pacotes por um tempo: é o atraso de rede falso do
## protótipo. Fica só no cliente, nas duas direções, então o servidor não
## sabe de nada e mede o atraso como mediria numa rede de verdade.

## Atraso de ida e volta (ms) e perda (0 a 1) em uso.
var rtt_ms: float = 0.0
var loss: float = 0.0

var _queue: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


## Agenda [param packet]. Devolve [code]false[/code] se o pacote "se perdeu".
func push(packet: PackedByteArray, reliable: bool, extra: int = 0) -> bool:
	if not reliable and loss > 0.0 and _rng.randf() < loss:
		return false
	var delay := rtt_ms * 0.5 * _rng.randf_range(0.9, 1.1)
	_queue.append({"at": Time.get_ticks_msec() + delay, "packet": packet, "reliable": reliable, "extra": extra})
	return true


## Pacotes cuja hora chegou, na ordem em que entraram.
func pop_due() -> Array[Dictionary]:
	var now := Time.get_ticks_msec()
	var due: Array[Dictionary] = []
	while not _queue.is_empty() and float(_queue[0]["at"]) <= now:
		due.append(_queue.pop_front())
	return due
