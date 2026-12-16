class_name RoomExit
extends RefCounted
## Uma passagem na borda de uma sala: por onde se sai dela e por onde se
## chega nela. Só dados.
##
## A passagem ocupa um trecho da borda: nas laterais, uma faixa de altura
## (do piso da porta até o lintel); em cima e embaixo, uma faixa de x (o vão
## no teto ou o poço no chão). Ela aponta para uma passagem de outra sala
## ([member to_room] / [member to_exit]); quem atravessa aparece no
## [member arrive] da passagem de destino.

enum Edge { LEFT, RIGHT, TOP, BOTTOM }

var id: StringName
var edge: Edge
## Começo e fim do vão ao longo da borda. Laterais: altura acima do chão da
## sala (px, para cima é positivo). Em cima/embaixo: x (px).
var from: float
var to: float
var to_room: StringName
var to_exit: StringName
## Onde aparece quem chega por aqui (coordenadas da sala; y negativo = acima do chão).
var arrive: Vector2
## Lado para onde quem chega fica virado (+1 direita, -1 esquerda).
var arrive_facing: float = 1.0
## Nome do lugar do outro lado, para a placa da passagem.
var label: String = ""
## Chave que abre esta passagem ([WorldKeys]); vazia = sempre aberta.
var requires: StringName = &""
## Atalho entre trechos longe um do outro (o poço das Casas do Reino que dá
## nos Túneis): a carta do mundo não usa esta passagem para pôr as salas no
## lugar, só a desenha.
var shortcut: bool = false


func is_side() -> bool:
	return edge == Edge.LEFT or edge == Edge.RIGHT
