---
tags: [blightborn, sistemas]
status: em-progresso
---

# Efeitos por Elemento

Os efeitos de habilidade de um herói são desenhados uma vez e o jogo os **pinta com a cor do elemento** dele. É a técnica dos jogos de luta 2D (ver o estudo dos efeitos do Beyond JUS): o que vale no desenho é o brilho de cada pixel, e a cor sai de uma rampa. O Aurélio é fogo; um herói de gelo usaria os mesmos cortes, luas e chamas, pintados de azul, sem gerar nada novo no PixelLab.

Relacionado: [[Padrao de Efeitos]] (como os desenhos entram no jogo).

## Como funciona

1. **Brilho → degrau.** Cada pixel do desenho tem um brilho. O brilho escolhe um dos 7 degraus da rampa do elemento, sem misturar dois degraus, então o pixel continua nítido (nada de borrão).
2. **Duas camadas numa passada** (`src/vfx/element_ramp.gdshader`, mistura pré-multiplicada):
   - por baixo, uma tinta escura escurece o fundo onde o efeito passa;
   - por cima, a cor da rampa, mais uma soma de luz que cresce com o brilho: o miolo quente brilha mais de noite, a borda escura não.
3. **Contorno de 1 px.** Pixel vazio colado no desenho vira contorno escuro. É o que faz o fogo continuar lendo em céu claro (de dia).
4. **Cinza e pardo passam sem pintar** (fumaça, fuligem, poeira do giro, pedra do chão rachando).

Cada família de desenho tem seus pontos de troca de degrau (`ElementPalette.CUTS`), para que cada tom original caia num degrau só:

| Família | O que é | Tons de origem |
|---|---|---|
| `pixellab` | folhas do PixelLab VFX presas na rampa `fire` | #3a0804 … #fff6d8 (7) |
| `drawn` | folhas do `tools/art/gen_fx.py`, fogo da lâmina, desenhos por código | #6b1a06 … #fff0a0 (6) + #3a0d05 |

Fogo despertado (F com 3 brasas) usa a mesma rampa subindo **2 degraus**: fica branco-dourado como antes.

## Rampas

Do mais escuro ao mais claro (`ElementPalette.RAMPS`):

| Elemento | Rampa |
|---|---|
| Fogo (Aurélio) | #3a0804 #8c140a #c8380e #ff731a #ffb347 #ffe073 #fff6d8 |
| Praga | #0f1604 #29400a #4c7012 #7aa01c #a8cc34 #d4ec6e #f6fdca |
| Gelo | #061430 #0d3062 #1b5ea0 #3c96d6 #76c6f0 #b6e8fb #f0fcff |
| Sangue | #1e0203 #4c0709 #8c1014 #c62026 #ea4a4c #fa8e86 #ffe2da |
| Sagrado | #3a2606 #7a540c #b8880e #e6b82a #f8dc5e #fff09e #fffce8 |
| Sombra | #0e0618 #28103f #46206c #6c3c9e #9668ca #c6a2ee #f2e6ff |

As rampas fora o fogo são **provisórias**: a lista de elementos é do Italo.

## O que é pintado hoje

Tudo que é do fogo do Aurélio: cortes em chamas, Meia-Lua, X do Corte de Passagem, Sete Covas, Pira (coluna, inferno, despertado), rastro ardendo no chão, onda de fogo, concentração e carga, brasas da Brasa, lâmina acesa, fagulhas e o inimigo queimando. O fogo do cenário (braseiros, tochas, farol) **não** é pintado.

## Código

- `src/vfx/element_palette.gd` (`ElementPalette`): rampas, materiais em cache, cor da luz e das fagulhas.
- `HeroData.element` diz o elemento do herói (`wanderer.gd`: `&"fire"`).
- `SkillFx.element` / `.hot` / `.source`: o efeito nasce pintado. `Vfx.skill(..., element)` pinta todo efeito de fogo (vazio = fogo).
- Teste no Esc (só com servidor desta máquina): **Elemento dos efeitos** troca Fogo → Original (antes) → Praga → Gelo → Sangue → Sagrado → Sombra. Só na tela de quem testa; não vai para a rede.
- Captura: `tools/tests/element_shots.gd -- <pasta> <elemento> <a|b|c|d|e>` (fundo de dia e de noite lado a lado).

## Estilo liso (alta resolução)

Pedido do Italo (2026-12-18): os efeitos saem do pixel art e ficam lisos, como os dos jogos de luta 2D. **Todo o fogo do Aurélio** já tem versão lisa, e ela é o padrão (`ElementPalette.style = &"smooth"`; Esc → **Estilo dos efeitos** volta para o pixel; "Original (antes)" no elemento também volta para o pixel de antes).

