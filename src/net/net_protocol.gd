class_name NetProtocol
extends RefCounted
## Números e tipos de mensagem da rede. Cliente e servidor precisam ter
## exatamente a mesma versão: o servidor recusa quem não bate.
##
## Ver docs/04_Sistemas/Arquitetura Online.md.

## Sobe sempre que uma mensagem ou regra de simulação muda.
const VERSION := 100
const PORT := 24565
const MAX_PLAYERS := 64
const TICK_RATE := 60
## O servidor manda um retrato da sala a cada tantos passos (20 por segundo).
const SNAPSHOT_EVERY := 3
## Atraso (passos) com que o cliente desenha os outros, para o movimento ficar liso.
const INTERP_TICKS := 6
## Cada pacote de entrada repete as últimas, para aguentar perda.
const INPUT_REDUNDANCY := 4
## Posições dos outros viajam em 1/8 de pixel dentro de 16 bits.
const POSITION_SCALE := 8.0
const MAX_NICK := 16
## Quanto tempo (s) o servidor segura o herói na sala depois de a conexão
## cair, e o jogo fica tentando voltar.
const RECONNECT_GRACE := 180.0

## O aplicativo do jogo no Discord (login). O id é público; o segredo do
## aplicativo, quando usado, existe só no servidor.
const DISCORD_CLIENT_ID := "1577706076806062171"
## Para onde o Discord devolve o jogador depois de autorizar: o próprio
## jogo, ouvindo nesta máquina. Precisa estar igual no portal do Discord.
const DISCORD_REDIRECT := "http://127.0.0.1:24566/callback"
## Endereço do servidor oficial (vazio enquanto não há VPS: usa o desta máquina).
const DEFAULT_HOST := ""

## Cliente -> servidor.
const HELLO := 1
const INPUT := 2
const ENTER_ROOM := 3
const LEAVE_ROOM := 4
## Pedido sobre a conta (comprar nó, trocar de classe...), em JSON.
const REQUEST := 6
## O código que o Discord deu ao jogador, para o servidor conferir (JSON).
const LOGIN := 7
## Servidor -> cliente.
const WELCOME := 10
const REJECT := 11
const ROOM_JOINED := 12
const PLAYER_JOINED := 13
const PLAYER_LEFT := 14
const SNAPSHOT := 15
## Algo aconteceu na sala (dano, morte, esquiva): um por pacote, confiável.
const EVENT := 16
## A conta e a incursão do jogador, como o servidor as tem (JSON).
const PROFILE := 17
## O estado da região (praga, faixa, trava).
const REGION := 18
## O servidor não sabe quem é o jogador: precisa do login (texto = motivo, se houver).
const AUTH_NEEDED := 19
## Login aceito: a sessão que o jogo guarda para não pedir de novo.
const AUTH_OK := 20
## O servidor chama o jogador para uma sala de missão: missão, sala,
## passagem de chegada, quantas ataduras leva e se ele já está na missão
## (o grupo passou para a sala seguinte) ou está começando agora.
const MISSION_GO := 21
## A missão acabou: cumprida ou não, e as cinzas do prêmio.
const MISSION_END := 22
## Desfechos de [constant MISSION_END]: cumprida sem o jogador, cumprida,
## abandonada por ele, perdida (o que se defendia caiu).
const MISSION_MISSED := 0
const MISSION_WON := 1
const MISSION_ABANDONED := 2
const MISSION_FAILED := 3
## As fogueiras das raids: os grupos sentados em cada uma (JSON).
const RAID_BOARD := 23
## As obras da região: quanto falta, quais estão de pé (JSON).
const WORKS := 24
## A hora do mundo (0 a 24), igual para todos. Ver [DayCycle].
const CLOCK := 25

## Tipos de acontecimento ([constant EVENT]).
const EV_ENEMY_HIT := 1
const EV_ENEMY_DIED := 2
const EV_HERO_HIT := 3
const EV_PERFECT_DODGE := 4
const EV_STRIKE := 5
const EV_HEAL := 6
## Missão: a sala foi limpa e a passagem da frente abriu.
const EV_GATE := 7

