class_name RoomMap
extends Node2D
## Monta uma sala na cena a partir de um [RoomLayout]: fundo, parede do
## fundo, cenário, terreno, colisão e as setas das passagens.
##
## É o par do [ArenaMap] para salas com altura. Nada aqui conhece uma sala
## específica: a sala montada é a que o [code]WorldState[/code] aponta.

const BACKWALL := preload("res://assets/stage/backwall.png")
const PLATFORM_THICKNESS := 6.0
## Cenas usadas no lugar do sprite simples, por nome de peça.
const PROP_SCENES: Dictionary[StringName, PackedScene] = {
	&"brazier": preload("res://src/world/props/brazier.tscn"),
	&"campfire": preload("res://src/world/props/campfire.tscn"),
}
## Quanto de parede aparece além da borda da sala (px).
const VIEW_MARGIN := 16.0
## Quanto de chão aparece abaixo do piso de baixo (o mesmo do Refúgio).
const VIEW_BELOW := 98.0
## Camada das paredes que passam na frente dos atores (acima do cuspe,
## abaixo dos efeitos).
const FRONT_Z := 10

var layout: RoomLayout
## Sala a montar. Vazio = a que o [code]WorldState[/code] aponta.
var room_id: StringName = &""
## Só o que se pisa e esbarra, sem cenário (servidor).
var collision_only: bool = false
## Sala de missão: passagens fechadas (ver [member RoomLayout.sealed]).
var sealed: bool = false

var _catalog: PropCatalog
var _scenery: Node2D
var _gate: RoomGate
var _signs: RoomExitSigns
## O que se defende no final de uma missão de defesa (só a imagem), se houver.
var ward: MissionWard


func _ready() -> void:
	if room_id == &"":
		room_id = WorldState.room_id
		sealed = WorldState.mission_id != &""
	layout = WorldAtlas.build(WorldAtlas.FIRST_ROOM if room_id == WorldAtlas.REFUGE else room_id, sealed)
	if collision_only:
		var walls := layout.solids.duplicate()
		walls.append_array(layout.border_solids())
		_build_collision(walls)
		_build_gate()
		return
	add_to_group(&"room_map")
	_catalog = PropCatalog.shared()

	var backdrop := StageBackdrop.new()
	backdrop.name = "Backdrop"
	add_child(backdrop)
	var back := Node2D.new()
	back.name = "BackWall"
	back.z_index = -14
	back.draw.connect(_paint_back_wall.bind(back))
	add_child(back)
	_scenery = Node2D.new()
	_scenery.name = "Scenery"
	_scenery.z_index = -12
	add_child(_scenery)

	var solids := layout.solids.duplicate()
	var borders := layout.border_solids()
	var terrain := RoomTerrain.new()
	terrain.name = "Terrain"
	terrain.z_index = -10
	add_child(terrain)
	var drawn: Array[Rect2] = solids.duplicate()
	for border: Rect2 in borders:
		# A céu aberto o teto é só uma barreira: não se desenha.
		if layout.open_sky and border.end.y <= -layout.size.y:
			continue
		# Acima de um portão quem aparece é a fachada, não a parede da borda.
		if layout.gateway.has_area() and border.end.y <= 0.0 and border.end.x <= layout.gateway.end.x \
				and border.position.x <= layout.gateway.position.x:
			continue
		drawn.append(border)
	terrain.setup(layout, _catalog, drawn)
	# As paredes de novo, na frente dos atores (ver [member RoomTerrain.front]).
	var front := RoomTerrain.new()
	front.name = "TerrainFront"
	front.front = true
	front.z_index = FRONT_Z
	add_child(front)
	front.setup(layout, _catalog, drawn)

	solids.append_array(borders)
	_build_collision(solids)
	_build_props()
	_build_gateway_shade()
	_signs = RoomExitSigns.new()
	_signs.name = "ExitSigns"
	# Com portão, a seta fica por cima da sombra dele para continuar legível.
	_signs.z_index = FRONT_Z + 2 if layout.gateway.has_area() else -8
	add_child(_signs)
	if not layout.sealed:
		_signs.setup(layout)
	_build_gate()
	if layout.has_ward():
		ward = MissionWard.new()
		ward.name = "Ward"
		ward.cosmetic = true
		ward.position = layout.ward_at
		ward.z_index = -9
		add_child(ward)


