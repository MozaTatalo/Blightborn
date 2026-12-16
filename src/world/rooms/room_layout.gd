class_name RoomLayout
extends RefCounted
## Descrição de uma sala do mundo, sem nenhum nó: só dados.
##
## A sala é um retângulo de [member size] px. O x vai de 0 até a largura; o
## chão de baixo fica em y = 0 e o teto em y = -altura (para cima é
## negativo, como em todo nó 2D). Para escrever uma sala usa-se sempre a
## [b]altura acima do chão[/b] (positiva para cima), que os métodos
## [code]add_*[/code] convertem.
##
## Dentro do retângulo:
## - [b]terreno maciço[/b] ([member solids]): chão, degraus, lajes e pilares;
## - [b]plataformas[/b]: andaimes de madeira, atravessáveis por baixo;
## - [b]passagens[/b] ([member exits]): vãos nas bordas que levam às vizinhas;
## - [b]moradores[/b] ([member spawns]): inimigos com lugar e identidade fixos;
## - [b]cenário[/b]: parede do fundo, props e miudezas.
##
## Quem monta a cena a partir disto é o [RoomMap]. Sala nova = script em
## [code]layouts/[/code] + uma linha no [WorldAtlas].

## Quanto o terreno continua para baixo do chão e para fora das bordas (px).
const DEPTH := 96.0
## Degrau confortável (px): o pulo do herói sobe ~70, então sobra folga.
const STEP := 46.0
## Altura livre de uma porta lateral (px).
const DOOR_HEIGHT := 76.0
## Sala de missão: a que distância (px) da passagem da frente, para dentro
## da sala, alguém já conta como "na porta".
const GATE_ZONE := 56.0
## Quanto dá para entrar no vão da passagem da frente depois de aberta (px).
const GATE_STEP := 30.0

