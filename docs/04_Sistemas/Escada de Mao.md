---
tags: [blightborn, sistemas, movimento, mapa]
status: em-progresso
---

# Escada de Mão

Liga dois andares de uma sala, à moda do Blasphemous. Faz par com os bandos por andar: ver [[Mapa Metroidvania]].

## Como se usa

| Onde o herói está | Tecla | O que acontece |
|---|---|---|
| No pé ou no meio da escada (até no ar) | segurar **cima** | agarra e sobe |
| De pé no topo | segurar **baixo** | agarra e desce |
| Pendurado | **cima** / **baixo** | sobe / desce (96 px/s) |
| Pendurado | **pulo** | solta num pulo curto para o lado apertado |
| Pendurado | **baixo + pulo** | só larga |

- Pendurado não se bate, não se esquiva e não se usa habilidade.
- Levar um golpe derruba da escada.
- Inimigo não usa escada: cada andar continua sendo do bando que mora nele.
- Depois de soltar, a escada só pode ser agarrada de novo passados 0,22 s (não gruda sem querer).

## Para montar sala

- `RoomLayout.add_ladder(x, base, topo)`: o topo tem de dar num andaime (`add_platform`), nunca numa laje maciça.
- Um andar fica **138 px** (três degraus) acima do piso em que se apoia: os postes do andaime alcançam e nada fica flutuando. Andaime sobre andaime também ganha postes.
- A escada é o caminho rápido; sempre que der, deixar também um caminho por pulos de um degrau (46 px).

## Onde está

- `src/world/ladders/ladder.gd` (a escada; peça do PixelLab em `assets/stage/ladder.png`, original em p16_ladder)
- `src/actors/heroes/states/climb_state.gd` e `HeroState.try_climb()`
- Animações `climb` e `climb_idle` do Aurélio (PixelLab; `tools/art/import_climb.py` tira a escada que o modelo desenha junto)
- Teste: `BLIGHTBORN_CALM=1 godot --headless -s tools/tests/ladder_climb.gd`

## Números (provisórios)

| Parâmetro | Valor |
|---|---|
| `Hero.climb_speed` | 96 px/s |
| `Hero.ladder_jump` | 0,8 do pulo normal |
| `Hero.ladder_regrab` | 0,22 s |
| `Ladder.REACH` | 13 px para cada lado |
