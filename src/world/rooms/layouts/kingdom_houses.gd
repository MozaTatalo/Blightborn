class_name KingdomHouses
extends RefCounted
## Sala "Casas do Reino": a primeira rua de dentro da muralha. Só abre para
## quem já venceu o Carrasco (a porta leste do Acampamento é trancada; ver
## [WorldKeys]). Plano em docs/04_Sistemas/Mapa Metroidvania.md.
##
## Três fileiras de sobrados geminados (fachadas do PixelLab, de frente pura)
## separadas por um beco e pelo poço que desce aos Túneis. Três alturas:
## - a rua, onde fica o grosso das Carcaças;
## - a galeria de tábuas na frente do andar de cima de cada fileira
##   (sobe-se no pulo, por uma laje de pedra em cada ponta);
## - a cumeeira das casas de telhado reto ([code]house_a[/code]), onde ficam
##   os Vigias (sobe-se pela escada de mão da galeria).
## Quem sobe atravessa mais rápido e tira os Vigias; quem fica na rua pega
## mais briga.

const SIZE := Vector2(3000.0, 480.0)
## Altura da galeria do andar de cima: a viga entre a pedra e o enxaimel
## das fachadas fica a ~90 px do piso nas três casas.
const GALLERY := 90.0
## Altura da cumeeira reta da [code]house_a[/code] e o trecho dela em que dá
## para pisar, a partir do meio da casa (sem flip): a chaminé fica à direita.
const RIDGE := 238.0
const RIDGE_SPAN := Vector2(-95.0, 50.0)
## O poço que desce aos Túneis, no meio da rua do leste.
const WELL := Vector2(2190.0, 2294.0)
## Largura de cada fachada no atlas (px), para encostar uma na outra.
const WIDTHS: Dictionary[StringName, float] = {
	&"house_a": 236.0, &"house_a_boarded": 236.0, &"house_a_burnt": 236.0, &"house_b": 258.0, &"house_c": 338.0,
}
## Onde, na cumeeira (0 = ponta oeste, 1 = leste), fica a escada de mão de
## cada casa de telhado reto, na ordem da rua: a mesma casa com a escada no
## mesmo lugar três vezes lia como cópia (pente fino, 2026-12-16).
const LADDER_SPOTS: Array[float] = [0.5, 0.15, 0.85]
## As fileiras de casas geminadas: x da ponta oeste e as casas [nome, flip].
const ROWS: Array[Array] = [
	[180.0, [[&"house_c", false], [&"house_a", false], [&"house_b", false]]],
	[1260.0, [[&"house_b", true], [&"house_c", true], [&"house_a_boarded", false]]],
	[2420.0, [[&"house_a_burnt", true], [&"house_b", false]]],
]
const SCATTER: Array[StringName] = [
	&"pebbles_11", &"pebbles_12", &"planks", &"bones_0", &"pebbles_11", &"weeds_0", &"skull",
]


