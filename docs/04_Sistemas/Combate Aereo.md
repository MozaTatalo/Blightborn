---
tags: [blightborn, sistemas, combate]
status: em-progresso
---

# Combate aéreo, botão Forte e cancelar no acerto

Pedido do Italo em 2026-12-18, depois do estudo do Beyond Jump Ultimate Stars (MUGEN/IKEMEN): o que mais chamou a atenção foi poder **misturar golpes normais** num combo longo. Bater, jogar o inimigo para o alto, subir junto, bater no ar, mergulhar, misturar fraco e forte. Ele liberou reinventar o combate, inclusive com um **golpe forte** (antes não queria). **Todos os números são provisórios.**

O que ficou de fora de propósito: comandos de luta (↓↘→ + botão), barra que enche apanhando, parceiro que entra só para um golpe. São coisas de luta 1 contra 1 e brigam com o RPG e o coop.

## Botões

| Botão | Tecla de fábrica | O que faz |
|---|---|---|
| Fraco | Z | O combo de sempre. No ar, a corrente aérea. |
| **Forte** | **X** (troca no Esc) | Sai diferente conforme onde entra (tabela abaixo). |
| Esquivar | Shift | Era X e Shift; o X passou para o Forte, para os dois ataques ficarem lado a lado. |
| Pular | ↑ / Espaço | No meio de um golpe que **acertou**, vira pulo de perseguição ou salto no ar. |

Quem já tinha teclas gravadas e não mexeu no Forte nem na esquiva passa para o padrão novo sozinho (`KeyBindings.VERSION` 6). No controle: Forte no Y, Interagir foi para a seta de cima do direcional.

## A regra que muda tudo: cancelar no acerto

Vem direto do MUGEN (`movecontact`).

- Golpe que **acertou** emenda o próximo (Z, Forte ou pulo) **logo no começo da recuperação**.
- Golpe que **errou** espera a recuperação inteira. Errar tem preço; acertar dá ritmo.
- Cada golpe forte sai **uma vez por combo**. O combo zera quando o herói volta à guarda no chão (parado ou andando).
- O pulo do cancelamento espera 3 passos (50 ms): se o Z ou o Forte chegar logo depois da seta ↑, vale o golpe para cima, não o pulo.

## Golpes do Forte

| Onde | Golpe | O que acontece |
|---|---|---|
| Forte sozinho | Estocada pesada | Arremessa para a frente com tudo; quica na parede. |
| Z → Forte | **Lançador** | O inimigo sobe; o herói fica. Pular persegue. |
| Z Z → Forte | Giro pesado | Dois acertos; o segundo arremessa e quica na parede. |
| Z Z Z → Forte, ou ↓ + Forte | Crava | O inimigo bate no chão e **quica de volta**; Pular persegue. |
| ↑ + Forte | Corte que sobe | Leva os dois para o alto juntos. |
| Forte no ar | **Martelo** | Crava o inimigo no chão, o herói desce junto e o inimigo quica (dá para emendar Z → Forte de novo). |
| ↑ + Forte no ar | **Relançar** | Sobe de novo e **abre a corrente aérea outra vez**; uma vez por combo. |
| ↓ + Forte no ar | **Estaca** | Cai reto com a lâmina para baixo; no pouso o chão estoura em volta e tira do chão até quem está **caído** (uma vez por tombo). |
| Correndo + Forte | **Arrastão** | Atravessa levando quem pega na faixa de fogo e fecha com uma varrida que arremessa. |
| Z logo depois de uma esquiva perfeita | **Revide** | Corta a esquiva e já sai lançando, virado para quem errou. Janela de 0,6 s; invulnerável até o golpe sair. |

