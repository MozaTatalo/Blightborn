class_name RuinedCourtyard
extends RefCounted
## Layout "Pátio da Capela em Ruínas": a arena de combate.
##
## Um pátio murado de 16 x 16 tiles. Leitura do espaço:
## - canto de cima: a capela arruinada (altar, estátua) e a colunata que sai dela;
## - canto da esquerda: o cemitério;
## - canto da direita: o poço e o que sobrou das provisões;
## - canto de baixo: onde a praga entrou (tumores, forca, estacas);
## - centro livre para a luta, com o círculo de contenção e os braseiros.
##
## Os muros do fundo são altos; os da frente são baixos para não tapar a visão.

## Primeira e última célula da área murada.
const LO := -17
const HI := 14
## Centro da área murada, em unidades de chão.
const CENTER := Vector2(-16, -16)
## Quantos tiles de terra morta aparecem além do muro.
const OUTSIDE_RING := 4

const SCATTER: Array[StringName] = [
	&"crack_9", &"crack_10", &"pebbles_11", &"pebbles_12", &"pebbles_11", &"bones_0", &"bones_1",
	&"bones_2", &"bones_2", &"skull", &"ribs", &"weeds_0", &"weeds_1", &"weeds_0", &"blood_1",
	&"blood_2", &"puddle_5", &"planks", &"sword_broken", &"shield_broken",
]


static func build(layout_seed: int) -> MapLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = layout_seed
	var layout := MapLayout.new()
	layout.play_cells = Rect2i(LO, LO, HI - LO + 1, HI - LO + 1)
	layout.hero_start = Vector2.ZERO
	_terrain(layout)
	_perimeter(layout, rng)
	_chapel(layout, rng)
	_colonnade(layout)
	_center(layout)
	_graveyard(layout, rng)
	_well_yard(layout)
	_blight_corner(layout)
	_scatter(layout, rng)
	_outside(layout, rng)
	return layout


# --- Chão ------------------------------------------------------------------------

static func _terrain(layout: MapLayout) -> void:
	var first := MapLayout.cell_to_tile(Vector2i(LO, LO)).x
	var last := MapLayout.cell_to_tile(Vector2i(HI, HI)).x
	for x: int in range(first - OUTSIDE_RING, last + OUTSIDE_RING + 1):
		for y: int in range(first - OUTSIDE_RING, last + OUTSIDE_RING + 1):
			var tile := Vector2i(x, y)
			var outside := maxi(maxi(first - x, x - last), maxi(first - y, y - last))
			if outside <= 0:
				layout.terrain[tile] = &"courtyard"
			else:
				layout.terrain[tile] = &"earth"
				layout.tile_shade[tile] = 0.2 + 0.2 * outside
	layout.fill_terrain(Rect2i(-8, -8, 5, 4), &"chapel")


# --- Muros -------------------------------------------------------------------------

static func _wall(layout: MapLayout, cell: Vector2i, piece: StringName, rng: RandomNumberGenerator) -> void:
	layout.blocks[cell] = StringName("%s_%d" % [piece, rng.randi_range(0, 2)])


