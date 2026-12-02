class_name RuinedCourtyard
extends RefCounted
## Layout "Pátio em Ruínas": a arena das ondas, em plataforma de lado.
##
## Um pátio comprido de 40 peças de muro, que a praga vem derrubando. Da
## esquerda para a direita:
## - a capela: altar, santa e velas;
## - a colunata, com um trecho de muro caído remendado com paliçada e o
##   primeiro andaime;
## - o centro: o círculo de giz onde a Brecha de volta abre;
## - o poço, o que sobrou das provisões e o segundo andaime;
## - o cemitério e, no canto, a praga tomando conta.
##
## Os andaimes são o respiro: dá para subir, mas as carcaças sobem atrás.
## Ponto nomeado: [code]&"return_breach"[/code].

const LENGTH := 1280.0
## Altura dos andaimes (o pulo do herói sobe ~70 px).
const LEDGE := 54.0

const SCATTER: Array[StringName] = [
	&"pebbles_11", &"pebbles_12", &"pebbles_11", &"bones_0", &"bones_1", &"bones_2", &"bones_2", &"skull",
	&"ribs", &"weeds_0", &"weeds_1", &"weeds_2", &"weeds_1", &"planks", &"sword_broken", &"shield_broken",
]


static func build(layout_seed: int) -> MapLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = layout_seed
	var layout := MapLayout.new()
	layout.length = LENGTH
	layout.floor = &"stone"
	layout.hero_start = LENGTH * 0.5 - 70.0
	_back_wall(layout, rng)
	_chapel(layout)
	_colonnade(layout)
	_center(layout)
	_stores(layout)
	_graveyard(layout, rng)
	_blight(layout)
	_scatter(layout, rng)
	return layout


## Muro do fundo: alto na capela, cada vez mais roído para a direita, com
## dois trechos caídos (paliçada no primeiro, tocos no segundo).
static func _back_wall(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	var ladder: Array[StringName] = [&"wall_stub", &"wall_low", &"wall_mid", &"wall_high", &"wall_full"]
	for column: int in layout.block_columns():
		if column >= 13 and column <= 15:
			layout.walls[column] = StringName("palisade_u_%s" % ["0", "broken", "1"][column - 13])
			continue
		if column >= 29 and column <= 30:
			layout.add_wall(column, &"wall_stub", rng.randi_range(0, 2))
			continue
		var decay := float(column) / layout.block_columns()
		var level := 4.6 - decay * 2.2 - rng.randf() * 1.6
		# Junto de um trecho caído o muro desce em degraus.
		var to_gap := mini(mini(absi(column - 13), absi(column - 15)), mini(absi(column - 29), absi(column - 30)))
		level = minf(level, 0.8 + to_gap * 1.3)
		layout.add_wall(column, ladder[clampi(roundi(level), 0, ladder.size() - 1)], rng.randi_range(0, 2))


static func _chapel(layout: MapLayout) -> void:
	layout.add_prop(&"statue", 64)
	layout.add_prop(&"altar", 160)
	layout.add_prop(&"candles", 112)
	layout.add_prop(&"candles", 212)
	layout.add_prop(&"skull_pile", 262)
	layout.add_prop(&"brazier", 226)
	layout.add_prop(&"stake_skull", 22)


static func _colonnade(layout: MapLayout) -> void:
	layout.add_prop(&"pillar", 320)
	layout.add_prop(&"pillar_broken_0", 404)
	layout.add_prop(&"rubble_1", 448)
	layout.add_prop(&"pillar_broken_1", 520)
	layout.add_platform(336.0, LEDGE, 160.0)
	layout.add_prop(&"brazier", 372, LEDGE)


## O círculo de giz e os braseiros que o vigiam.
static func _center(layout: MapLayout) -> void:
	var center := LENGTH * 0.5
	layout.add_marker(&"return_breach", center, 2.0)
	layout.add_prop(&"brazier", center - 78)
	layout.add_prop(&"brazier", center + 78)
	layout.add_prop(&"pillar", 600)
	layout.add_prop(&"gibbet", 684)


static func _stores(layout: MapLayout) -> void:
	layout.add_prop(&"well", 742)
	layout.add_prop(&"crate", 806)
	layout.add_prop(&"barrel", 868)
	layout.add_prop(&"barrel_broken", 894)
	layout.add_prop(&"statue_broken", 1002)
	layout.add_platform(780.0, LEDGE, 192.0)
	layout.add_prop(&"brazier", 934, LEDGE)
	layout.add_prop(&"crate", 800, LEDGE)


static func _graveyard(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	var stones: Array[StringName] = [&"grave_cross", &"grave_slab", &"grave_tilted", &"grave_slab"]
	layout.add_prop(&"dead_tree_0", 984)
	layout.add_prop(&"dead_tree_1", 1216)
	for i: int in 5:
		layout.add_prop(stones[rng.randi_range(0, 3)], 1036.0 + i * 34.0)
	layout.add_prop(&"brazier", 1168)
	layout.add_prop(&"stump", 1100)
	layout.add_prop(&"stake_body", 1256)


static func _blight(layout: MapLayout) -> void:
	layout.add_prop(&"blight_large", 1206)
	layout.add_prop(&"blight_medium", 1136)
	layout.add_prop(&"blight_small", 1062)


static func _scatter(layout: MapLayout, rng: RandomNumberGenerator) -> void:
	for i: int in 46:
		layout.add_decal(SCATTER[rng.randi_range(0, SCATTER.size() - 1)], rng.randf_range(12.0, LENGTH - 12.0), rng.randf() < 0.5)
