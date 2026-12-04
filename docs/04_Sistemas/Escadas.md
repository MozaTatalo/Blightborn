---
tags: [blightborn, sistemas]
status: em-progresso
---

# Escadas

## Objetivo
Escada lateral em **rampa**: o herói sobe e desce andando na diagonal, sem pular. É uma peça do jogo (`Stairs`, `src/world/stairs/stairs.gd`), não do Refúgio: serve em qualquer mapa. Pedido do Italo em 2026-12-03 ("escada meio rampa, que você sobe em diagonal").

## Regras
- **Andou para o pé, sobe.** Sem apertar nada, a escada é chão.
- **Segurar "baixo" = preferir o caminho de baixo.** Passa-se pelo pé sem subir.
- **Escada coberta** (o topo fica debaixo de um alçapão): por cima do alçapão anda-se normalmente; segurando "baixo" perto do topo, desce-se por ele.
- Quem já está na escada continua nela, com ou sem "baixo".
- "Baixo" + pulo atravessa a escada, como atravessa um andaime.
- Por baixo da rampa passa-se livremente (colisão de mão única).

## Parâmetros ajustáveis
| Onde | Valor | O que é |
|---|---|---|
| `MapLayout.STAIR_RUN` | 1,5 | px andados para cada px subido (cerca de 34 graus) |
| `Stairs.TOP_ZONE` | 44 px | trecho do alçapão, a partir do topo, que vale para descer |
| `Hero.floor_snap_length` | 8 px | cola o herói na rampa ao descer |
| `MapLayout.SLAB` | 24 px | espessura da laje do chão sobre um porão |

## Notas técnicas
- A rampa é uma caixa girada, de mão única, na camada `SideView.STAIR_LAYER` (64). O herói tem a camada na máscara; `Hero.steer_stairs()` liga e desliga a cada passo, só a partir da entrada e do estado (por isso o servidor e a correção da rede chegam ao mesmo lugar). `on_stair` entra no momento salvo do herói.
- Num mapa de palco: `layout.add_stairs(pé_x, altura_do_pé, altura_do_topo, lado, coberta)`; devolve o x do topo. O `ArenaMap` cria o nó. Em outro tipo de mapa: `Stairs.build(pé, topo, coberta)` e `add_child`.
- **Nenhum mapa usa escada hoje (2026-12-04):** o Italo achou que o andaime com escada não combinou com o Refúgio e pediu para tirar. A peça `Stairs`, `MapLayout.add_stairs` e o `Hero.steer_stairs` continuam no jogo para outros mapas. O teste `tools/tests/stairs.gd` andava pelo Refúgio e saiu junto; ao voltar a usar escada num mapa, refazer o teste nele.

## Questões em aberto
- Inimigos ainda não têm a camada das escadas na máscara nem sabem procurá-las.
- As salas do mundo ([[Mundo e Salas]]) ainda não usam escadas: `RoomLayout` precisa de um `add_stairs` próprio.
- Escada de pedra (hoje só há o desenho de madeira).

## Relacionados
[[Lobby e Fluxo de Jogo]] · [[Visao Lateral]] · [[Mapa e Cenario]]
