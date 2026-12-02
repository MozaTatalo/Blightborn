---
tags: [blightborn, heroi]
status: rascunho
---

# O Andarilho

> [!quote] Frase do herói
> *“Enterrei todos. Não sobrou ninguém para me enterrar.”*

## Resumo
- **Papel em combate:** depende da classe (ver Classes); de origem, duelista ágil.
- **Recursos:** fôlego (golpes e esquiva) e mana (habilidades).
- **Dificuldade de uso:** média. Pouca vida: vive de não ser atingido.

## História
Era coveiro de uma vila de estrada. Quando a praga chegou, enterrou os vizinhos um a um, até o dia em que os primeiros começaram a sair das covas. Queimou o que restava, guardou a espada de um soldado morto e saiu andando. Não diz o nome da vila.

## Traumas
Não deixa corpo para trás: cada Carcaça derrubada é alguém que ele deveria ter enterrado direito. Na jogabilidade isso aparece no ramo **Lâmina** (terminar rápido, recuperar vida a cada abate) e no hábito de nunca ficar parado (ramo **Estrada**).

## Classes
Quatro armas, quatro jeitos de lutar, todos liberados e equiparados (regras e orçamento em [[Classes e Habilidades]]). Cada arma é um pedaço do que ele foi.

| Classe | Arma | De onde vem | Como joga |
|--------|------|-------------|-----------|
| **Errante** | espada longa | a espada do soldado morto que ele levou da vila | equilíbrio entre golpe e esquiva; combo de 3 |
| **Esfolador** | facas de esfola | o ofício de preparar os corpos antes da cova | combo de 4 cortes muito rápidos, alcance curto, sangramento que acumula |
| **Coveiro** | pá de cova | a ferramenta com que enterrou todos | golpes largos e lentos, quebra postura, joga longe |
| **Batedor** | besta de repetição | as noites de vigia na estrada | virotes de longe; o mais frágil, sofre cercado |

| Classe | Vida | Fôlego | Velocidade | Esquiva | Combo (dano) |
|--------|------|--------|------------|---------|--------------|
| Errante | 100 | 100 | 70 | 22 | 8 · 10 · 18 |
| Esfolador | 85 | 110 | 80 | 16 | 4 · 4 · 5 · 10 + sangramento |
| Coveiro | 120 | 90 | 62 | 26 | 13 · 15 · 30 |
| Batedor | 80 | 100 | 72 | 20 | 7 · 7 · 13 (atravessa) |

## Habilidades
Custo em mana: I = 25, II = 50, III = 75, IV = 100. Recarga depois de usar: I = 3 s, II = 6 s, III = 10 s, IV = 18 s (precisa dos dois: mana e recarga).

| Classe | I | II | III | IV (suprema) |
|--------|---|----|-----|--------------|
| Errante | **Corte de Passagem**: avança cortando | **Meia-Lua**: dois giros em volta | **Sete Covas**: seis cortes e um golpe de cima | **Pira da Vila**: a lâmina acende e tudo em volta queima |
| Esfolador | **Talho Duplo**: dois cortes que sangram | **Passo do Esfolador**: atravessa os inimigos cortando três vezes | **Sangria**: sete facadas e uma funda | **Matadouro**: gira no meio deles, oito cortes em volta |
| Coveiro | **Pá de Cal**: golpe de lado que arremessa | **Cova Rasa**: tremor em volta | **Sete Palmos**: salta e desce com o peso todo | **Enterro Coletivo**: três pancadas, cada uma mais larga |
| Batedor | **Virote em Brasa**: virote pesado que incendeia | **Leque**: cinco virotes abertos | **Salva Recuada**: salta para trás atirando quatro vezes | **Chuva de Ferro**: virotes caem numa área à frente |

A esquiva (invulnerável, devolve fôlego e mana no tempo certo) é comum às quatro.

## Árvore de talentos (exclusiva)
- **Ramo Lâmina:** Fio Cuidado (+8% de dano, 3 níveis) → Golpe de Misericórdia (+20% no golpe pesado, 2) → Preço de Sangue (2 de vida por abate, 2).
- **Ramo Estrada:** Fôlego de Estrada (+12 de fôlego, 3) → Passo de Lado (esquiva 15% mais barata, 2) → Reflexo de Quem Sobrou (+15 de fôlego na esquiva perfeita, 2).

## Combos desbloqueáveis
| Combo | Entrada | Requisito de desbloqueio | Efeito |
|-------|---------|--------------------------|--------|
| *(a definir)* | | | |

## Direção de arte
Cavaleiro errante gótico, de armadura de placas completa. Elmo fechado com viseira em bico, duas fendas de visão (na esquerda brilha o olho cego e branco dele), crista de ouro e penacho carmesim; por baixo, barba grisalha e a cicatriz (retrato em [[Retratos e Dialogos]]). Couraça com quilha, espaldares de lâminas com o guarda-pescoço no ombro esquerdo, cotoveleiras e joelheiras com asa, manoplas, escarcelas, grevas e sabatos, tudo em prata gasta com filetes de ouro. Capa longa azul-noite com forro carmesim, cachecol vermelho de duas pontas ao vento (a cor que o identifica), espada longa de guarda dourada com runas de brasa na lâmina, lanterna no cinto. Rastro do golpe frio, cor de aço. Gerado por `tools/art/gen_hero.py`; as armas das outras classes (facas, pá, besta) vêm de `tools/art/weapons.py` (ver [[Pipeline de Arte]]).

## Relacionados
- [[Herois - Indice]]
- [[Classes e Habilidades]]
- [[Progressao e Recursos]]