- Desenho em **cinza** a 3x do tamanho no jogo, gerado por código: `tools/art/gen_smooth_fx.py` → `assets/vfx/smooth/` (json com `scale` 1/3; `.import` com mipmaps). Nada copiado de outro jogo.
- Pintura: `src/vfx/element_smooth.gdshader` (cinza → ponto da rampa, soma a luz na frente e escurece atrás; no miolo tapa o fundo todo para o céu não tingir o fogo). `lift` 0,42 = fogo despertado (dourado).
- Folhas: `smooth_crescent`/`smooth_rising` (cortes), `smooth_spin` (Meia-Lua), `smooth_burst` (impacto), `smooth_x` (X que estoura no quadro 6, mesmo ritmo do pixel), `smooth_ember_scar` + `smooth_grave_burst` (Sete Covas), `smooth_wave` (onda de fogo), `smooth_flame_0..3` (chamas que emendam, mesmo tamanho no jogo de fire_small/mid/tall/pillar).
- `FlameSheets` (`src/vfx/flame_sheets.gd`) desenha as chamas nos dois estilos; no liso a chama **estica** até a altura pedida (cresce e baixa sem pular de folha). Também tem o ponto fofo e o risco fofo (brasas, fumaça, fagulhas, riscos de luz).
- `SkillFx.use_smooth()` liga o estilo num efeito com elemento (Pira, chão ardendo, risco, concentração, carga, brasas do despertado). `BurningFx`, `ParticleBurst.soft()` (brasas), a onda (`StrikeArea`) e a lâmina acesa (folha de pixel borrada no shader, `source = &"soft"`) também.
- No liso a parede de chamas da Pira e a coluna da erupção ficam **atrás** dos atores (o miolo é opaco; herói e inimigo continuam legíveis).
- Captura: `tools/tests/element_shots.gd -- <pasta> fire <a|b|c|d|e> [a_cada] <smooth|pixel>`.

## Efeitos refeitos do zero (liso)

Pedido do Italo (2026-12-18): não copiar as formas do PixelLab; refazer cada golpe. Conceitos no Claude Doc "VFX novos do Aurélio".

- **Base**: faísca de acerto (`smooth_star_s/m/l`, giro sorteado, tamanho pela força, aço sem elemento), cinza caindo depois de todo fogo (`AshFx`), brasa na silhueta dos rastros da lâmina.
- **I · Corte de Passagem**: faixa de fogo presa ao herói no avanço (`CometFx`), fenda que abre em leque no corpo (`smooth_slit_fan`), X em cima de cada inimigo cortado.
- **III · Sete Covas** (nível 2+): cada corte é um risco reto que fica aceso **em volta do inimigo** e preso ao corpo dele (`SheetFx.pin`; `smooth_cut_draw` → `smooth_cut_hold` → `smooth_cut_flare`). O 7º corte é um risco longo e reto (`smooth_iaido`, look `fire_iaido`) e todos rasgam juntos; 3 dos 6 viram vela de cova atrás dos atores. Cortes do meio = look `fire_nick_down/up` (no liso sem lua; no pixel a lua de antes). Entrada correndo = faixa do I (`fire_comet`).
- **II · Meia-Lua**: roda de fogo em duas metades (`smooth_wheel_back` atrás dos atores, mais escura; `smooth_wheel_front` na frente), fagulhas para fora e a meia-lua queimada no chão que vira fuligem (`smooth_scorch_moon`, alfa à parte para a fuligem aparecer). Nível 3: a onda virou uma roda em pé que rola no chão (`smooth_wheel_roll`, desenhada em `StrikeArea._draw_wheel`), deixa o chão ardendo e estoura no fim. A área de acerto da onda NÃO mudou. `smooth_wave` ficou sem uso.
- **Z em chamas**: nos cortes da lâmina em habilidade de fogo, a `WeaponTrail` vira fogo (`set_fire`; textura `smooth_ribbon` esticada da base até além da ponta, a cauda esfria) e a lua solta por cima sai (`Vfx._blade_draws_fire`). Golpe pesado: a fenda fica 0,5 s.
- **IV · Pira da Vila**: carga longa = círculo de brasas no chão (`smooth_ember_ring`), cinza subindo e ar tremendo (`HeatHazeFx` + `heat_haze.gdshader`, lê a tela e repõe o escuro do CanvasModulate). Cravar = rachadura de luz (`smooth_crack`) e coluna com a cabeça em rolo (`smooth_column`), atrás dos atores. Dança = a roda da Meia-Lua. Final = superflash (`Vfx.superflash`: cenário apaga + clarão na espada) e a parede de fogo que varre a tela de trás para a frente (`FireSweepFx`). **F despertado**: tudo dourado (`hot`), a onda vai e volta e a coluna do global é maior.
- Captura com inimigo de verdade: `tools/tests/vfx_shots.gd -- skill_3 <pasta> 150 2 115 husk`.

## Próximos passos sugeridos

- Biblioteca de formas em cinza no PixelLab (cortes, estouros, faíscas) que todo herói usa: um herói novo nasce com efeitos sem gastar geração.
- Faísca de impacto pintada pela cor de quem bate, com tamanho pela força do golpe.
