class_name SkillKit
extends RefCounted
## Atalhos para escrever classes, golpes e habilidades em poucas linhas.
## Usado só pelas fichas em [code]roster/[/code].


## Acerto em círculo à frente do herói.
static func front(damage: int, distance: float, radius: float, knockback: float = 100.0, heavy: bool = false,
		affliction: StringName = &"", delay: float = 0.0) -> SkillStrike:
	var strike := SkillStrike.new()
	strike.shape = SkillStrike.Shape.FRONT
	strike.damage = damage
	strike.distance = distance
	strike.radius = radius
	strike.knockback = knockback
	strike.affliction = affliction
	strike.delay = delay
	return _weigh(strike, heavy)


## Acerto em círculo em volta do herói.
static func around(damage: int, radius: float, knockback: float = 140.0, heavy: bool = false,
		affliction: StringName = &"", delay: float = 0.0) -> SkillStrike:
	var strike := front(damage, 0.0, radius, knockback, heavy, affliction, delay)
	strike.shape = SkillStrike.Shape.AROUND
	return strike


## Projétil. [param spread] em graus a partir da mira.
static func bolt(damage: int, reach: float, spread: float = 0.0, pierce: bool = false, heavy: bool = false,
		affliction: StringName = &"", delay: float = 0.0, radius: float = 6.0, speed: float = 300.0) -> SkillStrike:
	var strike := front(damage, 12.0, radius, 70.0, heavy, affliction, delay)
	strike.shape = SkillStrike.Shape.BOLT
	strike.reach = reach
	strike.spread = spread
	strike.pierce = pierce
	strike.speed = speed
	return strike


## Faz o acerto derrubar o inimigo; com [param launch] (px/s), lança-o para cima.
static func fell(strike: SkillStrike, launch: float = 0.0) -> SkillStrike:
	strike.knocks_down = true
	strike.launch = launch
	return strike


## Dá ao acerto um deslocamento pronto (ver [Displacement]).
static func move(strike: SkillStrike, displace: Displacement) -> SkillStrike:
	strike.displace = displace
	return strike


## Arrasta: quem for atingido anda colado à frente do herói por [param time]
## segundos. É o que faz um avanço levar os inimigos junto.
static func carry(strike: SkillStrike, time: float, power: int = Displacement.MEDIUM, follow_height: bool = false) -> SkillStrike:
	strike.displace = Displacement.make(Displacement.Kind.CARRY, 600.0, time, power)
	strike.displace.follow_height = follow_height
	return strike


## Puxa quem for atingido até a frente do herói, a [param speed] px/s.
static func pull(strike: SkillStrike, speed: float = 420.0, time: float = 0.4, power: int = Displacement.MEDIUM) -> SkillStrike:
	return move(strike, Displacement.make(Displacement.Kind.PULL, speed, time, power))


## Junta quem for atingido no centro do acerto.
static func gather(strike: SkillStrike, speed: float = 360.0, time: float = 0.4, power: int = Displacement.MEDIUM) -> SkillStrike:
	return move(strike, Displacement.make(Displacement.Kind.GATHER, speed, time, power))


## Empurra longe: o alvo voa de costas a [param speed] px/s e cai derrubado.
## Com [param bounce], bate na parede e volta.
static func push(strike: SkillStrike, speed: float = 520.0, bounce: bool = false, power: int = Displacement.MEDIUM) -> SkillStrike:
	strike.displace = Displacement.make(Displacement.Kind.PUSH, speed, 0.0, power)
	strike.displace.bounce = bounce
	return strike


## Ergue: lança o alvo para cima a [param speed] px/s (cai derrubado).
static func lift(strike: SkillStrike, speed: float = 380.0, power: int = Displacement.MEDIUM) -> SkillStrike:
	return move(strike, Displacement.make(Displacement.Kind.LIFT, speed, 0.0, power))


## Segura no ar: o alvo fica parado onde está por [param time] segundos.
static func hang(strike: SkillStrike, time: float = 0.5, power: int = Displacement.MEDIUM) -> SkillStrike:
	return move(strike, Displacement.make(Displacement.Kind.HANG, 0.0, time, power))


## Crava: joga o alvo para baixo a [param speed] px/s; ele fica caído.
static func slam(strike: SkillStrike, speed: float = 620.0, power: int = Displacement.MEDIUM) -> SkillStrike:
	return move(strike, Displacement.make(Displacement.Kind.SLAM, speed, 0.0, power))


