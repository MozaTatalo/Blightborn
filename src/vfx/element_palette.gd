class_name ElementPalette
extends RefCounted
## Cores dos elementos e a pintura dos efeitos por elemento.
##
## Um efeito de herói é desenhado uma vez (folha do PixelLab, folha de
## tools/art/gen_fx.py ou desenho por código) e o que vale nele é o BRILHO de
## cada pixel. O jogo pinta esse brilho com a rampa do elemento do herói
## (shader element_ramp.gdshader): o mesmo desenho vira fogo, praga, gelo,
## sangue, sagrado ou sombra, sem gastar geração nova e sem borrar o pixel.
## A mesma passada escurece o fundo embaixo (o efeito lê de dia) e soma luz
## no miolo quente (brilha de noite).
##
## Técnica estudada nos jogos de luta 2D (ver o estudo dos efeitos do Beyond
## JUS); doc: docs/04_Sistemas/Efeitos por Elemento.md.

## Rampas do mais escuro ao mais claro, todas com [constant STEPS] degraus.
## O fogo é a mesma rampa que o tools/art/import_vfx.py prende no PixelLab.
const RAMPS := {
	&"fire": ["3a0804", "8c140a", "c8380e", "ff731a", "ffb347", "ffe073", "fff6d8"],
	&"rot": ["0f1604", "29400a", "4c7012", "7aa01c", "a8cc34", "d4ec6e", "f6fdca"],
	&"frost": ["061430", "0d3062", "1b5ea0", "3c96d6", "76c6f0", "b6e8fb", "f0fcff"],
	&"blood": ["1e0203", "4c0709", "8c1014", "c62026", "ea4a4c", "fa8e86", "ffe2da"],
	&"holy": ["3a2606", "7a540c", "b8880e", "e6b82a", "f8dc5e", "fff09e", "fffce8"],
	&"shadow": ["0e0618", "28103f", "46206c", "6c3c9e", "9668ca", "c6a2ee", "f2e6ff"],
	## Aço: faísca de golpe sem elemento (lâmina batendo). Não é elemento de
	## herói e o teste do Esc não troca.
	&"steel": ["0c0d12", "262a36", "4a5468", "7d8aa0", "b4c0d2", "e2e8f2", "ffffff"],
}
const STEPS := 7
## Família do desenho de origem -> brilhos onde ele troca de degrau. Cada
## tom do desenho cai num degrau só, então nenhum detalhe se perde:
## - [code]pixellab[/code]: folhas do PixelLab VFX, presas na rampa do fogo
##   pelo tools/art/import_vfx.py (7 tons, do 3a0804 ao fff6d8);
## - [code]drawn[/code]: folhas do tools/art/gen_fx.py (6 tons, do 6b1a06 ao
##   fff0a0, mais o 3a0d05 da metade de trás do giro), o fogo da lâmina e os
##   desenhos por código (PyreFx.DEEP/FLAME/CORE).
const CUTS := {
	&"pixellab": [0.15, 0.29, 0.47, 0.66, 0.80, 0.91],
	&"drawn": [0.144, 0.247, 0.378, 0.531, 0.688, 0.844],
}
## Nome de cada elemento na tela (botão de teste do Esc).
const NAMES := {
	&"fire": "Fogo", &"off": "Original (antes)", &"rot": "Praga", &"frost": "Gelo", &"blood": "Sangue",
	&"holy": "Sagrado", &"shadow": "Sombra",
}
## Ordem do botão de teste. [code]off[/code] = desenho original, sem pintura
## (como era antes), para comparar.
const ORDER: Array[StringName] = [&"fire", &"off", &"rot", &"frost", &"blood", &"holy", &"shadow"]

## TESTE: pinta os efeitos de TODO herói com este elemento (vazio = cada um
## com o seu; [code]off[/code] = sem pintura). Só para o Italo comparar no
## .exe (menu do Esc); não vai para a rede nem fica salvo.
static var override: StringName = &""

## EXPERIMENTO (Italo, 2026-12-18): efeitos lisos em alta resolução, como
## os do MUGEN ([code]smooth[/code]), ou os de pixel art de antes
## ([code]pixel[/code]). Troca no menu do Esc (teste).
static var style: StringName = &"smooth"

static var _materials: Dictionary = {}


## Os efeitos do herói estão no estilo liso (experimento)?
static func is_smooth() -> bool:
	# "Original (antes)" mostra o pixel art de antes, sem pintar nada.
	return style == &"smooth" and not is_off()


## O elemento que vale de fato para um efeito do elemento [param element].
static func resolve(element: StringName) -> StringName:
	if element == &"" or element == &"steel":
		return element
	return override if override != &"" else element


