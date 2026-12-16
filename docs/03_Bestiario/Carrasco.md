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
| Sentença | `executioner_sentence` | Aponta e julga (1,4 s): **solta os condenados que ainda pendem das forcas** ([[#Condenados]]). Só sai com alguém na corda. | Matar os condenados na corda antes; ou 50 de dano nele na antecipação interrompe. |

### A corda do laço

Na animação ele arremessa a forca; da mão em diante a corda é do jogo (`LassoRope`, `src/combat/lasso_rope.gd`): uma linha esticada da mão até quem foi pego, com a laçada apertada em volta, que encurta conforme o herói é arrastado. Se erra, a ponta voa até o fim do alcance; depois de soltar, cai frouxa aos pés dele. Só desenho, nasce com a animação `spit_mid`, nada viaja pela rede. O arrasto é o estado Hurt do herói com `speed` e `stop_x` (não freia até chegar).

## Condenados

Quatro Carcaças pendem das forcas do Cadafalso desde o começo (`RoomLayout.add_hanged`: forca sem gaiola `gibbet_bare` + `RoomSpawn.hanged`). Penduradas (`Enemy.hanged`, estado Spawn fase HANG, animação `hang`) apanham sem reagir: **matar uma na corda é cortar a corda antes**, ela não volta. A Sentença chama `Enemy.cut_down` nas que sobraram: despencam, levantam e atacam. Sem ninguém pendurado (`spare_dead` 0) o chefe não escolhe mais a Sentença. Penduradas não contam como lacaios para a cabeça dele. A corda é `HangRope` (`src/combat/hang_rope.gd`), só desenho; depois fica o toco no braço da forca.

- Arte: `python tools/art/make_hanged.py` (forca sem gaiola; a Carcaça pendurada, pose própria do PixelLab de corpo mole com o laço no pescoço, balançando; e a mesma Carcaça pendendo do teto na Sala das Cordas, peça `hanged_man`).
- Testes: `tools/tests/executioner_sentence.gd` (sala do servidor) e `hanged_shots.gd` (capturas).

## Cabeça

`src/actors/enemies/brain/executioner_temper.tres` ([[Coveiro]] usa a mesma base): dá nota aos golpes que cabem (não repete, varia, longe prefere o laço), respira 0,6 s depois de 2 ou 3 golpes (0,3 s abaixo de metade da vida), só chama a Sentença sem condenados de pé, com eles vivos fica a 200 px e laça para puxar o herói para o meio do bando, e responde com o laço a quem se cura de longe.

## Arte e testes

- `python tools/art/import_executioner.py` (apoia as duas botas na linha do chão, `plant_feet`: o PixelLab desenha a de trás mais alta; brutos em `tools/art/pixellab_raw/executioner`; `reap` = ceifada, `lasso2` = laço), depois `pack_frames.py enemies/executioner`.
- `tools/tests/executioner_moves.gd` (golpes e o arrasto) e `tools/tests/boss_mind.gd -- --boss=executioner` (decisão).

## Falta

Fase 2 (enforcar um jogador), efeitos e falas. Sons ficam para depois.
