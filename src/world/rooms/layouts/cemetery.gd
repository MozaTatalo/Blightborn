class_name Cemetery
extends RefCounted
## Sala "Cemitério": o cemitério do reino, fora dos muros, abaixo dos
## Arredores da Muralha. O povo do Refúgio chama só de Cemitério.
##
## Enterraram aqui quem ainda respirava, e agora a terra se mexe: as
## carcaças daqui levantam das covas (é o Coveiro trazendo os mortos de
## volta). É a sala mais leve do capítulo. Chega-se caindo pela vala dos
## Arredores, em cima de uma torre de tábuas e lajes no lado leste (limpa:
## é a chegada); sobe-se de volta por ela. No oeste, a saída para a Área do
## Coveiro, onde fica a fogueira da raid 1.
##
## Três trechos, da direita para a esquerda: as covas rasas (chão mexido,
## morrinhos), os jazigos (lajes de pedra a um andar, onde se luta por
## cima) e o caminho da capela, que leva ao Coveiro.

const SIZE := Vector2(2400.0, 468.0)
const TIER := 138.0
const STEP := RoomLayout.STEP
## Vão do teto: a vala dos Arredores, lá em cima.
const TOP_GAP := Vector2(2048.0, 2152.0)
const SCATTER: Array[StringName] = [
	&"bones_0", &"bones_1", &"bones_2", &"skull", &"weeds_0", &"weeds_1", &"weeds_2", &"pebbles_11", &"pebbles_12", &"ribs",
]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4111
	var room := RoomLayout.new()
	room.id = &"cemetery"
	room.title = "Cemitério"
	room.subtitle = "enterraram gente que ainda respirava"
	room.size = SIZE
	room.floor = &"soil"
	room.open_sky = true
	room.weather = &"fireflies"
	room.fog = 0.36
	room.vista = &"road"
	room.darkness = Color(0.52, 0.56, 0.66)

	# O chão: covas rasas em morrinhos e o caminho da capela, mais baixo.
	room.add_ground(0.0, SIZE.x)
	room.add_ground(1460.0, 1560.0, STEP)
	room.add_ground(1720.0, 1820.0, STEP)
	room.add_ground(560.0, 900.0, STEP)

	# A chegada: o que sobrou de um mausoléu debaixo da vala, três andares de
	# lajes de pedra em pilares (era um andaime de tábuas com lajes em
	# cima de esteio, que não tinha nada a ver com cemitério; pente fino
	# 2026-12-16). Continuam plataformas: sobe-se pulando por baixo.
	room.add_platform(1900.0, TIER, 400.0, &"ledge")
	room.add_platform(1960.0, TIER * 2.0, 280.0, &"ledge")
	room.add_platform(2038.0, TIER * 3.0, 124.0, &"ledge")
	room.add_hops(1860.0, 0.0, TIER, 1.0)
	room.add_ladder(2200.0, TIER, TIER * 2.0)
	room.add_hops(1990.0, TIER * 2.0, TIER * 3.0, 1.0)

	# Os jazigos: lajes de pedra a um andar, presas nas criptas.
	room.add_block(1080.0, TIER, 260.0)
	room.add_hops(1380.0, 0.0, TIER, -1.0)
	room.add_platform(620.0, STEP + TIER, 220.0, &"ledge")
	room.add_hops(940.0, STEP, STEP + TIER, -1.0)

	room.add_top_exit(&"top", TOP_GAP.x, TOP_GAP.y, &"hanged_road", &"grave_pit", "Arredores da Muralha")
	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, &"gravedigger_yard", &"east", "Área do Coveiro")

	# Poucos e espalhados: sala leve. A chegada e a saída oeste ficam limpas.
	room.add_pack(&"shallow_graves", &"husk",
			[Vector3(1500.0, STEP, 50.0), Vector3(1640.0, 0.0, 60.0), Vector3(1770.0, STEP, 40.0)])
	room.add_pack(&"vaults", &"husk",
			[Vector3(1150.0, TIER, 60.0), Vector3(1260.0, TIER, 50.0)])
	room.add_spawn(&"vaults_watcher", &"watcher", 1200.0, TIER, 40.0).pack = &"vaults"
	room.add_pack(&"vaults_floor", &"husk",
			[Vector3(1000.0, 0.0, 60.0), Vector3(1220.0, 0.0, 60.0)])
	room.add_pack(&"chapel_path", &"husk",
			[Vector3(700.0, STEP, 60.0), Vector3(420.0, 0.0, 70.0)])
	# ~4 Carcaças para 1 Vigia (Italo, 2026-12-08): o segundo guarda, do
	# beiral alto, o caminho da capela até a Área do Coveiro.
	room.add_spawn(&"chapel_watcher", &"watcher", 760.0, STEP + TIER, 50.0).pack = &"chapel_path"

	# Covas, cruzes e lápides; as criptas dos jazigos; a capela no oeste.
	room.add_prop(&"grave_cross", 2290.0)
	room.add_prop(&"tombstones", 2350.0)
	room.add_prop(&"corpse_peasant_b_mixed", 2200.0, 0.0, true)
	room.add_prop(&"corpse_elder_b_blood", 1390.0)
	room.add_prop(&"corpse_woman_b_arrow1", 2100.0, 0.0, true)
	room.add_prop(&"grave_tilted", 1500.0, STEP)
	room.add_prop(&"grave_cross", 1530.0, STEP)
	room.add_prop(&"grave_slab", 1610.0)
	room.add_prop(&"grave_tilted", 1690.0)
	room.add_prop(&"dead_tree_side", 1770.0, STEP)
	room.add_prop(&"tombstones", 1960.0)
	room.add_prop(&"candles", 2120.0, TIER * 2.0)
	# Achado: na ponta oeste do 2º andar do mausoléu, fora da descida.
	room.add_find(Finds.CLOTH, 1975.0, TIER * 2.0)
	room.add_prop(&"wall_mid_0", 1100.0)
	room.add_prop(&"wall_high_1", 1160.0)
	room.add_prop(&"wall_mid_2", 1260.0)
	room.add_prop(&"grave_slab", 1180.0, TIER)
	room.add_prop(&"candles", 1300.0, TIER)
	room.add_prop(&"skull_pile", 1040.0)
	room.add_prop(&"grave_cross", 940.0)
	room.add_prop(&"tombstones", 860.0, STEP)
	room.add_prop(&"dead_tree_1", 600.0, STEP)
	room.add_prop(&"stake_skull", 480.0)
	room.add_prop(&"grave_tilted", 360.0)
	room.add_prop(&"chapel_ruin", 236.0)
	room.add_prop(&"brazier", 120.0)
	room.scatter(rng, SCATTER, 12.0, 556.0, 10)
	room.scatter(rng, SCATTER, 560.0, 900.0, 6, STEP)
	room.scatter(rng, SCATTER, 904.0, 1456.0, 10)
	room.scatter(rng, SCATTER, 1564.0, 1716.0, 4)
	room.scatter(rng, SCATTER, 1824.0, SIZE.x - 12.0, 10)
	return room
