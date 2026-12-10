class_name WallBreach
extends RefCounted
## Sala "Falha na Muralha": o trecho onde a muralha cedeu, no fim da
## Passarela. Só se chega aqui depois de vencer o Coveiro (a Passarela é
## trancada; ver [WorldKeys]).
##
## No alto do muro, a céu aberto, com o reino lá embaixo. No meio, o rombo:
## o chão desabou e se vê o caminho para dentro dos muros, para as Casas do
## Reino, fechado por uma grade até vencer o Carrasco. Por baixo das tábuas
## desce-se ao Acampamento, o abrigo dos últimos guardas. No leste, a porta da
## Torre do Carrasco, que dá no Pé da Torre (a fogueira da raid 2). As Casas
## do Reino ainda não têm sala: a grade aparece fechada.

const SIZE := Vector2(2200.0, 600.0)
const TIER := 138.0
const STEP := RoomLayout.STEP
## O rombo no chão do muro: há tábuas por cima; baixo + pulo desce por ele
## até o Acampamento ([BreachCamp]).
const BREACH := Vector2(1040.0, 1240.0)
const SCATTER: Array[StringName] = [
	&"pebbles_11", &"pebbles_12", &"planks", &"pebbles_11", &"bones_2", &"weeds_0",
]
## O ferro largado não é espalhado ao acaso (regra do Italo): cada peça fica
## apoiada em algo que a explique, encostada numa mureta ou torre, ao pé de
## um corpo ou junto de ossos. Nada solto no meio do caminho. [x, peça, virada].
const REMAINS: Array[Array] = [
	# Encostados no resto de muro da entrada; o elmo caiu de quem está na estaca.
	[150.0, &"shield_broken", false], [222.0, &"helmet_fallen", true],
	# Lança encostada na mureta.
	[418.0, &"spear_broken", false],
	# Ao pé da torre: flechas dos vigias e o escudo de quem tentou chegar ao rombo.
	[762.0, &"shield_kite", true], [786.0, &"arrows_stuck", false],
	# Do outro lado do rombo: a pilha de quem largou tudo e pulou, contra a mureta.
	[1424.0, &"weapon_pile", false],
	# Aos pés da torre do Carrasco: o estandarte da guarda e o que sobrou dela.
	[1996.0, &"banner_torn", false], [2024.0, &"gear_heap", false], [2104.0, &"halberd_stuck", true],
]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4113
	var room := RoomLayout.new()
	room.id = &"wall_breach"
	room.title = "Falha na Muralha"
	room.subtitle = "o muro cedeu; o reino está logo ali embaixo"
	room.size = SIZE
	room.open_sky = true
	room.vista = &"high"
	room.horizon_lift = 40.0
	room.darkness = Color(0.6, 0.62, 0.72)

	room.add_ground(0.0, BREACH.x)
	room.add_ground(BREACH.y, SIZE.x)
	# Os dois lados do rombo ficaram tortos: um degrau de pedra de cada lado.
	room.add_ground(BREACH.x - 120.0, BREACH.x, STEP)
	room.add_ground(BREACH.y, BREACH.y + 120.0, STEP)
	# Tábuas por cima do rombo: a grade das Casas do Reino fica embaixo delas.
	room.add_platform(BREACH.x, STEP, BREACH.y - BREACH.x)

	# As galerias de madeira dos vigias e a torre do Carrasco no leste.
	room.add_platform(360.0, TIER, 340.0)
	room.add_hops(320.0, 0.0, TIER, 1.0)
	room.add_platform(1400.0, TIER, 300.0)
	room.add_hops(1760.0, 0.0, TIER, -1.0)
	room.add_platform(1480.0, TIER * 2.0, 140.0)
	room.add_ladder(1600.0, TIER, TIER * 2.0)

	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, &"rampart", &"east", "Passarela da Muralha")
	# Quem volta do Acampamento aparece em cima do degrau de pedra da beira
	# (a beira do rombo fica a STEP do chão): no chão ele nasceria dentro da
	# pedra e cairia de novo pelo rombo.
	var breach := room.add_bottom_exit(&"breach", BREACH.x, BREACH.y, BREACH.x - 26.0, &"breach_camp", &"top", "Acampamento")
	breach.arrive.y = -STEP
	# A porta da Torre do Carrasco: dá no Pé da Torre, a fogueira da raid 2.
	room.add_side_exit(&"east", RoomExit.Edge.RIGHT, 0.0, &"tower_foot", &"west", "Pé da Torre")
	room.add_gateway(&"east")

	# Mais duro que a Passarela: é a porta de dois objetivos.
	room.add_pack(&"approach", &"husk",
			[Vector3(500.0, 0.0, 60.0), Vector3(660.0, 0.0, 60.0), Vector3(820.0, 0.0, 50.0)])
	room.add_pack(&"gallery_west", &"husk",
			[Vector3(460.0, TIER, 50.0), Vector3(600.0, TIER, 50.0)])
	room.add_pack(&"breach", &"husk",
			[Vector3(1080.0, STEP, 40.0), Vector3(1150.0, STEP, 40.0)])
	room.add_pack(&"tower_yard", &"husk",
			[Vector3(1500.0, 0.0, 60.0), Vector3(1700.0, 0.0, 60.0), Vector3(1880.0, 0.0, 50.0)])
	room.add_pack(&"tower_gallery", &"husk",
			[Vector3(1460.0, TIER, 50.0), Vector3(1620.0, TIER, 50.0)])
	# Vigias (poucos, regra do Italo): atiram do alto das galerias.
	room.add_spawn(&"gallery_west_watcher", &"watcher", 540.0, TIER, 40.0).pack = &"gallery_west"
	room.add_spawn(&"tower_gallery_watcher", &"watcher", 1540.0, TIER, 40.0).pack = &"tower_gallery"
	# ~4 Carcaças para 1 Vigia (Italo, 2026-12-08): o terceiro no alto da
	# torre, por cima da galeria (só se chega pela escada).
	room.add_spawn(&"tower_top_watcher", &"watcher", 1540.0, TIER * 2.0, 30.0).pack = &"tower_top"
	room.add_raider(&"breach_raider_1", 900.0)

	# O parapeito falhado, as torres e a porta da Torre do Carrasco.
	room.add_wall_row(rng, 0, 8, 0.0, 2.0)
	room.add_wall_row(rng, 12, 30, 0.0, 1.6)
	room.add_wall_row(rng, 40, 46, 0.0, 2.4)
	room.add_prop(&"tower_crest", 620.0)
	room.add_prop(&"brazier", 80.0)
	room.add_prop(&"stake_body", 240.0)
	room.add_prop(&"gibbet", 540.0, TIER)
	room.add_prop(&"rubble_1", BREACH.x - 60.0, STEP)
	room.add_prop(&"rubble_2", BREACH.y + 60.0, STEP)
	room.add_prop(&"floor_collapse", (BREACH.x + BREACH.y) * 0.5 - 56.0, STEP)
	room.add_prop(&"brazier", 1540.0, TIER * 2.0)
	room.add_prop(&"gibbet", 1660.0, TIER)
	room.add_prop(&"tower_hoarding", 2040.0)
	room.add_prop(&"gate_tower", SIZE.x)
	room.add_prop(&"brazier", SIZE.x - 140.0)
	# Os últimos guardas da muralha, mortos sentados de costas para o que
	# sobrou em pé: o da espada no resto de muro da entrada, o arqueiro na
	# base da torre e o da lança (virado) na torre do Carrasco.
	room.add_prop(&"corpse_guard_sit_sword_blood", 190.0)
	room.add_prop(&"corpse_guard_sit_bow_arrows", 726.0)
	room.add_prop(&"corpse_guard_sit_spear_mixed", 1952.0, 0.0, true)
	room.scatter(rng, SCATTER, 12.0, BREACH.x - 128.0, 9)
	room.scatter(rng, SCATTER, BREACH.y + 128.0, SIZE.x - 12.0, 9)
	for remain: Array in REMAINS:
		room.add_decal(remain[1], remain[0], 0.0, remain[2])
	return room
