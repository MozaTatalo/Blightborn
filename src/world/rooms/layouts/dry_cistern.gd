class_name DryCistern
extends RefCounted
## Sala "Posto Avançado" (era "Cisterna Seca"): o posto da guarda do lado de
## fora da muralha, colado nela; o centro do capítulo. Nos andares de cima a
## parede tem arcos abertos, e por eles se vê o castelo além da muralha.
##
## Um poço largo de seis andares (138 px cada), com um vão livre no meio:
## galerias de andaime dos dois lados, saliências de pedra presas às
## paredes e duas pontes de tábua. Sobe-se pulando por tábuas soltas, com uma
## escada de mão a cada dois andares; cada andar tem o seu bando. Do chão, o poço do meio
## leva aos Túneis e o vão do teto, em cima da galeria da direita, sobe para a
## Passarela da Muralha: trancado com uma grade até vencer o Coveiro
## ([WorldKeys]).

const SIZE := Vector2(1920.0, 880.0)
const TIER := 138.0
## Altura do peitoril dos arcos abertos na parede do fundo.
const WINDOW_SILL := TIER * 3.0 + 40.0
## Onde ficam os arcos (x da ponta esquerda de cada um): uma arcada.
const WINDOWS: Array[float] = [60.0, 300.0, 540.0, 780.0, 1020.0, 1300.0, 1540.0]
const PIT := Vector2(860.0, 964.0)
const TOP_GAP := Vector2(1160.0, 1264.0)
const SCATTER: Array[StringName] = [
	&"pebbles_11", &"pebbles_12", &"pebbles_11", &"bones_0", &"bones_1", &"ribs", &"planks", &"skull", &"weeds_0",
]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4102
	var room := RoomLayout.new()
	room.id = &"dry_cistern"
	room.title = "Posto Avançado"
	room.subtitle = "o posto da guarda do lado de fora; ninguém voltou para os catres"
	room.size = SIZE
	room.darkness = Color(0.5, 0.52, 0.64)
	# No alto da muralha: pelos arcos dos andares de cima se vê a vila lá
	# embaixo e o castelo ao fundo.
	room.vista = &"outpost"
	room.horizon_lift = WINDOW_SILL + 90.0
	room.add_back_wall(0.0, -100.0, SIZE.x, SIZE.y + 100.0)
	for x: float in WINDOWS:
		room.add_window(x, WINDOW_SILL)

	room.add_ground(0.0, PIT.x)
	room.add_ground(PIT.y, SIZE.x)

	# Galerias de andaime, da esquerda e da direita do vão do meio. As do
	# 2º e do 4º andar atravessam o vão: são as pontes.
	room.add_platform(260.0, TIER, 560.0)
	room.add_platform(1000.0, TIER, 700.0)
	room.add_platform(360.0, TIER * 2.0, 1200.0)
	room.add_platform(300.0, TIER * 3.0, 480.0)
	room.add_platform(1040.0, TIER * 3.0, 600.0)
	room.add_platform(340.0, TIER * 4.0, 1160.0)
	room.add_platform(420.0, TIER * 5.0, 360.0)
	room.add_platform(1000.0, TIER * 5.0, 400.0)
	# O último lance, debaixo do vão do teto.
	room.add_platform(1150.0, TIER * 6.0, 124.0)
	# Saliências de pedra, presas às paredes.
	room.add_block(0.0, TIER * 2.0, 300.0)
	room.add_block(0.0, TIER * 4.0, 260.0)
	room.add_block(1640.0, TIER * 3.0, 280.0)

	# Sobe-se quase tudo pulando, por tábuas soltas (duas por andar); três
	# lances, em lados trocados, são de escada de mão.
	room.add_hops(220.0, 0.0, TIER, 1.0)
	room.add_ladder(1660.0, 0.0, TIER)
	room.add_hops(760.0, TIER, TIER * 2.0, -1.0)
	room.add_hops(1600.0, TIER, TIER * 2.0, -1.0)
	room.add_ladder(400.0, TIER * 2.0, TIER * 3.0)
	room.add_hops(1100.0, TIER * 2.0, TIER * 3.0, 1.0)
	room.add_hops(700.0, TIER * 3.0, TIER * 4.0, -1.0)
	room.add_hops(1200.0, TIER * 3.0, TIER * 4.0, 1.0)
	room.add_ladder(460.0, TIER * 4.0, TIER * 5.0)
	room.add_hops(960.0, TIER * 4.0, TIER * 5.0, 1.0)
	# O último lance, até o vão do teto: do alto dele o pulo passa pelo vão.
	room.add_hops(1110.0, TIER * 5.0, TIER * 6.0, 1.0)

	# Lá em cima é a Muralha Quebrada, a céu aberto: a luz desce pelo vão.
	room.add_shaft_light(&"top", Color(0.62, 0.7, 0.9, 0.2))

	# Tábuas sobre a boca do poço: fica-se em cima; baixo + pulo desce.
	room.add_platform(PIT.x, 0.0, PIT.y - PIT.x)

	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, &"hanged_road", &"east", "Arredores da Muralha")
	room.add_bottom_exit(&"pit", PIT.x, PIT.y, PIT.x - 26.0, &"ossuary", &"top", "Túneis")
	room.add_top_exit(&"top", TOP_GAP.x, TOP_GAP.y, &"rampart", &"pit", "Passarela da Muralha")
	room.add_lock(&"top", &"gravedigger")

	# O poço do Ossário respira verde enquanto a Mãe das Carcaças está desperta.
	room.add_omen((PIT.x + PIT.y) * 0.5, -14.0, Color(0.45, 1.0, 0.3), &"", 110.0)

	# Um bando por andar e por lado. As chegadas (porta do oeste, poço,
	# porta do leste e vão do teto) ficam limpas.
	room.add_pack(&"floor_west", &"husk",
			[Vector3(430.0, 0.0, 60.0), Vector3(540.0, 0.0, 60.0), Vector3(650.0, 0.0, 50.0)])
	room.add_pack(&"floor_east", &"husk",
			[Vector3(1240.0, 0.0, 60.0), Vector3(1400.0, 0.0, 70.0), Vector3(1560.0, 0.0, 60.0)])
	room.add_pack(&"first_west", &"husk",
			[Vector3(480.0, TIER, 60.0), Vector3(660.0, TIER, 60.0)])
	room.add_pack(&"first_east", &"husk",
			[Vector3(1180.0, TIER, 60.0), Vector3(1340.0, TIER, 60.0)])
	room.add_pack(&"second", &"husk",
			[Vector3(560.0, TIER * 2.0, 70.0), Vector3(900.0, TIER * 2.0, 60.0), Vector3(1280.0, TIER * 2.0, 70.0)])
	room.add_pack(&"third_west", &"husk",
			[Vector3(520.0, TIER * 3.0, 60.0), Vector3(640.0, TIER * 3.0, 50.0)])
	room.add_pack(&"third_east", &"husk", [Vector3(1200.0, TIER * 3.0, 60.0)])
	room.add_pack(&"fourth", &"husk",
			[Vector3(600.0, TIER * 4.0, 70.0), Vector3(900.0, TIER * 4.0, 60.0), Vector3(1220.0, TIER * 4.0, 60.0)])
	room.add_pack(&"fifth", &"husk", [Vector3(620.0, TIER * 5.0, 60.0)])
	# Vigias nos andares altos: atiram em quem sobe pelo vão do meio.
	room.add_spawn(&"second_watcher", &"watcher", 1100.0, TIER * 2.0, 40.0).pack = &"second"
	room.add_spawn(&"fourth_watcher", &"watcher", 760.0, TIER * 4.0, 40.0).pack = &"fourth"
	# ~4 Carcaças para 1 Vigia (Italo, 2026-12-08), um por andar, alternando
	# os lados do poço; o último guarda a subida para a Passarela da Muralha.
	room.add_spawn(&"first_watcher", &"watcher", 1500.0, TIER, 40.0).pack = &"first_east"
	room.add_spawn(&"third_watcher", &"watcher", 1380.0, TIER * 3.0, 40.0).pack = &"third_east"
	room.add_spawn(&"top_watcher", &"watcher", 1300.0, TIER * 5.0, 40.0).pack = &"fifth_east"
	# Saqueadores: a cisterna é passagem, e eles disputam o chão com a praga.
	room.add_raider(&"cistern_raider_1", 600.0)
	room.add_raider(&"cistern_raider_2", 1100.0)
	room.add_raider(&"cistern_raider_3", 1760.0, 0.0, 80.0, true)

	# As entradas: o arco de serviço (Arredores) e a boca dos Túneis.
	# Cada porta é a mesma peça dos dois lados, cortada ao meio pela borda:
	# metade aparece aqui, a outra metade na sala vizinha.
	# Aqui dentro o aqueduto aparece sem o morro: só a alvenaria (arco,
	# calha e fuste), encaixada na parede de tijolo.
	room.add_facade(&"gate_aqueduct_in", 0.0)
	room.add_gateway(&"west", 30.0, 62.0, false, 251.0)
	room.add_prop(&"crypt_hatch", PIT.y + 52.0)
	# As raízes que se veem do Ossário descem por este poço.
	room.add_dangling(&"hang_roots", (PIT.x + PIT.y) * 0.5, -3.0, false, true)
	# A escada desce do Adarve até o andaime de cima.
	room.add_hanging(&"hang_ladder", (TOP_GAP.x + TOP_GAP.y) * 0.5, -36.0)
	room.add_prop(&"brazier", 110.0)
	room.add_prop(&"pillar", 340.0)
	room.add_prop(&"well", 560.0)
	room.add_prop(&"skull_pile", 720.0)
	room.add_prop(&"rubble_1", 1120.0)
	room.add_prop(&"pillar", 1240.0)
	room.add_prop(&"statue_broken", 1480.0)
	room.add_prop(&"pillar", 1740.0)
	room.add_prop(&"brazier", 1860.0)
	room.add_prop(&"brazier", 60.0, TIER * 2.0)
	room.add_prop(&"barrel_broken", 150.0, TIER * 2.0)
	room.add_prop(&"candles", 230.0, TIER * 2.0)
	room.add_prop(&"brazier", 60.0, TIER * 4.0)
	room.add_prop(&"stake_skull", 150.0, TIER * 4.0)
	room.add_prop(&"brazier", 1700.0, TIER * 3.0)
	room.add_prop(&"crate", 1770.0, TIER * 3.0)
	room.add_prop(&"brazier", 1040.0, TIER * 5.0)
	# Tochas de parede entre os braseiros: o posto não tem trecho no breu.
	for x: float in [450.0, 790.0, 1370.0]:
		room.add_prop(&"wall_torch", x, 70.0)
	for x: float in [700.0, 1320.0]:
		room.add_prop(&"wall_torch", x, TIER * 2.0 + 70.0)
	room.scatter(rng, SCATTER, 12.0, PIT.x - 8.0, 18)
	room.scatter(rng, SCATTER, PIT.y + 8.0, SIZE.x - 12.0, 20)
	return room
