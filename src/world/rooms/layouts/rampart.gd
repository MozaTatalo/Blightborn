class_name Rampart
extends RefCounted
## Sala "Adarve": o alto da muralha, a céu aberto, em cima da Cisterna.
##
## Chega-se subindo pelo poço da esquerda. Ameias em degraus, dois andaimes
## e cinco carcaças de sentinela. No fim, à direita, o piso cedeu: a queda
## dá direto na Nave do Colosso, por cima do chefe. Só desce.

const SIZE := Vector2(1700.0, 420.0)
const PIT := Vector2(200.0, 304.0)
const DROP := Vector2(1480.0, 1584.0)
const SCATTER: Array[StringName] = [
	&"pebbles_11", &"pebbles_12", &"pebbles_11", &"bones_2", &"planks", &"sword_broken", &"shield_broken", &"weeds_0",
]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4104
	var step := RoomLayout.STEP
	var room := RoomLayout.new()
	room.id = &"rampart"
	room.title = "Adarve"
	room.subtitle = "a muralha continua de pé, sem ninguém para guardar"
	room.size = SIZE
	room.open_sky = true
	room.darkness = Color(0.62, 0.64, 0.74)

	room.add_ground(0.0, PIT.x)
	room.add_ground(PIT.y, DROP.x)
	room.add_ground(DROP.y, SIZE.x)
	# Ameias: sobe um, sobe outro, desce.
	room.add_ground(480.0, 600.0, step)
	room.add_ground(600.0, 760.0, step * 2)
	room.add_ground(760.0, 860.0, step)
	room.add_ground(1080.0, 1240.0, step)
	room.add_platform(900.0, 54.0, 140.0)
	room.add_platform(1262.0, 54.0, 130.0)

	# Tábuas sobre os dois poços: fica-se em cima; baixo + pulo desce.
	room.add_platform(PIT.x, 0.0, PIT.y - PIT.x)
	room.add_platform(DROP.x, 0.0, DROP.y - DROP.x)

	room.add_bottom_exit(&"pit", PIT.x, PIT.y, PIT.y + 28.0, &"dry_cistern", &"top", "Cisterna Seca")
	room.add_bottom_exit(&"drop", DROP.x, DROP.y, DROP.x - 28.0, &"colossus_nave", &"top", "Nave do Colosso")

	room.add_spawn(&"rampart_1", &"husk", 410.0, 0.0, 50.0)
	room.add_spawn(&"rampart_2", &"husk", 680.0, step * 2, 60.0)
	room.add_spawn(&"rampart_3", &"husk", 970.0, 0.0, 80.0)
	room.add_spawn(&"rampart_4", &"husk", 1160.0, step, 60.0)
	room.add_spawn(&"rampart_5", &"husk", 1390.0, 0.0, 60.0)
	room.add_raider(&"rampart_raider_1", 820.0)
	room.add_raider(&"rampart_raider_2", 1280.0, 0.0, 80.0, true)

	# O parapeito: baixo e falhado.
	# Torres do adarve, atrás do muro.
	room.add_prop(&"tower_hoarding", 396.0)
	room.add_prop(&"tower_crest", 940.0)
	room.add_wall_row(rng, 0, 6, 1.0, 2.6)
	room.add_wall_row(rng, 10, 15, 0.0, 1.6)
	room.add_wall_row(rng, 27, 34, 0.0, 2.0)
	room.add_wall_row(rng, 39, 46, 0.0, 1.6)
	room.add_wall_row(rng, 50, 53, 1.0, 2.6)
	room.add_prop(&"brazier", 70.0)
	room.add_prop(&"trapdoor", 146.0, 0.0, true)
	# O que se vê pendurado lá embaixo começa aqui, na boca de cada poço.
	room.add_dangling(&"hang_ladder", (PIT.x + PIT.y) * 0.5, -5.0)
	room.add_dangling(&"hang_beams", (DROP.x + DROP.y) * 0.5, -5.0)
	room.add_prop(&"crate", 326.0)
	room.add_prop(&"barrel", 352.0)
	room.add_prop(&"stake_skull", 440.0)
	room.add_prop(&"brazier", 540.0, step)
	room.add_prop(&"statue_broken", 700.0, step * 2)
	room.add_prop(&"brazier", 1000.0)
	room.add_prop(&"rubble_1", 1120.0, step)
	room.add_prop(&"gibbet", 1330.0)
	room.add_prop(&"floor_collapse", 1424.0)
	room.add_prop(&"brazier", 1640.0)
	room.add_prop(&"stake_body", 1676.0)
	room.scatter(rng, SCATTER, 12.0, PIT.x - 8.0, 4)
	room.scatter(rng, SCATTER, PIT.y + 8.0, 474.0, 5)
	room.scatter(rng, SCATTER, 866.0, 1074.0, 6)
	room.scatter(rng, SCATTER, 1246.0, DROP.x - 8.0, 6)
	return room
