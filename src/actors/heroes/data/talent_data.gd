class_name TalentData
extends RefCounted
## Um nó da árvore de um herói. Sem lógica: só dados.
##
## Cada grau pede um nível mínimo do herói, custa pontos de árvore (ganhos
## por nível) e é pago em cinzas. O efeito é uma soma em [HeroStats]: cada grau soma
## [member amount] na chave [member stat]. Nó de habilidade ([member skill])
## não soma nada: cada grau é um nível a mais da habilidade.
## Desenho em docs/04_Sistemas/Niveis e Arvore de Habilidades.md.

## Abas da tela de evolução (ver [TreeMenu]): cada nó mora em uma.
const TAB_SKILLS := &"skills"
const TAB_COMBOS := &"combos"
const TAB_ATTRIBUTES := &"attributes"
## A aba Atributos saiu da tela (Italo, 2026-12-08): a árvore só destrava.
const TABS: Array[StringName] = [TAB_SKILLS, TAB_COMBOS]
const TAB_TITLES: Dictionary[StringName, String] = {
	TAB_SKILLS: "Habilidades", TAB_COMBOS: "Golpes", TAB_ATTRIBUTES: "Atributos",
}

## Ramo onde ficam os nós das habilidades da classe.
const SKILL_BRANCH := "Habilidades"
## Nível mínimo do herói para cada grau, por degrau da habilidade (I a IV).
const SKILL_LEVELS: Array[Array] = [[5, 30], [10, 40], [15, 50], [20, 60]]
## Pontos de cada grau, por degrau da habilidade.
const SKILL_COSTS: Array[Array] = [[1, 2], [1, 2], [2, 3], [2, 3]]

## Cinzas de um grau: (ASH_BASE + nível mínimo) × pontos do grau.
const ASH_BASE := 8

var id: StringName
var title: String
## Texto para o jogador; "%s" vira o valor por grau.
var description: String
## Aba da tela onde o nó aparece ([constant TABS]).
var tab: StringName = TAB_SKILLS
## Ramo da árvore (uma coluna dentro da aba).
var branch: String
## Golpe que o nó desbloqueia ([constant ClassData.SIDE], UP, DOWN ou
## DOWN_AIR), só para a faixa do combo na aba Golpes; vazio nos outros nós.
## Destrave de um grau só (Italo, 2026-12-07: golpe não ganha grau).
var directional: StringName = &""
## Chave de [HeroStats] que o nó altera.
var stat: StringName
## Quanto soma por grau.
var amount: float
## Pontos de cada grau (o tamanho define quantos graus o nó tem).
var costs: Array[int] = []
## Nível mínimo do herói para cada grau.
var levels: Array[int] = []
## Nó que precisa ter ao menos 1 grau antes deste (vazio = nenhum).
var requires: StringName = &""
## Habilidade que este nó evolui (só nos nós do ramo Habilidades).
var skill: SkillData


## Nó de passiva: [param ranks] graus iguais, a partir do nível [param level].
static func make(talent_id: StringName, talent_branch: String, talent_title: String, talent_description: String,
		talent_stat: StringName, talent_amount: float, ranks: int, level: int,
		talent_requires: StringName = &"", cost: int = 1) -> TalentData:
	var talent := TalentData.new()
	talent.id = talent_id
	talent.branch = talent_branch
	talent.title = talent_title
	talent.description = talent_description
	talent.stat = talent_stat
	talent.amount = talent_amount
	talent.requires = talent_requires
	for rank: int in ranks:
		talent.costs.append(cost)
		talent.levels.append(level)
	return talent


## Nó cujos graus pedem níveis diferentes: [param rank_levels] tem o nível
## mínimo de cada grau, [param rank_costs] os pontos (um valor só = todos iguais).
static func stepped(talent_id: StringName, talent_tab: StringName, talent_branch: String, talent_title: String,
		talent_description: String, talent_stat: StringName, talent_amount: float, rank_levels: Array[int],
		rank_costs: Array[int] = [1], talent_requires: StringName = &"") -> TalentData:
	var talent := make(talent_id, talent_branch, talent_title, talent_description, talent_stat, talent_amount, 0, 0, talent_requires)
	talent.tab = talent_tab
	for rank: int in rank_levels.size():
		talent.levels.append(rank_levels[rank])
		talent.costs.append(rank_costs[mini(rank, rank_costs.size() - 1)])
	return talent


## Marca o nó como o destrave do golpe [param key] (encadeia com [method make]).
func unlocks(key: StringName) -> TalentData:
	directional = key
	return self


## Põe o nó na aba [param talent_tab] (encadeia com [method make]).
func on_tab(talent_tab: StringName) -> TalentData:
	tab = talent_tab
	return self


## Nó que evolui a habilidade [param for_skill_data] da classe [param class_id]:
## um grau por nível além do primeiro.
static func for_skill(class_id: StringName, for_skill_data: SkillData) -> TalentData:
	var talent := TalentData.new()
	talent.id = skill_node_id(class_id, for_skill_data.id)
	talent.branch = SKILL_BRANCH
	talent.title = "%s · %s" % [for_skill_data.tier_name(), for_skill_data.title]
	talent.skill = for_skill_data
	var tier := clampi(for_skill_data.tier, 1, SKILL_LEVELS.size()) - 1
	for rank: int in for_skill_data.max_level() - 1:
		var slot := mini(rank, SKILL_LEVELS[tier].size() - 1)
		talent.costs.append(int(SKILL_COSTS[tier][slot]))
		talent.levels.append(int(SKILL_LEVELS[tier][slot]))
	return talent


static func skill_node_id(class_id: StringName, skill_id: StringName) -> StringName:
	return StringName("skill/%s/%s" % [class_id, skill_id])


func max_rank() -> int:
	return costs.size()


## Pontos para o grau seguinte a [param rank]; -1 se já está completo.
func cost_after(rank: int) -> int:
	return costs[rank] if rank < max_rank() else -1


## Cinzas para o grau seguinte a [param rank]; -1 se já está completo.
func ash_cost_after(rank: int) -> int:
	return (ASH_BASE + levels[rank]) * costs[rank] if rank < max_rank() else -1


## Nível do herói para o grau seguinte a [param rank]; 0 se já está completo.
func level_after(rank: int) -> int:
	return levels[rank] if rank < max_rank() else 0


## O que o jogador lê sobre o nó quando tem [param rank] graus.
func text(rank: int) -> String:
	if skill != null:
		# Mostra o que o próximo nível da habilidade faz.
		return skill.at_level(mini(rank + 2, skill.max_level())).description
	return description % amount_text() if description.contains("%s") else description


## Quanto o nó já soma com [param rank] graus, como o jogador lê ("+30",
## "+12%"); vazio se não é um nó de soma ou não tem grau.
func total_text(rank: int) -> String:
	if rank <= 0 or skill != null or directional != &"" or not description.contains("%s"):
		return ""
	var total := amount * rank
	var sign := "-" if description.begins_with("-") else "+"
	if description.contains("%%"):
		return "%s%d%%" % [sign, roundi(total * 100.0)]
	if is_equal_approx(total, roundf(total)):
		return "%s%d" % [sign, roundi(total)]
	return sign + ("%.1f" % total).replace(".", ",")


## Valor por grau como o jogador lê (frações viram porcentagem).
func amount_text() -> String:
	if description.contains("%%"):
		return str(roundi(amount * 100.0))
	if is_equal_approx(amount, roundf(amount)):
		return str(roundi(amount))
	return ("%.2f" % amount).replace(".", ",")
