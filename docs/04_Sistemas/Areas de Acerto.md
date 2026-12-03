---
tags: [blightborn, sistemas, combate]
status: em-progresso
---

# Áreas de Acerto

## Objetivo
O golpe pega onde a lâmina aparece. Se a espada toca o inimigo na tela, ele leva o dano.

## Mecânica
- **Golpes do herói.** A área de cada golpe é medida no próprio desenho: `tools/art/strike_boxes.py` junta os quadros da fase ativa de cada animação de golpe e grava, no JSON da folha, um retângulo por animação (chave `strikes`, relativo aos pés, olhando para a direita). O `Hitbox` do herói usa esse retângulo durante a fase ativa (`Hitbox.use_box`) e volta à forma da cena depois.
- **Golpe no ar e investida** usam a medida da animação que está tocando (`attack_air`, `attack_run`), não a do golpe do combo.
- **Golpes direcionais e habilidades** soltam acertos próprios (`StrikeArea`, círculos). Cada acerto com dano junta ao círculo a área medida da animação: na frente para acerto à frente, dos dois lados para acerto em volta. Projéteis não mudam.
- **Inimigos.** A caixa onde cada um apanha (`Hurtbox`) cobre o corpo desenhado: Carcaça e Saqueador 32x56, Colosso 60x106, Mãe das Carcaças 72x128.
- **Golpe dos inimigos.** Mesma regra: a animação `strike` é medida inteira e o `Hitbox` do inimigo usa essa área na fase ativa, na escala em que ele aparece (Carcaça alcança 36 px, Colosso 68, Mãe das Carcaças 83).
- **Herói.** A caixa onde o Aurélio apanha cobre o corpo (20x54), sem capa nem espada.
- **Folha sem medida** (classes antigas) segue com o círculo da cena.

## Ver as caixas
F3 liga e desliga as caixas por cima do jogo (ou abrir com `-- --boxes`). Verde: onde cada um pode ser atingido (apagado = invulnerável). Vermelho: golpe ligado, com um rastro curto para dar tempo de ver. Código: autoload `CombatBoxes` (`src/core/debug/combat_boxes.gd`).

## Parâmetros ajustáveis
| Onde | O quê |
|---|---|
| `strike_boxes.py` `BACK` | Quanto a área começa atrás do centro do corpo (10 px) |
| `strike_boxes.py` `TORSO` | A partir de onde, à frente do corpo, a altura é medida (12 px) |
| `phases` no `meta.json` | Quais quadros são a fase ativa de cada golpe |
| Cenas em `src/actors/enemies` | Tamanho da caixa de cada inimigo |

Medidas atuais do Aurélio (alcance à frente dos pés): combo 57, 58 e 59 px; investida 76; no ar 49; lado 60; cima 50. Antes, todo golpe alcançava 29 px.

## Regras
- Arte nova de golpe: `pack_frames.py` já refaz as medidas ao montar a folha.
- Mudou a regra de acerto: sobe `NetProtocol.VERSION` (cliente e servidor simulam igual).

## Dependências
- [[Import de Sprites]], [[Maquina de Estados do Heroi]], [[Classes e Habilidades]]

## Pendências / Questões
- O boneco de treino segue com a caixa antiga (20x46).
- Teste: `tools/tests/strike_reach.gd`.
