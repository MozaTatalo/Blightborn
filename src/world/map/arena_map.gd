class_name ArenaMap
extends Node2D
## Monta o mapa na cena a partir de um [MapLayout]: fundo em parallax, chão,
## muro do fundo, props, plataformas e a colisão (chão, pontas do palco e
## plataformas atravessáveis por baixo).
##
## Nada aqui conhece um mapa específico: troque o layout e o resto se adapta.

## Espessura (px) do chão e das barreiras das pontas.
const BORDER := 96.0
## Altura (px) das barreiras das pontas: ninguém pula por cima.
const END_HEIGHT := 600.0
const PLATFORM_THICKNESS := 6.0
## Quantos andares de torre fecham cada ponta do palco.
const TOWER_STOREYS := 3
## Quanto a barreira da ponta avança sobre o palco (px): o corpo do herói é
## mais largo que a caixa dele, e sem isto o peito entraria na torre.
const END_INSET := 4.0
## As torres das pontas são paredes de verdade: ficam na frente dos atores,
## para a espada ou a capa de quem encosta sumir atrás delas em vez de
## aparecer por cima (acima do cuspe, abaixo dos efeitos).
const FRONT_Z := 10

## Qual mapa montar (ver [MapLayouts]).
@export var layout_id: StringName = &"ruined_courtyard"
@export var layout_seed: int = 1347
## Quem começa no ponto de partida do mapa (o herói). Opcional.
@export var start_actor: Node2D
## Cenas usadas no lugar do sprite simples, por nome de peça (ex.: braseiro,
## que tem chama animada e solta brasas).
@export var prop_scenes: Dictionary[StringName, PackedScene] = {}

var layout: MapLayout

var _catalog: PropCatalog
var _scenery: Node2D
var _front: Node2D
var _standing: Node2D
## Peças já montadas: { "name": StringName, "node": Node2D }.
var _placed: Array[Dictionary] = []


func _ready() -> void:
	add_to_group(&"arena_map")
	_catalog = PropCatalog.shared()
	layout = MapLayouts.build(layout_id, layout_seed)

	var backdrop := StageBackdrop.new()
	backdrop.name = "Backdrop"
	add_child(backdrop)
	_scenery = Node2D.new()
	_scenery.name = "Scenery"
	_scenery.z_index = -12  # atrás do chão e dos atores
	add_child(_scenery)
	_front = Node2D.new()
	_front.name = "Front"
	_front.z_index = FRONT_Z
	add_child(_front)
	if not layout.cellars.is_empty():
		var cellar := MapCellar.new()
		cellar.name = "Cellar"
		cellar.z_index = -13  # atrás do cenário: é a parede do fundo do porão
		add_child(cellar)
		cellar.setup(layout, _catalog)
	var ground := MapGround.new()
	ground.name = "Ground"
	ground.z_index = -10
	add_child(ground)
	ground.setup(layout, _catalog)
	# Peças que pisam no chão (barracas, bancas...): na frente do piso, para
	# a base ficar na mesma faixa em que os atores andam, e não solta atrás.
	_standing = Node2D.new()
	_standing.name = "Standing"
	_standing.z_index = -9
	add_child(_standing)
	var foreground := StageForeground.new()
	foreground.name = "Foreground"
	add_child(foreground)

	_build_collision()
	_build_walls()
	_build_props()
	if start_actor:
		start_actor.global_position = to_global(Vector2(layout.hero_start, 0.0))


## Posição (global) de um ponto nomeado do layout (ver [member MapLayout.markers]).
## Devolve o início do herói se o nome não existir.
func marker_position(marker: StringName) -> Vector2:
	return to_global(layout.markers.get(marker, Vector2(layout.hero_start, 0.0)))


## Sprite da peça [param prop_name] mais perto de [param near] (global), ou
## [code]null[/code]. Peça que é cena (braseiro, fogueira) devolve a base dela.
## Serve para marcar com contorno o que é interativo (ver [method Interactable.mark]).
func prop_sprite(prop_name: StringName, near: Vector2) -> Sprite2D:
	var best: Node2D = null
	for entry: Dictionary in _placed:
		var node: Node2D = entry["node"]
		if entry["name"] == prop_name and (best == null
				or absf(node.global_position.x - near.x) < absf(best.global_position.x - near.x)):
			best = node
	if best == null or best is Sprite2D:
		return best as Sprite2D
	for child: Node in best.get_children():
		var sprite := child as Sprite2D
		if sprite != null and sprite.region_enabled:
			return sprite
	return null


## Altura (global) da linha de chão que a câmera deve seguir para quem está
## em [param at]: o chão do palco, ou o piso do porão para quem desceu.
func camera_floor(at: Vector2) -> float:
	var local := to_local(at)
	var depth := layout.cellar_depth_at(local.x)
	if depth > 0.0 and local.y > MapLayout.SLAB + 4.0:
		return global_position.y + depth
	return global_position.y


## Trecho do mundo que a câmera pode mostrar: o palco e os muros das pontas.
func camera_span() -> Vector2:
	return Vector2(global_position.x - MapLayout.BLOCK * 1.5, global_position.x + layout.length + MapLayout.BLOCK * 1.5)


## Sorteia um ponto do chão entre [param min_distance] e [param max_distance]
## px de [param avoid], de um lado ou do outro. O palco é comprido: sem o
## máximo, o inimigo surgiria a telas de distância.
func random_spawn_point(avoid: Vector2, min_distance: float, max_distance: float = INF) -> Vector2:
	var local_x := to_local(avoid).x
	var margin := 28.0
	var far := minf(max_distance, layout.length)
	var best := local_x
	for attempt: int in 8:
		var side := 1.0 if randf() < 0.5 else -1.0
		var x := clampf(local_x + side * randf_range(min_distance, far), margin, layout.length - margin)
		if absf(x - local_x) > absf(best - local_x):
			best = x
		if absf(x - local_x) >= min_distance:
			break
	return to_global(Vector2(best, 0.0))


