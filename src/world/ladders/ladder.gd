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

const TEXTURE := preload("res://assets/stage/ladder.png")
const GROUP := &"ladders"
## Até que distância (px) para os lados dá para agarrar.
const REACH := 13.0

## Quanto os montantes passam do andaime de cima (px).
const HEAD := 10.0


## O pé (ponto do meio, embaixo), em coordenadas do pai, e a altura (px).
var foot: Vector2
var height: float = 138.0


static func build(foot_at: Vector2, rise: float) -> Ladder:
	var ladder := Ladder.new()
	ladder.foot = foot_at
	ladder.height = rise
	return ladder


func _ready() -> void:
	Scope.join(self, GROUP)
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
	# Peça do PixelLab com degraus a cada 24 px (o primeiro na linha HEAD),
	# repetida de cima para baixo: sempre há degrau na altura do andar, onde a
	# mão apoia ao chegar no topo, e o espaçamento é igual até o pé.
	var size := Vector2(TEXTURE.get_size())
	var left := roundf(foot.x - size.x * 0.5)
	var top := roundf(foot.y - height - HEAD)
	var remaining := roundf(height + HEAD)
	while remaining > 0.0:
		var piece := minf(remaining, size.y)
		draw_texture_rect_region(TEXTURE, Rect2(left, top, size.x, piece),
			Rect2(0.0, 0.0, size.x, piece))
		top += piece
		remaining -= piece
