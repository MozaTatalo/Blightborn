class_name HangedRoad
extends RefCounted
## Sala "Estrada dos Enforcados": a primeira depois do Refúgio.
##
## Um trecho de estrada a céu aberto, comprido e baixo, para aprender o
## mundo: um aclive em dois degraus, dois andaimes e cinco carcaças
## espalhadas, que dá para matar uma a uma ou deixar para trás correndo.
## Oeste: o Refúgio. Leste: a Cisterna Seca.

const SIZE := Vector2(1920.0, 440.0)
const SCATTER: Array[StringName] = [
	&"pebbles_11", &"pebbles_12", &"bones_0", &"bones_2", &"weeds_0", &"weeds_1", &"weeds_2", &"weeds_1", &"planks", &"skull",
]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4101
	var room := RoomLayout.new()
	room.id = &"hanged_road"
	room.title = "Estrada dos Enforcados"
	room.subtitle = "ninguém voltou para tirar os corpos"
	room.size = SIZE
	room.floor = &"earth"
	room.open_sky = true
	room.darkness = Color(0.6, 0.62, 0.72)

	room.add_ground(0.0, SIZE.x)
	# O aclive: dois degraus para subir e um para descer.
	room.add_ground(560.0, 800.0, 40.0)
	room.add_ground(800.0, 1010.0, 86.0)
	room.add_ground(1010.0, 1090.0, 40.0)
	room.add_ground(1420.0, 1620.0, 44.0)
	room.add_platform(300.0, 54.0, 130.0)
	room.add_platform(1140.0, 54.0, 170.0)
	room.add_platform(1240.0, 104.0, 150.0)
	room.add_platform(1700.0, 54.0, 130.0)

	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, WorldAtlas.REFUGE, WorldAtlas.REFUGE_EXIT, "Refúgio")
	room.add_side_exit(&"east", RoomExit.Edge.RIGHT, 0.0, &"dry_cistern", &"west", "Cisterna Seca")

	room.add_spawn(&"road_1", &"husk", 440.0, 0.0, 80.0)
	room.add_spawn(&"road_2", &"husk", 900.0, 86.0, 70.0)
	room.add_spawn(&"road_3", &"husk", 1210.0, 0.0, 70.0)
	room.add_spawn(&"road_4", &"husk", 1520.0, 44.0, 60.0)
	room.add_spawn(&"road_5", &"husk", 1770.0, 0.0, 70.0)
	# Na Invasão eles chegam até a porta do Refúgio.
	room.add_raider(&"road_raider_1", 700.0, 0.0, 80.0, true)
	room.add_raider(&"road_raider_2", 1400.0, 0.0, 80.0, true)

	# O que sobrou do muro da estrada, cada vez mais roído.
	# A muralha do Refúgio ainda de pé junto do portão; o resto é o muro
	# velho da estrada. (Os sorteios queimados mantêm o resto da sala igual.)
	for burn: int in 16:
		rng.randi()
	for column: int in 5:
		room.add_prop([&"rampart_2", &"rampart_1", &"rampart_3", &"rampart_0", &"rampart_2"][column], 84.0 + column * 32.0)
	room.add_prop(&"buttress", 244.0)
	# Torres da muralha antiga, atrás do muro roído.
	room.add_prop(&"tower_crest", 1176.0)
	room.add_prop(&"tower_hoarding", 1620.0)
	room.add_wall_row(rng, 8, 17, 0.0, 2.4)
	room.add_wall_row(rng, 33, 44, 0.0, 3.0)
	room.add_wall_row(rng, 52, 60, 2.0, 4.4)
	# O lado de fora da torre de saída do Refúgio.
	room.add_prop(&"gate_tower_out", -2.0)
	room.add_gateway(&"west", 30.0)
	room.add_prop(&"ivy", 166.0, 17.0)
	room.add_prop(&"brazier", 104.0)
	room.add_prop(&"stake_body", 456.0)
	room.add_prop(&"gibbet", 516.0)
	room.add_prop(&"brazier", 670.0, 40.0)
	room.add_prop(&"dead_tree_1", 740.0, 40.0)
	room.add_prop(&"gibbet", 860.0, 86.0)
	room.add_prop(&"stake_skull", 980.0, 86.0)
	room.add_prop(&"rubble_1", 1050.0, 40.0)
	room.add_prop(&"brazier", 1290.0, 104.0)
	room.add_prop(&"gibbet", 1350.0)
	room.add_prop(&"grave_cross", 1450.0, 44.0)
	room.add_prop(&"grave_tilted", 1486.0, 44.0)
	room.add_prop(&"dead_tree_0", 1570.0, 44.0)
	room.add_prop(&"stake_body", 1660.0)
	# A boca do aqueduto que leva à Cisterna, cortada pela borda.
	# O morro em que o aqueduto se enfia: a encosta desce até a estrada.
	room.add_prop(&"rock_slope", SIZE.x - 164.0)
	room.add_prop(&"gate_aqueduct", SIZE.x)
	room.add_gateway(&"east", 30.0, 62.0)
	room.add_prop(&"brazier", 1664.0)
	room.add_prop(&"blight_small", 1850.0)
	room.scatter(rng, SCATTER, 12.0, 556.0, 16)
	room.scatter(rng, SCATTER, 566.0, 794.0, 5, 40.0)
	room.scatter(rng, SCATTER, 806.0, 1004.0, 5, 86.0)
	room.scatter(rng, SCATTER, 1096.0, 1414.0, 9)
	room.scatter(rng, SCATTER, 1426.0, 1614.0, 4, 44.0)
	room.scatter(rng, SCATTER, 1626.0, SIZE.x - 12.0, 8)
	return room