var id: StringName
## Nome da sala, mostrado ao entrar.
var title: String = ""
var subtitle: String = ""
var size: Vector2 = Vector2(1280.0, 720.0)
## Chão que cobre o terreno (ver assets/stage/stage.json): [code]&"stone"[/code]
## (lajes), [code]&"earth"[/code] (lajes gastas com terra, pátio de castelo) ou
## [code]&"soil"[/code] (terra batida de fora da muralha: o maciço do chão vira
## terra com raízes e pedrinhas; lajes soltas e degraus seguem de pedra).
var floor: StringName = &"stone"
## Sala a céu aberto: sem teto desenhado e com o céu de fundo.
var open_sky: bool = false
## Fundo do palco (ver [StageBackdrop]): [code]&"road"[/code] a estrada e a
## cidade morta; [code]&"approach"[/code] idem, com o castelo e a muralha
## surgindo do lado leste conforme se anda; [code]&"high"[/code] no alto da
## muralha, com a vila lá embaixo e o castelo ao fundo.
var vista: StringName = &"road"
## Altura do horizonte do fundo acima do piso (px). Numa sala alta "no alto
## da muralha", sobe para o horizonte ficar na altura dos andares de cima.
var horizon_lift: float = 0.0
## Cor da escuridão da sala (CanvasModulate).
var darkness: Color = Color(0.6, 0.62, 0.72)
## O que anda no ar da sala (ver [AmbientMotes]): vazio = o padrão (cinza e
## brasa a céu aberto, poeira em sala fechada); [code]&"fireflies"[/code] =
## vaga-lumes da praga. A chuva não é da sala: vem da hora ([DayCycle]).
var weather: StringName = &""
## Força da neblina rasteira da sala (0 a 1); negativa = a padrão.
var fog: float = -1.0
var solids: Array[Rect2] = []
## Plataformas: x da ponta esquerda, altura acima do chão e largura (px).
var platforms: Array[Dictionary] = []
## Trechos cobertos pela parede do fundo.
var back_walls: Array[Rect2] = []
## Véu escuro por cima da parede do fundo (0 = nada): afasta a parede dos
## degraus e lajes de alvenaria igual que ficam na frente dela.
var wall_shade: float = 0.0
## Do que é a parede do fundo: &"brick" (alvenaria do castelo) ou &"rock"
## (rocha bruta dos túneis cavados).
var wall_style: StringName = &"brick"
## Arcos abertos na parede do fundo, por onde se vê o céu e o fundo do palco
## (ver [method add_window]).
var windows: Array[Rect2] = []
## Trechos da parede do fundo que acabam em ameias (a parede não vai até o
## teto: acima dela é céu).
var crowned_walls: Array[Rect2] = []
## Props: { "name": StringName, "at": Vector2 }.
var props: Array[Dictionary] = []
## Miudezas: { "name": StringName, "at": Vector2, "flip": bool }.
var decals: Array[Dictionary] = []
var exits: Dictionary[StringName, RoomExit] = {}
## Portões: passagens laterais por onde se entra andando numa fachada (ver
## [method add_gateway]). Cada um: { "rect": Rect2 do vão sombreado,
## "cut": Rect2 da parede da borda que não se desenha (quem aparece ali é a
## fachada), "side": -1.0 esquerda / 1.0 direita }.
var gateways: Array[Dictionary] = []
## Feixes de luz que descem por um vão do teto: { id da passagem: Color }.
var shaft_lights: Dictionary[StringName, Color] = {}
## Presságios: luzes que só acendem enquanto um chefe está de pé.
## { "at": Vector2, "boss": id da sala do chefe (&"" = o chefe global),
## "color": Color, "radius": float }.
var omens: Array[Dictionary] = []
## Sala fechada (missão): as passagens viram parede e ninguém sai por elas.
var sealed: bool = false
## Sala de missão: a passagem da frente, barrada até a sala ser limpa
## (vazio = nenhuma: é a última sala). Só vale em sala fechada.
var gate: StringName = &""
var gate_open: bool = false
## Onde nasce quem chega sem passagem (a introdução: o herói acorda aqui).
## [constant Vector2.INF] = nasce-se na primeira passagem.
var start: Vector2 = Vector2.INF
## Dicas pintadas no cenário, estilo cartaz: { at, text }. No texto,
## [code]{acao}[/code] vira a tecla atual da ação ([method add_hint]).
var hints: Array[Dictionary] = []
## Alvos de treino da introdução: { at, prop } (corpos amarrados em poste que
## apanham e não caem; ver [method add_target]).
var targets: Array[Dictionary] = []
## Onde o guia da introdução espera nesta sala e o que ele fala: { at, lines }
## (ver [method add_guide] e [IntroGuide]).
var guide: Dictionary = {}
## Fogueira de raid desta sala: { mission, at } ({} = não há). Ver [method add_raid_fire].
var raid_fire: Dictionary = {}
## Fogueira de acampamento desta sala: { at } ({} = não há). Ver [method add_camp_fire].
var camp_fire: Dictionary = {}
## Gente de fundo (guardas, sobreviventes) que só o cliente desenha:
## cada um é { who, at, span }. Ver [method add_bystander].
var bystanders: Array[Dictionary] = []
## Final de defesa: onde fica o que o grupo defende (pés, coordenadas da
## sala) e como se chama. [constant Vector2.INF] = nada a defender.
var ward_at: Vector2 = Vector2.INF
var ward_title: String = ""
var spawns: Array[RoomSpawn] = []
## Escadas de mão: cada uma com "x", "base" e "top" (alturas acima do chão).
var ladders: Array[Dictionary] = []
## Achados ([Finds]): id (único no mundo), tipo e ponto.
var finds: Array[Dictionary] = []
## Pontes: tabuleiro fino de pedra com arcos por baixo, por onde se vê o
## fundo (ver [method add_bridge]).
var bridges: Array[Dictionary] = []


## Retângulo da sala em coordenadas dela.
func bounds() -> Rect2:
	return Rect2(0.0, -size.y, size.x, size.y)


# --- Terreno -------------------------------------------------------------------

