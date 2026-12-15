class_name LastRitesRooms
extends RefCounted
## As salas da raid "Últimos Ritos" (raid 1 do capítulo 1): um trecho de
## estrada a céu aberto, a vala onde jogaram os corpos e, no fim,
## o Coveiro com os lacaios dele, que ele levanta das covas. Vence quem derruba
## o Coveiro.

const SCATTER: Array[StringName] = [
	&"pebbles_11", &"pebbles_12", &"bones_0", &"bones_2", &"weeds_0", &"weeds_1", &"weeds_2", &"planks", &"skull",
]
const SKY := Color(0.6, 0.62, 0.72)


static func build(mission: MissionData, stage: int) -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5100 + stage
	match stage:
		0:
			return _detour(mission, stage, rng)
		1:
			return _pit(mission, stage, rng)
		_:
			return _pyre(mission, stage, rng)


## 1: o desvio. Estrada quase plana, quatro carcaças bem separadas.
static func _detour(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var size := Vector2(1500.0, 440.0)
	var room := MissionRooms.frame(mission, stage, "O Desvio", "a estrada velha, por onde ninguém mais passa", size)
	room.floor = &"earth"
	room.open_sky = true
	room.darkness = SKY
	room.add_ground(0.0, size.x)
	room.add_ground(520.0, 760.0, 40.0)
	room.add_ground(1040.0, 1220.0, 44.0)
	room.add_platform(300.0, 54.0, 130.0)
	room.add_platform(820.0, 54.0, 150.0)
	MissionRooms.husks(room, [[420.0, 0.0, 70.0], [640.0, 40.0, 60.0], [900.0, 0.0, 70.0], [1130.0, 44.0, 60.0]])
	room.add_wall_row(rng, 0, 7, 2.0, 4.4)
	room.add_wall_row(rng, 26, 34, 0.0, 2.6)
	room.add_wall_row(rng, 40, 47, 2.0, 4.4)
	room.add_prop(&"brazier", 90.0)
	room.add_prop(&"dead_tree_0", 210.0)
	room.add_prop(&"gibbet", 470.0)
	room.add_prop(&"stake_body", 600.0, 40.0)
	room.add_prop(&"dead_tree_1", 700.0, 40.0)
	room.add_prop(&"gibbet", 980.0)
	room.add_prop(&"grave_cross", 1090.0, 44.0)
	room.add_prop(&"stake_skull", 1180.0, 44.0)
	room.add_prop(&"brazier", 1400.0)
	room.scatter(rng, SCATTER, 12.0, 514.0, 14)
	room.scatter(rng, SCATTER, 526.0, 754.0, 5, 40.0)
	room.scatter(rng, SCATTER, 766.0, 1034.0, 8)
	room.scatter(rng, SCATTER, 1226.0, size.x - 12.0, 8)
	return room


## 2: a vala comum. Desce-se a um buraco largo e sobe-se do outro lado; seis carcaças.
static func _pit(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var size := Vector2(1700.0, 440.0)
	var step := RoomLayout.STEP
	var room := MissionRooms.frame(mission, stage, "A Vala Comum", "cavaram depressa e taparam mal", size, step * 2, step * 2)
	room.floor = &"earth"
	room.open_sky = true
	room.darkness = SKY
	room.add_ground(0.0, size.x)
	# As duas beiradas altas e os degraus que descem para a vala.
	room.add_ground(0.0, 300.0, step * 2)
	room.add_ground(300.0, 420.0, step)
	room.add_ground(1280.0, 1400.0, step)
	room.add_ground(1400.0, size.x, step * 2)
	room.add_platform(560.0, 54.0, 140.0)
	room.add_platform(760.0, 104.0, 160.0)
	room.add_platform(980.0, 54.0, 140.0)
	MissionRooms.husks(room, [[360.0, step, 40.0], [520.0, 0.0, 70.0], [700.0, 0.0, 70.0], [840.0, 104.0, 50.0],
		[1000.0, 0.0, 70.0], [1180.0, 0.0, 60.0]])
	room.add_wall_row(rng, 0, 9, 1.0, 3.4, step * 2)
	room.add_wall_row(rng, 44, 53, 1.0, 3.4, step * 2)
	room.add_prop(&"brazier", 80.0, step * 2)
	room.add_prop(&"grave_cross", 180.0, step * 2)
	room.add_prop(&"grave_tilted", 240.0, step * 2)
	room.add_prop(&"skull_pile", 480.0)
	room.add_prop(&"stake_body", 640.0)
	room.add_prop(&"blight_small", 800.0)
	room.add_prop(&"skull_pile", 920.0)
	room.add_prop(&"stake_skull", 1100.0)
	room.add_prop(&"blight_medium", 1230.0)
	room.add_prop(&"grave_cross", 1480.0, step * 2)
	room.add_prop(&"brazier", 1600.0, step * 2)
	room.scatter(rng, SCATTER, 430.0, 1270.0, 30)
	room.scatter(rng, SCATTER, 12.0, 290.0, 6, step * 2)
	room.scatter(rng, SCATTER, 1410.0, size.x - 12.0, 6, step * 2)
	return room


## 3: o Coveiro e os lacaios dele. Ele espera do outro lado e levanta os
## mortos das covas enquanto estiver de pé.
static func _pyre(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var size := Vector2(1300.0, 440.0)
	var room := MissionRooms.frame(mission, stage, "A Cova Grande", "o Coveiro quer os dele de volta", size)
	room.floor = &"earth"
	room.open_sky = true
	room.darkness = Color(0.5, 0.5, 0.62)
	room.add_ground(0.0, size.x)
	room.add_platform(330.0, 54.0, 130.0)
	room.add_platform(840.0, 54.0, 130.0)
	# Sem pira para defender (decisão do Italo, 2026-12-10): só o Coveiro e os
	# lacaios dele. Três já estão de pé quando o grupo chega.
	for x: float in [520.0, 700.0, 860.0]:
		room.add_spawn(StringName("lackey_%d" % room.spawns.size()), MissionRooms.SWARM, x)
	room.add_boss(&"gravedigger", &"gravedigger", "O Coveiro", 1000.0)
	# A entrada dele (ver gravedigger.tscn): sai de trás da torre arrastando
	# um morto e o arremessa no grupo; o morto levanta onde cair.
	room.add_summon(&"thrown_body", &"husk", 790.0).thrown = true
	# O serviço dele: a cova que estava enchendo.
	room.add_prop(&"grave_fill", 1092.0)
	# Os que ele levanta das covas quando crava a pá ("levantar os mortos").
	# Quatro por chamado ([constant RoomSpawn.SUMMON_BATCH]); oito covas, para
	# a segunda leva subir inteira com a primeira ainda de pé.
	for slot: int in 8:
		room.add_summon(StringName("raised_%d" % slot), &"husk",
			[380.0, 520.0, 780.0, 920.0, 240.0, 450.0, 640.0, 1080.0][slot])
	room.add_wall_row(rng, 0, 6, 2.0, 4.4)
	room.add_wall_row(rng, 35, 41, 2.0, 4.4)
	room.add_prop(&"dead_tree_0", 150.0)
	room.add_prop(&"grave_cross", 250.0)
	room.add_prop(&"grave_tilted", 290.0)
	room.add_prop(&"stake_body", 480.0)
	room.add_prop(&"skull_pile", 560.0)
	room.add_prop(&"skull_pile", 745.0)
	room.add_prop(&"stake_skull", 820.0)
	room.add_prop(&"grave_slab", 1010.0)
	room.add_prop(&"dead_tree_1", 1130.0)
	room.scatter(rng, SCATTER, 12.0, size.x - 12.0, 30)
	return room
