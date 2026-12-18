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
| **Forte** | **V** (nova, troca no Esc) | Sai diferente conforme onde entra (tabela abaixo). |
| Pular | ↑ / Espaço | No meio de um golpe que **acertou**, vira pulo de perseguição ou salto no ar. |

Sugestão em aberto: Z fraco, **X forte** e a esquiva só no Shift fica mais confortável (os dois ataques lado a lado). Não mudei porque mexe no costume do Italo.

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
| ↑ + Forte no ar | Corte que sobe de novo | Relança no ar, uma vez por combo. |

## No ar

- **Z no ar = corrente de 3 golpes.** Cada acerto faz o herói parar de cair e subir um pouco (`AttackData.hang`) e faz o inimigo que já está no ar subir na mesma velocidade (`AttackData.juggle`). Os dois caem devagar juntos (gravidade 0,55). É o "ele vai te acompanhando".
- Uma corrente por pulo. **Salto no ar**: acertou, Pular cancela num salto (um por pulo) e a corrente recomeça.
- ↓ + Z no ar continua sendo o mergulho em diagonal (sem quique, como o Italo pediu).

## O que segura os combos infinitos

1. **Limite de golpes no ar** (já existia, `Enemy.air_limit` = 20; fraco 1, forte 3, habilidade 5). Agora golpe do Forte que solta acerto próprio conta como forte, não como habilidade.
2. **Caído não levanta de novo**: inimigo derrubado no chão (ou levantando) apanha, mas nenhum golpe o lança ou arrasta de novo. Exceção: os tiques do F despertado (`air_free`).
3. **Quique no chão uma vez por malabarismo** (`Enemy.floor_bounced`, zera quando ele cai de vez).
4. Cada forte uma vez por combo.

## Exemplo de combo (o robô do teste faz este)

Z → Forte (lança) → Pular → Z Z Z no ar → Forte no ar (martelo) → pousa → Z → Forte (lança de novo) → ...

## Pátio de Treino

- **Carcaça de treino**: inimigo de verdade que **não morre e não ataca** (`Enemy.sparring`, vida `undying`). Reage a tudo: sobe no lançador, quica no martelo, voa e bate na parede na estocada.
- **Contador de combo** (`src/ui/hud/combo_counter.gd`): número de golpes, dano somado, barra do peso no ar e o melhor combo. O combo vale enquanto ela está presa (tonta, voando ou nas mãos de um golpe); caiu no chão ou ficou de pé, fecha.
- No treino todos os golpes da árvore ficam liberados (`Hero.moves_free`).

## Animações

Por ora **emprestadas** de outros golpes do Aurélio (estocada = investida, lançador e cortes que sobem = `attack_up`, giro = `skill_spin`, crava = `attack_down`, martelo = `attack_3`, corrente aérea = `attack_air` / `attack_side` / `attack_up`). Algumas poses de chão aparecem no ar. Se o Italo aprovar a sensação, cada um ganha a sua no PixelLab (prioridade: corrente aérea 2 e 3, martelo, lançador, estocada).

## Código

- Botão: `HeroInput.HEAVY`, ação `heavy` no `project.godot` e no `KeyBindings`.
- Dados: `ClassData.heavies` e `ClassData.air_combo`; campos `AttackData.juggle`, `hang`, `jump_cancel`; `Displacement.floor_bounce`; `SkillKit.spike`.
- Regras: `HeroState.try_heavy` / `heavy_route`; `attack_state.gd` (`_try_chain`, `_try_jump_cancel`, `_next_attack`); `Hero.swing_connected`, `combo_spent`, `air_jump_spent`, `gravity_scale`.
- Inimigo: `Enemy._on_damaged` (caído não levanta, malabarismo), `enemy_knockdown_state.gd` (`juggle`, quique no chão).
- Teste: `tools/tests/air_combo.gd` (com `--trace` e `--shots=PASTA`).
