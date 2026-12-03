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

- **Aviso**: na antecipação o corpo recua, rosna e brilha de leve em vermelho. Sem marca no chão (Italo, 2026-12-03).
- **Mira trava** 0,2 s antes do golpe: esquivar para o lado no fim do aviso funciona.
- **Fila de ataque**: no máximo 2 atacam ao mesmo tempo; os outros recuam um pouco e esperam a vez.
- **Postura**: durante o próprio ataque só golpe pesado interrompe.

## Ondas (arena de teste)
`WaveDirector`: onda 1 com 2 inimigos, +1 por onda (máx. 12), um surge a cada 0,5 s longe do herói. Limpar a onda cura 10 de vida e dá 4 s de descanso. A cada 3 ondas os inimigos ganham +25% de vida.

## Nas salas do mundo
Nas salas de [[Mundo e Salas]] o inimigo não sabe sempre onde o herói está:
- **Ronda** (`enemy_roam_state.gd`, no lugar do Idle): anda devagar em volta de onde mora, para, vira; não cai de beirada.
- **Bote** (pedido do Italo, 2026-12-03): o inimigo não espera ficar colado. Arma o golpe a `attack_range` do alvo (Carcaça 60 px, Colosso 90, Mãe 105) e, na fase ativa, avança a `attack_lunge` por `attack_active` (Carcaça 300 px/s por 0,16 s = 48 px), somando o alcance da garra. Recuar durante o aviso ou esquivar através dele escapa. Valores provisórios.
- **Percepção** (`aggro_range`, `aggro_height`): só persegue quem entra no alcance. Com `aggro_range` = 0 (arena) vale o comportamento antigo.
- **Desistência** (`leash_factor`): larga quem se afasta e volta para casa.
- **Degrau:** esbarrou numa parede baixa durante a perseguição, pula.
- **Chefe** (`unflinching`): golpe leve machuca mas nunca interrompe; só golpe pesado quebra.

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