## Marcas de um golpe num inimigo ([constant EV_ENEMY_HIT]).
const HIT_HEAVY := 1
const HIT_BLEED := 2
const HIT_BURN := 4
const HIT_RIGHT := 8
## Nível do crítico (0 a 3) nos bits 4 e 5: (flags >> HIT_CRIT_SHIFT) & 3.
const HIT_CRIT_SHIFT := 4
## O golpe pôs fogo no inimigo (queimadura): o cliente acende o corpo já no
## acerto, sem esperar o primeiro pulso. Cliente antigo ignora o bit.
const HIT_IGNITE := 64

## Folga, em passos, que o servidor dá na fila de entradas de cada jogador.
const INPUT_CUSHION := 2
## Teto (passos) da espera para julgar um golpe de inimigo num herói: é
## quanto atraso o servidor aceita compensar (250 ms).
const MAX_JUDGE_DELAY := 15

## Passo (px/s) da velocidade do cuspe no retrato (um byte por eixo).
const SPIT_AIM_STEP := 4.0
## Animações de inimigo, na ordem em que viajam.
const ENEMY_ANIMATIONS: Array[StringName] = [&"idle", &"chase", &"spawn", &"windup", &"strike", &"recover", &"stagger", &"dead",
	&"spit_windup", &"spit_near", &"spit_mid", &"spit_far",
	&"jump", &"fall", &"knockdown_air", &"knockdown", &"getup", &"leap",
	&"slam_windup", &"slam_strike", &"slam_recover", &"raise", &"burrow", &"lurk", &"entrance", &"drag",
	&"exhume_windup", &"exhume_strike", &"exhume_recover", &"hang",
	&"hoist", &"hoist_hold", &"yank", &"rage",
	&"guard_idle", &"guard_chase", &"ram_windup", &"ram_strike", &"ram_recover", &"stuck",
	&"quake_windup", &"quake_strike", &"quake_recover"]

## Estados do herói, na ordem em que viajam.
const HERO_STATES: Array[StringName] = [&"Idle", &"Move", &"Air", &"Attack", &"Skill", &"Dodge", &"Hurt", &"Dead", &"Emote", &"Knockdown", &"GetUp", &"Climb", &"ClimbTop", &"Hanged"]

static var _animations: Array[StringName] = []
static var _strikes: Dictionary[int, Array] = {}


## Todas as animações que um herói pode pedir, em ordem fixa: o retrato
## manda só o número. A lista sai das fichas, então é igual nos dois lados
## quando a versão é a mesma.
static func animations() -> Array[StringName]:
	if not _animations.is_empty():
		return _animations
	var names := {&"idle": true, &"move": true, &"run": true, &"jump": true, &"fall": true, &"dodge": true,
		&"hurt": true, &"dead": true, &"attack_air": true, &"attack_run": true, &"attack_down_air": true,
		&"knockdown_air": true, &"knockdown": true, &"getup": true, &"climb": true, &"climb_idle": true, &"climb_top": true, &"climb_top_down": true,
		&"hanged": true, &"hanged_cut": true}
	for hero: HeroData in HeroRoster.all():
		for emote: EmoteData in hero.emotes:
			if emote != null:
				names[emote.intro] = true
				names[emote.loop] = true
		for hero_class: ClassData in hero.classes:
			for attack: AttackData in hero_class.basic_attacks():
				names[attack.animation] = true
			for skill: SkillData in hero_class.skills:
				for rank: SkillData in [skill] + skill.ranks:
					for beat: AttackData in rank.beats:
						names[beat.animation] = true
	names.erase(&"")
	var sorted: Array[String] = []
	for animation: StringName in names:
		sorted.append(String(animation))
	sorted.sort()
	for animation: String in sorted:
		_animations.append(StringName(animation))
	return _animations


static func animation_index(animation: StringName) -> int:
	return maxi(animations().find(animation), 0)


## Todos os acertos próprios (projéteis, áreas) de uma classe, em ordem
## fixa: o servidor diz só o número e todos desenham o mesmo efeito.
static func strikes_of(hero_class: ClassData) -> Array:
	var key := hero_class.get_instance_id()
	if _strikes.has(key):
		return _strikes[key]
	var found: Array = []
	for attack: AttackData in hero_class.basic_attacks():
		found.append_array(attack.strikes)
	for skill: SkillData in hero_class.skills:
		for rank: SkillData in [skill] + skill.ranks:
			for beat: AttackData in rank.beats:
				found.append_array(beat.strikes)
	_strikes[key] = found
	return found
