class_name TowerFoot
extends RefCounted
## Sala "Pé da Torre": a entrada da raid 2. Zona segura como a Área do
## Coveiro (decisão do Italo): nenhum bicho, nenhuma loja, só a fogueira
## onde o grupo se junta.
##
## É o térreo da Torre do Carrasco, a torre da porta da vila. Chega-se pela
## porta do leste da Falha na Muralha. No fundo, a porta de crânios por onde
## a raid sobe.

const SIZE := Vector2(900.0, 250.0)
const MISSION := &"tower_trial"


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4130
	var room := RoomLayout.new()
	room.id = &"tower_foot"
	room.title = "Pé da Torre"
	room.subtitle = "daqui para cima, quem manda é a corda"
	room.size = SIZE
	room.floor = &"stone"
	room.darkness = Color(0.62, 0.58, 0.6)
	room.add_back_wall(0.0, 0.0, SIZE.x, SIZE.y)
	room.add_ground(0.0, SIZE.x)

	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, &"wall_breach", &"east", "Falha na Muralha")

	# A porta por onde a raid sobe, no fundo; a fogueira no meio.
	room.add_facade(MissionRooms.DOOR_OPEN, SIZE.x)
	room.add_raid_fire(MISSION, 450.0)
	room.add_prop(&"bedroll", 372.0)
	room.add_prop(&"bedroll", 530.0, 0.0, true)
	# O que sobrou do posto da guarda que ele enforcou.
	room.add_prop(&"brazier", 110.0)
	room.add_prop(&"weapon_rack", 200.0)
	room.add_prop(&"corpse_guard_b_arrow1", 290.0)
	# Na cela, o último que o Carrasco ainda não subiu (vivo, fala com quem
	# passa); quando o Carrasco cai, ele sai e vai para o Refúgio.
	room.add_prisoner(&"prisoner", 630.0, &"executioner")
	# A vela dele, do lado de fora da grade: é por ela que se vê que tem gente.
	room.add_prop(&"candles", 590.0)
	room.add_prop(&"barrel_broken", 680.0)
	room.add_prop(&"crate", 716.0)
	room.add_prop(&"brazier", 800.0)
	# O térreo de uma torre: o soalho de cima despencou e ficou pendurado,
	# com as correntes e os ganchos de quem mandava aqui (era igual à Frente
	# do Portão; pente fino 2026-12-16).
	room.add_hanging(&"hang_beams", 300.0)
	room.add_hanging(&"hang_beams", 610.0, 0.0, true)
	room.scatter(rng, [&"pebbles_11", &"planks", &"bones_0"] as Array[StringName], 30.0, SIZE.x - 60.0, 5)
	# O que os guardas deixaram encostado antes de subir a torre.
	room.add_decal(&"shield_kite", 246.0)
	room.add_decal(&"spear_broken", 264.0, 0.0, true)
	room.add_decal(&"helmet_fallen", 450.0)
	room.add_decal(&"maul_stuck", 760.0, 0.0, true)
	return room
