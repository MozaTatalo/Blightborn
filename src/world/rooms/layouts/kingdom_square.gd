class_name KingdomSquare
extends RefCounted
## Sala "Praça do Reino": o largo no fim da rua das Casas do Reino, ao pé
## das Escadarias do Castelo. Plana e larga, para os bandos grandes e para os
## eventos da região (plano em docs/04_Sistemas/Mapa Metroidvania.md).
##
## De oeste para leste: a feira queimada, a arcada (o passeio de cima é o
## caminho dos Vigias), o chafariz seco com o rei sem cabeça (a bacia é um
## degrau onde se luta), o largo aberto, o andaime da igreja e a igreja
## fechada. A saída do leste sobe as Escadarias.

const SIZE := Vector2(2800.0, 480.0)
## A arcada: duas peças de três arcos encostadas, com o passeio em cima.
const ARCADE_X := 660.0
const ARCADE_W := 371.0
const ARCADE_TOP := 137.0
## O chafariz: meio e altura da borda da bacia (onde se pisa).
const FOUNTAIN := 1640.0
const BASIN := 55.0
const BASIN_W := 186.0
## A igreja e o andaime de reparo ao lado dela.
const CHURCH := 2470.0
const SCAFFOLD := Vector2(2236.0, 124.0)
const TIER := 138.0
const SCATTER: Array[StringName] = [
	&"pebbles_11", &"pebbles_12", &"planks", &"bones_0", &"pebbles_11", &"skull", &"bones_2",
]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4150
	var room := RoomLayout.new()
	room.id = &"kingdom_square"
	room.title = "Praça do Reino"
	room.subtitle = "o rei ainda está no chafariz. a cabeça, não"
	room.size = SIZE
	room.floor = &"earth"
	room.open_sky = true
	room.vista = &"town"
	room.darkness = Color(0.56, 0.58, 0.68)
	room.add_ground(0.0, SIZE.x)

	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, &"kingdom_houses", &"east", "Casas do Reino")
	room.add_side_exit(&"east", RoomExit.Edge.RIGHT, 0.0, &"castle_stairs", &"west", "Escadarias do Castelo")
	room.add_prop(&"gate_tower", SIZE.x, 0.0)
	room.add_gateway(&"east")

	# A arcada: o passeio de cima (o desenho já tem a cornija) e uma laje de
	# pedra em cada ponta para subir no pulo.
	var arcade_end := ARCADE_X + ARCADE_W * 2.0
	room.add_prop(&"arcade", ARCADE_X + ARCADE_W * 0.5)
	room.add_prop(&"arcade", ARCADE_X + ARCADE_W * 1.5, 0.0, true)
	room.add_platform(ARCADE_X + 4.0, ARCADE_TOP, ARCADE_W * 2.0 - 8.0, &"roof")
	room.add_hops(ARCADE_X - 100.0, 0.0, ARCADE_TOP, 1.0)
	room.add_hops(arcade_end + 100.0, 0.0, ARCADE_TOP, -1.0)

	# O chafariz: a borda da bacia é um degrau (de um lado e do outro do rei).
	room.add_prop(&"fountain_king", FOUNTAIN)
	room.add_platform(FOUNTAIN - BASIN_W * 0.5, BASIN, BASIN_W, &"roof")

	# O andaime de reparo da igreja: tábuas na altura de um andar, subidas
	# pela escada de mão; dali o Vigia cobre o largo.
	room.add_platform(SCAFFOLD.x, TIER, SCAFFOLD.y)
	room.add_ladder(SCAFFOLD.x + 18.0, 0.0, TIER)
	room.add_prop(&"church_front", CHURCH)

	# Os bandos: a feira, debaixo da arcada, o passeio, o chafariz, o largo e
	# a porta da igreja. Bandos grandes: aqui é onde a praga se junta.
	room.add_pack(&"market", &"husk",
			[Vector3(160.0, 0.0, 60.0), Vector3(280.0, 0.0, 60.0), Vector3(400.0, 0.0, 60.0),
			Vector3(470.0, 0.0, 40.0), Vector3(520.0, 0.0, 40.0)])
	room.add_pack(&"under_arcade", &"husk",
			[Vector3(760.0, 0.0, 60.0), Vector3(900.0, 0.0, 60.0), Vector3(1040.0, 0.0, 60.0),
			Vector3(1180.0, 0.0, 60.0), Vector3(1300.0, 0.0, 50.0)])
	room.add_pack(&"arcade_top", &"husk",
			[Vector3(840.0, ARCADE_TOP, 50.0), Vector3(1060.0, ARCADE_TOP, 50.0), Vector3(1240.0, ARCADE_TOP, 50.0)])
	room.add_pack(&"fountain", &"husk",
			[Vector3(FOUNTAIN - 60.0, BASIN, 20.0), Vector3(FOUNTAIN + 60.0, BASIN, 20.0),
			Vector3(1480.0, 0.0, 50.0), Vector3(1540.0, 0.0, 40.0), Vector3(1760.0, 0.0, 40.0),
			Vector3(1820.0, 0.0, 50.0)])
	room.add_pack(&"square", &"husk",
			[Vector3(1920.0, 0.0, 70.0), Vector3(2000.0, 0.0, 70.0), Vector3(2080.0, 0.0, 70.0),
			Vector3(2160.0, 0.0, 60.0), Vector3(2240.0, 0.0, 60.0)])
	room.add_pack(&"church", &"husk", [Vector3(2420.0, 0.0, 50.0), Vector3(2560.0, 0.0, 50.0)])
	# Vigias: dois no passeio da arcada, um na bacia do chafariz, um no andaime.
	room.add_spawn(&"arcade_watcher_w", &"watcher", 760.0, ARCADE_TOP, 30.0).pack = &"arcade_top"
	room.add_spawn(&"arcade_watcher_e", &"watcher", 1350.0, ARCADE_TOP, 30.0).pack = &"arcade_top"
	room.add_spawn(&"fountain_watcher", &"watcher", FOUNTAIN + 30.0, BASIN, 10.0).pack = &"fountain"
	room.add_spawn(&"scaffold_watcher", &"watcher", SCAFFOLD.x + 80.0, TIER, 30.0).pack = &"square"
	# Saqueadores na feira: o que sobrou das bancas ainda vale alguma coisa.
	room.add_raider(&"square_raider_1", 300.0)
	room.add_raider(&"square_raider_2", 430.0, 0.0, 60.0)
	room.add_raider(&"square_raider_3", 2000.0, 0.0, 80.0, true)

	# A feira queimada: bancas largadas, caixotes, quem não fugiu.
	room.add_prop(&"brazier", 40.0)
	room.add_prop(&"stall_1", 170.0)
	room.add_prop(&"stall_0", 340.0, 0.0, true)
	room.add_prop(&"crate_stack", 450.0)
	room.add_prop(&"barrel_broken", 494.0)
	room.add_prop(&"corpse_peasant_b_mixed", 250.0)
	room.add_prop(&"corpse_smith_a_blood", 420.0, 0.0, true)
	# Debaixo da arcada e em volta do chafariz.
	room.add_prop(&"corpse_woman_a_arrow2", 980.0)
	room.add_prop(&"sacks", 1120.0)
	room.add_prop(&"corpse_guard_a_mixed", 1500.0, 0.0, true)
	room.add_prop(&"corpse_elder_b_blood", 1790.0)
	# O largo e a igreja: braseiros dos que ainda tentaram rezar.
	room.add_prop(&"corpse_washer_b_arrow1", 2060.0, 0.0, true)
	room.add_prop(&"brazier", 2350.0)
	room.add_prop(&"brazier", 2600.0)
	room.add_prop(&"rubble_1", 2660.0)
	room.scatter(rng, SCATTER, 12.0, SIZE.x - 140.0, 30)
	return room
