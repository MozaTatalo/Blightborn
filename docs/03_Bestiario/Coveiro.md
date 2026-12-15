---
tags: [blightborn, bestiario]
status: em-progresso
---

# O Coveiro

Chefe da raid 1 (A Cova Grande). Cena: `src/actors/enemies/husk/gravedigger.tscn`; golpes em `src/actors/enemies/moves/gravedigger_*.tres`. Todos os números são provisórios.

## Entrada

Quando o grupo entra na Cova Grande ele está **enterrando um morto, de costas** (animação `lurk`, em laço, invulnerável). Com um herói a 280 px (`lurk_range`), olha por cima do ombro, vira o corpo, ergue a pá e a crava no chão (`entrance`, 1,9 s, ainda invulnerável); só então luta. O `spawn` dele continua sendo sair da terra (golpe Cova).

- Código: `Enemy.entrance_animation` / `entrance_time`, estado Spawn, `EnemySpriteVisual.frame_fx` (terra e tremor no quadro em que a pá crava).
- Arte: `python tools/art/import_gravedigger_entrance.py` (brutos em `tools/art/pixellab_raw/gravedigger_entrance`), depois `pack_frames.py enemies/gravedigger`. Peça de cenário `grave_fill` (o morto na terra).
- Teste: `tools/tests/gravedigger_entrance.gd`.

## Golpes

| Golpe | Arquivo | O que faz | Como escapar |
|---|---|---|---|
| Varrida | `gravedigger_sweep` (+ `_rage`, dupla) | Pá de lado, avança. | Recuar ou esquivar através. |
| Pazada | `gravedigger_slam` | Pá de cima para baixo (1,5x). Ao cravar, solta uma **onda de choque** ([[#Onda de choque]]) que corre pelo chão até ~295 px dele. Abaixo de metade da vida a onda sai para os dois lados. | Pular a onda (20 px de altura) ou esquivar através dela. |
| Enterrar | `gravedigger_toss` | À distância (150 a 360 px): joga **3 torrões** para onde olha, que caem a ~112, 208 e 304 px. | Ficar entre os pontos de queda, pular ou esquivar. |
| Enterrar a pira | `gravedigger_bury` | Só com pira na sala: apaga parte dela; os torrões também voam. | Bater nele na antecipação (60 de dano interrompe). |
| Erguer os mortos | `gravedigger_raise` (+ `_rage`) | Os mortos **começam a sair da terra junto com a conjuração**; 4 por chamado (`RoomSpawn.SUMMON_BATCH`), a sala guarda 8 covas. | Matar os lacaios; eles não contam para limpar a sala. |
| Cova | `gravedigger_burrow` | Abaixo de metade da vida: afunda, o monte corre a 380 px/s atrás do alvo e ele surge embaixo, **jogando 3 torrões para cada lado** (caem a ~90, 178 e 266 px). | Esquivar na saída; ficar entre os pontos de queda. |

## Onda de choque

`GroundWave` (`src/combat/ground_wave.gd`), ligada por `EnemyMove.wave_*`. Corre rente ao chão, acerta cada um uma vez (0,8x), morre na beira do piso, na parede ou no fim do alcance. Serve a qualquer inimigo: basta dar `wave_range` a um golpe com animação própria.

## Torrões

`DirtClod` (`src/combat/dirt_clod.gd`), ligado por `EnemyMove.clods`. Do tamanho da cabeça dele (24 px), arcos fixos (não miram), 0,5x de dano cada.

## Rede

Onda e torrões saem de números fixos do golpe, então nada novo viaja pela rede: o cliente vê a animação começar e solta os mesmos desenhos (`Enemy.echo_cast`); o dano é do servidor.

## Efeitos (PixelLab VFX, rampa `earth`)

`gd_shockwave`, `gd_clod`, `gd_clod_burst` em `assets/vfx/px`; brutos em `tools/art/pixellab_raw/gravedigger_wave`. Ver [[Padrao de Efeitos]].

## Teste

`godot --headless --fixed-fps 60 -s tools/tests/gravedigger_wave.gd` (e `gravedigger_moves.gd`).
