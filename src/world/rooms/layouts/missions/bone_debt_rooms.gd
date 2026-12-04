class_name BoneDebtRooms
extends RefCounted
## As salas da missão "Dívida de Ossos": desce-se o ossário sala a sala,
## cada uma mais funda e mais cheia, até a câmara de quem o guarda.

const SCATTER: Array[StringName] = [
	&"bones_0", &"bones_1", &"bones_2", &"ribs", &"skull", &"skull", &"pebbles_11", &"shield_broken", &"sword_broken",
]
const DARK := Color(0.46, 0.46, 0.58)


static func build(mission: MissionData, stage: int) -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5200 + stage
	match stage:
		0:
			return _mouth(mission, stage, rng)
		1:
			return _niches(mission, stage, rng)
		2:
			return _well(mission, stage, rng)
		_:
			return _chamber(mission, stage, rng)


static func _shell(mission: MissionData, stage: int, title: String, subtitle: String, size: Vector2,
		in_height: float = 0.0, out_height: float = 0.0) -> RoomLayout:
	var room := MissionRooms.frame(mission, stage, title, subtitle, size, in_height, out_height)
	room.darkness = DARK
	room.add_back_wall(0.0, 0.0, size.x, size.y)
	room.add_ground(0.0, size.x)
	return room


## 1: a boca. Corredor baixo, quatro carcaças.
static func _mouth(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var size := Vector2(1400.0, 284.0)
	var room := _shell(mission, stage, "Boca do Ossário", "os degraus ainda estão gastos de quem descia rezar", size)
	room.add_block(430.0, RoomLayout.STEP, 170.0)
	room.add_platform(700.0, 54.0, 140.0)
	room.add_block(940.0, RoomLayout.STEP, 170.0)
	MissionRooms.husks(room, [[380.0, 0.0, 60.0], [515.0, RoomLayout.STEP, 50.0], [780.0, 0.0, 70.0], [1150.0, 0.0, 70.0]])
	room.add_prop(&"candles", 70.0)
	room.add_prop(&"statue", 130.0)
	room.add_prop(&"brazier", 280.0)
	room.add_prop(&"pillar", 400.0)
	room.add_prop(&"skull_pile", 650.0)
	room.add_prop(&"pillar", 900.0)
	room.add_prop(&"grave_slab", 1220.0)
	room.add_prop(&"brazier", 1310.0)
	room.scatter(rng, SCATTER, 12.0, size.x - 12.0, 36)
	return room


## 2: a galeria dos nichos. Três andares de andaimes; seis carcaças, metade no alto.
static func _niches(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var step := RoomLayout.STEP
	var size := Vector2(1700.0, step * 4 + 110.0)
	var room := _shell(mission, stage, "Galeria dos Nichos", "cada nicho tinha um nome; agora tem dentes", size)
	room.add_platform(240.0, step, 140.0)
	room.add_block(400.0, step * 2, 220.0)
	room.add_platform(650.0, step * 3, 170.0)
	room.add_platform(700.0, step, 140.0)
	room.add_block(880.0, step * 2, 220.0)
	room.add_platform(1130.0, step, 140.0)
	room.add_platform(1150.0, step * 3, 170.0)
	room.add_block(1350.0, step * 2, 200.0)
	MissionRooms.husks(room, [[330.0, 0.0, 70.0], [510.0, step * 2, 70.0], [735.0, step * 3, 50.0], [990.0, step * 2, 70.0],
		[1100.0, 0.0, 80.0], [1450.0, step * 2, 60.0]])
	room.add_prop(&"brazier", 90.0)
	room.add_prop(&"pillar", 210.0)
	room.add_prop(&"candles", 470.0, step * 2)
	room.add_prop(&"skull_pile", 560.0)
	room.add_prop(&"pillar", 850.0)
	room.add_prop(&"candles", 950.0, step * 2)
	room.add_prop(&"grave_slab", 1040.0)
	room.add_prop(&"pillar", 1320.0)
	room.add_prop(&"candles", 1420.0, step * 2)
	room.add_prop(&"blight_small", 1560.0)
	room.add_prop(&"brazier", 1620.0)
	room.scatter(rng, SCATTER, 12.0, size.x - 12.0, 44)
	return room


## 3: o poço dos novos. Chega-se no alto e sai-se no alto do outro lado;
## entre os dois, o fundo, onde os sete esperam.
static func _well(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var step := RoomLayout.STEP
	var size := Vector2(1500.0, step * 5 + 80.0)
	var room := _shell(mission, stage, "Poço dos Novos", "os que morreram este ano, jogados por cima dos outros", size, step * 3, step * 3)
	room.add_ground(0.0, 220.0, step * 3)
	room.add_ground(220.0, 320.0, step * 2)
	room.add_ground(320.0, 420.0, step)
	room.add_ground(1080.0, 1180.0, step)
	room.add_ground(1180.0, 1280.0, step * 2)
	room.add_ground(1280.0, size.x, step * 3)
	room.add_platform(520.0, step, 130.0)
	room.add_platform(680.0, step * 2, 140.0)
	room.add_platform(850.0, step, 130.0)
	MissionRooms.husks(room, [[270.0, step * 2, 30.0], [470.0, 0.0, 60.0], [600.0, 0.0, 60.0], [750.0, step * 2, 50.0],
		[750.0, 0.0, 70.0], [900.0, 0.0, 60.0], [1030.0, 0.0, 50.0]])
	room.add_prop(&"brazier", 70.0, step * 3)
	room.add_prop(&"candles", 160.0, step * 3)
	room.add_prop(&"skull_pile", 540.0)
	room.add_prop(&"blight_medium", 660.0)
	room.add_prop(&"skull_pile", 820.0)
	room.add_prop(&"blight_small", 960.0)
	room.add_prop(&"candles", 1340.0, step * 3)
	room.add_prop(&"brazier", 1430.0, step * 3)
	room.scatter(rng, SCATTER, 430.0, 1070.0, 40)
	room.scatter(rng, SCATTER, 12.0, 210.0, 5, step * 3)
	room.scatter(rng, SCATTER, 1290.0, size.x - 12.0, 5, step * 3)
	return room


## 4: a câmara. O Guardião no meio, com dois dos seus.
static func _chamber(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var size := Vector2(1150.0, 330.0)
	var room := _shell(mission, stage, "Câmara do Guardião", "ele engordou comendo os outros", size)
	room.darkness = Color(0.5, 0.48, 0.58)
	room.add_platform(150.0, 54.0, 140.0)
	room.add_platform(860.0, 54.0, 140.0)
	room.add_boss(&"warden", &"warden", "O Guardião do Ossário", 760.0)
	MissionRooms.husks(room, [[520.0, 0.0, 60.0], [1000.0, 0.0, 60.0]])
	room.add_prop(&"brazier", 80.0)
	room.add_prop(&"pillar", 250.0)
	room.add_prop(&"skull_pile", 380.0)
	room.add_prop(&"candles", 530.0)
	room.add_prop(&"altar", 575.0)
	room.add_prop(&"candles", 620.0)
	room.add_prop(&"skull_pile", 760.0)
	room.add_prop(&"pillar", 900.0)
	room.add_prop(&"statue", 1010.0)
	room.add_prop(&"blight_large", 1090.0)
	room.scatter(rng, SCATTER, 12.0, size.x - 12.0, 40)
	return room
