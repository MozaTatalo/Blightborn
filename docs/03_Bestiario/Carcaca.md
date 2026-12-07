---
tags: [blightborn, bestiario]
status: rascunho
---

# Carcaça

## Resumo
O que sobra de quem a praga levou e não deixou deitar. Lenta, curvada, de olhos acesos. Sozinha é um aviso; em grupo, um cerco.

## Comportamento
- Ergue-se do chão e persegue. Três golpes: garra de perto, bote a meia distância e cuspe ácido de longe (ver [[IA de Inimigos]]).
- Avisa antes de bater: recua, rosna e brilha de leve (vermelho para o corpo, verde para o cuspe).
- Desce de degrau e de andaime atrás de quem persegue.
- Em grupo, até duas atacam por vez; as outras cercam.
- Depois de começar o golpe, só um golpe pesado a interrompe.
- Golpe que derruba (↑ + Z, ↓ + Z, fim de habilidade) joga ela no chão: fica caída 0,7 s e leva 0,5 s para levantar, apanhando o tempo todo.

## Números iniciais
| Vida | Dano | Velocidade | Aviso | Recuperação |
|---|---|---|---|---|
| 34 | 12 | 46 px/s | 0,55 s | 0,75 s |

## Notas
Sprites feitos no PixelLab no estilo do Aurélio (64 px, de perfil, o jogo espelha; ver [[Import de Sprites]]): cadáver seco e curvado, caveira de olhos acesos, corcunda de tumores roxos com espinhos de osso, braço direito inchado pela praga com garras, mortalha cinza em tiras. Quadros em `art_src/enemies/husk` (idle, chase, windup, strike, recover, stagger, dead, spawn, jump, fall, knockdown_air, knockdown, getup). Lore e variantes a definir. Regras de IA em [[IA de Inimigos]].

## Relacionados
- [[Bestiario - Indice]]
