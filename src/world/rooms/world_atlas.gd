class_name WorldAtlas
extends RefCounted
## O mapa do mundo: quais salas existem e como se ligam.
##
## Cada sala é um script em [code]layouts/[/code] que devolve um
## [RoomLayout]; as ligações estão nas passagens de cada uma (ver
## [RoomExit]). O Refúgio não é uma sala destas: é a cena do lobby, que
## participa do mundo pela ponta direita ([constant REFUGE_EXIT]).
##
## Capítulo 1 (decisões do Italo, 2026-12-06 e 2026-12-11). Cada raid
## vencida abre o trecho seguinte ([WorldKeys]); não há chave nem item.
## [codeblock]
##                                    [Passarela da Muralha]--[Falha na Muralha]
##                                       # (grade: vencer o Coveiro)
##                                                          |
##                                                   [Acampamento]--[Casas do Reino]
##                                                          (grade: vencer o Carrasco)  |
## [Refúgio]--[Arredores da Muralha]--[Posto Avançado]                               (poço)
##                   |                      |                                          |
## [Área do Coveiro]--[Cemitério]        [Túneis]------------------------------------------+
## [/codeblock]

const REFUGE := &"refuge"
## Passagem do Refúgio para o mundo (ponta direita do acampamento).
const REFUGE_EXIT := &"east"
## Por onde se chega ao Refúgio vindo da introdução (o lado oeste, o da estrada da Pilha).
const REFUGE_WEST := &"west"
## A introdução: quem nunca jogou acorda na primeira e chega ao Refúgio pela última.
const INTRO: Array[StringName] = [&"the_pile", &"intro_road", &"pile_gate"]
## Sala usada quando o jogo abre direto numa sala (editor, teste).
const FIRST_ROOM := &"hanged_road"

## O chefe global da região e a sala em que ele desperta.
const GLOBAL_BOSS_TITLE := "A Mãe das Carcaças"
const GLOBAL_BOSS_ROOM := &"ossuary"

## Salas de acampamento: seguras, com a fogueira que a região acende junta
## ([method RoomLayout.add_camp_fire]).
const CAMPS: Array[StringName] = [&"breach_camp"]

const ROOMS: Array[StringName] = [
	&"the_pile", &"intro_road", &"pile_gate", &"hanged_road", &"cemetery", &"gravedigger_yard", &"dry_cistern", &"ossuary", &"rampart", &"wall_breach", &"breach_camp", &"tower_foot",
	&"kingdom_houses", &"kingdom_square", &"castle_stairs", &"castle_front",
]


## [param sealed]: sala de missão, com as passagens fechadas.
static func build(room_id: StringName, sealed: bool = false) -> RoomLayout:
	var layout: RoomLayout
	match room_id:
		&"hanged_road":
			layout = HangedRoad.build()
		&"dry_cistern":
			layout = DryCistern.build()
		&"ossuary":
			layout = Ossuary.build()
		&"rampart":
			layout = Rampart.build()
		&"cemetery":
			layout = Cemetery.build()
		&"gravedigger_yard":
			layout = GravediggerYard.build()
		&"wall_breach":
			layout = WallBreach.build()
		&"breach_camp":
			layout = BreachCamp.build()
		&"tower_foot":
			layout = TowerFoot.build()
		&"kingdom_houses":
			layout = KingdomHouses.build()
		&"kingdom_square":
			layout = KingdomSquare.build()
		&"castle_stairs":
			layout = CastleStairs.build()
		&"castle_front":
			layout = CastleFront.build()
		&"the_pile":
			layout = ThePile.build()
		&"intro_road":
			layout = IntroRoad.build()
		&"pile_gate":
			layout = PileGate.build()
		_:
			# As salas de missão não são do mundo: moram em [MissionRooms].
			layout = MissionRooms.build(room_id)
			if layout == null:
				push_error("WorldAtlas: sala desconhecida '%s'" % room_id)
				layout = HangedRoad.build()
			else:
				sealed = true
	layout.sealed = sealed
	return layout


static var _titles: Dictionary[StringName, String] = {}


## O nome da sala [param room_id] como aparece na tela (guardado depois da 1ª vez).
static func title_of(room_id: StringName) -> String:
	if room_id == REFUGE:
		return "Refúgio"
	if not _titles.has(room_id):
		_titles[room_id] = build(room_id).title if room_id in ROOMS else String(room_id)
	return _titles[room_id]


## A passagem que o Refúgio oferece para o mundo.
static func refuge_exit() -> RoomExit:
	var exit := RoomExit.new()
	exit.id = REFUGE_EXIT
	exit.edge = RoomExit.Edge.RIGHT
	exit.to_room = &"hanged_road"
	exit.to_exit = &"west"
	exit.label = "Arredores da Muralha"
	return exit


## Confere o mundo inteiro: toda passagem leva a uma passagem que existe e
## que traz de volta. Devolve a lista de problemas (vazia = tudo certo).
static func check() -> PackedStringArray:
	var problems: PackedStringArray = []
	var layouts: Dictionary[StringName, RoomLayout] = {}
	for room_id: StringName in ROOMS:
		layouts[room_id] = build(room_id)
	for room_id: StringName in ROOMS:
		var ids := {}
		for spawn: RoomSpawn in layouts[room_id].spawns:
			if ids.has(spawn.id):
				problems.append("%s: morador repetido '%s'" % [room_id, spawn.id])
			ids[spawn.id] = true
		for exit: RoomExit in layouts[room_id].exits.values():
			if exit.to_room == REFUGE:
				# Pelo oeste só se chega da introdução (não há volta por ali).
				if exit.to_exit != REFUGE_EXIT and not (exit.to_exit == REFUGE_WEST and room_id in INTRO):
					problems.append("%s/%s: o Refúgio só tem a passagem '%s'" % [room_id, exit.id, REFUGE_EXIT])
				continue
			if not layouts.has(exit.to_room):
				problems.append("%s/%s: sala '%s' não existe" % [room_id, exit.id, exit.to_room])
				continue
			var other: RoomExit = layouts[exit.to_room].exits.get(exit.to_exit)
			if other == null:
				problems.append("%s/%s: '%s' não tem a passagem '%s'" % [room_id, exit.id, exit.to_room, exit.to_exit])
			elif other.to_room != room_id or other.to_exit != exit.id:
				problems.append("%s/%s: a volta por %s/%s leva a outro lugar" % [room_id, exit.id, exit.to_room, exit.to_exit])
	return problems
