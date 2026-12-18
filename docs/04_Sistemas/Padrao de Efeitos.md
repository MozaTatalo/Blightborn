---
tags: [blightborn, sistemas]
status: em-progresso
---

# Padrão de Efeitos (PixelLab VFX)

> Os efeitos de fogo do Aurélio são pintados pela cor do elemento no jogo: ver [[Efeitos por Elemento]].

Todo efeito novo sai do PixelLab VFX (`POST /v2/vfx`) e entra no jogo pelo mesmo caminho, para nenhum destoar do traço do jogo.

## Regras de estética

1. **Pixel 1:1.** O efeito é desenhado no tamanho em que aparece (o herói tem ~58 px de altura). Nunca escalar a folha no jogo.
2. **Paleta presa.** Depois de baixar, o `tools/art/import_vfx.py --ramp <rampa>` prende cada pixel a uma rampa da paleta do jogo e tira o meio-transparente. Rampas:
   - `fire`: #3a0804 #8c140a #c8380e #ff731a #ffb347 #ffe073 #fff6d8 (branco só no miolo)
   - `blood`: #1e0203 → #a3171a (sangue vermelho)
   - `rot`: #0d1004 → #5f7226 (sangue podre da praga, mesmo desenho do vermelho via `--from blood`)
   - `bone`: osso amarelado #2b2620 → #dbd1ad + tutano #8c9e52
   - `spark`: #7a3410 → #fff6d8
3. **Traço:** aglomerados duros, sem antisserrilhado, sem desfoque, sem gradiente suave, sem névoa de brilho; contorno vermelho-escuro nas formas grandes de fogo. Fogo pesado e sujo, nada de desenho animado.
4. **Ritmo:** 12 a 16 quadros por segundo, como os sprites. Efeitos de golpe ficam curtos (5 a 9 quadros).
5. **Trecho de estilo no pedido** (colar no fim de toda descrição):
   > STYLE (strict): grimdark dark-fantasy pixel art for a side-view 2D platformer whose hero is 58 px tall; 1 pixel = 1 game pixel, hard pixel clusters, no anti-aliasing, no blur, no soft gradients, no bloom haze; dark-red outline on big flame shapes; [paleta da rampa]; heavy dirty, not cartoony. Transparent background, effect only (no character).

## Como gerar

- `lite` (1 geração) para impactos pequenos e repetidos; `pro` (6 a 8) para efeitos de vitrine (habilidades).
- **Não mandar o sprite do personagem no `pro`:** o resultado vem com o personagem desenhado (e iluminado) dentro da folha, e tirar depois deixa buraco. Descrever o tamanho em px no texto. Se mandar mesmo assim, recortar só o fogo por cor.
- Uma mudança (`effect_id` + `conversation`) custa 4 a 6 no `pro`: vale para consertar a forma sem perder paleta e ritmo.
- Sempre comparar antes x depois no jogo e só trocar o que ficar melhor.

## Como entra no jogo

1. `python tools/art/import_vfx.py <pasta_baixada> <id> --ramp <rampa> [--loop] [--skip N] [--from blood]` gera `assets/vfx/px/<id>.png` (tira) + `.json` (quadro, durações, âncora).
2. `SheetFx` (`src/vfx/sheet_fx.gd`) toca a folha; a âncora fica em cima de `origin` (relativa aos pés, olhando para a direita; o lado esquerdo espelha).
3. Pela fábrica: `Vfx.sheet(id, ponto, lado)` para um efeito solto, ou um tipo novo em `Vfx.skill` para habilidade.
4. Captura antes/depois: `tools/tests/vfx_shots.gd` (habilidade no Pátio de Treino, ou `impacts`).

## O que já está assim (2026-12-06)

| Efeito | id | artista | onde |
|---|---|---|---|
| Faísca de golpe | `hit_spark` | lite | `Vfx.sparks` |
| Respingo de sangue / da praga | `blood_splash`, `blood_splash_rot` | lite | `Vfx.blood` |
| Lasca do Vigia em voo / estilhaço | `shard_flight`, `shard_shatter` | lite | `BoneShard` |
| I · Corte de Passagem (X de fogo, nível 3) | `aurelio_passing_x` | pro | `fire_x` |
| II · Meia-Lua (lua de fogo em anel) | `aurelio_half_moon` | pro | `fire_halfmoon` |
| III · Sete Covas (risco em brasa curto + chama de vela de cova em um sim, um não) | `aurelio_ember_scar`, `aurelio_grave_burst` | pro | `fire_grave` |
| IV · Pira da Vila | — | pro (descartado) | a coluna atual ficou melhor que as duas do PixelLab |

## Legibilidade

Fogo na frente do herói não pode cobrir herói nem inimigo (Italo, 2026-12-07): riscos curtos e finos, poucas chamas altas ao mesmo tempo (na Sete Covas, só um estouro sim, um não). As retas compridas desenhadas por código (ScarFx em fogo) saíram da Sete Covas.
