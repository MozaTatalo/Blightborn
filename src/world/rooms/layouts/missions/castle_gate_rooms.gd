class_name CastleGateRooms
extends RefCounted
## As salas da raid "Portão do Castelo" (raid 3 do capítulo 1), que tomou o
## lugar da raid antiga da nave. Sai da Frente do Portão e atravessa a
## defesa do castelo: a ponte, o fosso, a casa da guarda, o corredor das
## lanças e, no fim, o portão de dentro com o Colosso de guarda.
##
## Regras do Italo que valem aqui: quantidade fixa de bichos, poucos Vigias
## (uns 20%), cerca de um terço das subidas por escada de mão e o resto no
## pulo, nenhuma escada na sala do chefe, lajes a céu aberto com pilar.
##
## O chefe é o Colosso do Portão ([code]colossus_gate.tscn[/code]): guardas
## fundidos ao portão levadiço. Na metade da vida arranca o portão das costas
## e passa a usá-lo de escudo (ideia do Italo): de frente nada passa, então o
## grupo flanqueia ou pula por cima; o aríete crava na parede e abre as
## costas; o portão batido no chão solta uma onda e abre a guarda.
## Os cabrestantes da casa da guarda ainda não são objetivo (o PixelLab não
## deu um de lado em 2 gerações); a sala abre ao ser limpa, como as outras.

const SCATTER: Array[StringName] = [
	&"pebbles_11", &"pebbles_12", &"bones_0", &"bones_1", &"bones_2", &"planks", &"skull", &"ribs",
]
const MOAT: Array[StringName] = [&"bones_0", &"bones_1", &"bones_2", &"ribs", &"skull", &"pebbles_11", &"weeds_0"]
const TIER := 138.0
## O piso entre as ameias da [code]tower_hoarding[/code].
const TOWER_TOP := 145.0
const STEP := RoomLayout.STEP
const OUTSIDE := Color(0.58, 0.6, 0.7)
const INSIDE := Color(0.56, 0.55, 0.64)


static func build(mission: MissionData, stage: int) -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5400 + stage
	match stage:
		0:
			return _bridge(mission, stage, rng)
		1:
			return _moat(mission, stage, rng)
		2:
			return _guardhouse(mission, stage, rng)
		3:
			return _spears(mission, stage, rng)
		_:
			return _gate(mission, stage, rng)


static func _outside(mission: MissionData, stage: int, title: String, subtitle: String, size: Vector2,
		in_height: float = 0.0, out_height: float = 0.0) -> RoomLayout:
	var room := MissionRooms.frame(mission, stage, title, subtitle, size, in_height, out_height)
	room.floor = &"stone"
	room.open_sky = true
	room.vista = &"high"
	room.horizon_lift = 60.0
	room.darkness = OUTSIDE
	return room


static func _inside(mission: MissionData, stage: int, title: String, subtitle: String, size: Vector2,
		in_height: float = 0.0, out_height: float = 0.0) -> RoomLayout:
	var room := MissionRooms.frame(mission, stage, title, subtitle, size, in_height, out_height)
	room.floor = &"stone"
	room.darkness = INSIDE
	room.add_back_wall(0.0, 0.0, size.x, size.y)
	room.add_ground(0.0, size.x)
	return room


