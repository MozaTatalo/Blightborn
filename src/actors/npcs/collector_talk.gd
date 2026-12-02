class_name CollectorTalk
extends RefCounted
## Falas da Coletora quando o herói a procura no Refúgio.
##
## Na primeira conversa de cada sessão ela se apresenta e o herói responde;
## depois é só uma frase antes da troca.

const FIRST := "Cinzas. É só o que ainda vale alguma coisa. Traga as dos seus mortos e eu lhe dou o que os meus deixaram."
const GREETINGS: Array[String] = [
	"Voltou inteiro. Que desperdício de sorte. Mostre o que trouxe.",
	"O corvo disse que você ainda respirava. Ele quase nunca erra.",
	"Não pergunte de quem era. Pergunte se ainda serve.",
	"Cada ida à Brecha custa mais caro. Eu só cobro a parte que cabe em moeda.",
]
const REPLIES := {
	&"wanderer": "Enterrei gente demais para pechinchar com os restos deles. Diga o preço.",
	&"penitent": "Tudo o que eu carrego já é dívida. Uma a mais não muda a conta.",
}

static var _met: bool = false


static func lines(hero_id: StringName) -> Array[Dictionary]:
	if _met:
		return [DialogueBox.line(&"collector", GREETINGS.pick_random())]
	_met = true
	var result: Array[Dictionary] = [DialogueBox.line(&"collector", FIRST)]
	if REPLIES.has(hero_id):
		result.append(DialogueBox.line(hero_id, REPLIES[hero_id]))
	return result