## O teste está mostrando o desenho original, sem pintura?
static func is_off() -> bool:
	return override == &"off"


## Material que pinta um efeito do elemento [param element]. [param hot]:
## fogo despertado (tudo sobe dois degraus: branco-dourado). [param source]: família do desenho
## (ver [constant CUTS]). Devolve [code]null[/code] com o teste em
## "Original": quem chama usa o material de antes.
static func material(element: StringName, hot: bool = false, source: StringName = &"drawn") -> ShaderMaterial:
	if is_off():
		return null
	var id := resolve(element)
	if not RAMPS.has(id):
		id = &"fire"
	var key := "%s_%s%s" % [id, source, "_hot" if hot else ""]
	if _materials.has(key):
		return _materials[key]
	var mat := ShaderMaterial.new()
	if source == &"smooth" or source == &"soft":
		# Desenho liso em cinza (tools/art/gen_smooth_fx.py): rampa sem degraus.
		# "soft": folha de pixel art colorida (lâmina acesa) borrada no shader.
		mat.shader = preload("res://src/vfx/element_smooth.gdshader")
		mat.set_shader_parameter(&"ramp", _ramp_texture(id))
		mat.set_shader_parameter(&"steps", STEPS)
		mat.set_shader_parameter(&"lift", 0.42 if hot else 0.0)
		if source == &"soft":
			mat.set_shader_parameter(&"soften", 0.9)
			mat.set_shader_parameter(&"luma", true)
			mat.set_shader_parameter(&"shade", 0.45)
			# A folha da lâmina é clara demais para a rampa lisa: sem isso o
			# rastro desenhado no golpe vira uma barra branca.
			mat.set_shader_parameter(&"lift", -0.18 + (0.25 if hot else 0.0))
			mat.set_shader_parameter(&"gain", 1.0)
		_materials[key] = mat
		return mat
	mat.shader = preload("res://src/vfx/element_ramp.gdshader")
	mat.set_shader_parameter(&"ramp", _ramp_texture(id))
	mat.set_shader_parameter(&"steps", STEPS)
	mat.set_shader_parameter(&"cuts", PackedFloat32Array(CUTS.get(source, CUTS[&"drawn"])))
	mat.set_shader_parameter(&"shade_color", color(id, 0).darkened(0.55))
	mat.set_shader_parameter(&"shift", 2 if hot else 0)
	_materials[key] = mat
	return mat


## Degrau [param step] (0 = mais escuro) da rampa de [param element]
## (já resolvido pelo [member override] do teste).
static func color(element: StringName, step: int) -> Color:
	var id := resolve(element)
	var ramp: Array = RAMPS.get(id, RAMPS[&"fire"])
	return Color.html(ramp[clampi(step, 0, ramp.size() - 1)])


## Cor da luz que o efeito joga na cena. Com o fogo de sempre devolve
## [param fallback] (as luzes do fogo já foram afinadas uma a uma).
static func light(element: StringName, fallback: Color) -> Color:
	var id := resolve(element)
	if id == &"" or id == &"fire" or id == &"off":
		return fallback
	return color(id, 3)


## Cor das fagulhas soltas (brasas) do elemento.
static func spark(element: StringName, fallback: Color) -> Color:
	var id := resolve(element)
	if id == &"" or id == &"fire" or id == &"off":
		return fallback
	return color(id, 4)


## TESTE: troca o estilo dos efeitos (liso ou pixel). Devolve o nome.
static func toggle_style() -> String:
	style = &"pixel" if style == &"smooth" else &"smooth"
	return style_name()


static func style_name() -> String:
	return "Liso (novo)" if style == &"smooth" else "Pixel (antes)"


## TESTE: passa para o próximo elemento (Fogo → Praga → ... → Fogo; para trás
## com [param direction] = -1). Devolve o nome do que ficou valendo.
static func cycle_override(direction: int = 1) -> String:
	var current := override if override != &"" else &"fire"
	var next := ORDER[wrapi(ORDER.find(current) + direction, 0, ORDER.size())]
	override = &"" if next == &"fire" else next
	return NAMES[next]


## Nome do elemento que o teste está forçando (Fogo quando não força nada).
static func override_name() -> String:
	return NAMES[override if override != &"" else &"fire"]


static func _ramp_texture(id: StringName) -> ImageTexture:
	var image := Image.create(STEPS, 1, false, Image.FORMAT_RGBA8)
	for index: int in STEPS:
		image.set_pixel(index, 0, Color.html(RAMPS[id][index]))
	return ImageTexture.create_from_image(image)
