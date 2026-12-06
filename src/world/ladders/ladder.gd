class_name Ladder
extends Node2D
## Escada de mão: liga dois andares de uma sala. Não tem colisão: quem sobe
## é levado por ela (ver o estado Climb do herói) e os inimigos não a usam,
## então cada andar continua sendo de quem mora nele.
##
## Regras de uso (ver docs/04_Sistemas/Escada de Mao.md):
## - no pé ou no meio dela, segurar "cima" agarra; no topo, segurar "baixo";
## - "cima" e "baixo" sobem e descem; pulo solta (com "baixo", só larga);
## - pendurado não se bate, não se esquiva e não se usa habilidade;
## - levar um golpe derruba da escada.
##
## O topo fica sempre num andaime (que se atravessa por baixo), nunca numa
## laje maciça: quem monta a sala usa [method RoomLayout.add_ladder].

const GROUP := &"ladders"
## Até que distância (px) para os lados dá para agarrar.
const REACH := 13.0
## Distância entre os montantes e entre os degraus (px).
const WIDTH := 14.0
const RUNG := 8.0
## Quanto os montantes passam do andaime de cima (px).
const HEAD := 10.0

const WOOD_DARK := Color("463324")
const WOOD := Color("5a4430")
const WOOD_LIT := Color("8d7050")
const WOOD_EDGE := Color("16100c")

## O pé (ponto do meio, embaixo), em coordenadas do pai, e a altura (px).
var foot: Vector2
var height: float = 138.0


static func build(foot_at: Vector2, rise: float) -> Ladder:
	var ladder := Ladder.new()
	ladder.foot = foot_at
	ladder.height = rise
	return ladder


func _ready() -> void:
	add_to_group(GROUP)
	queue_redraw()


## A escada que [param body] alcança com os pés em [param at] (global), ou
## [code]null[/code]. [param above] e [param below]: folga (px) além do topo
## e do pé. Só vale escada da mesma sala.
static func near(body: Node2D, at: Vector2, above: float = 2.0, below: float = 2.0) -> Ladder:
	for node: Node in Scope.nodes(body, GROUP):
		var ladder := node as Ladder
		if ladder == null:
			continue
		var offset := at - ladder.foot_global()
		if absf(offset.x) <= REACH and offset.y <= below and offset.y >= -ladder.height - above:
			return ladder
	return null


func foot_global() -> Vector2:
	return to_global(foot)


## Altura (y global) em que se pisa no topo.
func top_y() -> float:
	return foot_global().y - height


func _draw() -> void:
	var left := roundf(foot.x - WIDTH * 0.5)
	var right := left + WIDTH - 3.0
	var top := roundf(foot.y - height - HEAD)
	var length := roundf(height + HEAD)
	# Degraus atrás dos montantes.
	var y := roundf(foot.y) - 5.0
	while y > top + 3.0:
		draw_rect(Rect2(left + 1.0, y, WIDTH - 2.0, 2.0), WOOD)
		draw_rect(Rect2(left + 1.0, y, WIDTH - 2.0, 1.0), WOOD_LIT)
		draw_rect(Rect2(left + 1.0, y + 2.0, WIDTH - 2.0, 1.0), WOOD_EDGE)
		y -= RUNG
	for rail: float in [left, right]:
		draw_rect(Rect2(rail - 1.0, top - 1.0, 5.0, length + 1.0), WOOD_EDGE)
		draw_rect(Rect2(rail, top, 3.0, length), WOOD_DARK)
		draw_rect(Rect2(rail, top, 1.0, length), WOOD)
