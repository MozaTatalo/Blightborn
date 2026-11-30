class_name RefugeLayout
extends RefCounted
## Layout "O Refúgio": o acampamento seguro onde o herói começa (lobby).
##
## Um pátio murado de 10 x 10 tiles, menor e mais inteiro que a arena.
## Leitura do espaço:
## - centro: a fogueira e os sacos de dormir (o pouco de calor que sobrou);
## - muro do fundo: a Brecha, o arco tomado pela praga que leva à arena;
## - canto esquerdo: as barracas;
## - canto direito: provisões contadas e o poço;
## - canto de baixo: as covas dos que não voltaram;
## - canto de cima: a santa, com velas que alguém ainda acende.
##
## Não há inimigos aqui. Pontos nomeados: [code]&"arena_gate"[/code] (chão em
## frente à Brecha), [code]&"campfire"[/code], [code]&"shrine"[/code] e
## [code]&"collector"[/code] (onde a negociante fica).

## Primeira e última célula da área murada.
const LO := -11
const HI := 8
const CENTER := Vector2(-16, -16)
const OUTSIDE_RING := 4
## Células do muro do fundo ocupadas pelo arco da Brecha (4 células).
const GATE_FIRST := -3
const GATE_LAST := 0

const SCATTER: Array[StringName] = [
	&"crack_9", &"crack_10", &"pebbles_11", &"pebbles_12", &"pebbles_11", &"weeds_0", &"weeds_1",
	&"weeds_0", &"bones_2", &"planks", &"puddle_5",
]


static func build(layout_seed: int) -> MapLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = layout_seed
	var layout := MapLayout.new()
	layout.play_cells = Rect2i(LO, LO, HI - LO + 1, HI - LO + 1)
	layout.hero_start = CENTER + Vector2(6, 52)
	_terrain(layout)
	_perimeter(layout, rng)
	_gate(layout)
	_camp(layout)
	_tents(layout)
	_supplies(layout)
	_memorial(layout)
	_shrine(layout)
	_scatter(layout, rng)
	_outside(layout, rng)
	return layout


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
	# Lajes antigas no caminho da Brecha até a fogueira.
	layout.fill_terrain(Rect2i(-1, first, 2, 4), &"chapel")


static func _wall(layout: MapLayout, cell: Vector2i, piece: StringName, rng: RandomNumberGenerator) -> void:
	layout.blocks[cell] = StringName("%s_%d" % [piece, rng.randi_range(0, 2)])


