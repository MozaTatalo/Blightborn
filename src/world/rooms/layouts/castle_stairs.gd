class_name CastleStairs
extends RefCounted
## Sala "Escadarias do Castelo": a subida da Praça do Reino até a Frente do
## Portão, cavada na encosta do castelo (plano em
## docs/04_Sistemas/Mapa Metroidvania.md).
##
## Quatro lances de pedra em zigue-zague, cada um apoiado na encosta (a
## parede do fundo): sobe-se pelos degraus, um patamar comprido em cada
## virada, cada patamar com o seu bando. A escada de mão da ponta oeste é o
## atalho: vai do chão direto ao segundo patamar, pulando os dois primeiros
## lances (e os Vigias do primeiro patamar atiram em quem a sobe). Lá em
## cima, o terraço do leste dá na Frente do Portão.

const SIZE := Vector2(1900.0, 1100.0)
const STEP := RoomLayout.STEP
## Largura de cada degrau do lance.
const TREAD := 60.0
## Espessura dos patamares e dos degraus soltos (a pedra do lance).
const SLAB := 30.0
## Os patamares: [ponta oeste, ponta leste, altura].
const LANDINGS: Array[Vector3] = [
	Vector3(860.0, 1520.0, 230.0),
	Vector3(520.0, 1280.0, 460.0),
	Vector3(800.0, 1520.0, 690.0),
]
## O terraço do alto, na frente do portão: maciço até o chão.
const TERRACE := Vector3(1760.0, 1900.0, 920.0)
## A encosta do castelo atrás dos lances.
const HILL := Rect2(300.0, 0.0, 1460.0, 1000.0)
## Arcos abertos na encosta: [x da ponta esquerda, altura do peitoril].
const WINDOWS: Array[Vector2] = [
	Vector2(340.0, 560.0), Vector2(1100.0, 760.0), Vector2(1560.0, 300.0), Vector2(480.0, 120.0),
]
const SCATTER: Array[StringName] = [&"pebbles_11", &"pebbles_12", &"bones_0", &"skull", &"bones_2"]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4160
	var room := RoomLayout.new()
	room.id = &"castle_stairs"
	room.title = "Escadarias do Castelo"
	room.subtitle = "quem subia aqui era chamado. quem desce agora, é carregado"
	room.size = SIZE
	room.floor = &"stone"
	room.open_sky = true
	room.vista = &"high"
	room.horizon_lift = 120.0
	room.darkness = Color(0.58, 0.6, 0.7)
	# A encosta mais escura que os lances: quem sobe lê onde pisa.
	room.wall_shade = 0.38
	room.add_back_wall(HILL.position.x, HILL.position.y, HILL.size.x, HILL.size.y, true)
	room.add_ground(0.0, TERRACE.x)
	room.add_ground(TERRACE.x, TERRACE.y, TERRACE.z)

	# Lance 1: do chão ao 1º patamar, subindo para o leste.
	_flight(room, 620.0, 0.0, 1.0)
	# Lance 2: do 1º ao 2º patamar, para o oeste (começa na ponta leste do 1º).
	_flight(room, 1460.0, LANDINGS[0].z, -1.0)
	# Lance 3: do 2º ao 3º, para o leste (começa na ponta oeste do 2º).
	_flight(room, 560.0, LANDINGS[1].z, 1.0)
	# Lance 4: do 3º ao terraço, para o leste.
	_flight(room, 1520.0, LANDINGS[2].z, 1.0)
	for landing: Vector3 in LANDINGS:
		room.add_block(landing.x, landing.z, landing.y - landing.x, SLAB)
	# Seteiras na encosta, para a parede não virar um pano preto só.
	for window: Vector2 in WINDOWS:
		room.add_window(window.x, window.y)
	# O atalho: a escada de mão do chão ao 2º patamar, com o seu estrado.
	room.add_ladder(440.0, 0.0, LANDINGS[1].z, 100.0)

	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, &"kingdom_square", &"east", "Praça do Reino")
	room.add_side_exit(&"east", RoomExit.Edge.RIGHT, TERRACE.z, &"castle_front", &"west", "Frente do Portão")

	# Os bandos: o pé da escada e cada patamar (18 Carcaças); o terraço da
	# chegada fica vazio: quem desce da fogueira não leva lasca na porta. O
	# Vigia dele guarda o 3º patamar.
	room.add_pack(&"foot", &"husk",
			[Vector3(200.0, 0.0, 60.0), Vector3(320.0, 0.0, 50.0), Vector3(1000.0, 0.0, 60.0),
			Vector3(1200.0, 0.0, 60.0), Vector3(1400.0, 0.0, 60.0), Vector3(1600.0, 0.0, 60.0),
			Vector3(1680.0, 0.0, 40.0)])
	room.add_pack(&"landing_1", &"husk",
			[Vector3(960.0, 230.0, 30.0), Vector3(1080.0, 230.0, 40.0), Vector3(1200.0, 230.0, 40.0),
			Vector3(1300.0, 230.0, 30.0)])
	room.add_pack(&"landing_2", &"husk",
			[Vector3(700.0, 460.0, 40.0), Vector3(840.0, 460.0, 40.0), Vector3(980.0, 460.0, 40.0),
			Vector3(1100.0, 460.0, 30.0)])
	room.add_pack(&"landing_3", &"husk",
			[Vector3(900.0, 690.0, 40.0), Vector3(1040.0, 690.0, 40.0), Vector3(1180.0, 690.0, 40.0)])
	room.add_spawn(&"landing_1_watcher", &"watcher", 885.0, 230.0, 15.0).pack = &"landing_1"
	room.add_spawn(&"landing_2_watcher_w", &"watcher", 600.0, 460.0, 20.0).pack = &"landing_2"
	room.add_spawn(&"landing_2_watcher_e", &"watcher", 1240.0, 460.0, 20.0).pack = &"landing_2"
	room.add_spawn(&"landing_3_watcher", &"watcher", 1460.0, 690.0, 20.0).pack = &"landing_3"
	room.add_spawn(&"terrace_watcher", &"watcher", 1300.0, LANDINGS[2].z, 20.0).pack = &"landing_3"

	# O pé da escada e o que caiu dos lances.
	room.add_prop(&"brazier", 60.0)
	room.add_prop(&"corpse_guard_b_blood", 250.0, 0.0, true)
	room.add_prop(&"corpse_guard_sit_spear", 560.0)
	room.add_prop(&"rubble_1", 1100.0)
	room.add_prop(&"corpse_peasant_a_arrow1", 1400.0)
	room.add_prop(&"brazier", 1740.0)
	# Nos patamares: estandartes encostados na encosta, braseiros.
	room.add_prop(&"banner_war", 1000.0, 230.0)
	room.add_prop(&"brazier", 1420.0, 230.0)
	room.add_prop(&"corpse_archer_a_arrow2", 900.0, 460.0, true)
	room.add_prop(&"banner_war", 1180.0, 460.0)
	room.add_prop(&"brazier", 840.0, 690.0)
	room.add_prop(&"corpse_guard_a_arrow1", 1300.0, 690.0)
	room.scatter(rng, SCATTER, 20.0, 600.0, 8)
	room.scatter(rng, SCATTER, 900.0, 1700.0, 8)
	return room


## Um lance de degraus de [param base] ao patamar seguinte ([param base] +
## 5 degraus): o primeiro degrau em [param x], os outros andando
## [constant TREAD] para o lado [param dir]. Cada degrau é alvenaria que
## desce até a altura do patamar de baixo, para o lance ler como uma escada
## de pedra cheia e não como blocos soltos.
static func _flight(room: RoomLayout, x: float, base: float, dir: float) -> void:
	for i: int in 4:
		var left := x + dir * TREAD * i
		room.add_block(left, base + STEP * (i + 1), TREAD, STEP * (i + 1))