## Chão maciço de [param from_x] a [param to_x], com o topo a [param top] px
## acima do chão da sala (0 = o próprio chão). Desce até sumir da tela.
func add_ground(from_x: float, to_x: float, top: float = 0.0) -> void:
	solids.append(Rect2(from_x, -top, to_x - from_x, top + DEPTH))


## Achado de [param kind] ([Finds]) largado em [param x], a [param height]
## px do chão. O id sai da sala e da ordem: não reordenar os já postos
## (a conta guarda quem pegou qual).
func add_find(kind: StringName, x: float, height: float = 0.0) -> void:
	finds.append({"id": StringName("%s_%d" % [id, finds.size()]), "kind": kind, "at": Vector2(x, -height)})


## Ponte de pedra no lugar do chão, de [param from_x] a [param to_x]: o
## tabuleiro ([param deck] px de grosso) é o piso, e por baixo dele correm
## arcos de [param bay] px por onde aparece o fundo do palco (o fosso).
func add_bridge(from_x: float, to_x: float, deck: float = 18.0, bay: float = 150.0) -> void:
	solids.append(Rect2(from_x, 0.0, to_x - from_x, deck))
	bridges.append({"from": from_x, "to": to_x, "deck": deck, "bay": bay})


## Laje solta: topo a [param top] px do chão, com [param thickness] de espessura.
func add_block(x: float, top: float, width: float, thickness: float = 16.0) -> void:
	solids.append(Rect2(x, -top, width, thickness))


## Plataforma (sobe-se pulando por baixo; baixo + pulo desce). O
## [param style] só muda o desenho: [code]&"beam"[/code] é a viga de madeira
## presa por mãos-francesas (ou encaixada na parede, se encostar numa);
## [code]&"ledge"[/code] é uma laje de pedra saindo da parede do fundo;
## [code]&"roof"[/code] não desenha nada: é a cumeeira de uma fachada de casa,
## que já traz a viga no próprio desenho.
func add_platform(x: float, height: float, width: float, style: StringName = &"beam") -> void:
	platforms.append({"x": x, "height": height, "width": width, "style": style})


## Degraus de tábua para subir pulando, de [param base] até [param top] px
## do chão: uma tábua a cada [constant STEP] px de altura (o pulo cheio sobe
## ~70), a primeira centrada em [param x] e as seguintes andando
## [param spacing] px para o lado [param dir] (1 = direita, -1 = esquerda).
## A última fica a um degrau do andar de cima: ponha-a debaixo da beira dele
## ou a um passo dela. É o jeito comum de subir; escada de mão é exceção.
func add_hops(x: float, base: float, top: float, dir: float = 1.0, width: float = 64.0,
		spacing: float = 60.0) -> void:
	var count := ceili((top - base) / STEP) - 1
	var rise := (top - base) / float(count + 1)
	for i: int in count:
		add_platform(x + dir * spacing * i - width * 0.5, base + rise * (i + 1), width, &"ledge")


## Escada de mão em [param x], do andar a [param base] px do chão até o
## andar a [param top] px. O topo precisa dar num andaime: com
## [param landing] > 0 a escada traz o próprio patamar de madeira, dessa
## largura, centrado nela (use quando o andar de cima não cobre a escada).
func add_ladder(x: float, base: float, top: float, landing: float = 0.0) -> void:
	ladders.append({"x": x, "base": base, "top": top})
	if landing > 0.0:
		add_platform(x - landing * 0.5, top, landing)


# --- Passagens ------------------------------------------------------------------

## Porta numa lateral, com o piso a [param height] px do chão da sala.
func add_side_exit(exit_id: StringName, edge: RoomExit.Edge, height: float, to_room: StringName,
		to_exit: StringName, label: String = "") -> RoomExit:
	var exit := _exit(exit_id, edge, height, height + DOOR_HEIGHT, to_room, to_exit, label)
	var inside := 22.0
	exit.arrive = Vector2(inside if edge == RoomExit.Edge.LEFT else size.x - inside, -height)
	exit.arrive_facing = 1.0 if edge == RoomExit.Edge.LEFT else -1.0
	return exit


