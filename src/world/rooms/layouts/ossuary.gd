class_name Ossuary
extends RefCounted
## Sala "Ossário": a cripta debaixo da Cisterna. Beco sem saída.
##
## Baixa e comprida. Chega-se caindo pelo vão do teto, em cima de uma torre
## de andaimes no meio; sai-se subindo por ela. É o ninho: seis carcaças,
## o melhor lugar para juntar cinzas e o pior para se distrair.

const TOP_GAP := Vector2(748.0, 852.0)
const SCATTER: Array[StringName] = [
	&"bones_0", &"bones_1", &"bones_2", &"ribs", &"skull", &"skull", &"bones_1", &"pebbles_11", &"shield_broken", &"sword_broken",
]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4103
	var step := RoomLayout.STEP
	var room := RoomLayout.new()
	room.id = &"ossuary"
	room.title = "Ossário"
	room.subtitle = "os mortos antigos, e os novos por cima"
	# Cinco degraus até o andaime do topo, mais a folga do pulo para sair.
	room.size = Vector2(1600.0, step * 5 + 54.0)
	room.darkness = Color(0.46, 0.46, 0.58)
	room.add_back_wall(0.0, 0.0, room.size.x, room.size.y)

	room.add_ground(0.0, room.size.x)
	# A torre do meio, simétrica: dá para subir pelos dois lados.
	room.add_platform(740.0, step * 5, 120.0)
	room.add_platform(600.0, step * 4, 150.0)
	room.add_platform(860.0, step * 4, 150.0)
	room.add_platform(470.0, step * 3, 140.0)
	room.add_platform(1000.0, step * 3, 140.0)
	room.add_block(300.0, step * 2, 170.0)
	room.add_block(1140.0, step * 2, 170.0)
	room.add_platform(170.0, step * 1, 130.0)
	room.add_platform(1310.0, step * 1, 130.0)

	room.add_top_exit(&"top", TOP_GAP.x, TOP_GAP.y, &"dry_cistern", &"pit", "Cisterna Seca")

	room.add_spawn(&"ossuary_1", &"husk", 120.0, 0.0, 70.0)
	room.add_spawn(&"ossuary_2", &"husk", 385.0, step * 2, 55.0)
	room.add_spawn(&"ossuary_3", &"husk", 640.0, 0.0, 80.0)
	room.add_spawn(&"ossuary_4", &"husk", 980.0, 0.0, 80.0)
	room.add_spawn(&"ossuary_5", &"husk", 1225.0, step * 2, 55.0)
	room.add_spawn(&"ossuary_6", &"husk", 1490.0, 0.0, 70.0)
	# O chefe global da região dorme aqui embaixo. Quase nunca acorda.
	room.add_global_boss(&"plague_mother", &"plague_mother", WorldAtlas.GLOBAL_BOSS_TITLE, 800.0)

	room.add_hanging(&"hang_roots", (TOP_GAP.x + TOP_GAP.y) * 0.5, -16.0)
	room.add_prop(&"statue", 50.0)
	room.add_prop(&"candles", 90.0)
	room.add_prop(&"skull_pile", 150.0)
	room.add_prop(&"brazier", 250.0)
	room.add_prop(&"grave_slab", 330.0)
	room.add_prop(&"pillar", 440.0)
	room.add_prop(&"skull_pile", 540.0)
	room.add_prop(&"candles", 760.0)
	room.add_prop(&"altar", 800.0)
	room.add_prop(&"candles", 842.0)
	room.add_prop(&"skull_pile", 1060.0)
	room.add_prop(&"pillar", 1160.0)
	room.add_prop(&"grave_slab", 1270.0)
	room.add_prop(&"brazier", 1350.0)
	room.add_prop(&"skull_pile", 1420.0)
	room.add_prop(&"blight_medium", 1520.0)
	room.add_prop(&"blight_large", 1568.0)
	room.add_prop(&"candles", 360.0, step * 2)
	room.add_prop(&"candles", 1250.0, step * 2)
	room.scatter(rng, SCATTER, 12.0, room.size.x - 12.0, 52)
	return room
