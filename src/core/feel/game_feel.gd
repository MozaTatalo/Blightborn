extends Node
## Autoload [code]GameFeel[/code]: efeitos globais de impacto.
##
## - [method hitstop]: congela (quase) o tempo por alguns centésimos quando um
##   golpe conecta. É o que faz o golpe "pesar".
## - [method shake]: pede tremor de câmera. A câmera escuta
##   [signal shake_requested]; este nó não conhece a câmera.
##
## Ver docs/04_Sistemas/Game Feel e Impacto.md.

## [param trauma] de 0 a 1. A câmera soma e deixa decair.
signal shake_requested(trauma: float)
## Habilidade grande pede zoom; a câmera escuta.
signal focus_requested(zoom: float, seconds: float)
## Parada da suprema: um tranco de zoom curto e rápido, por cima do zoom da
## habilidade; a câmera escuta.
signal punch_requested(zoom: float, seconds: float)

## Escala do tempo durante o hitstop (0 = pausa total; um pouco acima de zero
## mantém a cena "viva").
const HITSTOP_TIME_SCALE := 0.05
## Grupo dos desenhos que param na pausa só visual.
const FREEZE_GROUP := &"hitstop_visual"
## Teto (s) da pausa só visual: os corpos seguem andando por baixo.
const VISUAL_FREEZE_MAX := 0.14

## Calado (servidor): nada treme nem para.
var muted: bool = false
## Numa sala do servidor o tempo não pode parar (o mundo é de todos): a
## pausa de impacto congela só o desenho dos atores por um instante.
var visual_only: bool = false:
	set(value):
		if value != visual_only:
			reset()
		visual_only = value

var _hitstop_until_msec: int = 0
var _frozen: bool = false
## Quem não congela na parada da suprema (quem está soltando).
var _pause_star: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	# Usa relógio real: o próprio hitstop distorce o delta.
	if _hitstop_until_msec != 0 and Time.get_ticks_msec() >= _hitstop_until_msec:
		reset()


## Congela o jogo por [param duration] segundos reais. Chamadas simultâneas
## não somam: vale a que termina mais tarde.
func hitstop(duration: float) -> void:
	if duration <= 0.0 or muted:
		return
	if visual_only:
		duration = minf(duration, VISUAL_FREEZE_MAX)
	_hitstop_until_msec = maxi(_hitstop_until_msec, Time.get_ticks_msec() + int(duration * 1000.0))
	if visual_only:
		_set_frozen(true)
	else:
		Engine.time_scale = HITSTOP_TIME_SCALE


## Parada da suprema (a "super pause" dos jogos de luta): o desenho de todo
## mundo congela por [param seconds] reais, menos o de [param star] (quem
## solta), que segue fazendo a pose. É SEMPRE só o desenho: o tempo do jogo
## não para (a sala é de todos e o servidor é quem manda), então nada muda
## nas regras; os corpos seguem andando por baixo do desenho parado.
func superpause(seconds: float, star: Node = null) -> void:
	if seconds <= 0.0 or muted:
		return
	_hitstop_until_msec = maxi(_hitstop_until_msec, Time.get_ticks_msec() + int(seconds * 1000.0))
	_pause_star = star
	_set_frozen(true)


## Fecha a câmera em [param zoom] por [param seconds] e volta sozinha.
func focus(zoom: float, seconds: float) -> void:
	if not muted:
		focus_requested.emit(zoom, seconds)


## Tranco de zoom curto (ver [signal punch_requested]).
func punch(zoom: float, seconds: float) -> void:
	if not muted:
		punch_requested.emit(zoom, seconds)


## Pede tremor de câmera. [param trauma]: 0.2 golpe leve, 0.5 golpe pesado,
## 0.8+ catástrofe.
func shake(trauma: float) -> void:
	if trauma > 0.0 and not muted:
		shake_requested.emit(trauma)


## Cancela qualquer hitstop em andamento (ex.: ao recarregar a cena).
func reset() -> void:
	_hitstop_until_msec = 0
	Engine.time_scale = 1.0
	_set_frozen(false)
	_pause_star = null


func _set_frozen(frozen: bool) -> void:
	if frozen == _frozen and not frozen:
		return
	_frozen = frozen
	var star := _pause_star if is_instance_valid(_pause_star) else null
	for node: Node in get_tree().get_nodes_in_group(FREEZE_GROUP):
		var spared := star != null and (node == star or star.is_ancestor_of(node))
		node.process_mode = Node.PROCESS_MODE_DISABLED if frozen and not spared else Node.PROCESS_MODE_INHERIT
