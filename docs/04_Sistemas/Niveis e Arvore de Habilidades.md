---
tags: [blightborn, sistema, progressao, niveis, arvore]
status: em-progresso
---

# Níveis e Árvore de Habilidades

## Objetivo
Fazer o herói **crescer lutando** e deixar o jogador **escolher como**. Matar inimigos dá experiência, experiência sobe o nível (1 a 80), cada nível dá um ponto, e o ponto (mais um preço em cinzas) é gasto numa árvore: subir uma habilidade, mudar o combo, ganhar uma passiva. A ordem é do jogador. Sustenta o pilar de combate técnico do [[Pilares de Design]]: o herói não fica forte só em número, ele ganha **golpes novos**.

## Regras

### Experiência e nível
- Cada inimigo morto dá experiência (XP). A Carcaça vale **10**; inimigos mais fortes valem mais.
- Nível vai de **1 a 80**. É **por herói**: cada herói sobe separado (hoje só há Aurélio).
- XP **nunca se perde**, nem morrendo. As cinzas continuam sendo o que a morte leva; o que o herói aprendeu fica.
- XP para sair do nível N: `50 + 20·(N−1) + 2·(N−1)²`.

| Do nível | XP para o próximo | Carcaças (10 XP) |
|---|---|---|
| 1 | 50 | 5 |
| 5 | 162 | 17 |
| 10 | 392 | 40 |
| 20 | 1.152 | — |
| 40 | 3.872 | — |
| 79 | 13.778 | — |

Total do 1 ao 80: cerca de 388 mil XP. Os primeiros níveis vêm rápido (uma incursão de 6 ondas leva ao nível 4); os últimos pedem inimigos de regiões avançadas, que valem muito mais.

### Pontos
- **1 ponto por nível** ganho: 79 pontos no nível 80.
- Pontos são gastos **aos pés da santa**, no Refúgio. Não há ordem obrigatória.
- Cada nó da árvore tem: **nível mínimo** do herói, **custo** em pontos, **preço em cinzas** e, às vezes, um **nó anterior** exigido.
- Um nó pode ter vários graus (ex.: +6% de dano, 5 vezes). Cada grau é pago à parte.
- Os bônus valem na hora em que o nó é pego.

### Cinzas
Decisão do Italo (2026-12-02): **o nível libera, as cinzas pagam**. O nível destrava o nó e dá o ponto; pegar o grau ainda custa cinzas, como eram os talentos.
- Preço de um grau: `(8 + nível mínimo) × pontos do grau`. Um nó de nível 2 custa 10 cinzas; o Pulo Duplo (nível 8, 2 pontos), 32; o último nível da Pira da Vila (nível 60, 3 pontos), 204.
- A árvore inteira do Aurélio custa 1.336 cinzas.
- **Refazer a árvore** (última linha da tela) devolve todos os pontos e **metade** das cinzas pagas.
- Quem tinha comprado talento ou nível de habilidade no sistema antigo recebeu 15 cinzas por grau de volta.

### A árvore em três abas (Aurélio · General)
A tela da santa tem três abas (pedido do Italo, 2026-12-06). Os pontos são **os mesmos** para as três: um por nível. ← → trocam de coluna e, passando da última, de aba; um ponto verde na aba avisa que ali há grau para pegar.

#### Aba Habilidades
**Habilidades** — as quatro (A S D F). Cada uma tem dois graus: o primeiro leva ao nível 2, o segundo ao nível 3.

| Nó | Nível 2 (nível mín. / custo) | Nível 3 (nível mín. / custo) |
|---|---|---|
| I · Corte de Passagem | 5 / 1 | 30 / 2 |
| II · Meia-Lua | 10 / 1 | 40 / 2 |
| III · Sete Covas | 15 / 2 | 50 / 3 |
| IV · Pira da Vila | 20 / 2 | 60 / 3 |

**Brasa** — mana e habilidades.

| Nó | Efeito | Graus | Nível mín. | Custo | Exige |
|---|---|---|---|---|---|
| Brasa Guardada | +10% de mana ganha | 3 | 3 | 1 | — |
| Mão Firme | +6% de dano nas habilidades | 5 | 5 | 1 | — |
| Recarga Curta | habilidades recarregam 6% mais rápido | 3 | 9 | 1 | Brasa Guardada |
| Primeira Brasa | começa a incursão com mais um quarto de mana | 1 | 14 | 1 | — |

