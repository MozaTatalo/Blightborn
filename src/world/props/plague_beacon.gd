class_name PlagueBeacon
extends Brazier
## O farol da praga, no pátio do Refúgio: a chama diz de longe como a
## região está. Quase apagada e cinzenta = praga contida; verde doente =
## disputada; vermelha e alta = tomada. Sem notícia do servidor, é um fogo
## comum.
##
## Cada cor tem a sua folha de chama, pintada com rampa própria (ver
## [code]tools/art/gen_decals.py[/code]): tingir a laranja ficava chapado.
##
## Só mostra: quem decide os números é o servidor (ver [ServerRegion]).

const PLAIN := {
	"flame": preload("res://assets/vfx/flame.png"),
	"tint": Color(1.0, 0.6, 0.3), "size": Vector2(1.0, 1.0),
}
## Por faixa (contida, disputada, tomada): folha, cor da luz e tamanho
## (largura, altura) da chama.
const LOOKS: Array[Dictionary] = [
	{"flame": preload("res://assets/vfx/flame_ash.png"), "tint": Color(0.62, 0.74, 0.92), "size": Vector2(0.75, 0.6)},
	{"flame": preload("res://assets/vfx/flame_sick.png"), "tint": Color(0.62, 0.86, 0.26), "size": Vector2(1.0, 1.0)},
	{"flame": preload("res://assets/vfx/flame_blood.png"), "tint": Color(1.0, 0.24, 0.14), "size": Vector2(1.12, 1.3)},
]

@onready var _fire: PointLight2D = $Fire

var _band: int = -2


func _ready() -> void:
	super()
	_apply()


func _process(delta: float) -> void:
	super(delta)
	_apply()


func _apply() -> void:
	var band := clampi(WorldState.plague_band, 0, 2) if WorldState.plague >= 0 else -1
	if band == _band:
		return
	_band = band
	var look: Dictionary = LOOKS[band] if band >= 0 else PLAIN
	var tint: Color = look["tint"]
	_flame.texture = look["flame"]
	_flame.scale = look["size"]
	_fire.color = tint.lerp(Color.WHITE, 0.15)
	if _glow:
		_glow.modulate = Color(tint.r, tint.g, tint.b, _glow_alpha)
