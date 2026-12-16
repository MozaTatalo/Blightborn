class_name Ossuary
extends RefCounted
## Sala "Túneis" (era "Ossário"): os túneis por baixo do Posto Avançado. A
## Mãe das Carcaças, que não é do castelo, veio de fora por eles.
##
## Baixa e bem comprida, em dois andares. Chega-se caindo pelo vão do teto,
## em cima de uma torre de andaimes de três lances no meio (limpa: é a
## chegada); sai-se subindo por ela, quase toda no pulo. Os bandos moram nas duas
## alas, no chão e nas galerias. É a sala do chefe global.

const SIZE := Vector2(2400.0, 468.0)
const TIER := 138.0
const TOP_GAP := Vector2(1148.0, 1252.0)
## O poço das Casas do Reino, na ponta leste (só para quem venceu o Carrasco).
const KINGDOM_GAP := Vector2(2240.0, 2344.0)
const KINGDOM_LANDING := SIZE.y - 55.0
const SCATTER: Array[StringName] = [
	&"bones_0", &"bones_1", &"bones_2", &"ribs", &"skull", &"skull", &"bones_1", &"pebbles_11", &"bones_0", &"ribs",
]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4103
	var room := RoomLayout.new()
	room.id = &"ossuary"
	room.title = "Túneis"
	room.subtitle = "por baixo do posto; algo veio de fora por aqui"
	room.size = SIZE
	room.darkness = Color(0.46, 0.46, 0.58)
	# Túnel cavado, não castelo: rocha bruta no fundo e chão de terra batida.
	room.wall_style = &"rock"
	room.floor = &"earth"
	room.add_back_wall(0.0, 0.0, SIZE.x, SIZE.y)
	room.add_ground(0.0, SIZE.x)

	# A torre do meio, por onde se chega e se sai: três andares de andaime
	# debaixo do poço da Cisterna.
	room.add_platform(900.0, TIER, 600.0)
	room.add_platform(1000.0, TIER * 2.0, 400.0)
	room.add_platform(1138.0, TIER * 3.0, 124.0)
	# Sobe-se quase tudo pulando, por tábuas; só o 2º lance (oeste) e o
	# último, até a boca do poço, são de escada.
	room.add_hops(860.0, 0.0, TIER, 1.0)
	room.add_hops(1540.0, 0.0, TIER, -1.0)
	room.add_ladder(1030.0, TIER, TIER * 2.0)
	room.add_hops(1440.0, TIER, TIER * 2.0, -1.0)
	room.add_ladder(1200.0, TIER * 2.0, TIER * 3.0)
	# As duas alas: uma saliência de pedra na parede e uma galeria.
	room.add_block(0.0, TIER, 300.0)
	room.add_platform(380.0, TIER, 340.0)
	room.add_hops(340.0, 0.0, TIER, 1.0)
	room.add_block(2100.0, TIER, 300.0)
	room.add_platform(1680.0, TIER, 340.0)
	room.add_hops(2060.0, 0.0, TIER, -1.0)

	room.add_top_exit(&"top", TOP_GAP.x, TOP_GAP.y, &"dry_cistern", &"pit", "Posto Avançado")
	# Na ponta leste, o poço que sobe para dentro da muralha: uma escada de
	# mão da saliência até o patamar debaixo da boca.
	room.add_ladder((KINGDOM_GAP.x + KINGDOM_GAP.y) * 0.5, TIER, KINGDOM_LANDING, KINGDOM_GAP.y - KINGDOM_GAP.x + 40.0)
	var kingdom := room.add_top_exit(&"kingdom", KINGDOM_GAP.x, KINGDOM_GAP.y, &"kingdom_houses", &"tunnels", "Casas do Reino")
	kingdom.shortcut = true
	room.add_lock(&"kingdom", &"executioner")
	room.add_shaft_light(&"kingdom", Color(0.6, 0.62, 0.76))

	# A torre é limpa (é a chegada); os bandos moram nas alas.
	room.add_pack(&"west_floor", &"husk",
			[Vector3(260.0, 0.0, 70.0), Vector3(480.0, 0.0, 70.0), Vector3(700.0, 0.0, 60.0)])
	room.add_pack(&"west_gallery", &"husk",
			[Vector3(500.0, TIER, 60.0), Vector3(640.0, TIER, 50.0)])
	room.add_pack(&"east_floor", &"husk",
			[Vector3(1700.0, 0.0, 60.0), Vector3(1920.0, 0.0, 70.0), Vector3(2140.0, 0.0, 70.0)])
	room.add_pack(&"east_gallery", &"husk",
			[Vector3(1760.0, TIER, 50.0), Vector3(1900.0, TIER, 60.0)])
	# O chefe global da região dorme aqui embaixo. Quase nunca acorda.
	room.add_global_boss(&"plague_mother", &"plague_mother", WorldAtlas.GLOBAL_BOSS_TITLE, 1200.0)

	room.add_hanging(&"hang_roots", (TOP_GAP.x + TOP_GAP.y) * 0.5, -16.0)
	room.add_prop(&"mine_cart", 64.0)
	# Escoras de mina segurando as galerias e o 1º andar da torre (a travessa
	# fica por baixo da tábua, para não parecer piso).
	for shore: float in [550.0, 1000.0, 1400.0, 1850.0]:
		room.add_prop(&"mine_frame", shore)
	room.add_prop(&"candles", 96.0)
	room.add_prop(&"skull_pile", 170.0)
	room.add_prop(&"brazier", 210.0)
	room.add_prop(&"grave_slab", 560.0)
	room.add_prop(&"rock_rubble", 760.0)
	room.add_prop(&"skull_pile", 840.0)
	room.add_prop(&"candles", 1150.0)
	room.add_prop(&"altar", 1200.0)
	room.add_prop(&"candles", 1250.0)
	room.add_prop(&"skull_pile", 1560.0)
	room.add_prop(&"rock_rubble", 1640.0, 0.0, true)
	room.add_prop(&"grave_slab", 1840.0)
	room.add_prop(&"mine_cart", 1950.0, 0.0, true)
	room.add_prop(&"brazier", 2190.0)
	room.add_prop(&"skull_pile", 2200.0)
	room.add_prop(&"blight_medium", 2310.0)
	room.add_prop(&"blight_large", 2364.0)
	room.add_prop(&"candles", 80.0, TIER)
	# Achados: nas duas saliências das pontas, longe da torre do meio.
	room.add_find(Finds.CLOTH, 30.0, TIER)
	room.add_find(Finds.ASH_POUCH, 2232.0, TIER)
	room.add_prop(&"brazier", 200.0, TIER)
	room.add_prop(&"candles", 2376.0, TIER)
	room.add_prop(&"brazier", 2160.0, TIER)
	room.scatter(rng, SCATTER, 12.0, SIZE.x - 12.0, 78)
	# Quem desceu armado para enfrentar a Mãe das Carcaças e ficou: tudo
	# junto de uma lápide, de um desmoronado ou de um monte de crânios.
	for remain: Array in [
		[536.0, &"shield_broken", true], [586.0, &"sword_broken", false],
		[736.0, &"greatsword_stuck", false], [868.0, &"helm_great", false],
		[1530.0, &"gear_heap", true], [1664.0, &"halberd_stuck", true],
		[1872.0, &"cuirass", false], [1892.0, &"helmet_fallen", true],
	]:
		room.add_decal(remain[1], remain[0], 0.0, remain[2])
	return room
