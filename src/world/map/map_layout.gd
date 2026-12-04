class_name MapLayout
extends RefCounted
## Descrição de um mapa, sem nenhum nó: só dados.
##
## O mapa é um palco de plataforma em visão lateral (ver [SideView]): um
## chão reto de [member length] px, com x de 0 até o fim e o piso em y = 0
## (para cima é negativo). Em cima dele:
## - [b]muro do fundo[/b]: uma peça a cada [constant BLOCK] px, só cenário;
## - [b]plataformas[/b]: andaimes onde dá para subir pulando e de onde dá
##   para descer (baixo + pulo);
## - [b]props[/b] e [b]detalhes[/b]: cenário, ninguém esbarra neles.
##
## Quem monta a cena a partir disto é o [ArenaMap]. Para criar um mapa novo,
## escreva outro script em [code]layouts/[/code] que devolva um MapLayout.

## Largura de uma peça de muro (px).
const BLOCK := 32.0
## Espessura da laje do chão por cima de um porão (px).
const SLAB := 24.0
## Quanto uma escada anda para cada px que sobe.
const STAIR_RUN := 1.5

## Comprimento do palco (px).
var length: float = 960.0
## Chão (ver assets/stage/stage.json).
var floor: StringName = &"stone"
## Coluna -> peça do muro do fundo (ver assets/tilesets/props.json).
var walls: Dictionary[int, StringName] = {}
## Plataformas: x da ponta esquerda, altura acima do chão e largura (px).
var platforms: Array[Dictionary] = []
## Props: { "name": StringName, "at": Vector2, "front": bool }. O y é quase
## sempre 0 (no chão); negativo = em cima de alguma coisa. "front" = parede
## de verdade, desenhada na frente dos atores (ex.: a torre do portão).
var props: Array[Dictionary] = []
## Detalhes rasteiros: { "name": StringName, "x": float, "flip": bool }.
var decals: Array[Dictionary] = []
## Escadas em rampa (ver [Stairs]): { "foot": Vector2, "top": Vector2,
## "covered": bool }, com x ao longo do palco e y de tela (para cima é negativo).
var stairs: Array[Dictionary] = []
## Porões: { "x": ponta esquerda, "width": largura, "depth": fundura do piso
## abaixo do chão } (px). O chão por cima vira uma laje de [constant SLAB].
var cellars: Array[Dictionary] = []
## Vãos na laje sobre um porão, cobertos por um alçapão de tábuas por onde
## se anda: { "x": ponta esquerda, "width": largura }.
var hatches: Array[Dictionary] = []
## Pontas sem torre nem barreira: por ali se sai andando para o mundo (quem
## decide o que acontece é a cena, ver [RefugeBorder]).
var open_left: bool = false
var open_right: bool = false
## Onde o herói começa (x).
var hero_start: float = 0.0
## Pontos nomeados do mapa, para a cena achar lugares sem números soltos.
## Ex.: [code]&"mission_board"[/code] no Refúgio.
var markers: Dictionary[StringName, Vector2] = {}


## Quantas peças de muro cabem ao longo do palco.
func block_columns() -> int:
	return ceili(length / BLOCK)


## Põe um pedaço de muro numa coluna. [param piece] sem o número da variação
## (ex.: [code]&"wall_high"[/code]); as peças têm variações 0 a 2.
func add_wall(column: int, piece: StringName, variant: int) -> void:
	walls[column] = StringName("%s_%d" % [piece, variant])


func add_platform(x: float, height: float, width: float) -> void:
	platforms.append({"x": x, "height": height, "width": width})


func add_prop(prop_name: StringName, x: float, lift: float = 0.0, front: bool = false) -> void:
	props.append({"name": prop_name, "at": Vector2(x, -lift), "front": front})


## Escada em rampa do pé ([param foot_x], [param foot_height] acima do chão)
## até [param top_height], subindo para a direita ([param side] = 1) ou para
## a esquerda (-1). Alturas negativas ficam abaixo do chão (porão). Devolve o
## x do topo. [param covered]: o topo fica debaixo de um alçapão.
func add_stairs(foot_x: float, foot_height: float, top_height: float, side: float, covered: bool = false) -> float:
	var top_x := foot_x + side * (top_height - foot_height) * STAIR_RUN
	stairs.append({"foot": Vector2(foot_x, -foot_height), "top": Vector2(top_x, -top_height), "covered": covered})
	return top_x


## Porão de [param width] px a partir de [param x], com o piso [param depth]
## px abaixo do chão.
func add_cellar(x: float, width: float, depth: float) -> void:
	cellars.append({"x": x, "width": width, "depth": depth})


## Vão na laje (sobre um porão), coberto por um alçapão de tábuas.
func add_hatch(x: float, width: float) -> void:
	hatches.append({"x": x, "width": width})


## Fundura do porão debaixo de [param x] (0 = chão firme).
func cellar_depth_at(x: float) -> float:
	for cellar: Dictionary in cellars:
		if x >= float(cellar["x"]) and x <= float(cellar["x"]) + float(cellar["width"]):
			return float(cellar["depth"])
	return 0.0


func add_decal(decal_name: StringName, x: float, flip: bool = false) -> void:
	decals.append({"name": decal_name, "x": x, "flip": flip})


func add_marker(marker: StringName, x: float, lift: float = 0.0) -> void:
	markers[marker] = Vector2(x, -lift)