## Vão no teto entre [param from_x] e [param to_x]: sai-se pulando por ele e
## quem chega por ele vem caindo.
func add_top_exit(exit_id: StringName, from_x: float, to_x: float, to_room: StringName,
		to_exit: StringName, label: String = "") -> RoomExit:
	var exit := _exit(exit_id, RoomExit.Edge.TOP, from_x, to_x, to_room, to_exit, label)
	exit.arrive = Vector2((from_x + to_x) * 0.5, -size.y + 6.0)
	return exit


## Poço no chão entre [param from_x] e [param to_x] (não ponha chão ali):
## cai-se por ele, e quem sobe por ele aparece em [param rim_x], na beirada.
func add_bottom_exit(exit_id: StringName, from_x: float, to_x: float, rim_x: float, to_room: StringName,
		to_exit: StringName, label: String = "") -> RoomExit:
	var exit := _exit(exit_id, RoomExit.Edge.BOTTOM, from_x, to_x, to_room, to_exit, label)
	exit.arrive = Vector2(rim_x, 0.0)
	exit.arrive_facing = signf(rim_x - (from_x + to_x) * 0.5)
	return exit


## Faz da porta lateral [param exit_id] um portão: a fachada (um prop posto
## na borda, cortado por ela) aparece no lugar da parede, e quem entra some
## numa sombra em vez de bater na beira da tela. [param depth]: quanto o vão
## escuro entra na sala; [param height]: altura do vão; [param facade]:
## a céu aberto, a parede da borda acima da porta dá lugar à fachada (posta
## com [method add_prop]); em sala fechada a parede fica, e a fachada é
## posta por cima dela com [method add_facade].
## [param facade_height]: em sala fechada, altura da fachada acima do piso
## da porta; nesse trecho a parede da borda não passa na frente dela.
func add_gateway(exit_id: StringName, depth: float = 46.0, height: float = 66.0, facade: bool = true,
		facade_height: float = 0.0) -> void:
	var exit: RoomExit = exits[exit_id]
	var left := exit.edge == RoomExit.Edge.LEFT
	var outside := 16.0
	var rect := Rect2(-outside if left else size.x - depth, -exit.from - height, depth + outside, height)
	var top := -size.y - DEPTH
	var cut := Rect2(-DEPTH if left else size.x, top, DEPTH, -exit.from - top) if facade else Rect2()
	var front_cut := Rect2(cut.position.x if facade else (-DEPTH if left else size.x), -exit.from - facade_height,
		DEPTH, facade_height)
	gateways.append({"rect": rect, "cut": cut, "front_cut": front_cut, "side": -1.0 if left else 1.0})


## Tranca a passagem [param exit_id] com a chave [param key] ([WorldKeys]):
## uma barreira na boca dela segura quem ainda não venceu a raid.
func add_lock(exit_id: StringName, key: StringName) -> void:
	(exits[exit_id] as RoomExit).requires = key


## A barreira de uma passagem trancada, em coordenadas da sala: grade no vão
## do teto, no poço ou na porta lateral.
func lock_rect(exit: RoomExit) -> Rect2:
	match exit.edge:
		RoomExit.Edge.TOP:
			return Rect2(exit.from - 8.0, -size.y - 6.0, exit.to - exit.from + 16.0, 14.0)
		RoomExit.Edge.BOTTOM:
			return Rect2(exit.from - 8.0, -4.0, exit.to - exit.from + 16.0, 14.0)
		RoomExit.Edge.LEFT:
			return Rect2(-4.0, -exit.to - 40.0, 14.0, exit.to - exit.from + 40.0)
		_:
			return Rect2(size.x - 10.0, -exit.to - 40.0, 14.0, exit.to - exit.from + 40.0)


## As passagens trancadas da sala.
func locks() -> Array[RoomExit]:
	var found: Array[RoomExit] = []
	for exit: RoomExit in exits.values():
		if exit.requires != &"":
			found.append(exit)
	return found


