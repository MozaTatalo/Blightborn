class_name DayTint
extends Node
## Pinta a cena com a hora do mundo ([DayCycle]): muda aos poucos o tom da
## sala (dourado à tarde, azul à noite) e o céu do fundo.
##
## Entra só no mundo aberto (Refúgio, pátio de treino e salas do mundo). As
## missões fechadas não o recebem e ficam com a cor em que foram pintadas.

## A escuridão da cena; a cor que ela tem ao entrar é a cor "de dia claro".
var darkness: CanvasModulate
## O fundo em parallax, que ganha o céu da hora.
var backdrop: StageBackdrop

var _base: Color = Color.WHITE


## Liga o ciclo a uma cena já montada. [param map] é o mapa dela (de onde
## sai o fundo); chamar depois de a cor da escuridão estar definida.
static func attach(scene: Node, darkness_node: CanvasModulate, map: Node) -> DayTint:
	var tint := DayTint.new()
	tint.name = "DayTint"
	tint.darkness = darkness_node
	tint.backdrop = map.get_node_or_null(^"Backdrop") as StageBackdrop if map else null
	scene.add_child(tint)
	return tint


func _ready() -> void:
	if darkness:
		_base = darkness.color
	_apply()


func _process(_delta: float) -> void:
	_apply()


func _apply() -> void:
	var hour := DayCycle.hour()
	var look := DayCycle.look(hour)
	if darkness:
		var tint: Color = look["tint"]
		darkness.color = Color(_base.r * tint.r, _base.g * tint.g, _base.b * tint.b, 1.0)
	if backdrop:
		backdrop.sky_top = look["top"]
		backdrop.sky_low = look["low"]
		backdrop.sky_cover = look["sky"]
		backdrop.orbs_hour = hour
		backdrop.plague_band = WorldState.plague_band
