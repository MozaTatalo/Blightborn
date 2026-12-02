class_name HeroData
extends RefCounted
## Ficha de um herói jogável: quem é, suas classes e seus talentos.
##
## A cena do herói (hero.tscn) é uma só; o que muda de um herói para outro
## está aqui. Heróis novos entram em [code]roster/[/code] (ver [HeroRoster]).

var id: StringName
var display_name: String
## Uma linha que diz quem é.
var epithet: String

## Cor da luz que o herói carrega (lanterna, velas) e das brasas dela.
var glow_color: Color = Color(1.0, 0.6, 0.2)

## As classes (uma ou mais; arma + jeito de lutar). Os números de combate moram
## nelas (ver [ClassData]); a primeira é a de origem do herói.
var classes: Array[ClassData] = []
var talents: Array[TalentData] = []


func find_talent(talent_id: StringName) -> TalentData:
	for talent: TalentData in talents:
		if talent.id == talent_id:
			return talent
	return null


## Classe [param class_id]; se não existir, devolve a de origem.
func find_class(class_id: StringName) -> ClassData:
	for hero_class: ClassData in classes:
		if hero_class.id == class_id:
			return hero_class
	return classes[0]


## Monta um golpe do combo. Fases em segundos.
static func attack(attack_id: StringName, animation: StringName, damage: int, phases: Vector3, lunge: float,
		stamina_cost: float, knockback: float, hitstop: float, shake: float, heavy: bool = false) -> AttackData:
	var data := AttackData.new()
	data.id = attack_id
	data.animation = animation
	data.damage = damage
	data.windup = phases.x
	data.active = phases.y
	data.recovery = phases.z
	data.lunge_speed = lunge
	data.stamina_cost = stamina_cost
	data.knockback = knockback
	data.hitstop = hitstop
	data.shake = shake
	data.heavy = heavy
	data.dodge_cancelable = not heavy
	return data
