class_name RefugeLayout
extends RefCounted
## Layout "O Refúgio": o acampamento seguro onde o herói começa (lobby), em
## plataforma de lado.
##
## Um pátio murado de 28 peças, menor e mais inteiro que a arena. Da
## esquerda para a direita:
## - a santa, com velas que alguém ainda acende, e as covas dos que não voltaram;
## - as barracas;
## - a fogueira e os sacos de dormir (o pouco de calor que sobrou);
## - a Brecha, o arco tomado pela praga no muro do fundo, que leva à arena;
## - as provisões contadas (com um andaime de vigia), a negociante e o poço;
## - a ponta direita, sem torre: a saída para a Estrada dos Enforcados.
##
## Não há inimigos aqui: é onde se experimenta o pulo e a classe. Pontos
## nomeados: [code]&"arena_gate"[/code] (em frente à Brecha),
## [code]&"campfire"[/code], [code]&"shrine"[/code],
## [code]&"collector"[/code] (onde a negociante fica) e
## [code]&"training"[/code] (a passagem para o Pátio de Treino).

const LENGTH := 896.0
## Peças do muro do fundo ocupadas pelo arco da Brecha (4 peças).
const GATE_FIRST := 15
const GATE_LAST := 18
const CAMP := 310.0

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
	_gate(layout)
	_shrine(layout)
	_tents(layout)
	_camp(layout)
	_supplies(layout)
	_scatter(layout, rng)
	return layout


## Muro alto e quase inteiro: é o que ainda segura a praga do lado de fora.
static func _back_wall(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	for column: int in layout.block_columns():
		if column >= GATE_FIRST and column <= GATE_LAST:
			continue  # o arco da Brecha ocupa estas peças
		var roll := rng.randf()
		var piece: StringName = &"wall_full" if roll < 0.6 else (&"wall_high" if roll < 0.9 else &"wall_mid")
		layout.add_wall(column, piece, rng.randi_range(0, 2))


## A Brecha: o arco, os braseiros que a vigiam e a praga vazando por baixo.
static func _gate(layout: MapLayout) -> void:
	var gate := (GATE_FIRST + GATE_LAST + 1) * 0.5 * MapLayout.BLOCK
	layout.add_prop(&"gate_arch", gate)
	layout.add_marker(&"arena_gate", gate)
	layout.add_prop(&"brazier", gate - 84)
	layout.add_prop(&"brazier", gate + 84)
	layout.add_prop(&"stake_skull", gate + 112)
	layout.add_prop(&"blight_small", gate - 52)


static func _shrine(layout: MapLayout) -> void:
	layout.add_prop(&"statue", 40)
	layout.add_marker(&"shrine", 52)
	layout.add_prop(&"candles", 72)
	layout.add_prop(&"candles", 16)
	layout.add_prop(&"grave_cross", 104)
	layout.add_prop(&"grave_slab", 132)


static func _tents(layout: MapLayout) -> void:
	layout.add_prop(&"tent", 172)
	layout.add_prop(&"tent", 240)
	layout.add_prop(&"barrel_broken", 207)


static func _camp(layout: MapLayout) -> void:
	layout.add_prop(&"dead_tree_1", 404)
	layout.add_prop(&"stump", CAMP - 44)
	layout.add_prop(&"bedroll", CAMP + 40)
	layout.add_prop(&"campfire", CAMP)
	layout.add_marker(&"campfire", CAMP)
	# O canteiro das obras da região: o que todos erguem juntos.
	layout.add_prop(&"crate", 510)
	layout.add_prop(&"barrel", 536)
	layout.add_marker(&"works", 520)


## O que resta para comer e beber: pouco, e contado.
static func _supplies(layout: MapLayout) -> void:
	layout.add_prop(&"crate", 742)
	layout.add_prop(&"crate", 770)
	layout.add_prop(&"barrel", 804)
	layout.add_prop(&"well", 846)
	layout.add_platform(736.0, 54.0, 128.0)
	layout.add_prop(&"barrel", 760, 54.0)
	layout.add_prop(&"candles", 840, 54.0)
	layout.add_marker(&"collector", 700)
	# A passagem para o Pátio de Treino, entre a Brecha e as provisões.
	layout.add_prop(&"stake_skull", 648)
	layout.add_marker(&"training", 640)


static func _scatter(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	for i: int in 26:
		layout.add_decal(SCATTER[rng.randi_range(0, SCATTER.size() - 1)], rng.randf_range(12.0, LENGTH - 12.0), rng.randf() < 0.5)
