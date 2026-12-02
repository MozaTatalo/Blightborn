---
tags: [blightborn, heroi]
status: rascunho
---

# O Andarilho

**Nome:** Aurélio, só isso, sem sobrenome nem título. "O Andarilho" é como o chamam. Nome escolhido em 2026-12-02.

> [!quote] Frase do herói
> *“Enterrei todos. Não sobrou ninguém para me enterrar.”*

## Resumo
- **Papel em combate:** duelista ágil de espada longa (classe General).
- **Recursos:** mana (habilidades). Não há fôlego: golpes e esquiva são livres, limitados só pelo tempo do golpe e pela recarga da esquiva.
- **Dificuldade de uso:** média. Pouca vida: vive de não ser atingido.

## História
Era coveiro de uma vila de estrada. Quando a praga chegou, enterrou os vizinhos um a um, até o dia em que os primeiros começaram a sair das covas. Queimou o que restava, guardou a espada de um soldado morto e saiu andando. Não diz o nome da vila.

## Traumas
Não deixa corpo para trás: cada Carcaça derrubada é alguém que ele deveria ter enterrado direito. Na jogabilidade isso aparece no ramo **Lâmina** (terminar rápido, recuperar vida a cada abate) e no hábito de nunca ficar parado (ramo **Estrada**).

## Classes
Uma classe só: **General**, de espada longa (decisão de 2026-12-02; Esfolador, Coveiro e Batedor foram removidos). Regras em [[Classes e Habilidades]].

| Classe | Arma | De onde vem | Como joga |
|--------|------|-------------|-----------|
| **General** | espada longa | a espada do soldado morto que ele levou da vila | equilíbrio entre golpe e esquiva; combo de 3 |

| Classe | Vida | Velocidade | Combo (dano) |
|--------|------|------------|--------------|
| General | 100 | 70 | 8 · 10 · 18 |

## Habilidades
Custo em mana: I = 25, II = 50, III = 75, IV = 100. Recarga depois de usar: I = 3 s, II = 6 s, III = 10 s, IV = 18 s (precisa dos dois: mana e recarga).

| Classe | I | II | III | IV (suprema) |
|--------|---|----|-----|--------------|
| General | **Corte de Passagem**: avança cortando | **Meia-Lua**: dois giros em volta | **Sete Covas**: seis cortes e um golpe de cima | **Pira da Vila**: a lâmina acende e tudo em volta queima |

A esquiva (invulnerável, devolve mana no tempo certo) é comum às quatro.

## Árvore de talentos (exclusiva)
- **Ramo Lâmina:** Fio Cuidado (+8% de dano, 3 níveis) → Golpe de Misericórdia (+20% no golpe pesado, 2) → Preço de Sangue (2 de vida por abate, 2).
- **Ramo Estrada:** Couro de Estrada (+8 de vida, 3) → Passo de Lado (esquiva recarrega 15% mais rápido, 2) → Reflexo de Quem Sobrou (esquiva perfeita devolve +6 de mana, 2).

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
