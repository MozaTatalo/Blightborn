class_name HangedRoad
extends RefCounted
## Sala "Arredores da Muralha" (era "Estrada dos Enforcados", que agora é o nome
## do capítulo): a primeira depois do Refúgio, fora dos muros. Ao fundo, o
## castelo e a muralha da vila surgem do lado leste conforme se anda.
##
## Estrada a céu aberto em andares: o chão, os andaimes dos carrascos
## (138 px acima, três degraus) e um mirante no alto. Cada bando de
## carcaças é dono de um andar; quem está no chão vê o bando de cima, mas
## só briga com ele quando sobe a escada. Pelos andaimes dá para cruzar
## a sala quase inteira por cima; pelo chão, o caminho é mais cheio.
## As duas pontas da sala são limpas: ninguém toma golpe ao chegar.
## Oeste: o Refúgio. Leste: o Posto Avançado. Entre as covas e o aqueduto,
## a vala comum desce para o Cemitério.

const SIZE := Vector2(3200.0, 600.0)
## A vala que desce para o Cemitério (tábuas por cima: baixo + pulo desce).
const GRAVE_PIT := Vector2(2320.0, 2424.0)
## Altura de um andar acima do piso em que ele se apoia (três degraus):
## os postes do andaime alcançam e a escada de mão não cansa.
const TIER := 138.0
## Até onde (px, na horizontal) o enforcado de emboscada sente quem passa.
const HANGED_DROP := 70.0
const SCATTER: Array[StringName] = [
	&"pebbles_11", &"pebbles_12", &"bones_0", &"bones_2", &"weeds_0", &"weeds_1", &"weeds_2", &"weeds_1", &"planks", &"skull",
]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4101
	var room := RoomLayout.new()
	room.id = &"hanged_road"
	room.title = "Arredores da Muralha"
	room.subtitle = "ninguém voltou para tirar os corpos"
	room.size = SIZE
	room.floor = &"soil"
	room.open_sky = true
	room.vista = &"approach"
	room.darkness = Color(0.6, 0.62, 0.72)

	room.add_ground(0.0, GRAVE_PIT.x)
	room.add_ground(GRAVE_PIT.y, SIZE.x)
	room.add_platform(GRAVE_PIT.x, 0.0, GRAVE_PIT.y - GRAVE_PIT.x)
	# O morro do meio e o campo das covas, mais adiante.
	room.add_ground(1100.0, 1180.0, 46.0)
	room.add_ground(1180.0, 1640.0, 92.0)
	room.add_ground(1640.0, 1720.0, 46.0)
	room.add_ground(2000.0, 2300.0, 46.0)

	# O caminho de cima, da esquerda para a direita: sempre um passo
	# para cima ou para baixo, nunca um salto no escuro.
	room.add_platform(520.0, TIER, 540.0)
	room.add_platform(1100.0, 46.0 + TIER, 80.0)
	room.add_platform(1220.0, 92.0 + TIER, 380.0)
	room.add_platform(1640.0, 46.0 + TIER, 80.0)
	room.add_platform(1800.0, TIER, 190.0)
	room.add_platform(2010.0, 46.0 + TIER, 280.0)
	room.add_platform(2380.0, TIER, 320.0)
	# O mirante, por cima do primeiro andaime do campo.
	room.add_platform(1830.0, TIER * 2.0, 140.0)

	room.add_ladder(545.0, 0.0, TIER)
	room.add_ladder(1245.0, 92.0, 92.0 + TIER)
	room.add_ladder(1825.0, 0.0, TIER)
	room.add_ladder(1945.0, TIER, TIER * 2.0)
	room.add_ladder(2675.0, 0.0, TIER)

	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, WorldAtlas.REFUGE, WorldAtlas.REFUGE_EXIT, "Refúgio")
	room.add_side_exit(&"east", RoomExit.Edge.RIGHT, 0.0, &"dry_cistern", &"west", "Posto Avançado")
	room.add_bottom_exit(&"grave_pit", GRAVE_PIT.x, GRAVE_PIT.y, GRAVE_PIT.x - 26.0, &"cemetery", &"top", "Cemitério")

	# Os bandos: Vector3(x, altura, quanto vagueia).
	room.add_pack(&"yard", &"husk",
			[Vector3(470.0, 0.0, 60.0), Vector3(700.0, 0.0, 70.0), Vector3(900.0, 0.0, 70.0)])
	# Enforcados de emboscada (pente fino 2026-12-16): parecem só mais um
	# corpo na forca e despencam em cima de quem passa por baixo. Tomaram
	# o lugar de uma Carcaça do bando, a conta da sala não mudou.
	room.add_hanged(&"gallows_hanged", &"husk", 660.0, false, TIER, HANGED_DROP).pack = &"gallows"
	# Vigias (Italo, 2026-12-08: ~4 Carcaças para 1 Vigia em cada sala). Cada
	# um num ponto alto que guarda uma passagem: é um pequeno desafio, não
	# um atirador ao acaso. Só um atira por vez no mesmo alvo (Enemy.SHOOTERS).
	room.add_spawn(&"gallows_watcher", &"watcher", 960.0, TIER, 50.0).pack = &"gallows"
	room.add_pack(&"hill", &"husk",
			[Vector3(1430.0, 92.0, 70.0), Vector3(1560.0, 92.0, 50.0)])
	room.add_hanged(&"hill_hanged", &"husk", 1350.0, false, 92.0, HANGED_DROP).pack = &"hill"
	room.add_pack(&"hill_top", &"husk", [Vector3(1400.0, 92.0 + TIER, 70.0)])
	# Um Vigia (atira lascas de osso) no alto do morro: obriga a subir.
	room.add_spawn(&"hill_top_2", &"watcher", 1530.0, 92.0 + TIER, 50.0).pack = &"hill_top"
	room.add_pack(&"graves", &"husk",
			[Vector3(1900.0, 0.0, 60.0), Vector3(2040.0, 46.0, 60.0), Vector3(2170.0, 46.0, 60.0), Vector3(2540.0, 0.0, 60.0)])
	room.add_pack(&"graves_top", &"husk", [Vector3(2140.0, 46.0 + TIER, 60.0)])
	# O mirante por cima do campo e o fim do aqueduto, junto da saída leste.
	room.add_spawn(&"lookout_watcher", &"watcher", 1900.0, TIER * 2.0, 30.0).pack = &"graves_top"
	room.add_spawn(&"aqueduct_watcher", &"watcher", 2610.0, TIER, 50.0).pack = &"aqueduct"
	room.add_hanged(&"aqueduct_hanged", &"husk", 2500.0, true, TIER, HANGED_DROP).pack = &"aqueduct"
	# Na Invasão eles chegam até a porta do Refúgio.
	room.add_raider(&"road_raider_1", 1020.0, 0.0, 80.0, true)
	room.add_raider(&"road_raider_2", 2620.0, 0.0, 80.0, true)

	# A muralha do Refúgio ainda de pé junto do portão; o resto é o muro
	# velho da estrada, cada vez mais roído.
	for burn: int in 16:
		rng.randi()
	for column: int in 5:
		room.add_prop([&"rampart_2", &"rampart_1", &"rampart_3", &"rampart_0", &"rampart_2"][column], 84.0 + column * 32.0)
	room.add_prop(&"buttress", 244.0)
	# Torres da muralha antiga, atrás do muro roído.
	room.add_prop(&"tower_crest", 1010.0)
	room.add_prop(&"tower_hoarding", 2860.0)
	room.add_wall_row(rng, 8, 15, 0.0, 2.4)
	room.add_wall_row(rng, 19, 31, 0.0, 3.0)
	room.add_wall_row(rng, 55, 62, 0.0, 3.6)
	room.add_wall_row(rng, 73, 86, 2.0, 4.4)
	room.add_wall_row(rng, 90, 96, 0.0, 3.0)
	# O lado de fora da torre de saída do Refúgio.
	room.add_prop(&"gate_tower_out", -2.0)
	room.add_gateway(&"west", 30.0)
	room.add_prop(&"ivy", 166.0, 17.0)
	room.add_prop(&"brazier", 104.0)
	room.add_prop(&"stake_skull", 300.0)
	room.add_prop(&"stake_body", 420.0)
	room.add_prop(&"gibbet", 900.0, TIER)
	room.add_prop(&"brazier", 1030.0, TIER)
	room.add_prop(&"dead_tree_1", 780.0)
	room.add_prop(&"corpse_washer_b_arrow2", 540.0)
	room.add_prop(&"corpse_smith_b_arrow1", 2120.0, 46.0, true)
	room.add_prop(&"corpse_guard_b", 1060.0, 0.0, true)
	room.add_prop(&"rubble_1", 1140.0, 46.0)
	room.add_prop(&"brazier", 1200.0, 92.0)
	room.add_prop(&"stake_body", 1480.0, 92.0)
	room.add_prop(&"dead_tree_0", 1600.0, 92.0)
	room.add_prop(&"gibbet", 1480.0, 92.0 + TIER)
	room.add_prop(&"stake_skull", 1760.0)
	room.add_prop(&"brazier", 1850.0, TIER * 2.0)
	# Achado: no fundo do mirante, atrás do Vigia.
	room.add_find(Finds.CLOTH, 1955.0, TIER * 2.0)
	room.add_prop(&"grave_cross", 2040.0, 46.0)
	room.add_prop(&"grave_tilted", 2076.0, 46.0)
	room.add_prop(&"grave_cross", 2180.0, 46.0)
	room.add_prop(&"dead_tree_0", 2260.0, 46.0)
	room.add_prop(&"grave_tilted", 2290.0)
	room.add_prop(&"stake_body", 2760.0)
	room.add_prop(&"dead_tree_1", 2900.0)
	# A boca do aqueduto que leva à Cisterna, cortada pela borda.
	# O morro em que o aqueduto se enfia: a encosta desce até a estrada.
	room.add_prop(&"rock_slope", SIZE.x - 164.0)
	room.add_prop(&"gate_aqueduct", SIZE.x)
	room.add_gateway(&"east", 30.0, 62.0)
	room.add_prop(&"brazier", SIZE.x - 256.0)
	room.add_prop(&"blight_small", SIZE.x - 70.0)
	room.scatter(rng, SCATTER, 12.0, 1094.0, 26)
	room.scatter(rng, SCATTER, 1186.0, 1634.0, 10, 92.0)
	room.scatter(rng, SCATTER, 1726.0, 1994.0, 7)
	room.scatter(rng, SCATTER, 2006.0, 2294.0, 7, 46.0)
	room.scatter(rng, SCATTER, 2306.0, GRAVE_PIT.x - 8.0, 2)
	room.scatter(rng, SCATTER, GRAVE_PIT.y + 8.0, SIZE.x - 12.0, 18)
	return room