## Luz que desce pelo vão do teto [param exit_id] (o que há em cima é céu).
func add_shaft_light(exit_id: StringName, color: Color) -> void:
	shaft_lights[exit_id] = color


## Luz que só existe enquanto o chefe de [param boss_room] está de pé
## (&"" = o chefe global, enquanto desperto).
func add_omen(x: float, lift: float, color: Color, boss_room: StringName = &"", radius: float = 90.0) -> void:
	omens.append({"at": Vector2(x, -lift), "boss": boss_room, "color": color, "radius": radius})


func _exit(exit_id: StringName, edge: RoomExit.Edge, from: float, to: float, to_room: StringName,
		to_exit: StringName, label: String) -> RoomExit:
	var exit := RoomExit.new()
	exit.id = exit_id
	exit.edge = edge
	exit.from = from
	exit.to = to
	exit.to_room = to_room
	exit.to_exit = to_exit
	exit.label = label
	exits[exit_id] = exit
	return exit


## Onde aparece quem chega por [param exit]. Em sala fechada o vão do teto
## é parede: quem chegaria por ele aparece um pouco abaixo e cai.
func arrival_point(exit: RoomExit) -> Vector2:
	if sealed and exit.edge == RoomExit.Edge.TOP:
		return exit.arrive + Vector2(0.0, 48.0)
	return exit.arrive


## Passagem em que [param point] (coordenadas da sala) já está do lado de
## fora, ou [code]null[/code].
func exit_crossed(point: Vector2) -> RoomExit:
	# Sala de missão ninguém atravessa sozinho: o grupo é levado junto
	# quando todos estão na porta (ver [method at_gate]).
	if sealed:
		return null
	var height := -point.y
	for exit: RoomExit in open_exits():
		match exit.edge:
			RoomExit.Edge.LEFT:
				if point.x < -14.0 and height >= exit.from - 8.0 and height <= exit.to + 40.0:
					return exit
			RoomExit.Edge.RIGHT:
				if point.x > size.x + 14.0 and height >= exit.from - 8.0 and height <= exit.to + 40.0:
					return exit
			RoomExit.Edge.TOP:
				if height > size.y + 2.0 and point.x >= exit.from and point.x <= exit.to:
					return exit
			RoomExit.Edge.BOTTOM:
				if height < -36.0 and point.x >= exit.from - 8.0 and point.x <= exit.to + 8.0:
					return exit
	return null


## Passagens por onde dá para sair agora. Em sala fechada, só a da frente
## e só depois de aberta.
func open_exits() -> Array:
	if not sealed:
		return exits.values()
	return [exits[gate]] if gate_open and exits.has(gate) else []


## A passagem da frente de uma sala de missão, ou [code]null[/code].
func gate_exit() -> RoomExit:
	return exits.get(gate) if sealed else null


## [param point] (coordenadas da sala) está na passagem da frente, já
## aberta: encostado nela ou dentro do vão.
func at_gate(point: Vector2) -> bool:
	var exit := gate_exit()
	if exit == null or not gate_open or not exit.is_side():
		return false
	var height := -point.y
	if height < exit.from - 8.0 or height > exit.to + 40.0:
		return false
	return point.x <= GATE_ZONE if exit.edge == RoomExit.Edge.LEFT else point.x >= size.x - GATE_ZONE


## O vão da passagem da frente (só laterais), para a grade que o fecha.
func gate_rect() -> Rect2:
	var exit := gate_exit()
	if exit == null or not exit.is_side():
		return Rect2()
	var x := -DEPTH if exit.edge == RoomExit.Edge.LEFT else size.x
	return Rect2(x, -exit.to, DEPTH, exit.to - exit.from)


