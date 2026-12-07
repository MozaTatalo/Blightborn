class_name IntroRoad
extends RefCounted
## Sala "A Estrada", a 2ª das 3 telas da introdução (roteiro aprovado pelo
## Italo em 2026-12-07): é aqui que se aprende a lutar.
##
## Da esquerda para a direita: dois corpos amarrados em poste servem de
## alvo para o combo (Z Z Z) e para os golpes do meio do combo (↑+Z e
## ↓+Z); a primeira carcaça ensina a esquivar quando ela brilha; uma laje
## de pedra (sobe-se pulando) dá para uma carcaça lá embaixo, onde se
## aprende o mergulho (↓+Z no ar). O guia espera logo na entrada.

const SIZE := Vector2(1600.0, 440.0)
const TIER := 138.0
## A laje alta de onde se mergulha.
const LEDGE := Vector2(1040.0, 1220.0)
const SCATTER: Array[StringName] = [&"bones_0", &"bones_2", &"skull", &"weeds_0", &"weeds_1", &"weeds_2", &"pebbles_11", &"planks"]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4003
	var room := RoomLayout.new()
	room.id = &"intro_road"
	room.title = "A Estrada"
	room.subtitle = "os mortos daqui não ficam deitados"
	room.size = SIZE
	room.floor = &"earth"
	room.open_sky = true
	room.vista = &"road"
	room.darkness = Color(0.56, 0.57, 0.68)

	room.add_ground(0.0, SIZE.x)
	room.add_ground(LEDGE.x, LEDGE.y, TIER)
	# Duas lajes de pedra levam ao alto (a última por baixo da beira).
	room.add_hops(940.0, 0.0, TIER, 1.0)

	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, &"the_pile", &"east", "A Pilha")
	room.add_side_exit(&"east", RoomExit.Edge.RIGHT, 0.0, &"pile_gate", &"west", "Portão do Refúgio")

	room.add_guide(170.0, 0.0, &"road")

	# Os alvos: amarrados no poste, apanham e não caem.
	room.add_target(340.0)
	room.add_target(470.0)
	room.add_hint(405.0, 140.0, "{attack} {attack} {attack}  golpes em sequência")
	room.add_hint(405.0, 105.0, "no meio do combo:  {move_up}+{attack}  ou  {move_down}+{attack}")

	# A primeira carcaça, sozinha no caminho.
	room.add_spawn(&"road_husk", &"husk", 760.0, 0.0, 50.0)
	room.add_hint(740.0, 120.0, "brilhou?  {dodge}  esquiva")

	# Do alto da laje, a carcaça de baixo: pular e mergulhar nela.
	room.add_hint(1130.0, TIER + 95.0, "pule e, no ar,  {move_down}+{attack}\nmergulho")
	room.add_spawn(&"ledge_husk", &"husk", 1330.0, 0.0, 30.0)

	room.add_prop(&"gibbet", 60.0)
	room.add_prop(&"corpse_peasant_b_arrow1", 250.0, 0.0, true)
	room.add_prop(&"dead_tree_1", 540.0)
	room.add_prop(&"corpse_woman_b_blood", 880.0)
	room.add_prop(&"stake_skull", 1080.0, TIER)
	room.add_prop(&"grave_tilted", 1180.0, TIER)
	room.add_prop(&"corpse_archer_a_arrow2", 1460.0, 0.0, true)
	room.add_prop(&"dead_tree_0", 1540.0)
	room.add_wall_row(rng, 18, 27, 0.0, 2.4)
	room.scatter(rng, SCATTER, 20.0, 300.0, 6)
	room.scatter(rng, SCATTER, 520.0, 920.0, 8)
	room.scatter(rng, SCATTER, 1240.0, SIZE.x - 12.0, 7)
	return room