## Muro alto e inteiro no fundo; na frente, baixo e remendado com paliçada.
static func _perimeter(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	for c: int in range(LO, HI + 1):
		for cell: Vector2i in [Vector2i(c, LO), Vector2i(LO, c)]:
			if cell.y == LO and cell.x >= GATE_FIRST and cell.x <= GATE_LAST:
				continue  # o arco da Brecha ocupa estas células
			_wall(layout, cell, &"wall_full" if rng.randf() < 0.7 else &"wall_high", rng)
	for c: int in range(LO + 1, HI + 1):
		for side: int in 2:
			var cell := Vector2i(HI, c) if side == 0 else Vector2i(c, HI)
			var roll := rng.randf()
			if c < LO + 3:
				_wall(layout, cell, &"wall_mid", rng)
			elif roll < 0.4:
				_wall(layout, cell, &"wall_low", rng)
			elif roll < 0.55:
				_wall(layout, cell, &"wall_stub", rng)
			else:
				layout.blocks[cell] = StringName("palisade_%s_%d" % ["v" if side == 0 else "u", rng.randi_range(0, 1)])
	_wall(layout, Vector2i(HI, HI), &"wall_low", rng)


## A Brecha: o arco, os braseiros que a vigiam e a praga vazando por baixo.
static func _gate(layout: MapLayout) -> void:
	var wall_v := (LO + 0.5) * MapLayout.CELL
	var gate := Vector2((GATE_FIRST + GATE_LAST + 1) * 0.5 * MapLayout.CELL, wall_v)
	layout.add_prop(&"gate_arch", gate)
	layout.markers[&"arena_gate"] = gate + Vector2(0, 24)
	layout.add_prop(&"brazier", gate + Vector2(-46, 26))
	layout.add_prop(&"brazier", gate + Vector2(46, 26))
	layout.add_prop(&"stake_skull", gate + Vector2(62, 40))
	layout.add_decal(&"veins_7", gate + Vector2(-4, 26))
	layout.add_decal(&"veins_8", gate + Vector2(10, 48), true)
	layout.add_decal(&"blood_2", gate + Vector2(-6, 62))
	layout.add_decal(&"blood_1", gate + Vector2(4, 96))


static func _camp(layout: MapLayout) -> void:
	layout.add_decal(&"scorch", CENTER)
	layout.add_prop(&"campfire", CENTER)
	layout.markers[&"campfire"] = CENTER
	layout.add_prop(&"bedroll", CENTER + Vector2(-44, 10))
	layout.add_prop(&"bedroll", CENTER + Vector2(40, -8))
	layout.add_prop(&"bedroll", CENTER + Vector2(-6, 44))
	layout.add_prop(&"stump", CENTER + Vector2(34, 34))
	layout.add_decal(&"planks", CENTER + Vector2(-30, -34))


static func _tents(layout: MapLayout) -> void:
	layout.add_prop(&"tent", Vector2(-136, -84))
	layout.add_prop(&"tent", Vector2(-138, -24))
	layout.add_prop(&"crate", Vector2(-104, -124))
	layout.add_prop(&"barrel_broken", Vector2(-146, 22))
	layout.add_decal(&"puddle_5", Vector2(-108, -52))


## O que resta para comer e beber: pouco, e contado.
static func _supplies(layout: MapLayout) -> void:
	layout.add_prop(&"crate", Vector2(106, -138))
	layout.add_prop(&"crate", Vector2(90, -140))
	layout.add_prop(&"barrel", Vector2(112, -118))
	layout.add_prop(&"barrel", Vector2(114, -100))
	layout.add_prop(&"barrel_broken", Vector2(96, -112))
	layout.add_prop(&"well", Vector2(88, -30))
	layout.markers[&"collector"] = Vector2(66, -108)
	layout.add_decal(&"puddle_6", Vector2(62, -10))
	layout.add_decal(&"planks", Vector2(80, -112), true)


## As covas dos que atravessaram a Brecha e voltaram só para ser enterrados.
static func _memorial(layout: MapLayout) -> void:
	var stones: Array[StringName] = [&"grave_cross", &"grave_slab", &"grave_cross", &"grave_tilted"]
	for i: int in stones.size():
		var at := Vector2(-132 + i * 40, 92 + (i % 2) * 6)
		layout.add_prop(stones[i], at)
		layout.add_prop(&"grave_mound", at + Vector2(0, 20))
	layout.add_prop(&"candles", Vector2(-112, 82))
	layout.add_prop(&"dead_tree_1", Vector2(40, 100))
	layout.add_decal(&"weeds_1", Vector2(-70, 110))
	layout.add_decal(&"sword_broken", Vector2(-92, 118))


static func _shrine(layout: MapLayout) -> void:
	layout.add_prop(&"statue", Vector2(-144, -144))
	layout.markers[&"shrine"] = Vector2(-128, -128)
	layout.add_prop(&"candles", Vector2(-122, -142))
	layout.add_prop(&"candles", Vector2(-146, -120))


static func _scatter(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	var low := LO * MapLayout.CELL + 28.0
	var high := (HI + 1) * MapLayout.CELL - 28.0
	for i: int in 26:
		var at := Vector2(rng.randf_range(low, high), rng.randf_range(low, high))
		layout.add_decal(SCATTER[rng.randi_range(0, SCATTER.size() - 1)], at, rng.randf() < 0.5)


## Lá fora: árvores mortas e a praga, sumindo no escuro.
static func _outside(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	var inner := (HI + 1) * MapLayout.CELL
	var outer := LO * MapLayout.CELL
	var things: Array[StringName] = [
		&"dead_tree_0", &"dead_tree_1", &"dead_tree_2", &"blight_small", &"blight_medium", &"stake_skull", &"rubble_2",
	]
	for i: int in 18:
		var along := rng.randf_range(outer - 70.0, inner + 70.0)
		var depth := rng.randf_range(30.0, 96.0)
		var behind := rng.randf() < 0.65
		var across := (outer - depth) if behind else (inner + depth)
		# Nada nasce bem atrás do arco: a passagem precisa ler limpa.
		if behind and absf(along - CENTER.x) < 60.0:
			continue
		var at := Vector2(along, across) if behind else (Vector2(along, across) if rng.randf() < 0.5 else Vector2(across, along))
		layout.add_prop(things[rng.randi_range(0, things.size() - 1)], at)
