class_name RefugeLayout
extends RefCounted
## Layout "O Refúgio": o castelo que os sobreviventes tomaram (lobby), em
## plataforma de lado. É o único lugar seguro: não há inimigos aqui.
##
## Uma muralha com ameias de 70 peças. Da esquerda para a direita:
## - a [b]capela[/b] arruinada: a santa (talentos), o altar e as covas;
## - o [b]bairro das barracas[/b]: tendas, abrigos, o panelão e o varal;
## - o [b]pátio central[/b], ao pé da torre de menagem: a fogueira grande, o
##   mural da região, o farol da praga, o sino e o estandarte de guerra;
## - a [b]Brecha[/b], o arco tomado pela praga (missões);
## - a [b]rua dos lojistas[/b]: a banca da Abigail e as bancas ainda vazias;
## - o [b]canto de trabalho[/b]: a passagem para o Pátio de Treino, o
##   canteiro das obras e o poço, com o andaime de vigia;
## - a [b]torre do portão[/b]: a saída para a Estrada dos Enforcados.
##
## Pontos nomeados (ver [member MapLayout.markers]): [code]arena_gate[/code],
## [code]campfire[/code], [code]shrine[/code], [code]collector[/code],
## [code]training[/code], [code]works[/code], [code]region_board[/code],
## [code]beacon[/code], [code]bell[/code], [code]banner[/code] e as bancas
## sem dono [code]stall_apothecary[/code] e [code]stall_smith[/code].

const LENGTH := 2240.0
## Centro do pátio: a fogueira grande, em frente ao portão da torre.
const CAMP := 880.0
## Centro da torre de menagem (6 peças de muro).
const KEEP := 896.0
const KEEP_FIRST := 25
const KEEP_LAST := 30
## A capela ocupa 3 peças do muro.
const CHAPEL := 80.0
const CHAPEL_FIRST := 1
const CHAPEL_LAST := 3
## Peças do muro do fundo ocupadas pelo arco da Brecha (4 peças).
const GATE_FIRST := 36
const GATE_LAST := 39

const SCATTER: Array[StringName] = [
	&"pebbles_11", &"pebbles_12", &"pebbles_11", &"weeds_0", &"weeds_1", &"weeds_2", &"weeds_1", &"bones_2", &"planks",
]


static func build(layout_seed: int) -> MapLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = layout_seed
	var layout := MapLayout.new()
	layout.length = LENGTH
	layout.floor = &"earth"
	layout.hero_start = CAMP + 56.0
	# A ponta direita é aberta: dali sai a estrada para o mundo.
	layout.open_right = true
	_back_wall(layout, rng)
	_chapel(layout)
	_tents(layout)
	_courtyard(layout)
	_gate(layout)
	_market(layout)
	_works(layout)
	_exit(layout)
	_scatter(layout, rng)
	return layout


