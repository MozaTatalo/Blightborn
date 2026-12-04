class_name PlagueBeacon
extends Brazier
## O farol da praga, no pátio do Refúgio: a chama diz de longe como a
## região está. Quase apagada = praga contida; verde doente = disputada;
## vermelha e alta = tomada. Sem notícia do servidor, é um fogo comum.
##
## Só mostra: quem decide os números é o servidor (ver [ServerRegion]).

const ASH := Color(0.72, 0.78, 0.88)
const SICK := Color(0.62, 0.86, 0.26)
const BLOOD := Color(0.95, 0.16, 0.10)
## Por faixa (contida, disputada, tomada): cor e tamanho (largura, altura) da chama.
const LOOKS: Array[Dictionary] = [
	{"tint": ASH, "size": Vector2(0.85, 0.65)},
	{"tint": SICK, "size": Vector2(1.1, 1.05)},
	{"tint": BLOOD, "size": Vector2(1.3, 1.5)},
]

@onready var _fire: PointLight2D = $Fire

var _material: ShaderMaterial
var _band: int = -2


func _ready() -> void:
	super()
	_material = _flame.material as ShaderMaterial
	_apply()


func _process(delta: float) -> void:
	super(delta)
	_apply()


func _apply() -> void:
	var band := clampi(WorldState.plague_band, 0, 2) if WorldState.plague >= 0 else -1
	if band == _band:
		return
	_band = band
	var tint := Color(1.0, 0.6, 0.3)
	var flame_size := Vector2(1.15, 1.15)
	if band >= 0:
		tint = LOOKS[band]["tint"]
		flame_size = LOOKS[band]["size"]
	_material.set_shader_parameter(&"tint", tint)
	_material.set_shader_parameter(&"amount", 1.0 if band >= 0 else 0.0)
	_flame.scale = flame_size
	_fire.color = tint.lerp(Color.WHITE, 0.15)
