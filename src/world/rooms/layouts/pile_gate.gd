class_name PileGate
extends RefCounted
## Sala "Portão do Refúgio", a 3ª e última tela da introdução: a estrada
## até o portão do forte. Aqui se aprende a assinatura do herói (Z
## segurado; no Aurélio, a Brasa): um alvo amarrado para encher as cargas,
## o guia explica, e a última carcaça cai com o bônus aceso. A introdução é a
## mesma para todos os heróis: os letreiros tiram o nome do recurso e do
## comando da ficha ([RoomHints]). O portão leva ao Refúgio, e a introdução não se repete.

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

	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, &"intro_road", &"east", "A Estrada")
	room.add_side_exit(&"east", RoomExit.Edge.RIGHT, 0.0, WorldAtlas.REFUGE, WorldAtlas.REFUGE_WEST, "Refúgio")

	# A assinatura: bater enche as cargas, segurar o golpe queima uma.
	room.add_guide(205.0, 0.0, &"gate")
	room.add_target(470.0)
	room.add_hint(470.0, 140.0, "{Sig} enche quando você acerta")
	room.add_hint(470.0, 105.0, "segure  {attack}  para {sig_cmd}")
	# A última carcaça, já com o bônus aceso.
	room.add_spawn(&"first_husk", &"husk", 720.0, 0.0, 50.0)

	# O lado de fora do portão do Refúgio, cortado pela borda.
	room.add_prop(&"gate_tower_out", SIZE.x + 2.0, 0.0, true)
	room.add_gateway(&"east", 30.0)
	room.add_prop(&"brazier", 980.0)
	room.add_prop(&"stake_skull", 140.0)
	room.add_prop(&"gibbet", 330.0, RoomLayout.STEP)
	room.add_prop(&"dead_tree_0", 600.0)
	room.add_prop(&"corpse_woman_a_mixed", 250.0)
	room.add_prop(&"corpse_elder_a", 860.0, 0.0, true)
	room.add_prop(&"corpse_guard_a_blood", 760.0, 0.0, true)
	room.add_wall_row(rng, 0, 6, 0.0, 2.0)
	room.scatter(rng, SCATTER, 20.0, 250.0, 6)
	room.scatter(rng, SCATTER, 390.0, 940.0, 12)
	return room
