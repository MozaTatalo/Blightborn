---
tags: [blightborn, sistema, ia, combate]
status: em-progresso
---

# IA de Inimigos

## Objetivo
Inimigos que ameaçam de verdade, mas são **justos de ler**. O jogador morre por erro próprio, nunca por golpe invisível (ver [[Pilares de Design]] e [[Game Feel e Impacto]]).

## Regras
Todo inimigo usa a mesma [[Maquina de Estados do Heroi|máquina de estados genérica]], com estes estados:

| Estado | O que faz | Sai para |
|---|---|---|
| Spawn | Ergue-se do chão (0,8 s), invulnerável e inofensivo | Chase |
| Idle | Sem herói vivo, fica parado | Chase |
| Chase | Persegue pelo chão até ficar ao lado do herói; pula ou desce de andaime atrás dele; afasta-se dos outros para não empilhar | Attack, Idle |
| Attack | Antecipação (0,55 s) → golpe com investida (0,12 s) → recuperação (0,75 s) | Chase |
| Stagger | Interrompido e empurrado (0,3 s) | Chase |
| Dead | Arremessado, tomba, mancha o chão e some | — |

- **Aviso**: na antecipação o corpo recua e avermelha, rosna, e uma marca vermelha cresce no chão onde o golpe vai cair.
- **Mira trava** 0,2 s antes do golpe: esquivar para o lado no fim do aviso funciona.
- **Fila de ataque**: no máximo 2 atacam ao mesmo tempo; os outros recuam um pouco e esperam a vez.
- **Postura**: durante o próprio ataque só golpe pesado interrompe.

## Ondas (arena de teste)
`WaveDirector`: onda 1 com 2 inimigos, +1 por onda (máx. 12), um surge a cada 0,5 s longe do herói. Limpar a onda cura 10 de vida e dá 4 s de descanso. A cada 3 ondas os inimigos ganham +25% de vida.

## Parâmetros ajustáveis
Todos exportados em `Enemy` (`src/actors/enemies/enemy.gd`) e `WaveDirector` (`src/world/waves/wave_director.gd`).

## Notas técnicas
- Estados em `src/actors/enemies/states/`. Novos tipos de inimigo: nova cena com outros números ou estados.
- Primeiro inimigo: [[Carcaca]] (`src/actors/enemies/husk/husk.tscn`).

## Questões em aberto
- Inimigo à distância e inimigo de elite com padrões de 2 golpes.
- Reação a barulho/luz em vez de sempre saber onde o herói está.

## Relacionados
- [[Sistemas - Indice]]
- [[Bestiario - Indice]]
