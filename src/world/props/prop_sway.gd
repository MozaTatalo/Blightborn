class_name PropSway
extends RefCounted
## Balanço das peças penduradas do cenário. Cada peça da tabela tem um
## trecho que pende (em px do desenho dela) e o quanto a ponta anda; o
## shader assets/shaders/prop_sway.gdshader mexe só esse trecho.
##
## Peça fora da tabela fica parada. Só enfeite: não muda colisão nem apoio.

const SHADER := preload("res://assets/shaders/prop_sway.gdshader")

## Por peça: trecho que balança (x, y, largura, altura), alcance da ponta
## (px) e ritmo. Pano é mais rápido que corrente; corda longa, mais lenta.
const TABLE: Dictionary[StringName, Dictionary] = {
	&"gibbet": {"rect": Rect2(28, 14, 32, 86), "reach": 2.0, "pace": 1.1},
	&"hanged_man": {"rect": Rect2(0, 0, 40, 238), "reach": 3.0, "pace": 0.7},
	&"gallows_tall": {"rect": Rect2(134, 40, 22, 66), "reach": 2.0, "pace": 1.0},
	&"pennant": {"rect": Rect2(0, 6, 33, 57), "reach": 1.6, "pace": 1.9},
	&"laundry": {"rect": Rect2(16, 12, 54, 40), "reach": 1.6, "pace": 1.8},
	&"hang_roots": {"rect": Rect2(0, 30, 128, 94), "reach": 1.6, "pace": 0.8},
	&"hang_beams": {"rect": Rect2(0, 46, 141, 95), "reach": 1.6, "pace": 0.9},
	&"ivy": {"rect": Rect2(0, 30, 101, 64), "reach": 1.0, "pace": 1.2},
	&"tower_hoarding": {"rect": Rect2(0, 52, 16, 42), "reach": 1.0, "pace": 1.2},
	&"watch_post": {"rect": Rect2(0, 18, 16, 38), "reach": 1.0, "pace": 1.2},
}


## Põe o balanço em [param sprite] se a peça [param prop_name] pende.
static func apply(sprite: Sprite2D, prop_name: StringName) -> void:
	if not TABLE.has(prop_name):
		return
	var data: Dictionary = TABLE[prop_name]
	var rect: Rect2 = data["rect"]
	var region := sprite.region_rect
	var sway := ShaderMaterial.new()
	sway.shader = SHADER
	sway.set_shader_parameter(&"region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
	sway.set_shader_parameter(&"sway_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	sway.set_shader_parameter(&"reach", float(data["reach"]))
	sway.set_shader_parameter(&"pace", float(data["pace"]))
	# Cada peça no seu tempo, pelo lugar onde está.
	sway.set_shader_parameter(&"phase", fposmod(sprite.position.x * 0.37, TAU))
	sprite.material = sway
