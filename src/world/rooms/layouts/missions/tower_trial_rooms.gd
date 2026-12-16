class_name TowerTrialRooms
extends RefCounted
## As salas da raid "Torre do Carrasco" (raid 2 do capítulo 1). A raid 1
## desce uma vala; esta sobe uma torre: as celas no térreo, o poço da
## escada, a sala onde ele pendura os "curados" e, no alto, a céu aberto, o
## cadafalso e o Carrasco.
##
## Regras do Italo que valem aqui: quantidade fixa de bichos, poucos Vigias
## (uns 20%), cerca de um terço das subidas por escada de mão e o resto no
## pulo, e nenhuma escada na sala do chefe.

const SCATTER: Array[StringName] = [
	&"pebbles_11", &"pebbles_12", &"bones_0", &"bones_1", &"bones_2", &"planks", &"skull", &"ribs",
]
const TIER := 138.0
const INSIDE := Color(0.6, 0.58, 0.64)
## O enforcado pendurado ([code]hanged_man[/code]) mede isto da ponta da corda aos pés.
const HANGED := 238.0


static func build(mission: MissionData, stage: int) -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5200 + stage
	match stage:
		0:
			return _cells(mission, stage, rng)
		1:
			return _climb(mission, stage, rng)
		2:
			return _ropes(mission, stage, rng)
		_:
			return _scaffold(mission, stage, rng)


static func _shell(mission: MissionData, stage: int, title: String, subtitle: String, size: Vector2,
		in_height: float = 0.0, out_height: float = 0.0) -> RoomLayout:
	var room := MissionRooms.frame(mission, stage, title, subtitle, size, in_height, out_height)
	room.floor = &"stone"
	room.darkness = INSIDE
	room.add_back_wall(0.0, 0.0, size.x, size.y)
	room.add_ground(0.0, size.x)
	return room


