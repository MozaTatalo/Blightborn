class_name OneBodyRooms
extends RefCounted
## As salas da missão "Um Corpo Só": do adro até o altar, a igreja inteira
## atravessada de ponta a ponta. A missão mais comprida: seis salas, cada
## uma com mais carcaças que a anterior, e o Colosso no fim.

const YARD: Array[StringName] = [&"pebbles_11", &"pebbles_12", &"bones_0", &"weeds_0", &"weeds_1", &"weeds_2", &"planks", &"skull"]
const NAVE: Array[StringName] = [
	&"bones_0", &"bones_1", &"bones_2", &"ribs", &"skull", &"pebbles_11", &"shield_broken", &"sword_broken",
]
const DARK := Color(0.52, 0.5, 0.6)


static func build(mission: MissionData, stage: int) -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5300 + stage
	match stage:
		0:
			return _yard(mission, stage, rng)
		1:
			return _narthex(mission, stage, rng)
		2:
			return _aisle(mission, stage, rng)
		3:
			return _choir(mission, stage, rng)
		4:
			return _crypt(mission, stage, rng)
		_:
			return _altar(mission, stage, rng)


static func _hall(mission: MissionData, stage: int, title: String, subtitle: String, size: Vector2,
		in_height: float = 0.0, out_height: float = 0.0) -> RoomLayout:
	var room := MissionRooms.frame(mission, stage, title, subtitle, size, in_height, out_height)
	room.darkness = DARK
	room.add_back_wall(0.0, 0.0, size.x, size.y)
	room.add_ground(0.0, size.x)
	return room


