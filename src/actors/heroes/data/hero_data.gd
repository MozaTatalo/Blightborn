class_name HeroData
extends RefCounted
## Ficha de um herói jogável: quem é, números de base, combo e talentos.
##
## A cena do herói (hero.tscn) é uma só; o que muda de um herói para outro
## está aqui. Heróis novos entram em [code]roster/[/code] (ver [HeroRoster]).

var id: StringName
var display_name: String
## Uma linha que diz quem é.
var epithet: String
## Como joga, em uma frase.
var style: String
## Folha de sprites, sem extensão.
var sheet_path: String

## Cor do rastro da arma.
var trail_color: Color = Color(1.0, 0.93, 0.75)
## Cor da luz que o herói carrega (lanterna, velas) e das brasas dela.
var glow_color: Color = Color(1.0, 0.6, 0.2)

var max_health: int = 100
var max_stamina: float = 100.0
var stamina_regen: float = 34.0
var move_speed: float = 70.0
var dodge_stamina_cost: float = 22.0
## Alcance do golpe (distância do hitbox ao corpo).
var reach: float = 16.0
## Raio do hitbox.
var hit_radius: float = 13.0

var combo: Array[AttackData] = []
var talents: Array[TalentData] = []


func find_talent(talent_id: StringName) -> TalentData:
	for talent: TalentData in talents:
		if talent.id == talent_id:
			return talent
	return null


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