## Paredes, teto e fundo que fecham a sala, com os vãos das passagens abertos.
func border_solids() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var top := -size.y - DEPTH
	# O vão da passagem da frente existe mesmo barrado: quem o fecha é a grade.
	var open: Array = exits.values()
	if sealed:
		open = [exits[gate]] if exits.has(gate) else []
	for edge: RoomExit.Edge in [RoomExit.Edge.LEFT, RoomExit.Edge.RIGHT]:
		var x := -DEPTH if edge == RoomExit.Edge.LEFT else size.x
		# De cima para baixo, pulando o vão de cada porta desta lateral.
		var cursor := top
		var doors: Array[RoomExit] = []
		for exit: RoomExit in open:
			if exit.edge == edge:
				doors.append(exit)
		doors.sort_custom(func(a: RoomExit, b: RoomExit) -> bool: return a.to > b.to)
		for door: RoomExit in doors:
			out.append(Rect2(x, cursor, DEPTH, -door.to - cursor))
			cursor = -door.from
		out.append(Rect2(x, cursor, DEPTH, DEPTH - cursor))
	# Teto, pulando os vãos.
	var cursor_x := 0.0
	var gaps: Array[RoomExit] = []
	for exit: RoomExit in open:
		if exit.edge == RoomExit.Edge.TOP:
			gaps.append(exit)
	gaps.sort_custom(func(a: RoomExit, b: RoomExit) -> bool: return a.from < b.from)
	for gap: RoomExit in gaps:
		out.append(Rect2(cursor_x, top, gap.from - cursor_x, DEPTH))
		cursor_x = gap.to
	out.append(Rect2(cursor_x, top, size.x - cursor_x, DEPTH))
	return out


# --- Moradores -------------------------------------------------------------------

func add_spawn(spawn_id: StringName, kind: StringName, x: float, height: float = 0.0, roam: float = 60.0) -> RoomSpawn:
	var spawn := RoomSpawn.new()
	spawn.id = spawn_id
	spawn.kind = kind
	spawn.at = Vector2(x, -height)
	spawn.roam = roam
	spawns.append(spawn)
	return spawn

## Um bando: moradores que dividem um andar e só voltam juntos, depois de o
## último cair (ver ServerRoom.PACK_RESPAWN). [param posts]: um Vector3(x,
## altura, quanto vagueia) por morador. O número é fixo: não cresce com mais
## jogadores na sala (decisão do Italo, 2026-12-06).
func add_pack(pack_id: StringName, kind: StringName, posts: Array[Vector3]) -> void:
	var number := 0
	for post: Vector3 in posts:
		number += 1
		add_spawn(StringName("%s_%d" % [pack_id, number]), kind, post.x, post.y, post.z).pack = pack_id


## Um Saqueador: só fica de pé enquanto a região não está Tomada pela
## praga. [param invasion_only]: só durante a Invasão dos Saqueadores.
func add_raider(spawn_id: StringName, x: float, height: float = 0.0, roam: float = 80.0, invasion_only: bool = false) -> RoomSpawn:
	var spawn := add_spawn(spawn_id, RoomSpawn.RAIDER, x, height, roam)
	spawn.invasion_only = invasion_only
	return spawn


## O chefe da sala: um morador marcado, com nome e barra de vida na tela.
func add_boss(spawn_id: StringName, kind: StringName, title_text: String, x: float, height: float = 0.0) -> RoomSpawn:
	var spawn := add_spawn(spawn_id, kind, x, height, 0.0)
	spawn.is_boss = true
	spawn.title = title_text
	return spawn


## Morto que o chefe levanta (ver [member RoomSpawn.summon]).
func add_summon(spawn_id: StringName, kind: StringName, x: float, height: float = 0.0) -> RoomSpawn:
	var spawn := add_spawn(spawn_id, kind, x, height, 0.0)
	spawn.summon = true
	return spawn


## Condenado pendurado numa forca: põe a forca (sem gaiola) em [param x] e o
## morto debaixo do braço dela (ver [member RoomSpawn.hanged]).
func add_hanged(spawn_id: StringName, kind: StringName, x: float, flip: bool = false,
		height: float = 0.0, drop_range: float = 0.0) -> RoomSpawn:
	add_prop(&"gibbet_bare", x, height, flip)
	var spawn := add_summon(spawn_id, kind, x + (-HangRope.HOOK.x if flip else HangRope.HOOK.x), height)
	spawn.hanged = true
	spawn.drop_range = drop_range
	return spawn