static func build() -> RoomLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4140
	var room := RoomLayout.new()
	room.id = &"kingdom_houses"
	room.title = "Casas do Reino"
	room.subtitle = "a rua de dentro da muralha. ninguém abre a porta"
	room.size = SIZE
	room.floor = &"earth"
	room.open_sky = true
	room.vista = &"town"
	room.darkness = Color(0.56, 0.58, 0.68)

	room.add_ground(0.0, WELL.x)
	room.add_ground(WELL.y, SIZE.x)

	# As fileiras: as fachadas no fundo, a galeria de tábuas na frente do
	# andar de cima e, nas casas de telhado reto, a cumeeira (invisível: o
	# desenho da casa já tem a viga) com a escada de mão que sobe a ela.
	var ridges: Array[float] = []
	var ladders: Array[float] = []
	for row: Array in ROWS:
		var x: float = row[0]
		for house: Array in row[1]:
			var width: float = WIDTHS[house[0]]
			var middle := x + width * 0.5
			room.add_prop(house[0], middle, 0.0, house[1])
			if String(house[0]).begins_with("house_a"):
				var span := Vector2(-RIDGE_SPAN.y, -RIDGE_SPAN.x) if house[1] else RIDGE_SPAN
				room.add_platform(middle + span.x, RIDGE, span.y - span.x, &"roof")
				var spot := LADDER_SPOTS[ladders.size() % LADDER_SPOTS.size()]
				ladders.append(middle + lerpf(span.x + 12.0, span.y - 12.0, spot))
				ridges.append(middle + (span.x + span.y) * 0.5)
			x += width
		room.add_platform(row[0], GALLERY, x - float(row[0]))
		# Uma laje de pedra em cada ponta da galeria, para subir no pulo.
		room.add_hops(float(row[0]) - 26.0, 0.0, GALLERY, 1.0)
		room.add_hops(x + 26.0, 0.0, GALLERY, -1.0)
	for ladder: float in ladders:
		room.add_ladder(ladder, GALLERY, RIDGE)

	room.add_side_exit(&"west", RoomExit.Edge.LEFT, 0.0, &"breach_camp", &"east", "Acampamento")
	room.add_prop(&"gate_tower", 0.0, 0.0, true)
	room.add_gateway(&"west")
	room.add_side_exit(&"east", RoomExit.Edge.RIGHT, 0.0, &"kingdom_square", &"west", "Praça do Reino")
	var well := room.add_bottom_exit(&"tunnels", WELL.x, WELL.y, WELL.x - 30.0, &"ossuary", &"kingdom", "Túneis")
	well.arrive_facing = 1.0
	well.shortcut = true

	# Os bandos: a rua de cada fileira, o beco, o poço e as galerias.
	room.add_pack(&"street_west", &"husk",
			[Vector3(300.0, 0.0, 60.0), Vector3(450.0, 0.0, 60.0), Vector3(600.0, 0.0, 60.0), Vector3(820.0, 0.0, 60.0)])
	room.add_pack(&"alley", &"husk",
			[Vector3(1080.0, 0.0, 40.0), Vector3(1150.0, 0.0, 40.0), Vector3(1210.0, 0.0, 30.0)])
	room.add_pack(&"street_mid", &"husk",
			[Vector3(1360.0, 0.0, 60.0), Vector3(1520.0, 0.0, 60.0), Vector3(1700.0, 0.0, 60.0),
			Vector3(1880.0, 0.0, 60.0), Vector3(1990.0, 0.0, 40.0)])
	room.add_pack(&"well", &"husk", [Vector3(2400.0, 0.0, 30.0), Vector3(2460.0, 0.0, 30.0)])
	room.add_pack(&"street_east", &"husk",
			[Vector3(2520.0, 0.0, 60.0), Vector3(2700.0, 0.0, 60.0), Vector3(2820.0, 0.0, 50.0)])
	room.add_pack(&"gallery_west", &"husk", [Vector3(320.0, GALLERY, 50.0), Vector3(900.0, GALLERY, 50.0)])
	room.add_pack(&"gallery_mid", &"husk", [Vector3(1440.0, GALLERY, 50.0), Vector3(1760.0, GALLERY, 50.0)])
	room.add_pack(&"gallery_east", &"husk", [Vector3(2780.0, GALLERY, 50.0)])
	# Vigias: nas cumeeiras e nas pontas das galerias (~4 Carcaças por Vigia).
	var post := 0
	for ridge: float in ridges:
		post += 1
		room.add_spawn(StringName("ridge_watcher_%d" % post), &"watcher", ridge, RIDGE, 30.0).pack = StringName("ridge_%d" % post)
	room.add_spawn(&"gallery_mid_watcher", &"watcher", 1300.0, GALLERY, 30.0).pack = &"gallery_mid"
	room.add_spawn(&"gallery_east_watcher", &"watcher", 2890.0, GALLERY, 30.0).pack = &"gallery_east"
	# Saqueadores revirando o beco quando a praga não manda.
	room.add_raider(&"houses_raider_1", 1265.0)
	room.add_raider(&"houses_raider_2", 1325.0, 0.0, 20.0)

	# O beco e o poço: carroça, barris, a boca do poço com a escada pendurada.
	room.add_prop(&"brazier", 60.0)
	room.add_prop(&"cart", 1120.0)
	room.add_prop(&"barrel", 1200.0)
	room.add_prop(&"sacks", 1232.0)
	room.add_prop(&"trapdoor", WELL.y + 26.0, 0.0, true)
	room.add_dangling(&"hang_ladder", (WELL.x + WELL.y) * 0.5, -5.0)
	room.add_prop(&"rubble_1", WELL.x - 40.0)
	room.add_prop(&"brazier", SIZE.x - 14.0)
	# Quem morreu na porta de casa.
	room.add_prop(&"corpse_peasant_a_blood", 520.0)
	room.add_prop(&"corpse_woman_b_arrow1", 990.0, 0.0, true)
	room.add_prop(&"corpse_elder_a", 1600.0)
	room.add_prop(&"corpse_washer_a_mixed", 2600.0, 0.0, true)
	room.scatter(rng, SCATTER, 12.0, WELL.x - 60.0, 26)
	room.scatter(rng, SCATTER, WELL.y + 60.0, SIZE.x - 12.0, 10)
	return room
