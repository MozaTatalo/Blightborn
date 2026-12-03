class_name RefugeLayout
extends RefCounted
## Layout "O Refúgio": o castelo que os sobreviventes tomaram (lobby), em
## plataforma de lado. É o único lugar seguro: não há inimigos aqui.
##
## Uma muralha com ameias de 56 peças (duas vezes o acampamento antigo) e
## três andares ligados por escadas em rampa (ver [Stairs]):
## - [b]térreo[/b], da esquerda para a direita: a escada do andaime, o
##   bairro das barracas, a capela com a santa (talentos), o pátio da torre
##   de menagem (fogueira grande, mural da região, estandarte e farol), a
##   Brecha (missões), o alçapão da adega, o poço e a torre do portão, que é
##   a saída para a Estrada dos Enforcados;
## - [b]andaime de vigia[/b] (em cima, sobre as barracas): a passagem para o
##   Pátio de Treino, o canteiro das obras e o sino de alarme;
## - [b]adega[/b] (embaixo, sob a Brecha): a rua dos lojistas, com a banca
##   da Abigail e as bancas ainda sem dono.
##
## Pontos nomeados (ver [member MapLayout.markers]): [code]arena_gate[/code],
## [code]campfire[/code], [code]shrine[/code], [code]collector[/code],
## [code]training[/code], [code]works[/code], [code]region_board[/code],
## [code]beacon[/code], [code]bell[/code], [code]banner[/code], as bancas
## sem dono [code]stall_apothecary[/code] e [code]stall_smith[/code], e as
## placas [code]sign_deck[/code] e [code]sign_cellar[/code].

const LENGTH := 1792.0
## Centro do pátio: a fogueira grande, em frente ao portão da torre.
const CAMP := 930.0
## Centro da torre de menagem (6 peças de muro).
const KEEP := 928.0
const KEEP_FIRST := 26
const KEEP_LAST := 31
## A capela ocupa 3 peças do muro.
const CHAPEL := 688.0
const CHAPEL_FIRST := 20
const CHAPEL_LAST := 22
## Peças do muro do fundo ocupadas pelo arco da Brecha (4 peças).
const GATE_FIRST := 36
const GATE_LAST := 39
## Altura do andaime de vigia acima do chão (px).
const DECK := 112.0
## A adega: onde começa, a largura e a fundura do piso (px).
const CELLAR := 1150.0
const CELLAR_WIDTH := 530.0
const CELLAR_DEPTH := 128.0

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
	_deck(layout)
	_tents(layout)
	_chapel(layout)
	_courtyard(layout)
	_gate(layout)
	_cellar(layout)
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


## O andaime de vigia: sobe-se pela escada da ponta esquerda. Lá em cima
## fica o que é trabalho: o treino, as obras da região e o sino.
static func _deck(layout: MapLayout) -> void:
	var top := layout.add_stairs(24.0, 0.0, DECK, 1.0)
	layout.add_marker(&"sign_deck", 44.0, 44.0)
	layout.add_platform(top, DECK, 624.0 - top)
	# A passagem para o Pátio de Treino.
	layout.add_prop(&"stake_skull", 258, DECK)
	layout.add_marker(&"training", 250, DECK)
	# O canteiro das obras da região: o que todos erguem juntos.
	layout.add_prop(&"crate", 390, DECK)
	layout.add_prop(&"barrel", 416, DECK)
	layout.add_prop(&"sacks", 448, DECK)
	layout.add_marker(&"works", 400, DECK)
	layout.add_prop(&"bell_frame", 560, DECK)
	layout.add_marker(&"bell", 560, DECK)
	# Debaixo da escada, o que não coube em lugar nenhum.
	layout.add_prop(&"sacks", 112)
	layout.add_prop(&"barrel", 146)
	layout.add_prop(&"crate", 174)
	layout.add_prop(&"brazier", 214)


## Onde se dorme, debaixo do andaime: lona, trapo e o panelão de todo dia.
static func _tents(layout: MapLayout) -> void:
	layout.add_prop(&"pavilion", 262)
	layout.add_prop(&"laundry", 440)
	layout.add_prop(&"tent", 354)
	layout.add_prop(&"campfire", 440)
	layout.add_marker(&"camp_tents", 440)
	layout.add_prop(&"bedroll", 476)
	layout.add_prop(&"tent_b", 530)
	layout.add_prop(&"cauldron", 598)
	layout.add_marker(&"camp_pot", 598)