## Muro em volta: alto e mais inteiro no fundo, baixo e quebrado na frente.
static func _perimeter(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	var back := 0.8
	var front := 0.5
	for c: int in range(LO, HI + 1):
		back = clampf(back + rng.randf_range(-0.22, 0.22), 0.25, 1.0)
		for cell: Vector2i in [Vector2i(c, LO), Vector2i(LO, c)]:
			var wobble := back + rng.randf_range(-0.12, 0.12)
			var piece: StringName = &"wall_full" if wobble > 0.7 else (&"wall_high" if wobble > 0.45 else &"wall_mid")
			_wall(layout, cell, piece, rng)
	for c: int in range(LO + 1, HI + 1):
		front = clampf(front + rng.randf_range(-0.3, 0.3), 0.0, 1.0)
		for side: int in 2:
			var cell := Vector2i(HI, c) if side == 0 else Vector2i(c, HI)
			var value := front + rng.randf_range(-0.2, 0.2)
			# Perto dos cantos laterais o muro ainda está de pé.
			if c < LO + 4:
				_wall(layout, cell, &"wall_high" if c < LO + 2 else &"wall_mid", rng)
			elif value > 0.75:
				_wall(layout, cell, &"wall_mid", rng)
			elif value > 0.5:
				_wall(layout, cell, &"wall_low", rng)
			elif value > 0.3:
				_wall(layout, cell, &"wall_stub", rng)
			else:
				var axis := "v" if side == 0 else "u"
				var state := "broken" if rng.randf() < 0.3 else str(rng.randi_range(0, 1))
				layout.blocks[cell] = StringName("palisade_%s_%s" % [axis, state])
	for corner: Vector2i in [Vector2i(LO, LO), Vector2i(HI, LO), Vector2i(LO, HI)]:
		_wall(layout, corner, &"wall_full", rng)
	_wall(layout, Vector2i(HI, HI), &"wall_mid", rng)


## Capela no canto de cima: duas paredes internas em ruínas, com a porta
## virada para o pátio.
static func _chapel(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	var front: Array[StringName] = [
		&"wall_high", &"wall_mid", &"wall_high", &"", &"", &"", &"wall_high", &"wall_mid", &"wall_low", &"wall_mid",
	]
	for i: int in front.size():
		if front[i] != &"":
			_wall(layout, Vector2i(-16 + i, -9), front[i], rng)
	var side: Array[StringName] = [
		&"wall_full", &"wall_high", &"wall_mid", &"wall_low", &"wall_stub", &"wall_low", &"wall_mid",
	]
	for i: int in side.size():
		_wall(layout, Vector2i(-7, -16 + i), side[i], rng)

	layout.add_prop(&"altar", Vector2(-190, -238))
	layout.add_prop(&"statue", Vector2(-244, -196))
	layout.add_prop(&"candles", Vector2(-158, -238))
	layout.add_prop(&"candles", Vector2(-224, -240))
	layout.add_prop(&"skull_pile", Vector2(-128, -238))
	layout.add_decal(&"blood_3", Vector2(-188, -212))
	layout.add_decal(&"bones_1", Vector2(-150, -190))
	layout.add_decal(&"ribs", Vector2(-222, -168))


## Colunas que ladeavam o caminho da porta da capela até o pátio.
static func _colonnade(layout: MapLayout) -> void:
	layout.add_prop(&"pillar", Vector2(-222, -104))
	layout.add_prop(&"pillar_broken_0", Vector2(-146, -104))
	layout.add_prop(&"pillar_broken_1", Vector2(-222, -44))
	layout.add_prop(&"pillar", Vector2(-146, -44))
	layout.add_prop(&"pillar_fallen", Vector2(-196, 4))
	layout.add_decal(&"pebbles_12", Vector2(-170, 10))


## Centro da luta: círculo de contenção e os quatro braseiros.
static func _center(layout: MapLayout) -> void:
	layout.add_decal(&"ritual_circle", CENTER)
	layout.markers[&"return_breach"] = CENTER
	layout.add_decal(&"scorch", CENTER)
	for offset: Vector2 in [Vector2(-76, -76), Vector2(76, 76), Vector2(76, -76), Vector2(-76, 76)]:
		layout.add_prop(&"brazier", CENTER + offset)


static func _graveyard(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	var stones: Array[StringName] = [&"grave_cross", &"grave_slab", &"grave_tilted", &"grave_slab"]
	for i: int in 3:
		for j: int in 3:
			if rng.randf() < 0.15:
				continue
			var at := Vector2(-236 + i * 54, 70 + j * 52) + Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4))
			layout.add_prop(stones[rng.randi_range(0, 3)], at)
			layout.add_prop(&"grave_mound", at + Vector2(22, 0))
			if rng.randf() < 0.4:
				layout.add_decal(&"weeds_1", at + Vector2(6, 10))
	layout.add_prop(&"dead_tree_1", Vector2(-246, 36))
	layout.add_prop(&"dead_tree_0", Vector2(-100, 214))
	layout.add_prop(&"stump", Vector2(-84, 110))
	layout.add_prop(&"stake_skull", Vector2(-70, 60))
	layout.add_decal(&"skull", Vector2(-150, 150))
	layout.add_decal(&"bones_0", Vector2(-205, 205))


static func _well_yard(layout: MapLayout) -> void:
	layout.add_prop(&"well", Vector2(150, -170))
	layout.add_prop(&"barrel", Vector2(218, -238))
	layout.add_prop(&"barrel", Vector2(202, -242))
	layout.add_prop(&"crate", Vector2(184, -240))
	layout.add_prop(&"barrel_broken", Vector2(222, -214))
	layout.add_prop(&"crate", Vector2(96, -244))
	layout.add_prop(&"rubble_1", Vector2(40, -240))
	layout.add_prop(&"statue_broken", Vector2(214, -80))
	layout.add_decal(&"puddle_6", Vector2(116, -146))
	layout.add_decal(&"planks", Vector2(170, -212))
	layout.add_decal(&"planks", Vector2(110, -220), true)


## Por onde a praga entrou: tumores acesos, a forca e os avisos em estaca.
static func _blight_corner(layout: MapLayout) -> void:
	layout.add_prop(&"blight_large", Vector2(176, 172))
	layout.add_prop(&"blight_medium", Vector2(118, 206))
	layout.add_prop(&"blight_small", Vector2(210, 110))
	layout.add_prop(&"blight_small", Vector2(84, 150))
	layout.add_decal(&"veins_8", Vector2(176, 172))
	layout.add_decal(&"veins_7", Vector2(118, 206))
	layout.add_decal(&"veins_7", Vector2(70, 130), true)
	layout.add_decal(&"veins_8", Vector2(215, 90), true)
	layout.add_prop(&"gibbet", Vector2(206, 22))
	layout.add_prop(&"stake_body", Vector2(34, 206))
	layout.add_prop(&"stake_skull", Vector2(8, 222))
	layout.add_prop(&"skull_pile", Vector2(222, 218))
	layout.add_decal(&"blood_3", Vector2(40, 190))
	layout.add_decal(&"blood_2", Vector2(200, 40))
	layout.add_prop(&"rubble_0", Vector2(120, 70))


## Miudezas espalhadas pelo pátio e entulho ao pé dos muros.
static func _scatter(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	var low := LO * MapLayout.CELL + 28.0
	var high := (HI + 1) * MapLayout.CELL - 28.0
	for i: int in 70:
		var at := Vector2(rng.randf_range(low, high), rng.randf_range(low, high))
		layout.add_decal(SCATTER[rng.randi_range(0, SCATTER.size() - 1)], at, rng.randf() < 0.5)
	for i: int in 5:
		var along := rng.randf_range(low + 30.0, high - 30.0)
		layout.add_prop(&"rubble_0" if rng.randf() < 0.6 else &"rubble_2", Vector2(along, high + 6.0) if i % 2 == 0 else Vector2(high + 6.0, along))


## Lá fora: árvores mortas e a praga avançando, sumindo no escuro.
static func _outside(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	var inner := (HI + 1) * MapLayout.CELL
	var outer := LO * MapLayout.CELL
	var things: Array[StringName] = [
		&"dead_tree_0", &"dead_tree_1", &"dead_tree_2", &"dead_tree_2", &"blight_small", &"stake_skull", &"rubble_2", &"stump",
	]
	for i: int in 26:
		var along := rng.randf_range(outer - 70.0, inner + 70.0)
		var depth := rng.randf_range(26.0, 96.0)
		var behind := rng.randf() < 0.65
		var across := (outer - depth) if behind else (inner + depth)
		var at := Vector2(along, across) if rng.randf() < 0.5 else Vector2(across, along)
		layout.add_prop(things[rng.randi_range(0, things.size() - 1)], at)