#### Aba Combos
O combo do Z tem **quatro golpes de base** (corte, revés, pesado e o giro que varre em volta); o antigo nó "Quarto Golpe" deixou de existir. No alto da aba, uma faixa mostra os quatro Z e os três golpes direcionais, acesos os liberados.

**Golpes direcionais** — nascem **trancados**. O primeiro grau libera o golpe; cada grau a mais dá +15% de dano naquele golpe.

| Nó | Entrada | Nível mín. dos graus | Custo dos graus |
|---|---|---|---|
| Corte de Lado | ←← ou →→ no meio do combo | 2 / 12 / 24 | 1 / 1 / 2 |
| Corte que Sobe | ↑↑ | 5 / 16 / 28 | 1 / 1 / 2 |
| Cravar a Lâmina | ↓↓ (no ar, mergulha) | 8 / 20 / 32 | 1 / 1 / 2 |

**Técnica** — o jeito de bater.

| Nó | Efeito | Graus | Nível mín. | Custo |
|---|---|---|---|---|
| Mãos Rápidas | golpes do combo 5% mais rápidos | 3 | 4 | 1 |
| Investida Longa | +25% de dano no golpe correndo | 2 | 6 | 1 |
| Queda de Lâmina | +25% de dano no golpe no ar | 2 | 10 | 1 |
| Golpe de Misericórdia | +15% de dano nos golpes pesados | 3 | 12 | 1 |

#### Aba Atributos
**Atributos** — dez graus cada, 1 ponto por grau; os graus pedem os níveis 2, 4, 6, 9, 12, 16, 20, 25, 30 e 36.

| Nó | Por grau | No máximo |
|---|---|---|
| Vida | +10 de vida máxima | +100 |
| Ataque | +4% de dano em golpes e habilidades | +40% |
| Defesa | -3% de dano recebido | -30% |

A Defesa nunca tira mais de 60% do dano (teto para quando o equipamento também der defesa) e todo golpe tira ao menos 1.

**Estrada** — movimento e sobrevivência.

| Nó | Efeito | Graus | Nível mín. | Custo | Exige |
|---|---|---|---|---|---|
| Passo de Lado | a esquiva recarrega 12% mais rápido | 3 | 2 | 1 | — |
| Passo Largo | a esquiva vai 10% mais longe | 2 | 4 | 1 | — |
| Teimosia | +0,2 s sem levar dano depois de apanhar | 2 | 6 | 1 | — |
| Pulo Duplo | **um segundo pulo no ar** | 1 | 8 | 2 | — |
| Preço de Sangue | recupera 2 de vida a cada abate | 2 | 10 | 1 | Vida |
| Reflexo de Quem Sobrou | esquiva perfeita rende +10 de mana | 2 | 12 | 1 | Passo de Lado |

Nenhum nó mexe em fôlego: a barra de fôlego saiu do jogo.

Somando tudo: **93 pontos** de nós (28 em Habilidades, 22 em Combos, 43 em Atributos), contra 79 pontos no nível 80: o jogador **não** consegue pegar tudo, e existe "build".

### Nós planejados (ainda não feitos)
- **Corte Ascendente**: cima + Z joga o inimigo para o alto, para emendar o golpe no ar.
- **Combo no ar**: dois golpes seguidos antes de cair.
- **Contragolpe**: Z logo depois de uma esquiva perfeita sai mais forte.
- **Esquiva no ar** e **deslize na parede** (movimento para as salas grandes).
- Uma variação por habilidade (ex.: a Meia-Lua puxa os inimigos em vez de empurrar).

