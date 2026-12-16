class_name RoomMap
extends Node2D
## Monta uma sala na cena a partir de um [RoomLayout]: fundo, parede do
## fundo, cenário, terreno, colisão e as setas das passagens.
##
## É o par do [ArenaMap] para salas com altura. Nada aqui conhece uma sala
## específica: a sala montada é a que o [code]WorldState[/code] aponta.

const BACKWALL := preload("res://assets/stage/backwall.png")
## Paredes do fundo por estilo (RoomLayout.wall_style); o que não está aqui
## usa a alvenaria.
const BACKWALLS := {
	&"rock": preload("res://assets/stage/backwall_rock.png"),
}
## Moldura de pedra dos arcos abertos na parede do fundo.
const WINDOW_FRAME := preload("res://assets/stage/window_frame.png")
## Coroa de ameias da parede do fundo que não vai até o teto.
const MERLONS := preload("res://assets/stage/merlons.png")
const PLATFORM_THICKNESS := 6.0
## Cenas usadas no lugar do sprite simples, por nome de peça.
const PROP_SCENES: Dictionary[StringName, PackedScene] = {
	&"brazier": preload("res://src/world/props/brazier.tscn"),
	&"campfire": preload("res://src/world/props/campfire.tscn"),
	&"wall_torch": preload("res://src/world/props/wall_torch.tscn"),
}
## Quanto de parede aparece além da borda da sala (px).
const VIEW_MARGIN := 16.0
## Quanto de chão aparece abaixo do piso de baixo (o mesmo do Refúgio).
const VIEW_BELOW := 98.0
## Camada das paredes que passam na frente dos atores (acima do cuspe,
## abaixo dos efeitos).
const FRONT_Z := 10
## Cor do escuro que engole quem passa por um portão, poço ou vão.
const SHADE := Color(0.02, 0.02, 0.03, 0.92)

var layout: RoomLayout
## Sala a montar. Vazio = a que o [code]WorldState[/code] aponta.
var room_id: StringName = &""
## Só o que se pisa e esbarra, sem cenário (servidor).
var collision_only: bool = false
## Sala de missão: passagens fechadas (ver [member RoomLayout.sealed]).
var sealed: bool = false

var _catalog: PropCatalog
var _scenery: Node2D
## As peças postas: { name, node } (para contornar o que é interativo).
var _placed: Array[Dictionary] = []
var _gate: RoomGate
var _signs: RoomExitSigns
var _omens: Array[FlickerLight] = []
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
		_build_ladders()
		_build_gate()
		_build_locks()
		_build_targets(true)
		return
	add_to_group(&"room_map")
	_catalog = PropCatalog.shared()

	var backdrop := StageBackdrop.new()
	backdrop.name = "Backdrop"
	backdrop.vista = layout.vista
	backdrop.horizon_lift = layout.horizon_lift
	backdrop.room_width = layout.size.x
	add_child(backdrop)
	var back := Node2D.new()
	back.name = "BackWall"
	back.z_index = -14
	back.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	back.draw.connect(_paint_back_wall.bind(back))
	add_child(back)
	if not layout.windows.is_empty():
		var beams := Node2D.new()
		beams.name = "WindowLight"
		beams.z_index = -13
		var additive := CanvasItemMaterial.new()
		additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		beams.material = additive
		beams.draw.connect(_paint_window_light.bind(beams))
		add_child(beams)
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
		drawn.append(border)
	# Onde há portão quem aparece é a fachada, não a parede da borda.
	for gateway: Dictionary in layout.gateways:
		if (gateway["cut"] as Rect2).has_area():
			drawn = _carve(drawn, gateway["cut"])
	terrain.setup(layout, _catalog, drawn)
	# As paredes de novo, na frente dos atores (ver [member RoomTerrain.front]).
	var front := RoomTerrain.new()
	front.name = "TerrainFront"
	front.front = true
	front.z_index = FRONT_Z
	add_child(front)
	# A fachada de um portão fechado fica por cima da parede do fundo, e a
	# parede da frente não passa por cima dela.
	var drawn_front := drawn
	for gateway: Dictionary in layout.gateways:
		if (gateway["front_cut"] as Rect2).has_area():
			drawn_front = _carve(drawn_front, gateway["front_cut"])
	front.setup(layout, _catalog, drawn_front)

	solids.append_array(borders)
	_build_collision(solids)
	_build_ladders()
	_build_props()
	_build_gateway_shades()
	_build_shafts()
	_build_omens()
	_signs = RoomExitSigns.new()
	_signs.name = "ExitSigns"
	# Com portão, a seta fica por cima da sombra dele para continuar legível.
	_signs.z_index = FRONT_Z + 2 if not layout.gateways.is_empty() else -8
	add_child(_signs)
	if not layout.sealed:
		_signs.setup(layout)
	if not layout.hints.is_empty():
		var hints := RoomHints.new()
		hints.name = "Hints"
		hints.z_index = -8
		add_child(hints)
		hints.setup(layout)
	_build_gate()
	_build_locks()
	_build_targets(false)
	if not layout.guide.is_empty():
		var guide := IntroGuide.make(layout.guide)
		add_child(guide)
	if layout.has_ward():
		ward = MissionWard.new()
		ward.name = "Ward"
		ward.cosmetic = true
		ward.position = layout.ward_at
		ward.z_index = -9
		add_child(ward)


