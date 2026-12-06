class_name ThePile
extends RefCounted
## Sala "A Pilha", a 1ª tela da introdução (premissa do Italo, 2026-12-06):
## o herói acorda sem memória numa pilha de corpos fora dos muros, largado
## como morto. Rápida e com várias mecânicas por tela: andar, pular, subir a
## escada e o arranco no ar ({dodge} durante o pulo) para cruzar uma fenda.
## Cair na fenda não mata: uma escada leva de volta para cima.
##
## As dicas são pintadas no cenário ([method RoomLayout.add_hint]); o guia
## da introdução quem cria é o Italo (por enquanto não há).

const SIZE := Vector2(1500.0, 440.0)
const TIER := 138.0
## O muro que se sobe pela escada e a fenda que se cruza no arranco.
const WALL := Vector2(760.0, 1000.0)
const GAP := Vector2(1000.0, 1140.0)
const LEDGE := Vector2(1140.0, 1320.0)
const SCATTER: Array[StringName] = [&"bones_0", &"bones_2", &"skull", &"weeds_0", &"weeds_1", &"pebbles_11", &"planks"]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4001
	var room := RoomLayout.new()
	room.id = &"the_pile"
	room.title = "A Pilha"
	room.subtitle = "jogaram você aqui com os outros"
	room.size = SIZE
	room.floor = &"earth"
	room.open_sky = true
	room.vista = &"road"
	room.darkness = Color(0.55, 0.56, 0.66)
	room.start = Vector2(150.0, 0.0)

	room.add_ground(0.0, SIZE.x)
	# A mureta baixa (pulo), o muro (escada) e a fenda (pulo + arranco).
	room.add_ground(430.0, 560.0, RoomLayout.STEP)
	room.add_ground(WALL.x, WALL.y, TIER)
	room.add_ground(LEDGE.x, LEDGE.y, TIER)
	room.add_ladder(742.0, 0.0, TIER, 44.0)
	# Quem cai na fenda sobe de novo pela escada do outro lado.
	room.add_ladder(1124.0, 0.0, TIER, 36.0)

	room.add_side_exit(&"east", RoomExit.Edge.RIGHT, 0.0, &"pile_gate", &"west", "Portão do Refúgio")

	room.add_hint(250.0, 110.0, "{move_left} {move_right}  andar")
	room.add_hint(400.0, 150.0, "{jump}  pular")
	room.add_hint(690.0, 230.0, "{move_up}  subir a escada")
	room.add_hint(1070.0, 270.0, "{jump}  e no ar  {dodge}\npara o arranco")
	room.add_hint(1370.0, 120.0, "{dodge}  também esquiva\nde golpes")

	# A pilha: os corpos que ninguém queimou.
	room.add_prop(&"stake_body", 30.0)
	room.add_prop(&"corpse_cart", 110.0)
	room.add_prop(&"corpse_peasant_a_blood", 205.0, 0.0, true)
	room.add_prop(&"corpse_guard_b_arrows", 1365.0)
	room.add_prop(&"corpse_smith_a_arrows", 1460.0, 0.0, true)
	room.add_prop(&"corpse_washer_a_arrows", 375.0)
	room.add_prop(&"skull_pile", 250.0)
	room.add_prop(&"stake_skull", 300.0)
	room.add_prop(&"dead_tree_0", 600.0)
	room.add_prop(&"grave_tilted", 880.0, TIER)
	room.add_prop(&"gibbet", 1230.0, TIER)
	room.add_prop(&"dead_tree_1", 1400.0)
	room.add_wall_row(rng, 15, 24, 0.0, 2.6)
	room.scatter(rng, SCATTER, 20.0, 420.0, 16)
	room.scatter(rng, SCATTER, 570.0, 740.0, 4)
	room.scatter(rng, SCATTER, 1330.0, SIZE.x - 12.0, 5)
	return room