## A capela: o altar debaixo do vitral, a santa que ainda ouve e os mortos.
static func _chapel(layout: MapLayout) -> void:
	layout.add_prop(&"chapel_wall", CHAPEL)
	layout.add_prop(&"grave_slab", 636)
	layout.add_prop(&"altar", CHAPEL)
	layout.add_prop(&"candles", CHAPEL - 44)
	layout.add_prop(&"candles", CHAPEL + 44)
	layout.add_prop(&"statue", 776)
	layout.add_marker(&"shrine", 788)
	layout.add_prop(&"grave_cross", 812)


## O pátio ao pé da torre: a fogueira e tudo o que a região tem a dizer.
static func _courtyard(layout: MapLayout) -> void:
	layout.add_prop(&"keep", KEEP)
	layout.add_prop(&"war_board", 866)
	layout.add_marker(&"region_board", 866)
	layout.add_prop(&"campfire", CAMP)
	layout.add_marker(&"campfire", CAMP)
	layout.add_prop(&"bedroll", CAMP + 44)
	layout.add_prop(&"banner_furled", 1030)
	layout.add_marker(&"banner", 1030)
	layout.add_prop(&"beacon", 1068)
	layout.add_marker(&"beacon", 1068)


## A Brecha: o arco, os braseiros que a vigiam e a praga vazando por baixo.
static func _gate(layout: MapLayout) -> void:
	var gate := (GATE_FIRST + GATE_LAST + 1) * 0.5 * MapLayout.BLOCK
	layout.add_prop(&"gate_arch", gate)
	layout.add_marker(&"arena_gate", gate)
	layout.add_prop(&"brazier", gate - 84)
	layout.add_prop(&"brazier", gate + 84)
	layout.add_prop(&"stake_skull", gate + 104)
	layout.add_prop(&"blight_small", gate - 52)


## A adega do castelo, debaixo da Brecha: a rua dos lojistas. Desce-se pelo
## alçapão (segurando "baixo") e a escada chega na banca da Abigail. As
## outras bancas estão montadas, à espera de quem as ocupe.
static func _cellar(layout: MapLayout) -> void:
	layout.add_cellar(CELLAR, CELLAR_WIDTH, CELLAR_DEPTH)
	var foot := 1468.0
	var top := layout.add_stairs(foot, -CELLAR_DEPTH, 0.0, 1.0, true)
	layout.add_hatch(top - 120.0, 124.0)
	layout.add_marker(&"sign_cellar", top - 30.0, 40.0)
	layout.add_prop(&"candles", 1166, -CELLAR_DEPTH)
	layout.add_prop(&"stall_1", 1204, -CELLAR_DEPTH)
	layout.add_marker(&"stall_smith", 1204, -CELLAR_DEPTH)
	layout.add_prop(&"stall_0", 1298, -CELLAR_DEPTH)
	layout.add_marker(&"stall_apothecary", 1298, -CELLAR_DEPTH)
	layout.add_prop(&"anvil", 1252, -CELLAR_DEPTH)
	layout.add_prop(&"stall_2", 1420, -CELLAR_DEPTH)
	layout.add_marker(&"collector", 1366, -CELLAR_DEPTH)
	# Debaixo da escada, o estoque.
	layout.add_prop(&"barrel", 1548, -CELLAR_DEPTH)
	layout.add_prop(&"crate", 1586, -CELLAR_DEPTH)
	layout.add_prop(&"sacks", 1630, -CELLAR_DEPTH)
	layout.add_prop(&"candles", 1664, -CELLAR_DEPTH)
	# Por cima, no pátio: a carroça de quem abastece as bancas e o poço.
	layout.add_prop(&"cart", 1400)
	layout.add_prop(&"well", 1490)


## A torre do portão fica na frente dos atores: quem sai some por baixo dela.
static func _exit(layout: MapLayout) -> void:
	layout.add_prop(&"brazier", 1722)
	layout.add_prop(&"gate_tower", LENGTH + 34.0, 0.0, true)


static func _scatter(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	for i: int in 50:
		layout.add_decal(SCATTER[rng.randi_range(0, SCATTER.size() - 1)], rng.randf_range(12.0, LENGTH - 12.0), rng.randf() < 0.5)
