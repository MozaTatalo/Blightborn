class_name TalentData
extends RefCounted
## Um talento da árvore de um herói. Sem lógica: só dados.
##
## O efeito é uma soma em [HeroStats]: cada nível comprado soma
## [member amount] na chave [member stat].

var id: StringName
var title: String
## Texto para o jogador; "%s" vira o valor por nível.
var description: String
## Ramo da árvore (só para agrupar na tela).
var branch: String
## Chave de [HeroStats] que o talento altera.
var stat: StringName
## Quanto soma por nível.
var amount: float
## Preço em cinzas de cada nível (o tamanho define o nível máximo).
var costs: Array[int] = []
## Talento que precisa ter ao menos 1 nível antes deste (vazio = nenhum).
var requires: StringName = &""


static func make(talent_id: StringName, talent_branch: String, talent_title: String, talent_description: String,
		talent_stat: StringName, talent_amount: float, talent_costs: Array[int], talent_requires: StringName = &"") -> TalentData:
	var talent := TalentData.new()
	talent.id = talent_id
	talent.branch = talent_branch
	talent.title = talent_title
	talent.description = talent_description
	talent.stat = talent_stat
	talent.amount = talent_amount
	talent.costs = talent_costs
	talent.requires = talent_requires
	return talent


func max_rank() -> int:
	return costs.size()
