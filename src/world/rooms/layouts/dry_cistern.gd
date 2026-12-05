class_name DryCistern
extends RefCounted
## Sala "Cisterna Seca": o grande poço vertical no meio do mundo.
##
## Um retângulo alto, cheio de lajes e andaimes em ziguezague. Do chão
## sobe-se até a porta do leste (a Nave do Colosso, a meia altura) e, mais
## acima, até o vão no teto (o Adarve). No chão, um poço leva ao Ossário.
## Sete carcaças: duas no chão e uma em cada laje larga.
##
## Regra de construção: cada degrau sobe [constant RoomLayout.STEP] px.
## Andaime (madeira) pode ficar por cima do degrau de baixo, porque se pula
## por dentro dele; laje (pedra) é maciça e precisa de ar livre ao lado.

const SIZE := Vector2(1344.0, 880.0)
const PIT := Vector2(620.0, 724.0)
const TOP_GAP := Vector2(860.0, 964.0)
const SCATTER: Array[StringName] = [
	&"pebbles_11", &"pebbles_12", &"pebbles_11", &"bones_0", &"bones_1", &"ribs", &"planks", &"skull", &"weeds_0",
]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4102
	var step := RoomLayout.STEP
	var room := RoomLayout.new()
	room.id = &"dry_cistern"
	room.title = "Cisterna Seca"
	room.subtitle = "a água se foi; o que bebia dela, não"
	room.size = SIZE
	room.darkness = Color(0.5, 0.52, 0.64)
	room.add_back_wall(0.0, -100.0, SIZE.x, SIZE.y + 100.0)

	room.add_ground(0.0, PIT.x)
	room.add_ground(PIT.y, SIZE.x)

	# Subida até a porta do leste (degraus 1 a 8).
	room.add_platform(140.0, step * 1, 150.0)
	room.add_block(330.0, step * 2, 170.0)
	room.add_platform(540.0, step * 3, 210.0)
	room.add_block(790.0, step * 4, 190.0)
	room.add_platform(1020.0, step * 5, 150.0)
	room.add_block(1200.0, step * 6, 144.0)
	room.add_platform(1040.0, step * 7, 170.0)
	room.add_block(1230.0, step * 8, 114.0)
	# Dali para cima, de volta para a esquerda e até o vão do teto (9 a 18).
	room.add_platform(1050.0, step * 9, 170.0)
	room.add_block(800.0, step * 10, 220.0)
	room.add_platform(570.0, step * 11, 200.0)
	room.add_block(310.0, step * 12, 220.0)
	room.add_platform(100.0, step * 13, 180.0)
	room.add_platform(250.0, step * 14, 170.0)
	room.add_platform(450.0, step * 15, 180.0)
	room.add_block(660.0, step * 16, 180.0)
	room.add_platform(850.0, step * 17, 124.0)
	room.add_platform(868.0, step * 18, 88.0)

	# Tábuas sobre a boca do poço: fica-se em cima; baixo + pulo desce.
	room.add_platform(PIT.x, 0.0, PIT.y - PIT.x)

	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, &"hanged_road", &"east", "Estrada dos Enforcados")
	room.add_side_exit(&"east", RoomExit.Edge.RIGHT, step * 8, &"colossus_nave", &"west", "Nave do Colosso")
	room.add_bottom_exit(&"pit", PIT.x, PIT.y, PIT.x - 26.0, &"ossuary", &"top", "Ossário")
	room.add_top_exit(&"top", TOP_GAP.x, TOP_GAP.y, &"rampart", &"pit", "Adarve")

	# Lá em cima é o Adarve, a céu aberto: a luz desce pelo vão.
	room.add_shaft_light(&"top", Color(0.62, 0.7, 0.9, 0.2))
	# O poço do Ossário respira verde enquanto a Mãe das Carcaças está desperta.
	room.add_omen((PIT.x + PIT.y) * 0.5, -14.0, Color(0.45, 1.0, 0.3), &"", 110.0)

	room.add_spawn(&"cistern_floor_1", &"husk", 260.0, 0.0, 90.0)
	room.add_spawn(&"cistern_floor_2", &"husk", 1010.0, 0.0, 110.0)
	room.add_spawn(&"cistern_slab_2", &"husk", 415.0, step * 2, 50.0)
	room.add_spawn(&"cistern_slab_4", &"husk", 885.0, step * 4, 60.0)
	room.add_spawn(&"cistern_slab_10", &"husk", 910.0, step * 10, 70.0)
	room.add_spawn(&"cistern_slab_12", &"husk", 420.0, step * 12, 70.0)
	room.add_spawn(&"cistern_slab_16", &"husk", 750.0, step * 16, 55.0)
	# Saqueadores: a cisterna é passagem, e eles disputam o chão com a praga.
	room.add_raider(&"cistern_raider_1", 620.0)
	room.add_raider(&"cistern_raider_2", 1140.0)
	room.add_raider(&"cistern_raider_3", 150.0, 0.0, 80.0, true)

	# As três entradas: o arco de serviço (Estrada), o portal do Colosso e
	# a boca da cripta (Ossário).
	# Cada porta é a mesma peça dos dois lados, cortada ao meio pela borda:
	# metade aparece aqui, a outra metade na sala vizinha.
	# Aqui dentro o aqueduto aparece sem o morro: só a alvenaria (arco,
	# calha e fuste), encaixada na parede de tijolo.
	room.add_facade(&"gate_aqueduct_in", 0.0)
	room.add_gateway(&"west", 30.0, 62.0, false, 251.0)
	room.add_facade(&"gate_colossus", SIZE.x, step * 8)
	room.add_gateway(&"east", 30.0, 82.0, false, 151.0)
	# As velas do portal só ardem enquanto o Colosso está de pé.
	room.add_omen(SIZE.x - 30.0, step * 8 + 50.0, Color(1.0, 0.22, 0.16), &"colossus_nave", 90.0)
	room.add_prop(&"crypt_hatch", 776.0)
	# As raízes que se veem do Ossário descem por este poço.
	room.add_dangling(&"hang_roots", (PIT.x + PIT.y) * 0.5, -3.0, false, true)
	# A escada desce do Adarve até o andaime de cima.
	room.add_hanging(&"hang_ladder", (TOP_GAP.x + TOP_GAP.y) * 0.5, -36.0)
	room.add_prop(&"brazier", 100.0)
	room.add_prop(&"pillar", 210.0)
	room.add_prop(&"well", 470.0)
	room.add_prop(&"skull_pile", 560.0)
	room.add_prop(&"rubble_1", 846.0)
	room.add_prop(&"pillar", 884.0)
	room.add_prop(&"statue_broken", 1100.0)
	room.add_prop(&"brazier", 1290.0)
	room.add_prop(&"brazier", 470.0, step * 2)
	room.add_prop(&"brazier", 820.0, step * 4)
	room.add_prop(&"crate", 1310.0, step * 6)
	room.add_prop(&"brazier", 1250.0, step * 8)
	room.add_prop(&"brazier", 990.0, step * 10)
	room.add_prop(&"candles", 840.0, step * 10)
	room.add_prop(&"brazier", 340.0, step * 12)
	room.add_prop(&"barrel_broken", 500.0, step * 12)
	room.add_prop(&"brazier", 810.0, step * 16)
	room.add_prop(&"stake_skull", 690.0, step * 16)
	room.scatter(rng, SCATTER, 12.0, PIT.x - 8.0, 14)
	room.scatter(rng, SCATTER, PIT.y + 8.0, SIZE.x - 12.0, 14)
	return room
