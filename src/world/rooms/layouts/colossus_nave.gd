class_name ColossusNave
extends RefCounted
## Sala "Nave do Colosso": a sala do chefe.
##
## Chão liso e largo, para a luta caber; nas duas pontas, uma galeria de
## andaime 138 px acima, que se alcança pulando por duas tábuas, para respirar e para ver o
## chefe de cima (ele alcança quem fica lá parado: é fôlego, não abrigo). Entra-se pela porta do oeste (Cisterna) ou caindo pelo
## rombo do teto (Adarve), que daqui de baixo não se alcança.
##
## O chefe é do mundo, não de quem entra: a porta nunca tranca, quem estiver
## na sala luta junto, e depois de cair ele fica caído para todos até o
## relógio do [code]WorldState[/code] erguê-lo de novo.

const SIZE := Vector2(1600.0, 560.0)
const TIER := 138.0
const TOP_GAP := Vector2(748.0, 852.0)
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
	room.add_platform(150.0, TIER, 260.0)
	room.add_platform(1250.0, TIER, 260.0)
	# Sobe-se às galerias pulando, por duas tábuas: na arena do chefe não
	# há escada (ficar preso nela, com o Colosso embaixo, é morte certa).
	room.add_hops(460.0, 0.0, TIER, -1.0)
	room.add_hops(1198.0, 0.0, TIER, 1.0)

	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, &"dry_cistern", &"east", "Poço da Guarda")
	room.add_top_exit(&"top", TOP_GAP.x, TOP_GAP.y, &"rampart", &"drop", "Muralha Quebrada")

	room.add_shaft_light(&"top", Color(0.62, 0.7, 0.9, 0.2))

	room.add_boss(&"colossus", &"colossus", "O Colosso de Carcaças", 1100.0)

	# O portal do Colosso: a outra metade da peça que se vê na Cisterna.
	room.add_facade(&"gate_colossus", 0.0)
	room.add_gateway(&"west", 30.0, 82.0, false, 151.0)
	room.add_hanging(&"hang_beams", (TOP_GAP.x + TOP_GAP.y) * 0.5, -16.0)
	# O troféu do Colosso, pendurado no meio da nave.
	room.add_hanging(&"colossus_skull", 1040.0)
	room.add_prop(&"brazier", 110.0)
	room.add_prop(&"pillar", 250.0)
	room.add_prop(&"brazier", 470.0)
	room.add_prop(&"pillar", 600.0)
	room.add_prop(&"skull_pile", 700.0)
	room.add_prop(&"pillar", 950.0)
	room.add_prop(&"brazier", 1080.0)
	room.add_prop(&"pillar", 1210.0)
	room.add_prop(&"candles", 1400.0)
	room.add_prop(&"altar", 1460.0)
	room.add_prop(&"statue", 1540.0)
	room.add_prop(&"blight_large", 1566.0)
	room.add_prop(&"blight_medium", 1350.0)
	room.add_prop(&"brazier", 200.0, TIER)
	room.add_prop(&"brazier", 1460.0, TIER)
	room.scatter(rng, SCATTER, 12.0, SIZE.x - 12.0, 50)
	return room
