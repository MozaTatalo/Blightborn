class_name ArenaMap
extends Node2D
## Monta o mapa na cena a partir de um [MapLayout]: chão, paredes e props
## (dentro do nó com Y-sort dos atores), colisão e grade de navegação.
##
## Nada aqui conhece um mapa específico: troque o layout e o resto se adapta.

## Nó com Y-sort onde entram paredes e props (o mesmo dos atores).
@export var entities: Node2D
## Qual mapa montar (ver [MapLayouts]).
@export var layout_id: StringName = &"ruined_courtyard"
@export var layout_seed: int = 1347
## Cenas usadas no lugar do sprite simples, por nome de peça (ex.: braseiro,
## que tem chama animada e solta brasas).
@export var prop_scenes: Dictionary[StringName, PackedScene] = {}

var layout: MapLayout
var nav: NavGrid

var _catalog: PropCatalog
var _body: StaticBody2D
var _fader: OcclusionFader
var _spawn_cells: Array[Vector2i] = []


func _ready() -> void:
	add_to_group(&"arena_map")
	_catalog = PropCatalog.shared()
	layout = MapLayouts.build(layout_id, layout_seed)

	var ground := MapGround.new()
	ground.name = "Ground"
	ground.z_index = -10
	add_child(ground)
	ground.setup(layout, _catalog)

	_body = StaticBody2D.new()
	_body.name = "Collision"
	add_child(_body)
	_fader = OcclusionFader.new()
	_fader.name = "OcclusionFader"
	add_child(_fader)

	nav = NavGrid.new()
	nav.setup(layout.play_cells)
	_build_blocks()
	_build_props()
	_spawn_cells = nav.reachable_cells(layout.hero_start)


## Direção (em tela) para ir de um ponto a outro desviando das paredes.
func steer(from_screen: Vector2, to_screen: Vector2) -> Vector2:
	var ground_dir := nav.steer(IsoMath.iso_to_cart(to_local(from_screen)), IsoMath.iso_to_cart(to_local(to_screen)))
	return IsoMath.cart_to_iso(ground_dir).normalized()


## Posição em tela de um ponto do chão do mapa.
func ground_to_global(cart: Vector2) -> Vector2:
	return to_global(IsoMath.cart_to_iso(cart))


## Posição em tela de um ponto nomeado do layout (ver [member MapLayout.markers]).
## Devolve o início do herói se o nome não existir.
func marker_position(marker: StringName) -> Vector2:
	return ground_to_global(layout.markers.get(marker, layout.hero_start))


## Sorteia um ponto livre (em tela), alcançável a pé, a pelo menos
## [param min_distance] px de [param avoid].
func random_spawn_point(avoid: Vector2, min_distance: float) -> Vector2:
	var best := to_global(IsoMath.cart_to_iso(layout.hero_start))
	if _spawn_cells.is_empty():
		return best
	for attempt: int in 16:
		var cell: Vector2i = _spawn_cells.pick_random()
		best = to_global(IsoMath.cart_to_iso(MapLayout.cell_center(cell)))
		if best.distance_to(avoid) >= min_distance:
			break
	return best


# --- Montagem ------------------------------------------------------------------

func _build_blocks() -> void:
	for cell: Vector2i in layout.blocks:
		var sprite := _catalog.make_sprite(layout.blocks[cell])
		sprite.position = IsoMath.cart_to_iso(MapLayout.cell_center(cell))
		entities.add_child(sprite)
		_fader.track(sprite)
		nav.block_cell(cell)
	for rect: Rect2i in _merge_cells(layout.blocks.keys()):
		var center := (Vector2(rect.position) + Vector2(rect.size) * 0.5) * MapLayout.CELL
		_add_collision(PropCatalog.rect_polygon(center, Vector2(rect.size) * MapLayout.CELL))


func _build_props() -> void:
	for prop: Dictionary in layout.props:
		var prop_name: StringName = prop["name"]
		var at: Vector2 = prop["at"]
		var kind := _catalog.prop_kind(prop_name)
		if kind == &"flat":
			continue  # desenhado pelo MapGround
		var screen := IsoMath.cart_to_iso(at).round()
		var footprint := _catalog.prop_footprint(prop_name)
		if not footprint.is_zero_approx():
			nav.block_rect(at, footprint)
		if prop_scenes.has(prop_name):
			var node := prop_scenes[prop_name].instantiate() as Node2D
			node.position = screen
			entities.add_child(node)
			continue
		var sprite := _catalog.make_sprite(prop_name)
		sprite.position = screen
		entities.add_child(sprite)
		_fader.track(sprite, 34.0)
		if not footprint.is_zero_approx():
			_add_collision(PropCatalog.rect_polygon(at, footprint))
		var light := _catalog.prop_light(prop_name)
		if not light.is_empty():
			sprite.add_child(_make_light(light))


func _add_collision(polygon: PackedVector2Array) -> void:
	var shape := CollisionPolygon2D.new()
	shape.polygon = polygon
	_body.add_child(shape)


func _make_light(data: Dictionary) -> FlickerLight:
	var light := FlickerLight.new()
	var color: Array = data.get("color", [1.0, 1.0, 1.0])
	light.color = Color(float(color[0]), float(color[1]), float(color[2]))
	light.energy = float(data.get("energy", 1.0))
	light.radius = float(data.get("radius", 60.0))
	light.flicker = 0.12
	light.position = Vector2(0.0, -float(data.get("height", 0.0)))
	return light


## Junta células vizinhas em retângulos (fileiras) para a colisão não ter
## emendas onde o herói possa enroscar.
static func _merge_cells(cells: Array) -> Array[Rect2i]:
	var pending: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in cells:
		pending[cell] = true
	var rects: Array[Rect2i] = []
	# Primeiro fileiras ao longo de x com 2+ células; depois o resto ao longo de y.
	for axis: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
		var sorted: Array = pending.keys()
		sorted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return (a.y < b.y or (a.y == b.y and a.x < b.x)) if axis.x == 1 else (a.x < b.x or (a.x == b.x and a.y < b.y)))
		for cell: Vector2i in sorted:
			if not pending.has(cell) or pending.has(cell - axis):
				continue
			var length := 1
			while pending.has(cell + axis * length):
				length += 1
			if axis.x == 1 and length < 2:
				continue
			for i: int in length:
				pending.erase(cell + axis * i)
			rects.append(Rect2i(cell, Vector2i.ONE + axis * (length - 1)))
	return rects
