class_name RefugeLayout
extends RefCounted
## Layout "O Refúgio": o castelo que os sobreviventes tomaram (lobby), em
## plataforma de lado. É o único lugar seguro: não há inimigos aqui.
##
## Uma muralha com ameias de 73 peças, tudo no térreo (o andaime de vigia e
## a escada saíram a pedido do Italo em 2026-12-04). Da esquerda para a
## direita: o bairro das barracas, a passagem para o Pátio de Treino, o
## canteiro das obras e o sino de alarme, a capela com a santa (talentos), o
## pátio da torre de menagem (fogueira grande e estandarte), o mural das
## missões entre dois braseiros, o farol da praga (que mostra o estado da
## região), a rua dos lojistas (a banca da Abigail e as
## bancas ainda sem dono) e a torre do portão, que é a saída para a Estrada
## dos Enforcados.
##
## Pontos nomeados (ver [member MapLayout.markers]): [code]mission_board[/code],
## [code]campfire[/code], [code]shrine[/code], [code]collector[/code],
## [code]training[/code], [code]works[/code], [code]beacon[/code],
## [code]bell[/code], [code]banner[/code] e as bancas
## sem dono [code]stall_apothecary[/code] e [code]stall_smith[/code].

const LENGTH := 2336.0
## Centro do pátio: a fogueira grande, ao pé da torre de menagem.
const CAMP := 1262.0
## Centro da torre de menagem (6 peças de muro).
const KEEP := 1248.0
const KEEP_FIRST := 36
const KEEP_LAST := 41
## A capela ocupa 3 peças do muro.
const CHAPEL := 944.0
const CHAPEL_FIRST := 28
const CHAPEL_LAST := 30
## O mural das missões, entre os dois braseiros (onde antes era a Brecha).
const BOARD := 1504.0
## Janelas e bandeirinhas da muralha: altura da base acima do chão e o vão
## mínimo entre duas delas (px).
const WINDOW_LIFT := 34.0
const PENNANT_LIFT := 44.0
const DETAIL_GAP := 72.0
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
	_tents(layout)
	_chapel(layout)
	_courtyard(layout)
	_gate(layout)
	_market(layout)
	_exit(layout)
	_scatter(layout, rng)
	return layout


