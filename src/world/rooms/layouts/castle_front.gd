class_name CastleFront
extends RefCounted
## Sala "Frente do Portão": o alto das Escadarias, na frente do portão do
## castelo. Zona segura como o Pé da Torre: nenhum bicho, só a fogueira da
## raid 3, onde o grupo se junta. No fundo, o portão levadiço por onde a
## raid entra.

const SIZE := Vector2(900.0, 300.0)
## Até a raid 3 ganhar as salas dela (Portão do Castelo), a fogueira leva à
## raid antiga da nave ([code]one_body[/code]).
const MISSION := &"one_body"


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4170
	var room := RoomLayout.new()
	room.id = &"castle_front"
	room.title = "Frente do Portão"
	room.subtitle = "o portão do castelo. dali de dentro ninguém respondeu"
	room.size = SIZE
	room.floor = &"stone"
	room.open_sky = true
	room.vista = &"high"
	room.horizon_lift = 120.0
	room.darkness = Color(0.6, 0.6, 0.7)
	# A muralha do castelo no fundo, com ameias e o céu por cima.
	room.add_back_wall(0.0, 0.0, SIZE.x, 230.0, true)
	room.add_ground(0.0, SIZE.x)

	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, &"castle_stairs", &"east", "Escadarias do Castelo")

	room.add_facade(MissionRooms.DOOR_OPEN, SIZE.x)
	room.add_raid_fire(MISSION, 450.0)
	room.add_prop(&"bedroll", 372.0)
	room.add_prop(&"bedroll", 530.0, 0.0, true)
	# A guarda do portão: o que ficou dela.
	room.add_prop(&"brazier", 110.0)
	room.add_prop(&"banner_war", 190.0)
	room.add_prop(&"corpse_guard_sit_sword_blood", 260.0)
	room.add_prop(&"weapon_rack", 640.0)
	room.add_prop(&"brazier", 790.0)
	room.scatter(rng, [&"pebbles_11", &"pebbles_12", &"bones_0"] as Array[StringName], 30.0, SIZE.x - 80.0, 5)
	room.add_decal(&"shield_kite", 300.0)
	room.add_decal(&"spear_broken", 690.0, 0.0, true)
	room.add_decal(&"helmet_fallen", 720.0)
	return room