## Final de defesa: um morador que só chega [param at_time] segundos depois
## de a defesa começar.
func add_wave(spawn_id: StringName, kind: StringName, at_time: float, x: float, height: float = 0.0) -> RoomSpawn:
	var spawn := add_spawn(spawn_id, kind, x, height, 0.0)
	spawn.wave_at = at_time
	return spawn


## Final de defesa: o que o grupo guarda, de pé em [param x].
## Dica pintada no cenário em [param x], [param lift] px acima do chão
## (introdução). [code]{jump}[/code], [code]{dodge}[/code] etc. viram a tecla
## que o jogador usa agora; quebra de linha com [code]\n[/code].
func add_hint(x: float, lift: float, text: String) -> void:
	hints.append({"at": Vector2(x, -lift), "text": text})


## Alvo de treino (introdução) em [param x], piso a [param height]: leva
## golpe, balança e não cai, e enche a Brasa como um inimigo. Mora no
## cliente e no servidor (os dois heróis batem nele igual).
func add_target(x: float, height: float = 0.0, prop: StringName = &"stake_body") -> void:
	targets.append({"at": Vector2(x, -height), "prop": prop})


## O guia da introdução espera em [param x] (piso a [param height]) e fala
## [param lines] uma de cada vez quando o herói chega perto. As falas são
## PROVISÓRIAS: moram em [IntroGuide.LINES] para o Italo reescrever.
func add_guide(x: float, height: float, lines_id: StringName) -> void:
	guide = {"at": Vector2(x, -height), "lines": lines_id}


## Fogueira da raid [param mission_id] no ponto [param x] (piso a
## [param height]): o grupo senta nela para descer junto. A peça da fogueira
## vem junto. Ver [ServerRaidFires].
func add_raid_fire(mission_id: StringName, x: float, height: float = 0.0) -> void:
	raid_fire = {"mission": mission_id, "at": Vector2(x, -height)}
	add_prop(&"campfire", x, height)


## Fogueira de acampamento no ponto [param x]: obra coletiva da região
## ([constant WorkCatalog.FORWARD_FIRE]). Acesa, quem senta descansa, pega
## ataduras do próprio estoque e troca de herói e de build. A peça vem junto.
func add_camp_fire(x: float, height: float = 0.0) -> void:
	camp_fire = {"at": Vector2(x, -height)}
	add_prop(&"campfire", x, height)


## Alguém de fundo ([param who] = folha em assets/sprites/npcs/survivor_<who>)
## que anda entre [param from] e [param to] em volta de [param x]. Só enfeite:
## não colide, não passa pela rede.
func add_bystander(who: StringName, x: float, from: float = 0.0, to: float = 0.0, height: float = 0.0) -> void:
	bystanders.append({"who": who, "at": Vector2(x, -height), "span": Vector2(x + from, x + to)})


## Preso vivo atrás de uma cela ([code]cell_open[/code], posta aqui): só
## aparece enquanto o herói não venceu a raid [param until_key] (depois ele
## sai e vai para o Refúgio).
func add_prisoner(who: StringName, x: float, until_key: StringName) -> void:
	add_prop(&"cell_open", x)
	bystanders.append({"who": who, "at": Vector2(x, 0.0), "span": Vector2(x, x), "caged": true, "until": until_key})


func add_ward(title_text: String, x: float, height: float = 0.0) -> void:
	ward_at = Vector2(x, -height)
	ward_title = title_text


func has_ward() -> bool:
	return ward_at != Vector2.INF


## O chefe global da região mora aqui: só aparece quando desperta.
func add_global_boss(spawn_id: StringName, kind: StringName, title_text: String, x: float, height: float = 0.0) -> RoomSpawn:
	var spawn := add_boss(spawn_id, kind, title_text, x, height)
	spawn.global_boss = true
	return spawn


func boss() -> RoomSpawn:
	for spawn: RoomSpawn in spawns:
		if spawn.is_boss:
			return spawn
	return null


