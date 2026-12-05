class_name ColossusNave
extends RefCounted
## Sala "Nave do Colosso": a sala do chefe.
##
## Chão liso e largo, para a luta caber; dois andaimes baixos nas pontas
## para respirar. Entra-se pela porta do oeste (Cisterna) ou caindo pelo
## rombo do teto (Adarve), que daqui de baixo não se alcança.
##
## O chefe é do mundo, não de quem entra: a porta nunca tranca, quem estiver
## na sala luta junto, e depois de cair ele fica caído para todos até o
## relógio do [code]WorldState[/code] erguê-lo de novo.

const SIZE := Vector2(1100.0, 520.0)
const TOP_GAP := Vector2(480.0, 584.0)
const SCATTER: Array[StringName] = [
	&"bones_0", &"bones_1", &"bones_2", &"ribs", &"skull", &"pebbles_11", &"shield_broken", &"sword_broken",
]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4105
	var room := RoomLayout.new()
	room.id = &"colossus_nave"
	room.title = "Nave do Colosso"
	room.subtitle = "muitas carcaças, um corpo só"
	room.size = SIZE
	room.darkness = Color(0.52, 0.5, 0.6)
	room.add_back_wall(0.0, 0.0, SIZE.x, SIZE.y)

	room.add_ground(0.0, SIZE.x)
	room.add_platform(110.0, 54.0, 140.0)
	room.add_platform(850.0, 54.0, 140.0)

	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, &"dry_cistern", &"east", "Cisterna Seca")
	room.add_top_exit(&"top", TOP_GAP.x, TOP_GAP.y, &"rampart", &"drop", "Adarve")

	room.add_shaft_light(&"top", Color(0.62, 0.7, 0.9, 0.2))

	room.add_boss(&"colossus", &"colossus", "O Colosso de Carcaças", 770.0)

	# O portal do Colosso: a outra metade da peça que se vê na Cisterna.
	room.add_facade(&"gate_colossus", 0.0)
	room.add_gateway(&"west", 30.0, 82.0, false, 151.0)
	room.add_hanging(&"hang_beams", (TOP_GAP.x + TOP_GAP.y) * 0.5, -16.0)
	# O troféu do Colosso, pendurado no meio da nave.
	room.add_hanging(&"colossus_skull", 700.0)
	room.add_prop(&"brazier", 96.0)
	room.add_prop(&"pillar", 230.0)
	room.add_prop(&"brazier", 330.0)
	room.add_prop(&"pillar", 430.0)
	room.add_prop(&"skull_pile", 520.0)
	room.add_prop(&"pillar", 640.0)
	room.add_prop(&"brazier", 740.0)
	room.add_prop(&"pillar", 840.0)
	room.add_prop(&"candles", 930.0)
	room.add_prop(&"altar", 985.0)
	room.add_prop(&"statue", 1050.0)
	room.add_prop(&"blight_large", 1070.0)
	room.add_prop(&"blight_medium", 905.0)
	room.scatter(rng, SCATTER, 12.0, SIZE.x - 12.0, 34)
	return room