## Martelo: joga o alvo para baixo a [param speed] px/s; no chão ele quica
## de volta a [param bounce] px/s (uma vez por malabarismo) e pode apanhar de novo.
static func spike(strike: SkillStrike, speed: float = 620.0, bounce: float = 260.0, power: int = Displacement.MEDIUM) -> SkillStrike:
	var displace := Displacement.make(Displacement.Kind.SLAM, speed, 0.0, power)
	displace.floor_bounce = bounce
	return move(strike, displace)


## Pega caído: tira do chão quem está derrubado (uma vez por tombo).
static func otg(strike: SkillStrike) -> SkillStrike:
	strike.otg = true
	return strike


## Malabarismo: quem já está no ar sobe de novo a [param pop] px/s e cai
## devagar (ver [member SkillStrike.juggle]).
static func juggled(strike: SkillStrike, pop: float) -> SkillStrike:
	strike.juggle = pop
	return strike


## Prende no chão por [param time] segundos: não anda nem bate.
static func pin(strike: SkillStrike, time: float = 1.0, power: int = Displacement.MEDIUM) -> SkillStrike:
	return move(strike, Displacement.make(Displacement.Kind.PIN, 0.0, time, power))


## Troca o efeito visual de um acerto (ver [member SkillStrike.fx]).
static func look(strike: SkillStrike, fx: StringName, fx_time: float = 0.0) -> SkillStrike:
	strike.fx = fx
	strike.fx_time = fx_time
	return strike


## Ajusta campos extras de uma batida (ver [AttackData]): [code]rise[/code],
## [code]land_strike[/code], [code]charge[/code]...
static func tune(data: AttackData, fields: Dictionary) -> AttackData:
	for field: StringName in fields:
		data.set(field, fields[field])
	return data


## Encenação da habilidade: quanto o cenário escurece e quanto a câmera fecha.
static func stage(data: SkillData, dim: float, zoom: float = 1.0) -> SkillData:
	data.dim = dim
	data.zoom = zoom
	return data


## Põe fogo na habilidade: a lâmina arde do começo ao fim e cada acerto troca
## o efeito pela versão em chamas (corte, giro, risco e onda). Só o visual
## muda; dano e mal causado ficam como estavam.
static func ignite(data: SkillData) -> SkillData:
	const FIRE := {
		&"slash": &"fire_slash", &"rising": &"fire_rising", &"cleave": &"fire_cleave",
		&"moon": &"fire_moon", &"scar": &"fire_scar", &"wave": &"fire_wave",
	}
	data.ablaze = true
	for beat: AttackData in data.beats:
		beat.ablaze = true
		if beat.charge == &"blade":
			beat.charge = &"fire"
		for strike: SkillStrike in beat.strikes:
			var kind := strike.visual()
			strike.fx = FIRE.get(kind, kind)
	return data


## Batida de habilidade (ou golpe básico com acertos próprios). Fases em
## segundos: antecipação, ativo, recuperação.
static func beat(animation: StringName, phases: Vector3, lunge: float, strikes: Array[SkillStrike],
		heavy: bool = false) -> AttackData:
	var data := AttackData.new()
	data.id = animation
	data.animation = animation
	data.windup = phases.x
	data.active = phases.y
	data.recovery = phases.z
	data.lunge_speed = lunge
	data.heavy = heavy
	data.dodge_cancelable = false
	data.strikes = strikes
	data.damage = 0
	for strike: SkillStrike in strikes:
		data.damage += strike.damage
	return data


## Golpe básico de classe à distância: um [AttackData] que dispara acertos.
static func shot(attack_id: StringName, animation: StringName, phases: Vector3,
		strikes: Array[SkillStrike], heavy: bool = false) -> AttackData:
	var data := beat(animation, phases, 0.0, strikes, heavy)
	data.id = attack_id
	data.dodge_cancelable = not heavy
	return data


static func skill(id: StringName, tier: int, title: String, description: String, beats: Array[AttackData]) -> SkillData:
	var data := SkillData.new()
	data.id = id
	data.tier = tier
	data.title = title
	data.description = description
	data.beats = beats
	return data


## Junta as versões de uma habilidade, do nível 1 ao último. A que vai para
## a ficha da classe é a mais completa, carregando as outras em [member SkillData.ranks].
static func ranked(levels: Array[SkillData]) -> SkillData:
	for index: int in levels.size():
		levels[index].level = index + 1
		levels[index].ranks = levels
	return levels[-1]


static func _weigh(strike: SkillStrike, heavy: bool) -> SkillStrike:
	strike.heavy = heavy
	strike.hitstop = 0.1 if heavy else 0.04
	strike.shake = 0.5 if heavy else 0.2
	return strike