## A muralha: quase inteira, com ameias. Onde caiu, fecharam com paliçada.
static func _back_wall(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	for column: int in layout.block_columns():
		if column >= GATE_FIRST and column <= GATE_LAST:
			continue  # o arco da Brecha
		if column >= KEEP_FIRST and column <= KEEP_LAST:
			continue  # a torre de menagem
		if column >= CHAPEL_FIRST and column <= CHAPEL_LAST:
			continue  # a empena da capela
		var roll := rng.randf()
		if roll < 0.52:
			layout.walls[column] = &"rampart_0"
		elif roll < 0.68:
			layout.walls[column] = &"rampart_2"
		elif roll < 0.80:
			layout.walls[column] = &"rampart_1"
		elif roll < 0.90:
			layout.walls[column] = &"rampart_3"
		elif roll < 0.96:
			layout.add_wall(column, &"wall_high", rng.randi_range(0, 2))
		else:
			layout.walls[column] = &"palisade_u_%d" % rng.randi_range(0, 1)


## A capela: a santa que ainda ouve, o altar debaixo do vitral e os mortos.
static func _chapel(layout: MapLayout) -> void:
	layout.add_prop(&"chapel_wall", CHAPEL)
	layout.add_prop(&"altar", CHAPEL)
	layout.add_prop(&"candles", CHAPEL - 46)
	layout.add_prop(&"candles", CHAPEL + 44)
	layout.add_prop(&"statue", 168)
	layout.add_marker(&"shrine", 180)
	layout.add_prop(&"candles", 198)
	layout.add_prop(&"grave_cross", 232)
	layout.add_prop(&"grave_slab", 258)
	layout.add_prop(&"grave_tilted", 284)
	layout.add_prop(&"dead_tree_0", 300)


## Onde se dorme: lona, trapo e o panelão de todo dia.
static func _tents(layout: MapLayout) -> void:
	layout.add_prop(&"pavilion", 372)
	layout.add_prop(&"barrel_broken", 428)
	layout.add_prop(&"laundry", 548)
	layout.add_prop(&"tent", 466)
	layout.add_prop(&"campfire", 548)
	layout.add_marker(&"camp_tents", 548)
	layout.add_prop(&"bedroll", 584)
	layout.add_prop(&"tent_b", 632)
	layout.add_prop(&"cauldron", 692)
	layout.add_marker(&"camp_pot", 692)
	layout.add_prop(&"sacks", 716)
	# Um abrigo debaixo do andaime de vigia.
	layout.add_platform(716.0, 56.0, 88.0)
	layout.add_prop(&"lean_to", 760)
	layout.add_prop(&"crate", 740, 56.0)


## O pátio ao pé da torre: a fogueira e tudo o que a região tem a dizer.
static func _courtyard(layout: MapLayout) -> void:
	layout.add_prop(&"keep", KEEP)
	layout.add_prop(&"war_board", 836)
	layout.add_marker(&"region_board", 836)
	layout.add_prop(&"campfire", CAMP)
	layout.add_marker(&"campfire", CAMP)
	layout.add_prop(&"bedroll", CAMP + 44)
	layout.add_prop(&"stump", 940)
	layout.add_prop(&"table", 968)
	layout.add_prop(&"banner_furled", 1010)
	layout.add_marker(&"banner", 1010)
	layout.add_prop(&"beacon", 1040)
	layout.add_marker(&"beacon", 1040)
	layout.add_prop(&"bell_frame", 1090)
	layout.add_marker(&"bell", 1090)


## A Brecha: o arco, os braseiros que a vigiam e a praga vazando por baixo.
static func _gate(layout: MapLayout) -> void:
	var gate := (GATE_FIRST + GATE_LAST + 1) * 0.5 * MapLayout.BLOCK
	layout.add_prop(&"gate_arch", gate)
	layout.add_marker(&"arena_gate", gate)
	layout.add_prop(&"brazier", gate - 84)
	layout.add_prop(&"brazier", gate + 84)
	layout.add_prop(&"stake_skull", gate + 104)
	layout.add_prop(&"blight_small", gate - 52)


## A rua dos lojistas. Só a Abigail tem nome por enquanto; as outras bancas
## estão montadas, à espera de quem as ocupe.
static func _market(layout: MapLayout) -> void:
	layout.add_prop(&"cart", 1372)
	layout.add_prop(&"stall_2", 1456)
	layout.add_marker(&"collector", 1516)
	layout.add_prop(&"barrel", 1544)
	layout.add_prop(&"stall_0", 1610)
	layout.add_marker(&"stall_apothecary", 1610)
	layout.add_prop(&"crate", 1676)
	layout.add_prop(&"stall_1", 1750)
	layout.add_marker(&"stall_smith", 1750)
	layout.add_prop(&"anvil", 1814)


## Onde se trabalha: o treino, as obras da região e a água.
static func _works(layout: MapLayout) -> void:
	# A passagem para o Pátio de Treino.
	layout.add_prop(&"stake_skull", 1868)
	layout.add_marker(&"training", 1860)
	# O canteiro das obras da região: o que todos erguem juntos.
	layout.add_prop(&"crate", 1930)
	layout.add_prop(&"barrel", 1956)
	layout.add_prop(&"sacks", 1990)
	layout.add_marker(&"works", 1940)
	layout.add_prop(&"well", 2052)
	# O andaime de vigia, em dois lances, encostado na torre do portão.
	layout.add_platform(1980.0, 46.0, 112.0)
	layout.add_platform(2070.0, 92.0, 120.0)
	layout.add_prop(&"barrel", 2010, 46.0)
	layout.add_prop(&"candles", 2150, 92.0)


## A torre do portão fica na frente dos atores: quem sai some por baixo dela.
static func _exit(layout: MapLayout) -> void:
	layout.add_prop(&"brazier", 2150)
	layout.add_prop(&"gate_tower", LENGTH + 34.0, 0.0, true)


static func _scatter(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	for i: int in 64:
		layout.add_decal(SCATTER[rng.randi_range(0, SCATTER.size() - 1)], rng.randf_range(12.0, LENGTH - 12.0), rng.randf() < 0.5)
