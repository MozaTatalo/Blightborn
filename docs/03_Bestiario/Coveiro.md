---
tags: [blightborn, bestiario]
status: em-progresso
---

# O Coveiro

Chefe da raid 1 (A Cova Grande). Cena: `src/actors/enemies/husk/gravedigger.tscn`; golpes em `src/actors/enemies/moves/gravedigger_*.tres`. Todos os números são provisórios.

## Entrada

Quando o grupo entra na Cova Grande ele não está à vista: espera atrás da torre do fundo, 250 px além do lugar dele (`entrance_from`, animação `lurk`, sem desenho, invulnerável). Com um herói a 300 px do lugar dele (`lurk_range`), **vem a pé com a pá no ombro e uma Carcaça erguida pelo pescoço** (`drag`, 78 px/s). Chegando, leva a Carcaça atrás da cabeça e a **arremessa** (`entrance`, 1,7 s; ela sai da mão a 47%, `entrance_throw`), depois desce a pá para as duas mãos. Só então ele luta. O `spawn` dele continua sendo sair da terra (golpe Cova).

### Carcaça arremessada

É uma Carcaça de verdade (`RoomSpawn.thrown`, fora da conta do Erguer os mortos). No arremesso o chefe avisa a sala (`special_cast` com `thrown_body`, `Enemy.cast_point` = a mão dele); o servidor a põe ali já voando (`Enemy.thrown_in` / `thrown_by`): ela pula o nascer, voa e cai com as animações de tombo, fica no chão, levanta e ataca. Em voo leva o `ThrownBody` (`src/combat/thrown_body.gd`): derruba quem pegar (0,8x o dano do chefe) e fica intocável até meio segundo depois de cair. Cai a uns 285 px dele. Nada novo viaja pela rede: no cliente ela é um boneco como outro.

- Código: `Enemy.entrance_animation` / `entrance_time` / `entrance_from` / `entrance_speed` / `entrance_throw`, estado Spawn (fases espera, chegada, entrada, arremessado).
- Arte: `python tools/art/import_gravedigger_entrance.py` (brutos em `tools/art/pixellab_raw/gravedigger_entrance`), depois `pack_frames.py enemies/gravedigger`. A Carcaça na mão dele é desenhada pelo PixelLab a partir de uma colagem com a Carcaça do jogo; no quadro em que ela se solta é apagada do desenho. Peça de cenário `grave_fill` (o morto na terra).
- Testes: `tools/tests/gravedigger_entrance.gd` (chegada, arremesso, pancada, levantar), `gravedigger_thrown_rise.gd` (o mesmo na sala do servidor) e `gravedigger_exhume.gd` (o golpe Desenterrar e a interrupção).

## Golpes

| Golpe | Arquivo | O que faz | Como escapar |
|---|---|---|---|
| Varrida | `gravedigger_sweep` (+ `_rage`, dupla) | Pá de lado, avança. | Recuar ou esquivar através. |
| Pazada | `gravedigger_slam` | Pá de cima para baixo (1,5x). Ao cravar, solta uma **onda de choque** ([[#Onda de choque]]) que corre pelo chão até ~295 px dele. Abaixo de metade da vida a onda sai para os dois lados. | Pular a onda (20 px de altura) ou esquivar através dela. |
| Enterrar | `gravedigger_toss` | À distância (150 a 360 px): joga **3 torrões** para onde olha, que caem a ~112, 208 e 304 px. | Ficar entre os pontos de queda, pular ou esquivar. |
| Enterrar a pira | `gravedigger_bury` | Só com pira na sala: apaga parte dela; os torrões também voam. | Bater nele na antecipação (60 de dano interrompe). |
| Desenterrar | `gravedigger_exhume` | Só abaixo de metade da vida, de 130 a 420 px: põe a pá no ombro, **enfia a mão na terra e arranca uma Carcaça** (2,4 s de aviso), leva atrás da cabeça e a arremessa ([[#Carcaça arremessada]]). Gasta o morto do arremesso ou, com ele de pé, um dos guardados nas covas. | Bater nele no puxão (60 de dano interrompe); pular ou esquivar a Carcaça, que cai a uns 285 px. |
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
