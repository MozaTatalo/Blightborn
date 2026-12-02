class_name NetProtocol
extends RefCounted
## Números e tipos de mensagem da rede. Cliente e servidor precisam ter
## exatamente a mesma versão: o servidor recusa quem não bate.
##
## Ver docs/04_Sistemas/Arquitetura Online.md.

## Sobe sempre que uma mensagem ou regra de simulação muda.
const VERSION := 1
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

## Cliente -> servidor.
const HELLO := 1
const INPUT := 2
const ENTER_ROOM := 3
const LEAVE_ROOM := 4
const LOADOUT := 5
## Servidor -> cliente.
const WELCOME := 10
const REJECT := 11
const ROOM_JOINED := 12
const PLAYER_JOINED := 13
const PLAYER_LEFT := 14
const SNAPSHOT := 15

## Como o herói chega à sala.
const ARRIVE_START := 0
const ARRIVE_FROM_WORLD := 1

## Estados do herói, na ordem em que viajam.
const HERO_STATES: Array[StringName] = [&"Idle", &"Move", &"Air", &"Attack", &"Skill", &"Dodge", &"Hurt", &"Dead"]

static var _animations: Array[StringName] = []


## Todas as animações que um herói pode pedir, em ordem fixa: o retrato
## manda só o número. A lista sai das fichas, então é igual nos dois lados
## quando a versão é a mesma.
static func animations() -> Array[StringName]:
	if not _animations.is_empty():
		return _animations
	var names := {&"idle": true, &"move": true, &"run": true, &"jump": true, &"dodge": true,
		&"hurt": true, &"dead": true, &"attack_air": true, &"attack_run": true}
	for hero: HeroData in HeroRoster.all():
		for hero_class: ClassData in hero.classes:
			for attack: AttackData in hero_class.combo + hero_class.combo_finishers:
				names[attack.animation] = true
			for skill: SkillData in hero_class.skills:
				for rank: SkillData in [skill] + skill.ranks:
					for beat: AttackData in rank.beats:
						names[beat.animation] = true
	var sorted: Array[String] = []
	for animation: StringName in names:
		sorted.append(String(animation))
	sorted.sort()
	for animation: String in sorted:
		_animations.append(StringName(animation))
	return _animations


static func animation_index(animation: StringName) -> int:
	return maxi(animations().find(animation), 0)
