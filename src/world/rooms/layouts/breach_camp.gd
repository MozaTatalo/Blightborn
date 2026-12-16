class_name BreachCamp
extends RefCounted
## Sala "Acampamento": o posto dos últimos guardas, no oco debaixo
## do rombo da muralha. Pequena, fechada e segura (decisão do Italo,
## 2026-12-09): nenhum bicho, nenhuma loja; uma fogueira no meio, caixotes,
## uma cabana e alguns guardas.
##
## A fogueira é obra coletiva ([constant WorkCatalog.FORWARD_FIRE]): a
## região junta cinzas para acendê-la. Acesa, serve para descansar (curar),
## pegar ataduras do próprio estoque e trocar de herói, arma, árvore e
## equipamento sem voltar ao Refúgio, e quem chega guarda as cinzas que
## carrega. Não é ponto de renascer.
##
## Chega-se caindo pelo rombo da Falha na Muralha; sobe-se de volta pela
## escada de mão do meio. A porta do leste dá nas Casas do Reino (só para
## quem venceu o Carrasco).

const SIZE := Vector2(880.0, 300.0)
## Vão do teto (o rombo da Falha, visto de baixo).
const TOP_GAP := Vector2(246.0, 350.0)
## Altura do patamar de onde se alcança o vão.
const LANDING := 248.0
const FIRE_X := 480.0


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4120
	var room := RoomLayout.new()
	room.id = &"breach_camp"
	room.title = "Acampamento"
	room.subtitle = "os últimos guardas da muralha. aqui dá para sentar"
	room.size = SIZE
	room.floor = &"soil"
	# Mais claro e mais quente que as outras salas fechadas: é abrigo.
	room.darkness = Color(0.62, 0.58, 0.60)
	room.add_back_wall(0.0, 0.0, SIZE.x, SIZE.y)
	room.add_ground(0.0, SIZE.x)

	# A subida de volta: duas tábuas, o patamar e a escada até o rombo.
	room.add_platform(TOP_GAP.x - 30.0, LANDING, TOP_GAP.y - TOP_GAP.x + 60.0)
	room.add_ladder((TOP_GAP.x + TOP_GAP.y) * 0.5, 0.0, LANDING)
	room.add_top_exit(&"top", TOP_GAP.x, TOP_GAP.y, &"wall_breach", &"breach", "Falha na Muralha")
	room.add_shaft_light(&"top", Color(0.72, 0.74, 0.9))
	# A porta do leste dá nas Casas do Reino, dentro da muralha. Só passa
	# quem já venceu o Carrasco: até lá o portão levadiço fica descido.
	room.add_side_exit(&"east", RoomExit.Edge.RIGHT, 0.0, &"kingdom_houses", &"west", "Casas do Reino")
	room.add_lock(&"east", &"executioner")
	room.add_facade(MissionRooms.DOOR, SIZE.x)
	room.add_gateway(&"east", 30.0, 68.0, false, 151.0)

	# A cabana e o dormitório de um lado, a fogueira e as provisões do outro.
	room.add_prop(&"tent_front", 112.0)
	room.add_prop(&"weapon_rack", 590.0)
	# O depósito do acampamento fica debaixo de um toldo de lona.
	room.add_prop(&"canvas_shelter", 700.0)
	room.add_camp_fire(FIRE_X)
	room.add_prop(&"bedroll", FIRE_X - 74.0)
	room.add_prop(&"bedroll", FIRE_X + 78.0, 0.0, true)
	room.add_prop(&"crate_stack", 660.0)
	room.add_prop(&"barrel", 702.0)
	room.add_prop(&"camp_table", 752.0)
	room.add_prop(&"brazier", 40.0)
	room.add_prop(&"brazier", 790.0)
	room.scatter(rng, [&"pebbles_11", &"weeds_0", &"planks"] as Array[StringName], 30.0, SIZE.x - 30.0, 6)

	# Os guardas: um de vigia ao pé da escada, dois junto do fogo.
	room.add_bystander(&"guard_spear", 372.0, 0.0, 0.0)
	room.add_bystander(&"guard_sword", 570.0, -20.0, 40.0)
	room.add_bystander(&"guard_bow", 420.0, -10.0, 10.0)
	return room
