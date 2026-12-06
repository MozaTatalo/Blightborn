class_name PileGate
extends RefCounted
## Sala "Portão do Refúgio", a 2ª e última tela da introdução: a estrada
## até o portão do forte. No meio dela, a primeira carcaça, sozinha: é aqui
## que se aprende a bater e a esquivar. O portão leva ao Refúgio, e a
## introdução não se repete.

const SIZE := Vector2(1100.0, 440.0)
const SCATTER: Array[StringName] = [&"bones_0", &"skull", &"weeds_0", &"weeds_2", &"pebbles_12", &"planks"]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4002
	var room := RoomLayout.new()
	room.id = &"pile_gate"
	room.title = "Portão do Refúgio"
	room.subtitle = "tem fumaça lá dentro. tem gente."
	room.size = SIZE
	room.floor = &"earth"
	room.open_sky = true
	room.vista = &"road"
	room.darkness = Color(0.58, 0.6, 0.7)

	room.add_ground(0.0, SIZE.x)
	room.add_ground(260.0, 380.0, RoomLayout.STEP)

	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, &"the_pile", &"east", "A Pilha")
	room.add_side_exit(&"east", RoomExit.Edge.RIGHT, 0.0, WorldAtlas.REFUGE, WorldAtlas.REFUGE_WEST, "Refúgio")

	# A primeira carcaça: uma só, no caminho.
	room.add_spawn(&"first_husk", &"husk", 620.0, 0.0, 50.0)

	room.add_hint(470.0, 130.0, "{attack}  atacar")
	room.add_hint(800.0, 130.0, "{attack} {attack} {attack}  golpes em sequência")

	# O lado de fora do portão do Refúgio, cortado pela borda.
	room.add_prop(&"gate_tower_out", SIZE.x + 2.0, 0.0, true)
	room.add_gateway(&"east", 30.0)
	room.add_prop(&"brazier", 980.0)
	room.add_prop(&"stake_skull", 140.0)
	room.add_prop(&"gibbet", 330.0, RoomLayout.STEP)
	room.add_prop(&"dead_tree_0", 520.0)
	room.add_prop(&"corpse_woman_a_mixed", 250.0)
	room.add_prop(&"corpse_elder_a", 860.0, 0.0, true)
	room.add_prop(&"corpse_guard_a_blood", 760.0, 0.0, true)
	room.add_wall_row(rng, 0, 6, 0.0, 2.0)
	room.scatter(rng, SCATTER, 20.0, 250.0, 6)
	room.scatter(rng, SCATTER, 390.0, 940.0, 12)
	return room