# --- Montagem ------------------------------------------------------------------

## Chão, as duas pontas e as plataformas (camada própria, de mão única).
func _build_collision() -> void:
	var solid := StaticBody2D.new()
	solid.name = "Solid"
	add_child(solid)
	var length := layout.length
	_build_ground(solid)
	if not layout.open_left:
		_add_box(solid, Rect2(-BORDER, -END_HEIGHT, BORDER + END_INSET, END_HEIGHT))
	if not layout.open_right:
		_add_box(solid, Rect2(length - END_INSET, -END_HEIGHT, BORDER + END_INSET, END_HEIGHT))

	var ledges := StaticBody2D.new()
	ledges.name = "Platforms"
	ledges.collision_layer = SideView.PLATFORM_LAYER
	ledges.collision_mask = 0
	add_child(ledges)
	for platform: Dictionary in layout.platforms:
		var box := _add_box(ledges, Rect2(float(platform["x"]), -float(platform["height"]), float(platform["width"]), PLATFORM_THICKNESS))
		box.one_way_collision = true
	# Alçapões: tábuas de mão única por cima dos vãos da laje.
	for hatch: Dictionary in layout.hatches:
		var cover := _add_box(ledges, Rect2(float(hatch["x"]), 0.0, float(hatch["width"]), PLATFORM_THICKNESS))
		cover.one_way_collision = true
	for stair: Dictionary in layout.stairs:
		var stairs := Stairs.build(stair["foot"], stair["top"], stair.get("covered", false))
		stairs.name = "Stairs"
		stairs.z_index = -9  # na frente do chão e do cenário, atrás dos atores
		add_child(stairs, true)


## O chão. Onde há porão, ele vira uma laje fina (com os vãos dos alçapões)
## e o piso firme desce para o fundo do porão.
func _build_ground(solid: StaticBody2D) -> void:
	var cursor := -BORDER
	var cellars := layout.cellars.duplicate()
	cellars.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["x"]) < float(b["x"]))
	for cellar: Dictionary in cellars:
		var from := float(cellar["x"])
		var to := from + float(cellar["width"])
		var depth := float(cellar["depth"])
		_add_box(solid, Rect2(cursor, 0.0, from - cursor, depth + BORDER))
		_add_box(solid, Rect2(from, depth, to - from, BORDER))
		# A laje, cortada nos vãos.
		var hatches := layout.hatches.filter(func(hatch: Dictionary) -> bool:
			return float(hatch["x"]) >= from and float(hatch["x"]) < to)
		hatches.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["x"]) < float(b["x"]))
		var slab_from := from
		for hatch: Dictionary in hatches:
			_add_box(solid, Rect2(slab_from, 0.0, float(hatch["x"]) - slab_from, MapLayout.SLAB))
			slab_from = float(hatch["x"]) + float(hatch["width"])
		_add_box(solid, Rect2(slab_from, 0.0, to - slab_from, MapLayout.SLAB))
		cursor = to
	_add_box(solid, Rect2(cursor, 0.0, layout.length + BORDER - cursor, BORDER))

func _add_box(body: StaticBody2D, rect: Rect2) -> CollisionShape2D:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	body.add_child(shape)
	return shape


## Muro do fundo, mais as pontas: uma torre empilhada de cada lado fechado.
func _build_walls() -> void:
	for column: int in layout.walls:
		_place(layout.walls[column], Vector2((column + 0.5) * MapLayout.BLOCK, 0.0))
	var storey := _catalog.prop_height(&"tower_0")
	var half := _catalog.prop_region(&"tower_0").size.x * 0.5
	for level: int in TOWER_STOREYS:
		if not layout.open_left:
			_place(&"tower_%d" % (level % 2), Vector2(-half, -storey * level), _front)
		if not layout.open_right:
			_place(&"tower_%d" % ((level + 1) % 2), Vector2(layout.length + half, -storey * level), _front)


func _build_props() -> void:
	for prop: Dictionary in layout.props:
		var prop_name: StringName = prop["name"]
		var at: Vector2 = prop["at"]
		if prop_scenes.has(prop_name):
			var node := prop_scenes[prop_name].instantiate() as Node2D
			node.position = at
			_scenery.add_child(node)
			_placed.append({"name": prop_name, "node": node})
			continue
		var parent := _scenery
		if prop.get("front", false):
			parent = _front
		elif _catalog.prop_standing(prop_name):
			parent = _standing
		var sprite := _place(prop_name, at, parent)
		_placed.append({"name": prop_name, "node": sprite})
		var light := _catalog.prop_light(prop_name)
		if not light.is_empty():
			sprite.add_child(_make_light(light))


func _place(prop_name: StringName, at: Vector2, parent: Node2D = _scenery) -> Sprite2D:
	var sprite := _catalog.make_sprite(prop_name)
	sprite.position = at.round()
	parent.add_child(sprite)
	return sprite


func _make_light(data: Dictionary) -> FlickerLight:
	var light := FlickerLight.new()
	var color: Array = data.get("color", [1.0, 1.0, 1.0])
	light.color = Color(float(color[0]), float(color[1]), float(color[2]))
	light.energy = float(data.get("energy", 1.0))
	light.radius = float(data.get("radius", 60.0))
	light.flicker = 0.12
	light.position = Vector2(0.0, -float(data.get("height", 0.0)))
	return light
