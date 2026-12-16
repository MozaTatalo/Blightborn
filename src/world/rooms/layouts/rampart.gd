class_name Rampart
extends RefCounted
## Sala "Passarela da Muralha" (era "Adarve"): o alto da muralha, a céu aberto,
## em cima do Poço da Guarda. Do alto se vê a vila lá embaixo e o castelo.
##
## Chega-se subindo pelo poço da esquerda. Comprido e em andares: o chão da
## muralha, as ameias (um e dois degraus), as galerias de madeira dos
## vigias 138 px acima e um mirante. Cada bando guarda um andar. No fim, à
## direita, segue-se para a Falha na Muralha. Só se chega aqui depois de
## vencer o Coveiro (a grade do Posto Avançado; ver [WorldKeys]).

const SIZE := Vector2(3000.0, 600.0)
const TIER := 138.0
const PIT := Vector2(200.0, 304.0)
const SCATTER: Array[StringName] = [
	&"pebbles_11", &"pebbles_12", &"pebbles_11", &"bones_2", &"planks", &"weeds_0",
]
## Ferro largado: cada peça apoiada em algo que a explique (mureta, torre,
## corpo), nunca solta no meio do caminho (ver [WallBreach]):
## [x, peça, virada, altura do piso em degraus].
const REMAINS: Array[Array] = [
	# Encostados na torre de vigia, de quem subiu pelo alçapão.
	[420.0, &"shield_kite", false, 0], [442.0, &"sword_broken", true, 0],
	[560.0, &"arrows_stuck", false, 0],
	# Na ameia grande, em volta do arqueiro morto.
	[984.0, &"arrows_stuck", true, 2], [1036.0, &"helmet_fallen", false, 2],
	# Contra a torre do meio: onde a guarda tentou segurar.
	[1364.0, &"spear_broken", false, 0], [1386.0, &"shield_broken", false, 0],
	[1742.0, &"halberd_stuck", false, 0],
	# Encostados na torre de vigia do leste.
	[2330.0, &"shield_broken", true, 0], [2352.0, &"axe_stuck", true, 0],
	# Na mureta perto da saída para a Falha: largaram tudo e correram.
	[2702.0, &"weapon_pile", false, 0], [2664.0, &"banner_torn", false, 0], [2908.0, &"greatsword_stuck", false, 0],
]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4104
	var step := RoomLayout.STEP
	var room := RoomLayout.new()
	room.id = &"rampart"
	room.title = "Passarela da Muralha"
	room.subtitle = "daqui atiravam em quem fugia pela estrada"
	room.size = SIZE
	room.open_sky = true
	room.vista = &"high"
	room.horizon_lift = 40.0
	room.darkness = Color(0.62, 0.64, 0.74)

	room.add_ground(0.0, PIT.x)
	room.add_ground(PIT.y, SIZE.x)
	# Ameias: a grande, no meio do caminho, e a baixa, mais adiante.
	room.add_ground(700.0, 800.0, step)
	room.add_ground(800.0, 1200.0, step * 2.0)
	room.add_ground(1200.0, 1300.0, step)
	room.add_ground(1900.0, 2300.0, step)

	# As galerias dos vigias: o caminho de cima, de ponta a ponta.
	room.add_platform(420.0, TIER, 260.0)
	room.add_platform(700.0, step + TIER, 160.0)
	room.add_platform(840.0, step * 2.0 + TIER, 340.0)
	room.add_platform(1160.0, step + TIER, 140.0)
	room.add_platform(1090.0, TIER, 70.0)
	room.add_platform(1420.0, TIER, 460.0)
	room.add_platform(1920.0, step + TIER, 340.0)
	room.add_platform(2380.0, TIER, 260.0)
	# O mirante.
	room.add_platform(1500.0, TIER * 2.0, 160.0)

	# Quase tudo se sobe pulando: as ameias são degraus e umas tábuas soltas
	# fazem o resto. Escada de mão, só no mirante e na galeria da ameia baixa.
	room.add_platform(650.0, step * 2.0, 70.0)
	room.add_platform(1300.0, step * 2.0, 140.0)
	room.add_platform(2280.0, step * 2.0, 120.0)
	room.add_ladder(1635.0, TIER, TIER * 2.0)
	room.add_ladder(2235.0, step, step + TIER)

	# Tábuas sobre os dois poços: fica-se em cima; baixo + pulo desce.
	room.add_platform(PIT.x, 0.0, PIT.y - PIT.x)

	room.add_bottom_exit(&"pit", PIT.x, PIT.y, PIT.y + 28.0, &"dry_cistern", &"top", "Posto Avançado")
	room.add_side_exit(&"east", RoomExit.Edge.RIGHT, 0.0, &"wall_breach", &"west", "Falha na Muralha")

	# Sentinelas: um bando por andar. A chegada (o poço da esquerda) é limpa.
	room.add_pack(&"gate", &"husk", [Vector3(590.0, 0.0, 50.0)])
	room.add_pack(&"battlement", &"husk",
			[Vector3(900.0, step * 2.0, 50.0), Vector3(1020.0, step * 2.0, 60.0), Vector3(1140.0, step * 2.0, 50.0)])
	room.add_pack(&"battlement_top", &"husk",
			[Vector3(980.0, step * 2.0 + TIER, 60.0), Vector3(1110.0, step * 2.0 + TIER, 50.0)])
	room.add_pack(&"yard", &"husk",
			[Vector3(1480.0, 0.0, 60.0), Vector3(1640.0, 0.0, 70.0), Vector3(1800.0, 0.0, 60.0)])
	room.add_pack(&"gallery", &"husk", [Vector3(1780.0, TIER, 60.0)])
	room.add_pack(&"low_wall", &"husk",
			[Vector3(1980.0, step, 50.0), Vector3(2110.0, step, 60.0), Vector3(2230.0, step, 50.0)])
	room.add_pack(&"low_wall_top", &"husk",
			[Vector3(2020.0, step + TIER, 50.0), Vector3(2150.0, step + TIER, 50.0)])
	# Vigias no alto do parapeito, um de cada lado.
	room.add_spawn(&"battlement_watcher", &"watcher", 1050.0, step * 2.0 + TIER, 40.0).pack = &"battlement_top"
	room.add_spawn(&"low_wall_watcher", &"watcher", 2090.0, step + TIER, 40.0).pack = &"low_wall_top"
	# ~4 Carcaças para 1 Vigia (Italo, 2026-12-08): um na guarita de quem sobe
	# do poço e um no poleiro alto sobre o pátio (só se chega pela escada).
	room.add_spawn(&"gate_watcher", &"watcher", 560.0, TIER, 50.0).pack = &"gate"
	room.add_spawn(&"perch_watcher", &"watcher", 1580.0, TIER * 2.0, 40.0).pack = &"gallery"
	room.add_pack(&"breach", &"husk",
			[Vector3(2440.0, 0.0, 60.0), Vector3(2600.0, 0.0, 60.0), Vector3(2480.0, TIER, 50.0)])
	room.add_raider(&"rampart_raider_1", 1360.0)
	room.add_raider(&"rampart_raider_2", 2700.0, 0.0, 60.0, true)

	# O parapeito: baixo e falhado. Guaritas de madeira do adarve, atrás do muro.
	room.add_prop(&"watch_post", 396.0)
	room.add_prop(&"watch_post", 1360.0, 0.0, true)
	room.add_prop(&"watch_post", 2330.0)
	room.add_wall_row(rng, 0, 6, 1.0, 2.6)
	room.add_wall_row(rng, 10, 20, 0.0, 1.6)
	room.add_wall_row(rng, 41, 58, 0.0, 2.0)
	room.add_wall_row(rng, 74, 86, 0.0, 1.6)
	room.add_wall_row(rng, 91, 93, 1.0, 2.6)
	room.add_prop(&"brazier", 70.0)
	room.add_prop(&"trapdoor", PIT.x - 54.0, 0.0, true)
	# O que se vê pendurado lá embaixo começa aqui, na boca de cada poço.
	room.add_dangling(&"hang_ladder", (PIT.x + PIT.y) * 0.5, -5.0)
	room.add_prop(&"crate", 326.0)
	room.add_prop(&"barrel", 352.0)
	room.add_prop(&"stake_skull", 640.0)
	room.add_prop(&"brazier", 750.0, step)
	room.add_prop(&"statue_broken", 1060.0, step * 2.0)
	room.add_prop(&"brazier", 1160.0, step * 2.0 + TIER)
	room.add_prop(&"gibbet", 1560.0)
	room.add_prop(&"brazier", 1560.0, TIER * 2.0)
	room.add_prop(&"stake_body", 1870.0)
	# Os arqueiros da muralha, mortos no posto de onde atiravam.
	room.add_prop(&"corpse_archer_a_arrow2", 1010.0, step * 2.0)
	room.add_prop(&"corpse_archer_b_mixed", 2010.0, step, true)
	room.add_prop(&"rubble_1", 2060.0, step)
	room.add_prop(&"brazier", 2280.0, step)
	room.add_prop(&"gibbet", 2520.0, TIER)
	room.add_prop(&"brazier", SIZE.x - 60.0)
	room.add_prop(&"stake_body", SIZE.x - 24.0)
	room.scatter(rng, SCATTER, 12.0, PIT.x - 8.0, 3)
	room.scatter(rng, SCATTER, PIT.y + 8.0, 694.0, 5)
	room.scatter(rng, SCATTER, 806.0, 1194.0, 5, step * 2.0)
	room.scatter(rng, SCATTER, 1306.0, 1894.0, 8)
	room.scatter(rng, SCATTER, 1906.0, 2294.0, 5, step)
	room.scatter(rng, SCATTER, 2306.0, SIZE.x - 12.0, 7)
	for remain: Array in REMAINS:
		room.add_decal(remain[1], remain[0], step * float(remain[3]), remain[2])
	return room
