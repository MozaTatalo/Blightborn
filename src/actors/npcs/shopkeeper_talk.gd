class_name ShopkeeperTalk
extends RefCounted
## Falas dos lojistas do Refúgio que não são a Abigail: Tobias, o ferreiro,
## e Matias, o comerciante.
##
## Na primeira conversa de cada sessão cada um se apresenta; depois diz uma
## frase solta. As lojas deles ainda não existem: por enquanto só falam.
## Falas provisórias, para o Italo reescrever.

const FIRST := {
	&"tobias": "Tobias. Ferreiro, quando há ferro. Hoje conserto o que dá e desentorto o resto.",
	&"matias": "Matias. Vendia tecido em três cidades. Duas viraram cinza, a terceira eu não sei. Agora vendo o que sobra.",
}
const GREETINGS := {
	&"tobias": [
		"Essa lâmina está pedindo fogo. Não hoje: o carvão acabou.",
		"Todo mundo quer espada. Ninguém quer pá. Lá fora a pá trabalhou mais.",
		"Ferro velho é ferro bom. Quem o usava não vai reclamar.",
	],
	&"matias": [
		"Tudo tem preço. Até o que não presta. Principalmente o que não presta.",
		"Não pergunte de onde veio. Eu também não perguntei.",
		"A bolsa está cheia de moeda que não compra nada. Mas pesa, e o peso acalma.",
	],
}

static var _met: Dictionary[StringName, bool] = {}


static func lines(who: StringName) -> Array[Dictionary]:
	var text: String
	if _met.get(who, false):
		text = GREETINGS[who].pick_random()
	else:
		_met[who] = true
		text = FIRST[who]
	return [DialogueBox.line(who, text)]