## Interações com outros sistemas
- [[Classes e Habilidades]] — o nível de cada habilidade (1 a 3) agora vem do ramo Habilidades.
- [[Progressao e Recursos]] — os talentos antigos foram substituídos por esta árvore; as cinzas pagam os nós e as provisões.
- [[Lobby e Fluxo de Jogo]] — a santa abre a árvore; o Pátio de Treino continua deixando trocar o nível das habilidades livremente e tem linhas de teste: subir 5 níveis, ganhar 200 cinzas, voltar ao nível 1.
- [[IA de Inimigos]] — cada inimigo tem `xp_reward`; quem dá o XP é o próprio inimigo ao morrer, então vale tanto para a arena de ondas quanto para as salas do mundo.
- [[Maquina de Estados do Heroi]] — o herói lê os bônus (`HeroStats`) ao entrar na cena; por isso os pontos são gastos no Refúgio.

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Faixa | Observação |
|-----------|---------------|-------|------------|
| Nível máximo | 80 | 50–100 | `LevelCurve.MAX_LEVEL` |
| Curva de XP | 50 + 20·n + 2·n² | — | `LevelCurve.xp_to_next` |
| Pontos por nível | 1 | 1–2 | `LevelCurve.POINTS_PER_LEVEL` |
| XP da Carcaça | 10 | 5–20 | `Enemy.xp_reward` (husk.tscn) |
| XP extra por patamar de onda | +25% | 0–50% | `WaveDirector.health_per_tier` (mesmo número da vida) |
| Preço em cinzas de um grau | (8 + nível) × pontos | — | `TalentData.ASH_BASE` |
| Cinzas devolvidas ao refazer | 50% | 0–100% | `HeroProgress.RESPEC_REFUND` |
| Níveis mínimos das habilidades | 5/10/15/20 e 30/40/50/60 | — | `TalentData.SKILL_LEVELS` |
| Nós, graus e custos | ver tabelas | — | `roster/wanderer.gd` |

## Notas técnicas
| Script | Papel |
|---|---|
| `src/systems/progression/level_curve.gd` | `LevelCurve`: a conta de XP, nível e pontos (sem estado) |
| `src/core/app/hero_progress.gd` | Autoload `HeroProgress`: XP, nível, pontos e graus de cada herói; dá XP, gasta ponto, refaz a árvore |
| `src/actors/heroes/data/talent_data.gd` | `TalentData`: um nó da árvore (só dados) |
| `src/systems/progression/hero_stats.gd` | Soma os nós em bônus por chave |
| `src/ui/lobby/tree_menu.gd` | A tela da árvore (três abas; colunas por ramo dentro da aba) |
| `src/ui/hud/hud_bars.gd` | Mostra o nível e a barra de XP |

Um nó é `{ chave, valor por grau }`, como eram os talentos. Nó que muda o jogo (Quarto Golpe, Pulo Duplo) é uma chave que vale 1 e que o `Hero` lê. Chaves novas: `attack_speed`, `combo_finisher`, `dash_mult`, `air_mult`, `double_jump`, `dodge_haste`, `dodge_reach`, `perfect_mana`, `mana_gain`, `skill_mult`, `cooldown_discount`, `start_mana`. Desde as três abas: `TalentData.tab` diz a aba do nó, `defense` (lida pela `HealthComponent.damage_taken_mult`) e `dir_side`/`dir_up`/`dir_down` (graus dos golpes direcionais; o `Hero` só monta o golpe com grau 1 ou mais). O giro agora é o quarto golpe de `ClassData.combo`; `combo_finishers` segue no código, sem uso. Teste: `tools/tests/progress_tabs.gd`.

O progresso fica dentro do mesmo `user://profile.json`, na seção `progress`.

## O que mais falta no jogo (sugestões, em ordem)
1. **Mais inimigos e o primeiro chefe.** Hoje só existe a Carcaça. Um inimigo à distância, um voador e um com escudo já mudam toda luta, e dão sentido à árvore.
2. **Pontos de descanso e regra de morte no mundo de salas.** Onde o jogo grava, onde o herói renasce, o que a morte leva.
3. **Equipamento e relíquias.** Arma, armadura e amuletos com efeitos (não só número). É o destino natural das cinzas e o motivo para explorar.
4. **Mapa da região.** Com salas interligadas, o jogador precisa ver onde já esteve.
5. **Movimentos que abrem caminho.** Pulo duplo (já na árvore), esquiva no ar, deslize na parede: liberam áreas novas, como em Hollow Knight.
6. **Tela de título, pausa completa e opções de som; música e som ambiente.**
7. **História em jogo.** Gente no Refúgio com falas que mudam, pequenos pedidos, a história do Aurélio.
8. **Co-op.**

## Questões em aberto
- Os preços em cinzas estão no ritmo certo? Uma incursão de 6 ondas rende 48.
- Gastar ponto fora do Refúgio (num ponto de descanso do mundo)?
- Inimigo muito abaixo do nível do herói deveria dar menos XP?
- As habilidades II, III e IV deveriam começar trancadas e abrir por nível?
- Árvore por classe, quando um herói tiver mais de uma.

## Relacionados
- [[Sistemas - Indice]]
- [[Progressao e Recursos]]
- [[Classes e Habilidades]]
