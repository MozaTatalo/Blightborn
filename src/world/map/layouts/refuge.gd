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
## região), a rua dos lojistas (as bancas de Tobias, o ferreiro, de
## Matias, o comerciante, e da Abigail) e a torre do portão, que é a saída para a Estrada
## dos Enforcados.
##
## Pontos nomeados (ver [member MapLayout.markers]): [code]mission_board[/code],
## [code]campfire[/code], [code]shrine[/code], [code]collector[/code],
## [code]training[/code], [code]works[/code], [code]beacon[/code],
## [code]bell[/code], [code]banner[/code] e as bancas
## [code]stall_smith[/code] (Tobias) e [code]stall_merchant[/code] (Matias).

const LENGTH := 2336.0
## Centro do pátio: a fogueira grande, ao pé da torre de menagem.
const CAMP := 1262.0
## Centro da torre de menagem (8 peças de muro de largura). A muralha
## passa por trás dela: assim não sobra fresta de céu nas quinas.
const KEEP := 1248.0
const KEEP_FIRST := 35
const KEEP_LAST := 42
## A capela ocupa 3 peças do muro.
const CHAPEL := 944.0
const CHAPEL_FIRST := 28
const CHAPEL_LAST := 30
## O mural das missões, entre os dois braseiros (onde antes era a Brecha).
const BOARD := 1504.0
## Janelas e bandeirinhas da muralha: altura da base acima do chão (px).
const WINDOW_LIFT := 34.0
const PENNANT_LIFT := 44.0
## Onde ficam as bandeirinhas da muralha (x).
const WALL_PENNANTS: Array[float] = [1770.0]
## Tochas de parede (x), a altura delas e a da hera, que pende do alto do muro.
const WALL_TORCHES: Array[float] = [36.0, 256.0, 660.0, 1028.0]
const TORCH_LIFT := 56.0
const IVY_LIFT := 17.0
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


## A muralha: inteira de ponta a ponta, com ameias (algumas caídas). Passa
## por trás da torre e da capela, para não sobrar fresta de céu nas quinas.
## As janelas e bandeirinhas vão penduradas em pontos escolhidos à mão, onde
## nada do pátio as cobre.
static func _back_wall(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	for column: int in layout.block_columns():
		var hidden := (column >= KEEP_FIRST and column <= KEEP_LAST) or (column >= CHAPEL_FIRST and column <= CHAPEL_LAST)
		var roll := rng.randf()
		if hidden or roll < 0.58:
			layout.walls[column] = &"rampart_0"
		elif roll < 0.78:
			layout.walls[column] = &"rampart_2"
		elif roll < 0.90:
			layout.walls[column] = &"rampart_1"
		else:
			layout.walls[column] = &"rampart_3"
	# Encostado na muralha, atrás de tudo: o remendo de paliçada, a hera, a
	# árvore morta, o contraforte e a torre de vigia.
	layout.add_prop(&"dead_tree", 600)
	layout.add_prop(&"palisade_patch", 440)
	layout.add_prop(&"ivy", 776, IVY_LIFT)
	layout.add_prop(&"ivy", 1462, IVY_LIFT)
	layout.add_prop(&"buttress", 1886)
	layout.add_prop(&"watchtower", 2052)
	for x: float in WALL_PENNANTS:
		layout.add_prop(&"pennant", x, PENNANT_LIFT)
	for x: float in WALL_TORCHES:
		layout.add_prop(&"wall_torch", x, TORCH_LIFT)
	# A torre entra antes das peças do pátio: nada dele fica escondido atrás.
	layout.add_prop(&"keep", KEEP)
	layout.add_prop(&"keep_gate", KEEP)
	layout.add_prop(&"pennant", KEEP - 80, 38)
	layout.add_prop(&"pennant", KEEP + 80, 38)
	for offset: float in [-80.0, 0.0, 80.0]:
		layout.add_prop(&"window_lit" if offset < 0.0 else &"window_dark", KEEP + offset, 120)


## O bairro das barracas: onde se dorme (lona, trapo e o panelão de todo
## dia) e, logo ao lado, o que é trabalho: o treino, as obras e o sino.
static func _tents(layout: MapLayout) -> void:
	layout.add_prop(&"tent_b", 114)
	layout.add_prop(&"cauldron", 248)
	layout.add_marker(&"camp_pot", 248)
	layout.add_prop(&"pavilion", 356)
	layout.add_prop(&"tent", 528)
	layout.add_marker(&"camp_tents", 440)
	# A passagem para o Pátio de Treino, com as armas de quem treina.
	layout.add_prop(&"training_dummy_a", 632)
	layout.add_marker(&"training", 632)
	layout.add_prop(&"weapon_rack", 680)
	# O canteiro das obras da região: o que todos erguem juntos.
	layout.add_prop(&"crate_stack", 752)
	layout.add_prop(&"sacks", 800)
	layout.add_marker(&"works", 752)
	layout.add_prop(&"bell_frame", 846)
	layout.add_marker(&"bell", 846)


## A capela: a fachada com a rosácea, o altar à porta, a santa que ainda
## ouve e os mortos.
static func _chapel(layout: MapLayout) -> void:
	layout.add_prop(&"chapel_front", CHAPEL)
	layout.add_prop(&"altar", CHAPEL)
	layout.add_prop(&"candles", CHAPEL - 58)
	layout.add_prop(&"candles", CHAPEL + 58)
	layout.add_prop(&"statue", 1056)
	layout.add_marker(&"shrine", 1056)
	layout.add_prop(&"tombstones", 1124)


## O pátio ao pé da torre: a fogueira e tudo o que a região tem a dizer.
static func _courtyard(layout: MapLayout) -> void:
	layout.add_prop(&"campfire", CAMP)
	layout.add_marker(&"campfire", CAMP)
	layout.add_prop(&"bedroll", CAMP - 44)
	layout.add_prop(&"camp_table", CAMP + 50)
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
## parada de quem vai para a estrada: Tobias, o ferreiro, Matias, o
## comerciante, e a Abigail.
static func _market(layout: MapLayout) -> void:
	layout.add_prop(&"well", 1704)
	layout.add_prop(&"stall_1", 1806)
	layout.add_marker(&"stall_smith", 1806)
	layout.add_prop(&"stall_0", 1966)
	# A Abigail fica na frente da banca dos frascos; o Matias, na dos sacos.
	layout.add_marker(&"collector", 1966)
	layout.add_prop(&"stall_2", 2140)
	layout.add_marker(&"stall_merchant", 2140)
	layout.add_prop(&"cart", 2262)


## A torre do portão fica na frente dos atores: quem sai some por baixo dela.
static func _exit(layout: MapLayout) -> void:
	# A mesma peça que se vê do lado de fora, na Estrada.
	layout.add_prop(&"gate_tower_out", LENGTH + 42.0)


static func _scatter(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	for i: int in 64:
		layout.add_decal(SCATTER[rng.randi_range(0, SCATTER.size() - 1)], rng.randf_range(12.0, LENGTH - 12.0), rng.randf() < 0.5)
