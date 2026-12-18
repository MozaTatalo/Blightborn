class_name TrainingYard
extends RefCounted
## Layout "Pátio de Treino": um canto murado do Refúgio onde se bate num
## boneco de palha sem pagar por isso.
##
## Chão liso, sem plataformas nem inimigos. Pontos nomeados:
## [code]&"exit"[/code] (a volta para o Refúgio), [code]&"board"[/code]
## (onde se troca o nível das habilidades), [code]&"dummy"[/code] (o boneco
## de palha) e [code]&"sparring"[/code] (a Carcaça de treino, que não morre e
## reage aos golpes: sobe, voa, quica; ver docs/04_Sistemas/Combate Aereo.md).

const LENGTH := 704.0
const SCATTER: Array[StringName] = [&"pebbles_11", &"pebbles_12", &"weeds_0", &"weeds_1", &"planks"]


static func build(layout_seed: int) -> MapLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = layout_seed
	var layout := MapLayout.new()
	layout.length = LENGTH
	layout.floor = &"earth"
	layout.hero_start = 250.0
	for column: int in layout.block_columns():
		layout.add_wall(column, &"wall_full" if rng.randf() < 0.7 else &"wall_high", rng.randi_range(0, 2))
	# A saída, à esquerda, e o canto onde se anota o treino.
	layout.add_prop(&"brazier", 36)
	layout.add_marker(&"exit", 70)
	layout.add_prop(&"crate", 150)
	layout.add_prop(&"candles", 176)
	layout.add_marker(&"board", 164)
	# A Carcaça de treino fica no meio, com espaço dos dois lados para voar
	# e parede nas pontas para quicar; o boneco de palha fica no fundo.
	layout.add_marker(&"sparring", 380)
	layout.add_marker(&"dummy", 610)
	layout.add_prop(&"brazier", 545)
	layout.add_prop(&"stake_skull", 672)
	for i: int in 16:
		layout.add_decal(SCATTER[rng.randi_range(0, SCATTER.size() - 1)], rng.randf_range(12.0, LENGTH - 12.0), rng.randf() < 0.5)
	return layout
