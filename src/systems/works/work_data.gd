class_name WorkData
extends RefCounted
## Uma obra da região: o que é, quanto custa erguer e o que ela dá a todos
## enquanto está de pé. Sem lógica: só dados.

var id: StringName
var title: String
## O que ela faz enquanto ativa, em uma linha.
var effect: String
## Cinzas que a região inteira precisa juntar para erguê-la (meta fixa).
var goal: int


static func make(work_id: StringName, work_title: String, work_effect: String, work_goal: int) -> WorkData:
	var work := WorkData.new()
	work.id = work_id
	work.title = work_title
	work.effect = work_effect
	work.goal = work_goal
	return work