## A muralha: quase inteira, com ameias. Onde caiu, fecharam com paliçada.
static func _back_wall(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	var last_detail := -DETAIL_GAP
	for column: int in layout.block_columns():
		if column >= KEEP_FIRST and column <= KEEP_LAST:
			continue  # a torre de menagem
		if column >= CHAPEL_FIRST and column <= CHAPEL_LAST:
			continue  # a empena da capela
		var roll := rng.randf()
		var x := (column + 0.5) * MapLayout.BLOCK
		if roll < 0.52:
			layout.walls[column] = &"rampart_0"
		elif roll < 0.68:
			layout.walls[column] = &"rampart_2"
		elif roll < 0.80:
			layout.walls[column] = &"rampart_1"
			# Janela na muralha, no tamanho de gente; nunca duas coladas.
			if x - last_detail >= DETAIL_GAP:
				layout.add_prop(&"window_lit" if rng.randf() < 0.5 else &"window_dark", x, WINDOW_LIFT)
				last_detail = x
		elif roll < 0.90:
			layout.walls[column] = &"rampart_3"
			if x - last_detail >= DETAIL_GAP:
				layout.add_prop(&"pennant", x, PENNANT_LIFT)
				last_detail = x
		elif roll < 0.96:
			layout.add_wall(column, &"wall_high", rng.randi_range(0, 2))
		else:
			layout.walls[column] = &"palisade_u_%d" % rng.randi_range(0, 1)


## O bairro das barracas: onde se dorme (lona, trapo e o panelão de todo
## dia) e, logo ao lado, o que é trabalho: o treino, as obras e o sino.
static func _tents(layout: MapLayout) -> void:
	layout.add_prop(&"tent_b", 114)
	layout.add_prop(&"pavilion", 356)
	layout.add_prop(&"cauldron", 248)
	layout.add_marker(&"camp_pot", 248)
	layout.add_prop(&"tent", 528)
	layout.add_marker(&"camp_tents", 440)
	# A passagem para o Pátio de Treino.
	layout.add_prop(&"stake_skull", 632)
	layout.add_marker(&"training", 632)
	layout.add_prop(&"laundry", 692)
	# O canteiro das obras da região: o que todos erguem juntos.
	layout.add_prop(&"crate", 734)
	layout.add_prop(&"barrel", 758)
	layout.add_prop(&"sacks", 784)
	layout.add_marker(&"works", 758)
	layout.add_prop(&"bell_frame", 838)
	layout.add_marker(&"bell", 838)


## A capela: o altar debaixo do vitral, a santa que ainda ouve e os mortos.
static func _chapel(layout: MapLayout) -> void:
	layout.add_prop(&"chapel_wall", CHAPEL)
	layout.add_prop(&"altar", CHAPEL)
	layout.add_prop(&"candles", CHAPEL - 58)
	layout.add_prop(&"candles", CHAPEL + 58)
	layout.add_prop(&"statue", 1066)
	layout.add_marker(&"shrine", 1066)
	layout.add_prop(&"grave_cross", 1126)


## O pátio ao pé da torre: a fogueira e tudo o que a região tem a dizer.
static func _courtyard(layout: MapLayout) -> void:
	layout.add_prop(&"keep", KEEP)
	# O portão trancado da torre, com mais que o dobro da altura do herói,
	# as bandeirinhas ao lado dele e as janelas do andar de cima.
	layout.add_prop(&"keep_gate", KEEP)
	layout.add_prop(&"pennant", KEEP - 68, 34)
	layout.add_prop(&"pennant", KEEP + 68, 34)
	layout.add_prop(&"window_lit", KEEP - 52, 106)
	layout.add_prop(&"window_dark", KEEP, 106)
	layout.add_prop(&"window_dark", KEEP + 50, 100)
	layout.add_prop(&"campfire", CAMP)
	layout.add_marker(&"campfire", CAMP)
	layout.add_prop(&"bedroll", CAMP - 44)
	layout.add_prop(&"banner_furled", 1372)
	layout.add_marker(&"banner", 1372)
	layout.add_prop(&"beacon", 1636)
	layout.add_marker(&"beacon", 1636)


## O mural das missões e dos Sinais de Socorro, vigiado por dois braseiros.
static func _gate(layout: MapLayout) -> void:
	layout.add_prop(&"war_board", BOARD)
	layout.add_marker(&"mission_board", BOARD)
	layout.add_prop(&"brazier", BOARD - 84)
	layout.add_prop(&"brazier", BOARD + 84)


## A rua dos lojistas, no térreo, entre o mural e a saída: é a última
## parada de quem vai para a estrada. A banca da Abigail e as bancas ainda
## sem dono, à espera de quem as ocupe.
static func _market(layout: MapLayout) -> void:
	layout.add_prop(&"well", 1704)
	layout.add_prop(&"stall_1", 1806)
	layout.add_marker(&"stall_smith", 1806)
	layout.add_prop(&"stall_0", 1966)
	layout.add_marker(&"stall_apothecary", 1966)
	layout.add_prop(&"stall_2", 2140)
	layout.add_marker(&"collector", 2056)
	layout.add_prop(&"cart", 2262)


## A torre do portão fica na frente dos atores: quem sai some por baixo dela.
static func _exit(layout: MapLayout) -> void:
	layout.add_prop(&"gate_tower", LENGTH + 34.0, 0.0, true)


static func _scatter(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	for i: int in 64:
		layout.add_decal(SCATTER[rng.randi_range(0, SCATTER.size() - 1)], rng.randf_range(12.0, LENGTH - 12.0), rng.randf() < 0.5)
