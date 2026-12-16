class_name ThePile
extends RefCounted
## Sala "A Pilha", a 1ª tela da introdução (premissa do Italo, 2026-12-06):
## o herói acorda sem memória numa pilha de corpos fora dos muros, largado
## como morto. Rápida e com várias mecânicas por tela: andar, pular, subir a
## escada e o arranco no ar ({dodge} durante o pulo) para cruzar uma fenda.
## Cair na fenda não mata: uma escada leva de volta para cima.
##
## As dicas são pintadas no cenário ([method RoomLayout.add_hint]). O guia
## ([IntroGuide], provisório até o Italo criar o dele) espera depois da fenda.

const SIZE := Vector2(1500.0, 440.0)
const TIER := 138.0
## O muro que se sobe pela escada e a fenda que se cruza no arranco.
const WALL := Vector2(760.0, 1000.0)
## Escada de mão da fenda: encostada na parede de onde se pula (quem cai
## sobe e tenta de novo). O patamar dela é a beira de onde se pula.
const GAP_LADDER := 1016.0
const GAP_LANDING := 36.0
## Largura da fenda, medida com a física do herói (tools/tests/pile_gap.gd).
## Onde ele desce de volta à altura do muro, pulando da beira:
## - correndo, sem arranco: ~130 px adiante (cai);
## - andando, com o melhor arranco: ~204 px (cai, por ~8 px);
## - correndo, arranco no alto do pulo (24 quadros depois): ~225 px, e mais
##   se for um pouco depois (passa, com ~13 px de folga ou mais).
## Só passa quem corre, pula e dá o arranco (pedido do Italo, 2026-12-07).
const GAP_WIDTH := 218.0
const GAP := Vector2(GAP_LADDER + GAP_LANDING * 0.5, GAP_LADDER + GAP_LANDING * 0.5 + GAP_WIDTH)
const LEDGE := Vector2(GAP.y, 1430.0)
const SCATTER: Array[StringName] = [&"bones_0", &"bones_2", &"skull", &"weeds_0", &"weeds_1", &"pebbles_11", &"planks"]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4001
	var room := RoomLayout.new()
	room.id = &"the_pile"
	room.title = "A Pilha"
	room.subtitle = "jogaram você aqui com os outros"
	room.size = SIZE
	room.floor = &"soil"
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
	# Quem cai na fenda sobe pela escada do lado de onde pulou e tenta de novo.
	room.add_ladder(GAP_LADDER, 0.0, TIER, GAP_LANDING)

	room.add_side_exit(&"east", RoomExit.Edge.RIGHT, 0.0, &"intro_road", &"west", "A Estrada")

	room.add_hint(250.0, 110.0, "{move_left} {move_right}  andar")
	room.add_hint(400.0, 150.0, "{jump}  pular")
	room.add_hint(655.0, 185.0, "{move_up}  subir a escada\n{jump}  soltar")
	room.add_hint(1140.0, 235.0, "corra  {move_right}{move_right}   pule  {jump}\nno alto do pulo  {dodge}  arranco")
	room.add_guide(1395.0, TIER, &"pile")

	# A pilha: os corpos que ninguém queimou.
	room.add_prop(&"stake_body", 30.0)
	room.add_prop(&"corpse_cart", 110.0)
	room.add_prop(&"corpse_peasant_a_blood", 205.0, 0.0, true)
	room.add_prop(&"corpse_guard_b_arrow1", 1320.0, TIER)
	# Achado: a bolsa do guarda, para quem acertou o arranco da fenda.
	room.add_find(Finds.ASH_POUCH, 1368.0, TIER)
	room.add_prop(&"corpse_smith_a", 1460.0, 0.0, true)
	room.add_prop(&"corpse_washer_a_arrow1", 375.0)
	room.add_prop(&"skull_pile", 250.0)
	room.add_prop(&"stake_skull", 300.0)
	room.add_prop(&"dead_tree_side", 495.0, RoomLayout.STEP)
	room.add_prop(&"grave_tilted", 880.0, TIER)
	room.add_prop(&"gibbet", 1290.0, TIER, true)
	room.add_prop(&"dead_tree_1", 1440.0)
	room.add_wall_row(rng, 15, 24, 0.0, 2.6)
	room.scatter(rng, SCATTER, 20.0, 420.0, 16)
	room.scatter(rng, SCATTER, 570.0, 740.0, 4)
	room.scatter(rng, SCATTER, 1440.0, SIZE.x - 12.0, 3)
	return room
