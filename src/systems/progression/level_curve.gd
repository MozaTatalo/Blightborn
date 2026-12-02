class_name LevelCurve
extends RefCounted
## A conta de nível do herói: quanto XP cada nível pede e quantos pontos de
## árvore ele rende. Sem estado: quem guarda o progresso é o [code]HeroProgress[/code].
## Desenho em docs/04_Sistemas/Niveis e Arvore de Habilidades.md.

const MAX_LEVEL := 80
## Pontos de árvore ganhos a cada nível.
const POINTS_PER_LEVEL := 1

# XP para sair do nível N: BASE + LINEAR·(N−1) + CURVE·(N−1)².
const BASE := 50
const LINEAR := 20
const CURVE := 2


## XP para sair de [param level] e chegar ao seguinte (0 no nível máximo).
static func xp_to_next(level: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	var step := maxi(level, 1) - 1
	return BASE + LINEAR * step + CURVE * step * step


## Pontos de árvore que um herói de [param level] já ganhou ao todo.
static func points_at(level: int) -> int:
	return (clampi(level, 1, MAX_LEVEL) - 1) * POINTS_PER_LEVEL