## 1: a ponte. Comprida e plana, com uma barricada de carroça no meio e as
## duas guaritas da ponte (a de cá e a de lá) com um Vigia cada.
static func _bridge(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var size := Vector2(1700.0, 420.0)
	var room := _outside(mission, stage, "A Ponte", "a ponte desceu uma vez e não subiu mais", size)
	# Ponte de verdade: tabuleiro fino com arcos, e o fosso lá embaixo pelos vãos.
	room.add_bridge(0.0, size.x, 18.0, 170.0)
	# A barricada: um degrau de pedra caída que se sobe no pulo.
	room.add_block(780.0, STEP, 120.0, STEP)
	# As guaritas: o Vigia fica no alto da torre, entre as ameias (o desenho
	# já tem o piso); sobe-se por lajes do lado de dentro da ponte.
	room.add_prop(&"tower_hoarding", 380.0)
	room.add_platform(340.0, TOWER_TOP, 100.0, &"roof")
	room.add_hops(600.0, 0.0, TOWER_TOP, -1.0)
	room.add_prop(&"tower_hoarding", 1330.0, 0.0, true)
	room.add_platform(1270.0, TOWER_TOP, 100.0, &"roof")
	room.add_hops(1060.0, 0.0, TOWER_TOP, 1.0)
	MissionRooms.husks(room, [[200.0, 0.0, 50.0], [560.0, 0.0, 70.0], [680.0, 0.0, 60.0], [840.0, STEP, 40.0],
		[1000.0, 0.0, 70.0], [1120.0, 0.0, 60.0], [1240.0, 0.0, 50.0], [1560.0, 0.0, 60.0]])
	room.add_spawn(&"bridge_watcher_w", &"watcher", 390.0, TOWER_TOP, 20.0)
	room.add_spawn(&"bridge_watcher_e", &"watcher", 1320.0, TOWER_TOP, 20.0)
	room.add_prop(&"brazier", 70.0)
	room.add_prop(&"corpse_guard_a_arrow1", 230.0)
	room.add_prop(&"cart", 740.0, 0.0, true)
	room.add_prop(&"crate_stack", 940.0)
	room.add_prop(&"corpse_guard_b_mixed", 990.0, 0.0, true)
	room.add_prop(&"banner_war", 1480.0)
	room.add_prop(&"brazier", 1620.0)
	room.add_decal(&"spear_broken", 610.0)
	room.add_decal(&"shield_kite", 1010.0, 0.0, true)
	room.scatter(rng, SCATTER, 12.0, 770.0, 14)
	room.scatter(rng, SCATTER, 910.0, size.x - 12.0, 14)
	return room


## 2: o fosso, seco. Desce-se pela escada de pedra da margem, briga-se no
## fundo de lama e sobe-se pelas lajes da outra margem. Os Vigias ficam nas
## margens, atirando em quem está lá embaixo.
static func _moat(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var bank := STEP * 4.0
	var size := Vector2(1600.0, 460.0)
	var room := _outside(mission, stage, "O Fosso", "a água foi embora. o que caiu nela, não", size, bank, bank)
	room.floor = &"soil"
	room.add_ground(0.0, 260.0, bank)
	room.add_ground(260.0, 320.0, STEP * 3.0)
	room.add_ground(320.0, 380.0, STEP * 2.0)
	room.add_ground(380.0, 440.0, STEP)
	room.add_ground(440.0, 1400.0)
	room.add_ground(1400.0, size.x, bank)
	room.add_hops(1220.0, 0.0, bank, 1.0)
	# Um esteio caído no meio do fosso, para pular por cima de quem cerca.
	room.add_platform(760.0, STEP, 150.0)
	MissionRooms.husks(room, [[230.0, bank, 20.0], [520.0, 0.0, 60.0], [640.0, 0.0, 70.0], [820.0, STEP, 40.0],
		[900.0, 0.0, 70.0], [1040.0, 0.0, 70.0], [1160.0, 0.0, 50.0], [1420.0, bank, 30.0], [1550.0, bank, 20.0]])
	room.add_spawn(&"moat_watcher_w", &"watcher", 150.0, bank, 20.0)
	room.add_spawn(&"moat_watcher_e", &"watcher", 1485.0, bank, 20.0)
	room.add_prop(&"brazier", 60.0, bank)
	room.add_prop(&"stake_skull", 560.0)
	room.add_prop(&"skull_pile", 700.0)
	room.add_prop(&"corpse_guard_sit_bow_arrows", 980.0)
	room.add_prop(&"stake_skull", 1100.0, 0.0, true)
	room.add_prop(&"rubble_1", 1300.0)
	room.add_prop(&"brazier", 1580.0, bank)
	room.scatter(rng, MOAT, 450.0, 1390.0, 30)
	return room


## 3: a casa da guarda. Dois andares: o salão dos guardas embaixo e a
## galeria dos besteiros em cima (escada de mão de um lado, lajes do outro).
static func _guardhouse(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var size := Vector2(1500.0, 330.0)
	var room := _inside(mission, stage, "Casa da Guarda", "daqui se subia o portão. ninguém subiu", size)
	room.add_platform(300.0, TIER, 900.0)
	room.add_ladder(270.0, 0.0, TIER)
	room.add_hops(1250.0, 0.0, TIER, -1.0)
	MissionRooms.husks(room, [[160.0, 0.0, 50.0], [420.0, 0.0, 60.0], [600.0, 0.0, 70.0], [800.0, 0.0, 70.0],
		[1000.0, 0.0, 60.0], [1360.0, 0.0, 50.0], [520.0, TIER, 60.0], [760.0, TIER, 60.0], [980.0, TIER, 60.0]])
	room.add_spawn(&"guard_watcher_w", &"watcher", 380.0, TIER, 30.0)
	room.add_spawn(&"guard_watcher_e", &"watcher", 1140.0, TIER, 30.0)
	room.add_prop(&"wall_torch", 90.0, 70.0)
	room.add_prop(&"weapon_rack", 180.0)
	room.add_prop(&"bedroll", 470.0)
	room.add_prop(&"camp_table", 640.0)
	room.add_prop(&"corpse_guard_sit_spear_mixed", 720.0)
	room.add_prop(&"barrel", 880.0)
	room.add_prop(&"crate", 916.0)
	room.add_prop(&"wall_torch", 1080.0, 70.0)
	room.add_prop(&"weapon_rack", 1400.0, 0.0, true)
	room.add_prop(&"banner_war", 700.0, TIER)
	room.add_prop(&"corpse_archer_b_arrow1", 860.0, TIER, true)
	room.scatter(rng, SCATTER, 12.0, size.x - 12.0, 30)
	return room


## 4: o corredor das lanças. Baixo e comprido; os bandos vêm em fila e os
## Vigias atiram de três nichos na parede.
static func _spears(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var size := Vector2(2000.0, 280.0)
	var room := _inside(mission, stage, "Corredor das Lanças", "o último lugar onde a guarda ainda tentou", size)
	room.darkness = Color(0.5, 0.5, 0.6)
	for niche: float in [520.0, 1080.0, 1620.0]:
		room.add_platform(niche, STEP * 2.0, 100.0, &"ledge")
		room.add_hops(niche - 40.0, 0.0, STEP * 2.0, 1.0)
	MissionRooms.husks(room, [[260.0, 0.0, 50.0], [340.0, 0.0, 50.0], [700.0, 0.0, 60.0], [780.0, 0.0, 60.0],
		[860.0, 0.0, 60.0], [1260.0, 0.0, 60.0], [1340.0, 0.0, 60.0], [1420.0, 0.0, 60.0], [1780.0, 0.0, 50.0],
		[1860.0, 0.0, 50.0]])
	room.add_spawn(&"niche_watcher_1", &"watcher", 580.0, STEP * 2.0, 20.0)
	room.add_spawn(&"niche_watcher_2", &"watcher", 1140.0, STEP * 2.0, 20.0)
	room.add_spawn(&"niche_watcher_3", &"watcher", 1680.0, STEP * 2.0, 20.0)
	room.add_prop(&"wall_torch", 120.0, 70.0)
	room.add_prop(&"wall_torch", 960.0, 70.0)
	room.add_prop(&"wall_torch", 1500.0, 70.0)
	room.add_prop(&"corpse_guard_a_blood", 430.0)
	room.add_prop(&"corpse_guard_b_arrow2", 1000.0, 0.0, true)
	room.add_prop(&"corpse_guard_sit_sword", 1900.0, 0.0, true)
	room.add_decal(&"halberd_stuck", 640.0)
	room.add_decal(&"spear_broken", 760.0, 0.0, true)
	room.add_decal(&"shield_broken", 1200.0)
	room.add_decal(&"halberd_stuck", 1560.0, 0.0, true)
	room.add_decal(&"weapon_pile", 1960.0)
	room.scatter(rng, SCATTER, 12.0, size.x - 12.0, 40)
	return room


## 5: o portão de dentro. A céu aberto, sem escada: só ele, na frente da
## porta do castelo pregada por dentro.
static func _gate(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var size := Vector2(1300.0, 400.0)
	var room := _outside(mission, stage, "O Portão", "do outro lado, o castelo. na frente, ele", size)
	room.add_back_wall(0.0, 0.0, size.x, 260.0, true)
	room.add_ground(0.0, size.x)
	room.add_platform(120.0, 54.0, 140.0, &"ledge")
	room.add_platform(1000.0, 54.0, 140.0, &"ledge")
	room.add_boss(&"colossus", &"colossus_gate", "O Colosso do Portão", 900.0)
	room.add_prop(&"brazier", 70.0)
	room.add_prop(&"banner_war", 380.0)
	# O portão do castelo, vazio: a grade levadiça é o escudo do Colosso.
	# Sobrou o sarilho e a corrente pendurada sem nada na ponta.
	room.add_prop(&"gate_castle", 650.0)
	room.add_prop(&"rubble_0", 520.0)
	room.add_prop(&"rubble_2", 790.0, 0.0, true)
	room.add_prop(&"banner_war", 920.0)
	room.add_prop(&"brazier", 1230.0)
	room.add_decal(&"helmet_fallen", 300.0)
	room.add_decal(&"greatsword_stuck", 1160.0, 0.0, true)
	room.scatter(rng, SCATTER, 12.0, size.x - 12.0, 26)
	return room
