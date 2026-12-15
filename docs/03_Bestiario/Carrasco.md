---
tags: [blightborn, bestiario]
status: em-progresso
---

# O Carrasco

Chefe da raid 2 (Torre do Carrasco, sala O Cadafalso). Cena: `src/actors/enemies/husk/executioner.tscn`; golpes em `src/actors/enemies/moves/executioner_*.tres`. Magro e comprido, capuz, a forca no próprio pescoço, machado nas duas mãos. Todos os números são provisórios. Não larga equipamento (os drops das raids ainda serão definidos).

## Entrada

Espera pendurado pela própria forca (`lurk`). Com um herói a 300 px corta a corda com o machado, cai e se levanta (`spawn`).

## Golpes

| Golpe | Arquivo | O que faz | Como escapar |
|---|---|---|---|
| Ceifada | `executioner_spin` (+ `_rage`, dupla abaixo de metade da vida) | Leva o machado para trás, baixo, e **varre o chão** avançando. A área é rente ao chão (42 px de altura). | Pular por cima ou esquivar através. |
| Machadada | `executioner_cleave` | Machado de cima para baixo (1,7x), lento. | Sair da frente; a recuperação é longa. |
| Laço | `executioner_lasso` | De 130 a 300 px: tira a forca do pescoço, gira e arremessa. Quem ela pega é **arrastado até a frente dele** (58 px, ao alcance do machado). | Pular, esquivar ou ficar colado nele. |
| Sentença | `executioner_sentence` | Aponta e julga: levanta os 4 condenados da sala. | Bater nele na antecipação. |

### A corda do laço

Na animação ele arremessa a forca; da mão em diante a corda é do jogo (`LassoRope`, `src/combat/lasso_rope.gd`): uma linha esticada da mão até quem foi pego, com a laçada apertada em volta, que encurta conforme o herói é arrastado. Se erra, a ponta voa até o fim do alcance; depois de soltar, cai frouxa aos pés dele. Só desenho, nasce com a animação `spit_mid`, nada viaja pela rede. O arrasto é o estado Hurt do herói com `speed` e `stop_x` (não freia até chegar).

## Cabeça

`src/actors/enemies/brain/executioner_temper.tres` ([[Coveiro]] usa a mesma base): dá nota aos golpes que cabem (não repete, varia, longe prefere o laço), respira 1,1 s depois de 2 ou 3 golpes (0,6 s abaixo de metade da vida), só chama a Sentença sem condenados de pé, com eles vivos fica a 200 px e laça para puxar o herói para o meio do bando, e responde com o laço a quem se cura de longe.

## Arte e testes

- `python tools/art/import_executioner.py` (brutos em `tools/art/pixellab_raw/executioner`; `reap` = ceifada, `lasso2` = laço), depois `pack_frames.py enemies/executioner`.
- `tools/tests/executioner_moves.gd` (golpes e o arrasto) e `tools/tests/boss_mind.gd -- --boss=executioner` (decisão).

## Falta

Sentença de verdade (cortar a corda dos condenados), fase 2 (enforcar um jogador), efeitos e falas. Sons ficam para depois.
