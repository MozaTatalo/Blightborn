class_name MapLayouts
extends RefCounted
## Registro dos mapas do jogo: nome -> layout pronto.
## Mapa novo = script em [code]layouts/[/code] + uma linha aqui.


static func build(layout_id: StringName, layout_seed: int) -> MapLayout:
	match layout_id:
		&"refuge":
			return RefugeLayout.build(layout_seed)
		&"training_yard":
			return TrainingYard.build(layout_seed)
		&"ruined_courtyard":
			return RuinedCourtyard.build(layout_seed)
	push_error("MapLayouts: mapa desconhecido '%s'" % layout_id)
	return RuinedCourtyard.build(layout_seed)