## 1: as celas. Um corredor comprido com uma galeria por cima; os presos
## que viraram carcaça ainda estão nas celas abertas.
static func _cells(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var size := Vector2(1800.0, 300.0)
	var room := _shell(mission, stage, "Celas", "quem esperava a corda esperou demais", size)
	# A galeria dos guardas: dois lances, com um vão no meio.
	room.add_platform(380.0, TIER, 420.0)
	room.add_hops(330.0, 0.0, TIER, 1.0)
	room.add_platform(1040.0, TIER, 420.0)
	room.add_ladder(1420.0, 0.0, TIER)
	MissionRooms.husks(room, [[300.0, 0.0, 50.0], [520.0, 0.0, 70.0], [560.0, TIER, 60.0], [760.0, 0.0, 60.0],
		[960.0, 0.0, 70.0], [1160.0, 0.0, 60.0], [1300.0, TIER, 60.0], [1520.0, 0.0, 60.0]])
	room.add_spawn(&"gallery_watcher_1", &"watcher", 700.0, TIER, 40.0)
	room.add_spawn(&"gallery_watcher_2", &"watcher", 1120.0, TIER, 40.0)
	room.add_prop(&"wall_torch", 110.0, 70.0)
	room.add_prop(&"weapon_rack", 200.0)
	# As celas: uma fila de grades debaixo de cada lance da galeria.
	for x: float in [520.0, 610.0, 700.0, 1090.0, 1180.0, 1270.0]:
		room.add_prop(&"cell_bars", x)
	room.add_prop(&"brazier", 262.0)
	room.add_prop(&"skull_pile", 860.0)
	room.add_prop(&"chopping_block", 930.0)
	room.add_prop(&"brazier", 1000.0)
	room.add_prop(&"barrel_broken", 1500.0)
	room.add_prop(&"candles", 560.0, TIER)
	room.add_prop(&"candles", 1180.0, TIER)
	room.add_prop(&"brazier", 1700.0)
	room.add_prop(&"wall_torch", 1640.0, 70.0)
	room.scatter(rng, SCATTER, 12.0, size.x - 12.0, 34)
	return room


## 2: a subida. O poço da escada da torre: entra-se embaixo e sai-se no
## alto, quatro andares acima. Três subidas no pulo, uma por escada de mão.
static func _climb(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var top := TIER * 4.0
	var size := Vector2(980.0, top + 150.0)
	var room := _shell(mission, stage, "Subida da Torre", "os degraus caíram; ele não precisa deles", size, 0.0, top)
	# O patamar da saída, maciço, no alto do lado leste.
	room.add_ground(800.0, size.x, top)
	# Andares em ziguezague, cada um com a beira livre para o seguinte.
	room.add_platform(240.0, TIER, 560.0)
	room.add_hops(180.0, 0.0, TIER, 1.0)
	room.add_platform(0.0, TIER * 2.0, 600.0)
	room.add_hops(740.0, TIER, TIER * 2.0, -1.0)
	room.add_platform(260.0, TIER * 3.0, 540.0)
	room.add_ladder(330.0, TIER * 2.0, TIER * 3.0)
	room.add_hops(620.0, TIER * 3.0, top, 1.0)
	MissionRooms.husks(room, [[480.0, 0.0, 70.0], [640.0, 0.0, 50.0], [420.0, TIER, 60.0], [640.0, TIER, 50.0],
		[160.0, TIER * 2.0, 50.0], [400.0, TIER * 2.0, 60.0], [520.0, TIER * 3.0, 60.0]])
	room.add_spawn(&"climb_watcher_1", &"watcher", 80.0, TIER * 2.0, 30.0)
	room.add_spawn(&"climb_watcher_2", &"watcher", 880.0, top, 30.0)
	room.add_prop(&"wall_torch", 120.0, 70.0)
	room.add_prop(&"cell_bars", 420.0)
	room.add_prop(&"skull_pile", 560.0)
	room.add_prop(&"brazier", 700.0)
	room.add_prop(&"gibbet", 520.0, TIER)
	room.add_prop(&"brazier", 60.0, TIER * 2.0)
	room.add_prop(&"brazier", 760.0, TIER * 3.0)
	room.add_prop(&"wall_torch", 300.0, TIER * 2.0 + 70.0)
	room.add_prop(&"candles", 700.0, TIER * 3.0)
	room.add_prop(&"brazier", 900.0, top)
	room.scatter(rng, SCATTER, 12.0, 790.0, 14)
	return room


## 3: a sala das cordas. Onde ele pendura quem "curou". Os que já voltaram
## andam embaixo dos que ainda não.
static func _ropes(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var size := Vector2(1700.0, HANGED + 34.0)
	var room := _shell(mission, stage, "Sala das Cordas", "ele chama isto de enfermaria", size)
	# Um estrado no meio e duas passarelas baixas: quase tudo no chão.
	room.add_ground(700.0, 1000.0, RoomLayout.STEP)
	room.add_platform(300.0, TIER, 300.0)
	room.add_hops(250.0, 0.0, TIER, 1.0)
	room.add_platform(1100.0, TIER, 300.0)
	room.add_hops(1450.0, 0.0, TIER, -1.0)
	MissionRooms.husks(room, [[280.0, 0.0, 50.0], [440.0, 0.0, 70.0], [450.0, TIER, 60.0], [620.0, 0.0, 50.0],
		[780.0, RoomLayout.STEP, 50.0], [920.0, RoomLayout.STEP, 50.0], [1080.0, 0.0, 60.0], [1240.0, 0.0, 70.0],
		[1380.0, 0.0, 60.0], [1540.0, 0.0, 50.0]])
	room.add_spawn(&"ropes_watcher_1", &"watcher", 1250.0, TIER, 40.0)
	room.add_spawn(&"ropes_watcher_2", &"watcher", 850.0, RoomLayout.STEP, 30.0)
	room.add_prop(&"wall_torch", 110.0, 70.0)
	# Os "curados": pendurados do teto, com os pés a um palmo do chão.
	var flip := false
	for x: float in [180.0, 640.0, 700.0, 1040.0, 1090.0, 1560.0]:
		room.add_prop(&"hanged_man", x, size.y - HANGED, flip)
		flip = not flip
	room.add_prop(&"brazier", 70.0)
	room.add_prop(&"brazier", 1630.0)
	room.add_prop(&"chopping_block", 850.0, RoomLayout.STEP)
	room.add_prop(&"candles", 760.0, RoomLayout.STEP)
	room.add_prop(&"candles", 940.0, RoomLayout.STEP)
	room.add_prop(&"skull_pile", 660.0)
	room.add_prop(&"wall_torch", 1620.0, 70.0)
	room.scatter(rng, SCATTER, 12.0, 690.0, 16)
	room.scatter(rng, SCATTER, 1010.0, size.x - 12.0, 16)
	return room


## 4: o cadafalso. O alto da torre, a céu aberto. Sem escada (regra de sala
## de chefe): só dois estrados baixos para fugir do machado.
static func _scaffold(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var size := Vector2(1300.0, 360.0)
	var room := MissionRooms.frame(mission, stage, "Cadafalso", "o Carrasco julga quem sobe", size)
	room.floor = &"stone"
	room.open_sky = true
	room.vista = &"high"
	room.horizon_lift = 40.0
	room.darkness = Color(0.52, 0.52, 0.64)
	room.add_ground(0.0, size.x)
	room.add_platform(300.0, 54.0, 140.0)
	room.add_platform(860.0, 54.0, 140.0)
	room.add_boss(&"executioner", &"executioner", "O Carrasco", 980.0)
	# Os condenados: pendurados nas forcas desde o começo. A Sentença solta os
	# que ainda pendem (caem, levantam e vêm); matar um na corda antes disso
	# é um a menos na hora do chamado.
	room.add_hanged(&"sentenced_0", &"husk", 220.0)
	room.add_hanged(&"sentenced_1", &"husk", 520.0)
	room.add_hanged(&"sentenced_2", &"husk", 780.0, true)
	room.add_hanged(&"sentenced_3", &"husk", 1160.0)
	room.add_prop(&"brazier", 80.0)
	room.add_prop(&"gallows_lever", 600.0)
	room.add_prop(&"chopping_block", 680.0)
	# A forca do próprio Carrasco: ele espera pendurado nela (a corda do
	# sprite fica 12 px à esquerda dos pés; a argola, 60 px do meio da peça).
	room.add_prop(&"gallows_tall", 1028.0, 0.0, true)
	room.add_prop(&"brazier", 1220.0)
	room.scatter(rng, SCATTER, 12.0, size.x - 12.0, 18)
	return room
