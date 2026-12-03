class_name Stairs
extends Node2D
## Uma escada em rampa: quem anda para o pé dela sobe na diagonal, sem pular,
## e quem chega pelo alto desce do mesmo jeito. Serve em qualquer mapa (o
## Refúgio foi o primeiro): basta dizer onde ficam o pé e o topo.
##
## A rampa é uma colisão de mão única numa camada própria
## ([constant SideView.STAIR_LAYER]): pisa-se por cima, passa-se por baixo.
## Quem decide subir ou não é o corpo que anda (ver [method Hero.steer_stairs]):
## - andou para o pé, sobe;
## - segurando "baixo", prefere o caminho de baixo: passa pelo pé sem subir;
## - escada [member covered] (topo debaixo de um alçapão): por cima do
##   alçapão anda-se normalmente, e segurando "baixo" desce-se por ele.

const GROUP := &"stairs"
## Espessura da rampa de colisão (px).
const THICKNESS := 6.0
## Largura de um degrau desenhado (px).
const TREAD := 8.0
## De quantos em quantos px a escada ganha um esteio até o chão de baixo.
const POST_SPACING := 48.0
## Quanto do alto da escada vale como "em cima do alçapão" (px ao longo do x).
const TOP_ZONE := 44.0

const WOOD_DARK := Color("463324")
const WOOD := Color("5a4430")
const WOOD_LIT := Color("8d7050")
const WOOD_EDGE := Color("16100c")

## O pé (ponta de baixo) e o topo (ponta de cima), em coordenadas do pai.
var foot: Vector2
var top: Vector2
## Topo coberto por um alçapão: só se desce segurando "baixo".
var covered: bool = false


## Monta a escada entre [param foot_at] e [param top_at] (locais ao pai).
static func build(foot_at: Vector2, top_at: Vector2, is_covered: bool = false) -> Stairs:
	var stairs := Stairs.new()
	stairs.foot = foot_at
	stairs.top = top_at
	stairs.covered = is_covered
	return stairs


func _ready() -> void:
	add_to_group(GROUP)
	var body := StaticBody2D.new()
	body.name = "Ramp"
	body.collision_layer = SideView.STAIR_LAYER
	body.collision_mask = 0
	add_child(body)
	var along := top - foot
	var box := RectangleShape2D.new()
	box.size = Vector2(along.length(), THICKNESS)
	var shape := CollisionShape2D.new()
	shape.shape = box
	shape.one_way_collision = true
	# A face de cima da caixa passa pelo pé e pelo topo; ela aponta para cima.
	var angle := along.angle() if along.x > 0.0 else (-along).angle()
	shape.rotation = angle
	shape.position = (foot + top) * 0.5 + Vector2(0.0, THICKNESS * 0.5).rotated(angle)
	body.add_child(shape)
	queue_redraw()


## A escada coberta cujo alçapão está sob [param at] (global), ou null.
## [param world] separa as salas do servidor, que dividem a mesma árvore.
static func covered_under(tree: SceneTree, world: World2D, at: Vector2) -> Stairs:
	for node: Node in tree.get_nodes_in_group(GROUP):
		var stairs := node as Stairs
		if stairs == null or not stairs.covered or stairs.get_world_2d() != world:
			continue
		var local := stairs.to_local(at) - stairs.top
		var toward_foot := signf(stairs.foot.x - stairs.top.x)
		if absf(local.y) < 10.0 and local.x * toward_foot > -4.0 and local.x * toward_foot < TOP_ZONE:
			return stairs
	return null


func _draw() -> void:
	var along := top - foot
	var run := absf(along.x)
	if run < 1.0:
		return
	var side := signf(along.x)
	var slope := along.y / run  # negativo: sobe
	# Esteios até o chão do pé, atrás da viga.
	var posts := maxi(int(run / POST_SPACING), 1)
	for index: int in range(1, posts + 1):
		var dx := run * index / posts - 3.0
		var at := foot + Vector2(side * dx, slope * dx)
		draw_rect(Rect2(roundf(at.x) - 2.0, roundf(at.y), 4.0, roundf(foot.y - at.y)), WOOD_DARK)
		draw_rect(Rect2(roundf(at.x) - 2.0, roundf(at.y), 1.0, roundf(foot.y - at.y)), WOOD)
	# Viga em diagonal e os degraus por cima dela.
	var steps := int(run / TREAD)
	for index: int in steps:
		var dx := index * TREAD
		var a := foot + Vector2(side * dx, slope * dx)
		var b := foot + Vector2(side * (dx + TREAD), slope * (dx + TREAD))
		var left := roundf(minf(a.x, b.x))
		var tread_y := roundf(b.y)
		var rise := maxf(roundf(a.y) - tread_y, 1.0)
		draw_rect(Rect2(left, tread_y + 2.0, TREAD, rise + 5.0), WOOD_DARK)
		draw_rect(Rect2(left, tread_y + rise + 6.0, TREAD, 1.0), WOOD_EDGE)
		# O espelho do degrau (sombra) e a tábua de pisar (clara).
		draw_rect(Rect2(left, tread_y + 2.0, TREAD, rise), WOOD)
		draw_rect(Rect2(left - 1.0, tread_y, TREAD + 2.0, 2.0), WOOD_LIT)
		draw_rect(Rect2(left - 1.0, tread_y + 2.0, TREAD + 2.0, 1.0), WOOD_EDGE)
