class_name EmoteData
extends RefCounted
## Um gesto do herói (teclas 1 a 5): não luta, não move, só dá vida a ele.
##
## O gesto tem uma entrada (toca uma vez) e, se quiser, uma pose que fica em
## laço até o jogador se mexer. Sem laço, o herói volta à guarda quando a
## entrada acaba. Os gestos de cada herói ficam na ficha ([member HeroData.emotes]),
## na ordem das teclas; casa vazia ([code]null[/code]) = tecla sem gesto.

var id: StringName
## Nome para telas (controles, futuras dicas).
var label: String
## Animação tocada uma vez ao começar (vazio = vai direto para o laço).
var intro: StringName
## Segundos que a entrada dura. A lógica conta por aqui, não pela folha de
## sprites: o servidor e os outros jogadores precisam chegar ao mesmo passo.
var intro_time: float = 0.0
## Animação que fica em laço depois da entrada (vazio = o gesto acaba sozinho).
var loop: StringName


static func make(emote_id: StringName, emote_label: String, intro_animation: StringName,
		seconds: float, loop_animation: StringName = &"") -> EmoteData:
	var emote := EmoteData.new()
	emote.id = emote_id
	emote.label = emote_label
	emote.intro = intro_animation
	emote.intro_time = seconds
	emote.loop = loop_animation
	return emote


## O gesto fica até o jogador se mexer?
func holds() -> bool:
	return loop != &""