## Os alvos de treino da introdução. [param quiet]: cópia do servidor (só a
## caixa que apanha, para os golpes darem a mesma Brasa dos dois lados).
func _build_targets(quiet: bool) -> void:
	for target: Dictionary in layout.targets:
		var dummy := TrainingDummy.new()
		dummy.prop = target["prop"]
		dummy.hurt_size = Vector2(22, 70)
		dummy.quiet = quiet
		dummy.show_total = false
		dummy.position = target["at"]
		if not quiet:
			dummy.z_index = -1
		add_child(dummy)


## [param rects] sem o trecho [param cut] (cada retângulo vira até quatro).
static func _carve(rects: Array[Rect2], cut: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for rect: Rect2 in rects:
		var hole := rect.intersection(cut)
		if not hole.has_area():
			out.append(rect)
			continue
		if hole.position.y > rect.position.y:
			out.append(Rect2(rect.position.x, rect.position.y, rect.size.x, hole.position.y - rect.position.y))
		if hole.end.y < rect.end.y:
			out.append(Rect2(rect.position.x, hole.end.y, rect.size.x, rect.end.y - hole.end.y))
		if hole.position.x > rect.position.x:
			out.append(Rect2(rect.position.x, hole.position.y, hole.position.x - rect.position.x, hole.size.y))
		if hole.end.x < rect.end.x:
			out.append(Rect2(hole.end.x, hole.position.y, rect.end.x - hole.end.x, hole.size.y))
	return out


## Sombra de cada portão, na frente dos atores: escurece para o lado de fora
## da sala, e quem entra some no escuro em vez de bater na borda da tela.
func _build_gateway_shades() -> void:
	for gateway: Dictionary in layout.gateways:
		var gap: Rect2 = gateway["rect"]
		var left := float(gateway["side"]) < 0.0
		_add_shade("GatewayShade", gap, Vector2.LEFT if left else Vector2.RIGHT, SHADE)


## Poços e vãos do teto: o escuro engole quem cai ou sobe por eles; onde
## há céu em cima ([member RoomLayout.shaft_lights]) desce um feixe de luz.
func _build_shafts() -> void:
	for exit: RoomExit in layout.exits.values():
		match exit.edge:
			RoomExit.Edge.BOTTOM:
				_add_shade("PitShade", Rect2(exit.from, 2.0, exit.to - exit.from, VIEW_BELOW), Vector2.DOWN, SHADE, 0.45)
			RoomExit.Edge.TOP:
				var top := -layout.size.y - VIEW_MARGIN
				if layout.shaft_lights.has(exit.id):
					_add_light_shaft(exit, layout.shaft_lights[exit.id])
				elif not layout.open_sky:
					_add_shade("GapShade", Rect2(exit.from, top, exit.to - exit.from, VIEW_MARGIN + 44.0), Vector2.UP, SHADE, 0.4)


## Degradê escuro em [param rect]: transparente de um lado e [param color]
## cheio do lado para onde aponta [param toward]. [param solid]: fração do
## retângulo, do lado escuro, que já é cor cheia.
func _add_shade(node_name: String, rect: Rect2, toward: Vector2, color: Color, solid: float = 0.0) -> void:
	var clear := Color(color, 0.0)
	var a := rect.position
	var b := Vector2(rect.end.x, rect.position.y)
	var c := rect.end
	var d := Vector2(rect.position.x, rect.end.y)
	var shade := Polygon2D.new()
	shade.name = node_name
	shade.z_index = FRONT_Z + 1
	match toward:
		Vector2.LEFT:
			var m := lerpf(rect.position.x, rect.end.x, solid)
			shade.polygon = PackedVector2Array([a, Vector2(m, a.y), b, c, Vector2(m, c.y), d])
			shade.vertex_colors = PackedColorArray([color, color, clear, clear, color, color])
		Vector2.RIGHT:
			var m := lerpf(rect.end.x, rect.position.x, solid)
			shade.polygon = PackedVector2Array([a, Vector2(m, a.y), b, c, Vector2(m, c.y), d])
			shade.vertex_colors = PackedColorArray([clear, color, color, color, color, clear])
		Vector2.DOWN:
			var m := lerpf(rect.end.y, rect.position.y, solid)
			shade.polygon = PackedVector2Array([a, b, Vector2(b.x, m), c, d, Vector2(a.x, m)])
			shade.vertex_colors = PackedColorArray([clear, clear, color, color, color, color])
		_:
			var m := lerpf(rect.position.y, rect.end.y, solid)
			shade.polygon = PackedVector2Array([a, b, Vector2(b.x, m), c, d, Vector2(a.x, m)])
			shade.vertex_colors = PackedColorArray([color, color, color, clear, clear, color])
	add_child(shade)


## Feixe de luz que desce de um vão do teto, abrindo e sumindo.
func _add_light_shaft(exit: RoomExit, color: Color) -> void:
	var top := -layout.size.y - VIEW_MARGIN
	var reach := minf(layout.size.y * 0.8, 320.0)
	var spread := 26.0
	var beam := Polygon2D.new()
	beam.name = "LightShaft"
	beam.z_index = FRONT_Z + 1
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	beam.material = mat
	beam.polygon = PackedVector2Array([Vector2(exit.from, top), Vector2(exit.to, top),
		Vector2(exit.to + spread, top + reach), Vector2(exit.from - spread, top + reach)])
	var lit := Color(color, color.a)
	var gone := Color(color, 0.0)
	beam.vertex_colors = PackedColorArray([lit, lit, gone, gone])
	add_child(beam)
	var glow := FlickerLight.new()
	glow.color = Color(color, 1.0)
	glow.energy = 0.7
	glow.radius = 110.0
	glow.flicker = 0.03
	glow.position = Vector2((exit.from + exit.to) * 0.5, top + 60.0)
	add_child(glow)


## Presságios: luzes que só ficam acesas enquanto o chefe delas está de pé.
func _build_omens() -> void:
	if layout.omens.is_empty():
		return
	for omen: Dictionary in layout.omens:
		var light := FlickerLight.new()
		light.color = omen["color"]
		light.energy = 0.5
		light.radius = float(omen["radius"])
		light.flicker = 0.3
		light.position = omen["at"]
		light.set_meta(&"boss", omen["boss"])
		add_child(light)
		_omens.append(light)
		# O clarão em si: uma mancha de luz somada, que respira devagar.
		var glow := Sprite2D.new()
		glow.texture = _glow_texture()
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		glow.material = mat
		glow.modulate = Color(omen["color"], 0.3)
		glow.z_index = FRONT_Z + 2
		glow.scale = Vector2.ONE * float(omen["radius"]) / 64.0
		light.add_child(glow)
		var breath := glow.create_tween().set_loops()
		breath.tween_property(glow, ^"modulate:a", 0.1, 1.6).set_trans(Tween.TRANS_SINE)
		breath.tween_property(glow, ^"modulate:a", 0.3, 1.6).set_trans(Tween.TRANS_SINE)
	WorldState.global_boss_changed.connect(func(_awake: bool) -> void: _refresh_omens())
	WorldState.boss_defeated.connect(func(_room: StringName) -> void: _refresh_omens())
	_refresh_omens()


static func _glow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


func _refresh_omens() -> void:
	for light: FlickerLight in _omens:
		var boss: StringName = light.get_meta(&"boss")
		light.visible = WorldState.global_boss_awake if boss == &"" else WorldState.boss_alive(boss)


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


## As trancas do mapa aberto ([WorldKeys]): uma grade por passagem trancada.
func _build_locks() -> void:
	if layout.sealed:
		return
	for exit: RoomExit in layout.locks():
		var lock := RoomLock.new()
		lock.name = "Lock_%s" % exit.id
		lock.collision_only = collision_only
		lock.z_index = FRONT_Z + 1
		add_child(lock)
		var foot := Vector2.INF
		if exit.is_side() and _has_gate_facade(exit):
			foot = Vector2(0.0 if exit.edge == RoomExit.Edge.LEFT else layout.size.x, -exit.from)
		lock.setup(layout.lock_rect(exit), exit.requires, not exit.is_side(), foot)


## A porta [param exit] tem a fachada do portão levadiço das raids na borda.
func _has_gate_facade(exit: RoomExit) -> bool:
	var edge := 0.0 if exit.edge == RoomExit.Edge.LEFT else layout.size.x
	for prop: Dictionary in layout.props:
		if prop["name"] in [MissionRooms.DOOR, MissionRooms.DOOR_SHUT] and absf((prop["at"] as Vector2).x - edge) < 1.0:
			return true
	return false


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


## As escadas de mão da planta. No servidor também: é por elas que o herói
## oficial sobe (não têm colisão, só dizem onde dá para agarrar).
func _build_ladders() -> void:
	for data: Dictionary in layout.ladders:
		var ladder := Ladder.build(Vector2(float(data["x"]), -float(data["base"])), float(data["top"]) - float(data["base"]))
		ladder.name = "Ladder_%d" % roundi(float(data["x"]))
		ladder.z_index = -9
		add_child(ladder)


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
			_placed.append({"name": prop_name, "node": node})
			continue
		var sprite := _catalog.make_sprite(prop_name)
		sprite.position = at.round()
		sprite.flip_h = prop.get("flip", false)
		PropSway.apply(sprite, prop_name)
		if prop.get("hang", false):
			# Presa pelo alto: o topo do desenho fica no ponto dado.
			sprite.offset.y = 0.0
		if prop.get("over", false):
			# Por cima do terreno (-10), ainda atrás dos atores.
			sprite.z_index = 3
		if prop.get("front", false):
			sprite.z_index = FRONT_Z
			add_child(sprite)
		else:
			_scenery.add_child(sprite)
		_placed.append({"name": prop_name, "node": sprite})
		var light := _catalog.prop_light(prop_name)
		if not light.is_empty():
			sprite.add_child(_make_light(light))


## Sprite da peça [param prop_name] mais perto de [param near] (global), ou
## [code]null[/code]. Peça que é cena (fogueira) devolve a base dela. Serve
## para contornar o que é interativo ([method Interactable.mark]).
## O nó da peça [param prop_name] mais perto de [param near] (ou [code]null[/code]).
func prop_node(prop_name: StringName, near: Vector2) -> Node2D:
	var best: Node2D = null
	for entry: Dictionary in _placed:
		var node: Node2D = entry["node"]
		if entry["name"] == prop_name and (best == null
				or absf(node.global_position.x - near.x) < absf(best.global_position.x - near.x)):
			best = node
	return best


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


func _make_light(data: Dictionary) -> FlickerLight:
	var light := FlickerLight.new()
	var color: Array = data.get("color", [1.0, 1.0, 1.0])
	light.color = Color(float(color[0]), float(color[1]), float(color[2]))
	light.energy = float(data.get("energy", 1.0))
	light.radius = float(data.get("radius", 60.0))
	light.flicker = 0.12
	light.position = Vector2(0.0, -float(data.get("height", 0.0)))
	return light


func _wall_texture() -> Texture2D:
	return BACKWALLS.get(layout.wall_style, BACKWALL)


func _paint_back_wall(canvas: Node2D) -> void:
	var wall := _wall_texture()
	var size := Vector2(wall.get_size())
	var walls := layout.back_walls.duplicate()
	for window: Rect2 in layout.windows:
		walls = _carve(walls, window)
	for rect: Rect2 in walls:
		var y := floorf(rect.position.y / size.y) * size.y
		while y < rect.end.y:
			var top := maxf(y, rect.position.y)
			var bottom := minf(y + size.y, rect.end.y)
			var x := floorf(rect.position.x / size.x) * size.x
			while x < rect.end.x:
				var left := maxf(x, rect.position.x)
				var right := minf(x + size.x, rect.end.x)
				canvas.draw_texture_rect_region(wall, Rect2(left, top, right - left, bottom - top),
					Rect2(left - x, top - y, right - left, bottom - top))
				x += size.x
			y += size.y
		if layout.wall_shade > 0.0:
			canvas.draw_rect(rect, Color(0.0, 0.0, 0.03, layout.wall_shade))
	for window: Rect2 in layout.windows:
		_paint_window(canvas, window, size)
	# Ameias em cima de cada parede que acaba antes do teto.
	var crown := Vector2(MERLONS.get_size())
	for rect: Rect2 in layout.crowned_walls:
		var x := rect.position.x
		while x < rect.end.x:
			var width := minf(crown.x, rect.end.x - x)
			canvas.draw_texture_rect_region(MERLONS, Rect2(x, rect.position.y - crown.y, width, crown.y),
				Rect2(0.0, 0.0, width, crown.y))
			x += crown.x


## Um arco aberto na parede do fundo: a parede em volta do vão (duas metades,
## cada uma um polígono simples com a textura repetida no lugar certo) e a
## moldura de pedra por cima. Pelo vão aparece o fundo do palco.
func _paint_window(canvas: Node2D, window: Rect2, tile: Vector2) -> void:
	var radius := (window.size.x - RoomLayout.WINDOW_MARGIN * 2.0) * 0.5
	var center := Vector2(window.get_center().x, window.position.y + RoomLayout.WINDOW_TOP + radius)
	for side: float in [-1.0, 1.0]:
		var outer := window.get_center().x + side * window.size.x * 0.5
		var points := PackedVector2Array([
			Vector2(outer, window.position.y),
			Vector2(center.x, window.position.y),
		])
		var steps := 12
		for index: int in steps + 1:
			var angle := -PI * 0.5 + side * float(index) / steps * PI * 0.5
			points.append(center + Vector2(cos(angle), sin(angle)) * radius)
		points.append(Vector2(center.x + side * radius, window.end.y))
		points.append(Vector2(outer, window.end.y))
		if side > 0.0:
			points.reverse()
		var uvs := PackedVector2Array()
		for point: Vector2 in points:
			uvs.append(point / tile)
		canvas.draw_polygon(points, PackedColorArray([Color.WHITE]), uvs, _wall_texture())
	canvas.draw_texture(WINDOW_FRAME, window.position)


## Cor e alcance do feixe de luz que entra por cada arco e desce na diagonal
## pela parede (somado à cena, some aos poucos).
const WINDOW_BEAM := Color(0.55, 0.62, 0.8, 0.13)
const WINDOW_BEAM_REACH := Vector2(70.0, 190.0)


func _paint_window_light(canvas: Node2D) -> void:
	var clear := Color(WINDOW_BEAM, 0.0)
	for window: Rect2 in layout.windows:
		var left := window.position.x + RoomLayout.WINDOW_MARGIN
		var right := window.end.x - RoomLayout.WINDOW_MARGIN
		var top := window.position.y + RoomLayout.WINDOW_TOP + (right - left) * 0.5
		var points := PackedVector2Array([
			Vector2(left, top), Vector2(right, top),
			Vector2(right + WINDOW_BEAM_REACH.x, window.end.y + WINDOW_BEAM_REACH.y),
			Vector2(left + WINDOW_BEAM_REACH.x, window.end.y + WINDOW_BEAM_REACH.y),
		])
		canvas.draw_polygon(points, PackedColorArray([WINDOW_BEAM, WINDOW_BEAM, clear, clear]))