## 1: o adro, a céu aberto. Quatro carcaças entre as covas.
static func _yard(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var size := Vector2(1400.0, 440.0)
	var room := MissionRooms.frame(mission, stage, "O Adro", "enterravam aqui quem não cabia lá dentro", size)
	room.floor = &"earth"
	room.open_sky = true
	room.darkness = Color(0.58, 0.6, 0.7)
	room.add_ground(0.0, size.x)
	room.add_ground(600.0, 820.0, 44.0)
	room.add_platform(330.0, 54.0, 130.0)
	room.add_platform(900.0, 54.0, 150.0)
	MissionRooms.husks(room, [[400.0, 0.0, 70.0], [710.0, 44.0, 70.0], [980.0, 0.0, 70.0], [1220.0, 0.0, 60.0]])
	room.add_wall_row(rng, 0, 6, 1.0, 3.4)
	room.add_wall_row(rng, 34, 44, 3.0, 4.4)
	room.add_prop(&"dead_tree_1", 120.0)
	room.add_prop(&"grave_cross", 240.0)
	room.add_prop(&"grave_tilted", 290.0)
	room.add_prop(&"grave_slab", 520.0)
	room.add_prop(&"grave_cross", 660.0, 44.0)
	room.add_prop(&"dead_tree_0", 760.0, 44.0)
	room.add_prop(&"grave_tilted", 870.0)
	room.add_prop(&"grave_cross", 1090.0)
	room.add_prop(&"brazier", 1310.0)
	room.scatter(rng, YARD, 12.0, 594.0, 14)
	room.scatter(rng, YARD, 606.0, 814.0, 5, 44.0)
	room.scatter(rng, YARD, 826.0, size.x - 12.0, 14)
	return room


## 2: o nártex. Cinco, com um degrau largo no meio.
static func _narthex(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var step := RoomLayout.STEP
	var size := Vector2(1500.0, 300.0)
	var room := _hall(mission, stage, "O Nártex", "onde os doentes esperavam para entrar", size)
	room.add_ground(520.0, 980.0, step)
	room.add_platform(250.0, 54.0, 140.0)
	room.add_platform(680.0, step + 54.0, 140.0)
	room.add_platform(1120.0, 54.0, 140.0)
	MissionRooms.husks(room, [[380.0, 0.0, 70.0], [620.0, step, 60.0], [870.0, step, 60.0], [1080.0, 0.0, 60.0], [1300.0, 0.0, 70.0]])
	room.add_prop(&"brazier", 80.0)
	room.add_prop(&"pillar", 200.0)
	room.add_prop(&"pillar", 470.0)
	# A santa fica fora de baixo da tábua (que passava na frente dela).
	room.add_prop(&"candles", 560.0, step)
	room.add_prop(&"statue", 600.0, step)
	room.add_prop(&"candles", 640.0, step)
	room.add_prop(&"candles", 900.0, step)
	room.add_prop(&"pillar", 1030.0)
	room.add_prop(&"skull_pile", 1200.0)
	room.add_prop(&"pillar", 1360.0)
	room.add_prop(&"brazier", 1430.0)
	room.scatter(rng, NAVE, 12.0, 514.0, 12)
	room.scatter(rng, NAVE, 526.0, 974.0, 10, step)
	room.scatter(rng, NAVE, 986.0, size.x - 12.0, 12)
	return room


## 3: a nave lateral. Comprida, sete carcaças, lajes para lutar em dois andares.
static func _aisle(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var step := RoomLayout.STEP
	var size := Vector2(1800.0, step * 3 + 160.0)
	var room := _hall(mission, stage, "A Nave Lateral", "os bancos viraram lenha no primeiro inverno", size)
	room.add_platform(260.0, step, 130.0)
	room.add_block(420.0, step * 2, 240.0)
	room.add_platform(700.0, step, 130.0)
	room.add_platform(960.0, step, 130.0)
	room.add_block(1120.0, step * 2, 240.0)
	room.add_platform(1400.0, step, 130.0)
	MissionRooms.husks(room, [[340.0, 0.0, 70.0], [540.0, step * 2, 80.0], [560.0, 0.0, 70.0], [860.0, 0.0, 80.0],
		[1240.0, step * 2, 80.0], [1260.0, 0.0, 70.0], [1560.0, 0.0, 70.0]])
	room.add_prop(&"brazier", 90.0)
	room.add_prop(&"pillar", 220.0)
	room.add_prop(&"candles", 500.0, step * 2)
	room.add_prop(&"pillar", 680.0)
	room.add_prop(&"skull_pile", 800.0)
	room.add_prop(&"statue", 900.0)
	room.add_prop(&"pillar", 1090.0)
	room.add_prop(&"candles", 1200.0, step * 2)
	room.add_prop(&"pillar", 1380.0)
	room.add_prop(&"blight_small", 1500.0)
	room.add_prop(&"brazier", 1700.0)
	room.scatter(rng, NAVE, 12.0, size.x - 12.0, 48)
	return room


## 4: o coro. Sobe-se: a passagem da frente fica no alto, depois de seis.
static func _choir(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var step := RoomLayout.STEP
	var size := Vector2(1500.0, step * 5 + 90.0)
	var room := _hall(mission, stage, "O Coro", "cantavam daqui de cima; agora só se ouve mastigar", size, 0.0, step * 4)
	room.add_ground(520.0, 700.0, step)
	room.add_ground(700.0, 900.0, step * 2)
	room.add_ground(900.0, 1100.0, step * 3)
	room.add_ground(1100.0, size.x, step * 4)
	room.add_platform(240.0, 54.0, 140.0)
	room.add_platform(380.0, step * 2 + 8.0, 130.0)
	MissionRooms.husks(room, [[330.0, 0.0, 70.0], [610.0, step, 50.0], [800.0, step * 2, 60.0], [1000.0, step * 3, 60.0],
		[1220.0, step * 4, 60.0], [1380.0, step * 4, 50.0]])
	room.add_prop(&"brazier", 90.0)
	room.add_prop(&"pillar", 200.0)
	room.add_prop(&"skull_pile", 450.0)
	room.add_prop(&"candles", 760.0, step * 2)
	room.add_prop(&"candles", 960.0, step * 3)
	room.add_prop(&"statue", 1170.0, step * 4)
	room.add_prop(&"brazier", 1300.0, step * 4)
	room.add_prop(&"blight_medium", 1440.0, step * 4)
	room.scatter(rng, NAVE, 12.0, 514.0, 14)
	room.scatter(rng, NAVE, 1110.0, size.x - 12.0, 10, step * 4)
	return room


## 5: a cripta dos juntados. Desce-se de novo; oito, o pior trecho antes do altar.
static func _crypt(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var step := RoomLayout.STEP
	var size := Vector2(1700.0, step * 4 + 110.0)
	var room := _hall(mission, stage, "Cripta dos Juntados", "aqui elas aprenderam a virar uma só", size, step * 2, 0.0)
	room.darkness = Color(0.46, 0.46, 0.58)
	room.add_ground(0.0, 240.0, step * 2)
	room.add_ground(240.0, 340.0, step)
	room.add_platform(480.0, step, 130.0)
	room.add_block(640.0, step * 2, 200.0)
	room.add_platform(870.0, step, 130.0)
	room.add_block(1040.0, step * 2, 200.0)
	room.add_platform(1270.0, step, 130.0)
	MissionRooms.husks(room, [[290.0, step, 30.0], [440.0, 0.0, 60.0], [600.0, 0.0, 60.0], [740.0, step * 2, 70.0],
		[900.0, 0.0, 70.0], [1140.0, step * 2, 70.0], [1200.0, 0.0, 70.0], [1480.0, 0.0, 80.0]])
	room.add_prop(&"brazier", 80.0, step * 2)
	room.add_prop(&"candles", 170.0, step * 2)
	room.add_prop(&"skull_pile", 420.0)
	room.add_prop(&"blight_medium", 560.0)
	room.add_prop(&"candles", 700.0, step * 2)
	room.add_prop(&"skull_pile", 820.0)
	room.add_prop(&"blight_large", 980.0)
	room.add_prop(&"candles", 1100.0, step * 2)
	room.add_prop(&"grave_slab", 1380.0)
	room.add_prop(&"blight_small", 1560.0)
	room.add_prop(&"brazier", 1620.0)
	room.scatter(rng, NAVE, 350.0, size.x - 12.0, 46)
	room.scatter(rng, NAVE, 12.0, 230.0, 5, step * 2)
	return room


## 6: o altar. Só ele.
static func _altar(mission: MissionData, stage: int, rng: RandomNumberGenerator) -> RoomLayout:
	var size := Vector2(1100.0, 360.0)
	var room := _hall(mission, stage, "O Altar", "muitas carcaças, um corpo só", size)
	room.add_platform(110.0, 54.0, 140.0)
	room.add_platform(850.0, 54.0, 140.0)
	room.add_boss(&"colossus", &"colossus", "O Colosso de Carcaças", 770.0)
	room.add_prop(&"brazier", 70.0)
	room.add_prop(&"pillar", 230.0)
	room.add_prop(&"brazier", 330.0)
	room.add_prop(&"pillar", 430.0)
	room.add_prop(&"skull_pile", 520.0)
	room.add_prop(&"pillar", 640.0)
	room.add_prop(&"brazier", 740.0)
	room.add_prop(&"pillar", 840.0)
	# O altar fica depois da ponta da tábua, encostado na parede do fundo.
	room.add_prop(&"candles", 965.0)
	room.add_prop(&"altar", 1045.0)
	room.add_prop(&"blight_large", 1000.0)
	room.scatter(rng, NAVE, 12.0, size.x - 12.0, 34)
	return room
