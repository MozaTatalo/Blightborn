class_name GravediggerYard
extends RefCounted
## Sala "Área do Coveiro": a entrada da raid 1. Zona segura (decisão do
## Italo): nenhum bicho, nenhuma loja, só a fogueira. Quem quer fazer a raid
## senta na fogueira (várias pessoas juntas) e dali escolhe criar ou entrar
## numa sala; quem não quer, pode só ficar e esperar.
##
## No fundo, o buraco grande que o Coveiro cavou: é por ali que a raid
## desce. Chega-se pela saída oeste do Cemitério.

const SIZE := Vector2(960.0, 420.0)


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4112
	var room := RoomLayout.new()
	room.id = &"gravedigger_yard"
	room.title = "Área do Coveiro"
	room.subtitle = "aqui ninguém levanta. ainda."
	room.size = SIZE
	room.floor = &"earth"
	room.open_sky = true
	room.vista = &"road"
	room.darkness = Color(0.5, 0.52, 0.62)

	room.add_ground(0.0, SIZE.x)
	room.add_ground(0.0, 220.0, RoomLayout.STEP)

	room.add_side_exit(&"east", RoomExit.Edge.RIGHT, 0.0, &"cemetery", &"west", "Cemitério")

	# O buraco do Coveiro, na encosta do oeste; a fogueira no meio.
	room.add_prop(&"crypt_hatch", 110.0, RoomLayout.STEP)
	# O que ele junta para levantar: a pilha ao lado do buraco.
	room.add_prop(&"corpse_cart", 300.0)
	room.add_prop(&"corpse_peasant_b_arrow2", 635.0)
	room.add_prop(&"grave_slab", 260.0)
	room.add_raid_fire(&"last_rites", 480.0)
	room.add_prop(&"bedroll", 400.0)
	room.add_prop(&"bedroll", 560.0, 0.0, true)
	room.add_prop(&"tombstones", 700.0)
	room.add_prop(&"grave_cross", 800.0)
	room.add_prop(&"dead_tree_1", 880.0)
	room.scatter(rng, [&"bones_0", &"skull", &"weeds_0", &"pebbles_11"] as Array[StringName], 230.0, SIZE.x - 12.0, 8)
	return room
