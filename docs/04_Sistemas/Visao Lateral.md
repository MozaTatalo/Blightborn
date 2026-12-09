---
tags: [blightborn, sistema]
status: em-progresso
---

# Visão Lateral (plataforma 2D)

## Objetivo
Em 2026-12-01 o Italo trocou a câmera isométrica por **visão lateral com pulo e gravidade**, no estilo Mario/Terraria. O motivo foi a arte: personagens de perfil são muito mais fáceis de fazer bem (os sprites definitivos vêm do PixelLab, ver [[Import de Sprites]]). O jogo continua o mesmo ARPG de [[Pilares de Design|combate técnico]]: ondas, classes, habilidades, mana, cinzas e talentos não mudaram. Mudou **como se anda e como se luta no espaço**.

## Regras
- **O mundo é um corte de lado.** x corre ao longo do palco; y é altura (para cima é negativo). O chão fica em y = 0.
- **Um lado só.** Herói e inimigos olham para a esquerda ou para a direita. A arte é desenhada olhando para a direita e o jogo espelha.
- **Andar, pular, cair.** Esquerda/direita andam; o pulo tem altura variável (soltar o botão cedo dá um pulo curto); a gravidade puxa todo mundo.
- **Plataformas (andaimes).** Dá para subir pulando por baixo delas e descer com baixo + pulo. Inimigos também sobem e descem atrás do herói.
- **Golpes saem para o lado.** O golpe acerta na altura do corpo, então **pular por cima de um golpe é uma defesa**, junto com a esquiva. Também dá para atacar e usar habilidade no ar.
- **Esquiva é um arranco reto** para o lado, com invulnerabilidade, no chão ou no ar (a gravidade só volta quando acaba).
- **Ninguém esbarra em ninguém.** Herói e inimigos se atravessam; quem bloqueia é só chão, pontas do palco e plataformas. O cenário do fundo (muro, props) é enfeite.

## Controles
| Ação | Teclado | Controle |
|---|---|---|
| Andar | setas ← → | direcional |
| Correr | dois toques rápidos em ← ou →, segurando o segundo | dois toques no direcional |
| Pular | seta ↑ ou Espaço (no meio do combo o ↑ mira, não pula) | A |
| Descer do andaime | seta ↓ (segurando) + pulo | baixo + A |
| Atacar | Z | X |
| Golpe para cima / para baixo | no meio do combo, segurar ↑ / ↓ + Z; no ar, ↓ + Z = mergulho em diagonal até o chão (dano em quem estiver no caminho, um por pulo) | cima / baixo + X |
| Subir / descer escada | ↑ / ↓ | cima / baixo |
| Esquivar | X ou Shift | B |
| Habilidades | A S D F | como antes |
| Interagir / atadura | C ou Enter / Q | Y / Start |

O jogo **não usa mouse**: nem para atacar, nem nos menus. Nos menus, ↑ ↓ escolhem, Z (ou C) confirma e X (ou Esc) fecha. As dicas na tela leem as teclas do mapa de entrada (`Controls`), então trocar uma tecla em Projeto > Mapa de Entrada atualiza tudo.

## Interações com outros sistemas
- [[Maquina de Estados do Heroi]]: ganhou o estado **Air** (no ar); todo estado move o corpo por `Hero.step`, que aplica a gravidade.
- [[IA de Inimigos]]: a perseguição virou em uma dimensão (chegar ao lado do herói), com pulo e descida de plataforma.
- [[Mapa e Cenario]]: o mapa é um palco reto com muro de fundo, andaimes e parallax.
- [[Import de Sprites]]: uma direção por animação, e uma animação nova (`jump`).

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Onde | Observação |
|-----------|---------------|------|------------|
| Gravidade | 980 px/s² | `Hero.gravity`, `Enemy.gravity` | |
| Velocidade do pulo | 372 px/s | `Hero.jump_speed` | Sobe ~68 px (medido) |
| Corte do pulo curto | 45% | `Hero.jump_cut` | Pulo mínimo ~25 px |
| Tolerância de beirada | 0,1 s | `Hero.coyote_time` | Pula logo depois de cair da borda |
| Controle no ar | 80% | `Hero.air_control` | Fração da aceleração |
| Altura dos andaimes | 54 px | layouts | Tem que ser menor que o pulo |
| Pulo do inimigo | 400 px/s, a cada 1,1 s | `Enemy.jump_speed`, `jump_cooldown` | |
| Altura do golpe | 26 px acima dos pés | `SideView.CHEST` | |
| Chão na tela | 262 px do topo | `SideCamera.horizon_on_screen` | |

## Notas técnicas
- `src/core/view/side_view.gd` (`SideView`): lado para onde olhar, velocidade de corrida, camada das plataformas.
- `src/camera/side_camera.gd` (`SideCamera`): segue só na horizontal, altura fixa, para nas pontas do palco.
- `src/actors/heroes/states/air_state.gd`; `Hero.step/run/jump/cut_jump/drop_through`.
- `ActorSheet` lê só a primeira linha da folha; `SheetVisual` espelha quadro e marcadores.
- Camadas de física: `world` (chão e pontas) e `platform` (andaimes, de mão única). Atores só colidem com essas duas.

## Questões em aberto
- **Mapas com altura de verdade**: hoje é um chão reto com andaimes. Buracos, escadas, vários andares e câmera que sobe ficam para quando houver fase além da arena.
- **Inimigos e plataformas**: a Carcaça pula quando chega perto de um herói que está mais alto. Não planeja caminho; com andaimes em dois níveis ela se perde.
- **Animação de pulo**: sem `jump` na folha, o herói usa a de corrida no ar.
- **Sombra no ar**: a sombra sobe junto com o herói quando ele pula.
- **Dano de queda, agarrar na parede**: nada disso existe. Decidir se combina com o jogo. Pulo duplo: **não tem** (decisão do Italo, 2026-12-09).
- **Classes à distância** ficam fortes em cima de um andaime; ver se precisa de inimigo que atira ou de teto baixo.

## Relacionados
- [[Sistemas - Indice]]
- [[GDD - Visao Geral]]