# --- Cenário ---------------------------------------------------------------------

## Cobre de parede do fundo o trecho dado (x, altura da base, largura, altura).
## [param crowned]: a parede acaba em ameias e acima dela aparece o céu.
func add_back_wall(x: float, base: float, width: float, height: float, crowned: bool = false) -> void:
	var rect := Rect2(x, -base - height, width, height)
	back_walls.append(rect)
	if crowned:
		crowned_walls.append(rect)


## Tamanho de um arco aberto na parede do fundo, a margem de pedra de cada
## lado do vão e onde começa o arco (as mesmas medidas de window_frame.png).
const WINDOW_SIZE := Vector2(104.0, 184.0)
const WINDOW_MARGIN := 20.0
const WINDOW_TOP := 14.0


## Abre um arco na parede do fundo: x da ponta esquerda e altura do peitoril.
func add_window(x: float, base: float) -> void:
	windows.append(Rect2(x, -base - WINDOW_SIZE.y, WINDOW_SIZE.x, WINDOW_SIZE.y))


func add_prop(prop_name: StringName, x: float, lift: float = 0.0, flip: bool = false) -> void:
	props.append({"name": prop_name, "at": Vector2(x, -lift), "flip": flip})


## Peça presa ao teto da sala (correntes, raízes, vigas): o alto dela fica
## [param drop] px abaixo do teto.
func add_hanging(prop_name: StringName, x: float, drop: float = 0.0, flip: bool = false) -> void:
	props.append({"name": prop_name, "at": Vector2(x, -size.y + drop), "flip": flip, "hang": true})


## Peça pendurada com o alto a [param lift] px do chão (negativo = abaixo
## dele: dentro de um poço).
## [param over]: por cima das paredes (raízes agarradas à beira do poço).
func add_dangling(prop_name: StringName, x: float, lift: float, flip: bool = false, over: bool = false) -> void:
	props.append({"name": prop_name, "at": Vector2(x, -lift), "flip": flip, "hang": true, "over": over})


## Fachada de um portão em sala fechada: desenhada por cima das paredes (e
## atrás dos atores), para a parede da borda continuar em volta dela.
func add_facade(prop_name: StringName, x: float, lift: float = 0.0, flip: bool = false) -> void:
	props.append({"name": prop_name, "at": Vector2(x, -lift), "flip": flip, "over": true})


## Peça desenhada na frente dos atores (grade caída, beira de poço).
func add_front_prop(prop_name: StringName, x: float, lift: float = 0.0, flip: bool = false) -> void:
	props.append({"name": prop_name, "at": Vector2(x, -lift), "flip": flip, "front": true})


func add_decal(decal_name: StringName, x: float, lift: float = 0.0, flip: bool = false) -> void:
	decals.append({"name": decal_name, "at": Vector2(x, -lift), "flip": flip})


## Espalha [param count] miudezas sorteadas de [param names] num trecho de piso.
func scatter(rng: RandomNumberGenerator, names: Array[StringName], from_x: float, to_x: float, count: int, lift: float = 0.0) -> void:
	for i: int in count:
		add_decal(names[rng.randi_range(0, names.size() - 1)], rng.randf_range(from_x, to_x), lift, rng.randf() < 0.5)


## Fileira de muro do fundo (peças de 32 px) entre duas colunas, com a
## altura sorteada entre os degraus [param low] e [param high] da escada
## toco/baixo/médio/alto/inteiro (0 a 4).
func add_wall_row(rng: RandomNumberGenerator, from_column: int, to_column: int, low: float, high: float, lift: float = 0.0) -> void:
	var ladder: Array[StringName] = [&"wall_stub", &"wall_low", &"wall_mid", &"wall_high", &"wall_full"]
	for column: int in range(from_column, to_column):
		var level := clampi(roundi(rng.randf_range(low, high)), 0, ladder.size() - 1)
		add_prop(StringName("%s_%d" % [ladder[level], rng.randi_range(0, 2)]), (column + 0.5) * 32.0, lift)