## Sombra do portão, na frente dos atores: escurece para o lado de fora da
## sala, e quem entra some no escuro em vez de bater na borda da tela.
func _build_gateway_shade() -> void:
	var gap := layout.gateway
	if not gap.has_area():
		return
	var outward := gap.position.x <= 0.0
	var dark := Color(0.02, 0.02, 0.03, 0.92)
	var clear := Color(0.02, 0.02, 0.03, 0.0)
	var shade := Polygon2D.new()
	shade.name = "GatewayShade"
	shade.z_index = FRONT_Z + 1
	shade.polygon = PackedVector2Array([gap.position, Vector2(gap.end.x, gap.position.y), gap.end, Vector2(gap.position.x, gap.end.y)])
	shade.vertex_colors = PackedColorArray([dark, clear, clear, dark] if outward else [clear, dark, dark, clear])
	add_child(shade)


## A grade da passagem da frente (sala de missão que ainda não foi limpa).
func _build_gate() -> void:
	var rect := layout.gate_rect()
	if not rect.has_area() or layout.gate_open:
		return
	_gate = RoomGate.new()
	_gate.name = "Gate"
	_gate.collision_only = collision_only
	_gate.z_index = FRONT_Z + 1
	add_child(_gate)
	_gate.setup(rect)


## A sala foi limpa: a passagem da frente abre. [param instant]: já estava
## aberta quando se chegou (sem a grade subindo nem o sino).
func open_gate(instant: bool = false) -> void:
	if layout.gate_open or layout.gate_exit() == null:
		return
	layout.gate_open = true
	if is_instance_valid(_gate):
		_gate.open(instant)
	if _signs != null:
		_signs.setup(layout)


## Trecho do mundo que a câmera pode mostrar.
func camera_bounds() -> Rect2:
	var top := -layout.size.y - (0.0 if layout.open_sky else VIEW_MARGIN)
	return Rect2(global_position + Vector2(-VIEW_MARGIN, top),
		Vector2(layout.size.x + VIEW_MARGIN * 2.0, VIEW_BELOW - top))


func _build_collision(solids: Array[Rect2]) -> void:
	var solid_body := StaticBody2D.new()
	solid_body.name = "Solid"
	add_child(solid_body)
	for rect: Rect2 in solids:
		_add_box(solid_body, rect)
	var ledges := StaticBody2D.new()
	ledges.name = "Platforms"
	ledges.collision_layer = SideView.PLATFORM_LAYER
	ledges.collision_mask = 0
	add_child(ledges)
	for platform: Dictionary in layout.platforms:
		var box := _add_box(ledges, Rect2(float(platform["x"]), -float(platform["height"]), float(platform["width"]), PLATFORM_THICKNESS))
		box.one_way_collision = true


func _add_box(body: StaticBody2D, rect: Rect2) -> CollisionShape2D:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	body.add_child(shape)
	return shape


func _build_props() -> void:
	for prop: Dictionary in layout.props:
		var prop_name: StringName = prop["name"]
		var at: Vector2 = prop["at"]
		if PROP_SCENES.has(prop_name):
			var node := PROP_SCENES[prop_name].instantiate() as Node2D
			node.position = at
			_scenery.add_child(node)
			continue
		var sprite := _catalog.make_sprite(prop_name)
		sprite.position = at.round()
		sprite.flip_h = prop.get("flip", false)
		_scenery.add_child(sprite)
		var light := _catalog.prop_light(prop_name)
		if not light.is_empty():
			sprite.add_child(_make_light(light))


func _make_light(data: Dictionary) -> FlickerLight:
	var light := FlickerLight.new()
	var color: Array = data.get("color", [1.0, 1.0, 1.0])
	light.color = Color(float(color[0]), float(color[1]), float(color[2]))
	light.energy = float(data.get("energy", 1.0))
	light.radius = float(data.get("radius", 60.0))
	light.flicker = 0.12
	light.position = Vector2(0.0, -float(data.get("height", 0.0)))
	return light


func _paint_back_wall(canvas: Node2D) -> void:
	var size := Vector2(BACKWALL.get_size())
	for rect: Rect2 in layout.back_walls:
		var y := floorf(rect.position.y / size.y) * size.y
		while y < rect.end.y:
			var top := maxf(y, rect.position.y)
			var bottom := minf(y + size.y, rect.end.y)
			var x := floorf(rect.position.x / size.x) * size.x
			while x < rect.end.x:
				var left := maxf(x, rect.position.x)
				var right := minf(x + size.x, rect.end.x)
				canvas.draw_texture_rect_region(BACKWALL, Rect2(left, top, right - left, bottom - top),
					Rect2(left - x, top - y, right - left, bottom - top))
				x += size.x
			y += size.y