No Forte **a lâmina acende**: o rastro desenhado no golpe vira fogo (folha `wanderer_fire`, pintada pelo elemento) e os efeitos são os lisos novos: risco de fogo na estocada (`fire_iaido`), fenda no corpo de quem é lançado (`fire_slit`), roda de fogo no giro (`fire_moon`), chão ardendo na cravada (`fire_cleave`), faixa de cometa no arrastão (`fire_comet`), rachadura e coluna curta na estaca (`fire_stake`). O Z fraco continua de aço: fraco = aço, forte = fogo.

## Habilidade no meio do combo aéreo

> [!note] Protótipo de 2026-12-18
> No ramo das peças de combo ([[Habilidades no Combo]]) o A, o S e o D do Aurélio já saem no ar; o mergulho abaixo passa a valer só para o F.

As habilidades continuam sendo de chão. Mas se um golpe **acertou no ar** e o jogador aperta A, S, D ou F, o herói larga o combo, **mergulha reto** (760 px/s, lâmina para baixo) e a habilidade **sai no pouso**, pegando o inimigo que ainda está caindo. Só mergulha se a habilidade pode sair (recarga e mana). `HeroState.try_skill_dive`, `Hero.skill_dive`, `air_state.gd`.

## No ar

- **Z no ar = corrente de 3 golpes.** Cada acerto faz o herói parar de cair e subir um pouco (`AttackData.hang`) e faz o inimigo que já está no ar subir na mesma velocidade (`AttackData.juggle`). Os dois caem devagar juntos (gravidade 0,55). É o "ele vai te acompanhando".
- Uma corrente por pulo. **Salto no ar**: acertou, Pular cancela num salto (um por pulo) e a corrente recomeça.
- ↓ + Z no ar continua sendo o mergulho em diagonal (sem quique, como o Italo pediu).

## O que segura os combos infinitos

1. **Limite de golpes no ar** (já existia, `Enemy.air_limit` = 20; fraco 1, forte 3, habilidade 5). Agora golpe do Forte que solta acerto próprio conta como forte, não como habilidade.
2. **Caído não levanta de novo**: inimigo derrubado no chão (ou levantando) apanha, mas nenhum golpe o lança ou arrasta de novo. Exceções: os tiques do F despertado (`air_free`) e a Estaca (`SkillStrike.otg`), que tira do chão **uma vez por tombo** (`Enemy.otg_spent`, volta quando ele levanta).
3. **Quique no chão uma vez por malabarismo** (`Enemy.floor_bounced`, zera quando ele cai de vez).
4. Cada forte uma vez por combo.

## Rotas de combo (o robô dos testes faz estas)

1. Z → Forte (lança) → Pular → Z Z Z no ar → Forte no ar (martelo) → pousa → Z → Forte (`air_combo.gd`).
2. **Rota longa** (`combo_routes.gd --route=show`, 13 acertos, nota A): Z → Forte → Pular → Z Z Z → Pular (salto no ar) → Z Z → ↑ + Forte (relança) → Z Z → Forte (martelo) → pousa → Z Z → Forte (giro).
3. Lança → deixa cair → Pular → ↓ + Forte: a estaca tira do chão quem caiu (`--route=stake`).
4. Lança → Pular → Z no ar → habilidade: mergulha e ela sai no pouso (`--route=skilldive`).
5. Correndo + Forte (`--route=sweep`), Forte sozinho (`--route=thrust`), revide (`--route=riposte`).

## Pátio de Treino

- **Carcaça de treino**: inimigo de verdade que **não morre e não ataca** (`Enemy.sparring`, vida `undying`). Reage a tudo: sobe no lançador, quica no martelo, voa e bate na parede na estocada.
- **Contador de combo** (`src/ui/hud/combo_counter.gd`): número de golpes, dano somado, golpes diferentes usados, barra do peso no ar e o melhor combo. O combo vale enquanto ela está presa (tonta, voando ou nas mãos de um golpe); caiu no chão ou ficou de pé, fecha.
- **Nota do combo** (C, B, A, S): cada acerto vale 1 ponto e cada golpe **diferente** vale 2, então misturar fraco, forte, ar e habilidade sobe a nota mais rápido que repetir. C a partir de 6 pontos, B 14, A 24, S 34 (provisório).
- No treino todos os golpes da árvore ficam liberados (`Hero.moves_free`).

