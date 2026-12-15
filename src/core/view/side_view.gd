class_name SideView
extends RefCounted
## Regras da visão lateral (plataforma 2D, câmera de lado).
##
## O mundo é um corte de lado: x corre ao longo do palco e y é altura (para
## cima é negativo, como em todo nó 2D). O chão do palco fica em y = 0. Os
## atores andam para os lados, pulam e caem com gravidade.
##
## Só existe um lado para olhar (esquerda ou direita): a arte é desenhada
## olhando para a direita e o jogo espelha.

## Camada de colisão das plataformas (atravessáveis por baixo).
const PLATFORM_LAYER := 32
## Camada de colisão das escadas em rampa (ver [Stairs]).
const STAIR_LAYER := 64
## Camadas de luz (light_mask / range_item_cull_mask): o cenário fica na 1 e
## os atores na 2. Luz comum pega as duas; a lanterna do herói pega o
## cenário e os heróis (camada 4), não os bichos nem os NPCs.
const LIGHT_SCENERY := 1
const LIGHT_ACTORS := 2
const LIGHT_HEROES := 4
const LIGHT_ALL := 3
const LIGHT_LANTERN := 5
## Altura do corpo (relativa aos pés) onde ficam as áreas de golpe.
const CHEST := Vector2(0.0, -26.0)


## Lado para onde uma direção aponta: (1, 0) ou (-1, 0). Direção sem
## componente horizontal mantém [param current].
static func side_of(screen_dir: Vector2, current: Vector2) -> Vector2:
	if absf(screen_dir.x) < 0.05:
		return current
	return Vector2(signf(screen_dir.x), 0.0)


## Velocidade horizontal para andar no sentido de [param screen_dir] a
## [param speed]. Só o x da direção conta (o direcional analógico dosa).
static func run_speed(screen_dir: Vector2, speed: float) -> float:
	return clampf(screen_dir.x * 1.5, -1.0, 1.0) * speed
