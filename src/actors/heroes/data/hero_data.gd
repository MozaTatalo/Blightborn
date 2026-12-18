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
## Elemento do herói (ver [ElementPalette]): pinta os efeitos das habilidades,
## as brasas e o fogo da lâmina. Vazio = efeitos nas cores do próprio desenho.
var element: StringName = &""

## As classes (uma ou mais; arma + jeito de lutar). Os números de combate moram
## nelas (ver [ClassData]); a primeira é a de origem do herói.
var classes: Array[ClassData] = []
## Nós da árvore que são do herói (passivas e combo). Os nós das habilidades
## vêm da classe: ver [method tree].
var talents: Array[TalentData] = []
## Gestos das teclas 1 a 5, na ordem (ver [EmoteData]). Casa vazia
## ([code]null[/code]) ou lista curta = tecla sem gesto.
var emotes: Array[EmoteData] = []
var _skill_nodes: Dictionary[StringName, Array] = {}


## A árvore do herói jogando com [param hero_class]: os nós das quatro
## habilidades dela e depois os do herói.
func tree(hero_class: ClassData) -> Array[TalentData]:
	var nodes: Array[TalentData] = []
	nodes.append_array(_nodes_of(hero_class))
	nodes.append_array(talents)
	return nodes


## Todos os nós do herói, de todas as classes (para somar pontos gastos).
func all_nodes() -> Array[TalentData]:
	var nodes: Array[TalentData] = []
	for hero_class: ClassData in classes:
		nodes.append_array(_nodes_of(hero_class))
	nodes.append_array(talents)
	return nodes


func _nodes_of(hero_class: ClassData) -> Array[TalentData]:
	if not _skill_nodes.has(hero_class.id):
		var nodes: Array[TalentData] = []
		for skill: SkillData in hero_class.skills:
			if skill.max_level() > 1:
				nodes.append(TalentData.for_skill(hero_class.id, skill))
		_skill_nodes[hero_class.id] = nodes
	var cached: Array[TalentData] = []
	cached.assign(_skill_nodes[hero_class.id])
	return cached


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
		knockback: float, hitstop: float, shake: float, heavy: bool = false) -> AttackData:
	var data := AttackData.new()
	data.id = attack_id
	data.animation = animation
	data.damage = damage
	data.windup = phases.x
	data.active = phases.y
	data.recovery = phases.z
	data.lunge_speed = lunge
	data.knockback = knockback
	data.hitstop = hitstop
	data.shake = shake
	data.heavy = heavy
	data.dodge_cancelable = not heavy
	return data