## Animações

Feitas no PixelLab (`tools/art/gen_combo_moves.py`, 1 geração cada, 8 quadros; brutos em `tools/art/pixellab_raw/combo_moves`), escolhidas e postas na folha por `tools/art/import_combo_moves.py`:

| Golpe | Animação | Quadros (preparo, golpe, volta) |
|---|---|---|
| Estocada | `attack_thrust` | 2, 2, 4 |
| Lançador | `attack_launch` | 3, 2, 3 |
| Revide | `attack_riposte` (o lançador já do agachado) | 1, 2, 3 |
| Cravada | `attack_slam` | 3, 1, 4 |
| Arrastão | `attack_sweep` | 2, 2, 3 |
| Corrente aérea 2 e 3 | `attack_air_2`, `attack_air_3` (o mesmo clipe, então um emenda no outro) | 1, 1, 2 e 2, 1, 3 |
| Martelo | `attack_hammer` | 3, 2, 2 |
| Relançar | `attack_air_rise` | 1, 2, 3 |
| Giro | `attack_spin` (uma volta inteira: arma, varre de costas, a capa roda, segundo corte, guarda) | 3, 6, 3 |
| Corte que sobe | `attack_rise` (agacha, arco do chão até acima da cabeça, sai do chão esticado) | 3, 3, 5 |
| Estaca | `attack_stake` (lâmina para baixo no ar, cai, crava de joelho, arranca e volta) | 3, 1, 7 |
| Corrente aérea 1 | `attack_air_1` (corte largo de cima para baixo, o rastro passa para trás) | 2, 1, 6 |

**Encaixe**: cada golpe de chão parte da guarda e volta para ela; cada golpe do ar parte da pose em que o `attack_air` termina. Giro, corte que sobe, estaca e 1º corte no ar eram emprestados (`skill_spin` a 8 desenhos por segundo, `attack_up`, `attack_down`, `attack_air`) e ganharam clipe próprio de 16 desenhos em 2026-12-18 (4 gerações), pela regra de fluidez de [[Habilidades no Combo]]. Na estaca e no corte que sobe só alguns quadros pisam no chão: o `import_combo_moves.py` aceita a lista de quadros que são de chão (recorta o que passa da linha do piso só neles). Não há mais golpe forte emprestado. Depois de mexer na folha: `pack_frames.py heroes/wanderer` e `gen_blade_fire.py wanderer` (a folha de fogo agora vem em faixas de 48 colunas, `wrap` no JSON).

## Código

- Botão: `HeroInput.HEAVY`, ação `heavy` no `project.godot` e no `KeyBindings`.
- Dados: `ClassData.heavies` e `ClassData.air_combo`; campos `AttackData.juggle`, `hang`, `jump_cancel`; `Displacement.floor_bounce`; `SkillKit.spike`.
- Regras: `HeroState.try_heavy` / `heavy_route`; `attack_state.gd` (`_try_chain`, `_try_jump_cancel`, `_next_attack`); `Hero.swing_connected`, `combo_spent`, `air_jump_spent`, `gravity_scale`.
- Inimigo: `Enemy._on_damaged` (caído não levanta, malabarismo), `enemy_knockdown_state.gd` (`juggle`, quique no chão).
- Golpes novos: `ClassData.RUN_HEAVY`, `AIR_STAKE`, `RIPOSTE`; `HeroState.try_riposte`, `Hero.riposte_left`; `SkillStrike.otg` e `SkillKit.otg`.
- Testes: `tools/tests/air_combo.gd` e `tools/tests/combo_routes.gd -- --route=NOME` (com `--trace` e `--shots=PASTA`).
