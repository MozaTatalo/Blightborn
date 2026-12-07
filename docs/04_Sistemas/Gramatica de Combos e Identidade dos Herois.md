---
tags: [blightborn, sistema, combate, pesquisa]
status: rascunho
---

# Gramática de Combos e Identidade dos Heróis

Pedido do Italo em 2026-12-07: estudar como jogos de muitos personagens (Grand Chase, Elsword e outros) montam combos e skills, e levantar como **cada herói do Blightborn pode ter um comportamento próprio no combo**, para que trocar de herói mude a gameplay e não só o visual.

Inspiração só de sistema. Nenhum nome, golpe ou personagem é copiado.

## Resumo em 5 linhas
1. Todos esses jogos usam **os mesmos botões para todo mundo** (atacar, pular, correr, skills). O que muda por personagem é **o que cada comando faz**, não onde ele fica.
2. A identidade forte vem de **uma mecânica exclusiva** por personagem (um recurso ou postura só dele), mais do que do combo básico.
3. Skills escalam em **faixas de custo** e cada faixa tem recarga própria; o recurso enche **batendo e apanhando**.
4. Para o combo aéreo não virar infinito, existe um **contador de peso** por inimigo: passou do limite, ele cai e levanta invulnerável. Chefes ganham **firmeza** (param de reagir depois de X golpes).
5. Proposta: um **esqueleto de 9 comandos igual para todos** + **um "Z segurado" que é a assinatura do herói** + regras de identidade com orçamento. O Aurélio já tem quase todo o esqueleto pronto.

---

## 1. Gramática comum a todos e o que muda por personagem

| Jogo | Comandos iguais para todos | O que muda por personagem |
|------|---------------------------|---------------------------|
| **Elsword** | Z (golpe rápido) e X (golpe forte) em fileiras: ZZZ, XXX e ramos que misturam (ZZX, ZZ↓X...). → → corre, e correndo Z/X dão o golpe de corrida. Pulo + Z/X, e pulo saindo da corrida (pulo de corrida) com golpes próprios. Skills em teclas fixas. | Quais ramos existem, quantos golpes cada fileira tem, se o golpe tira do chão, derruba ou empurra. Cada personagem tem um **sistema próprio** em cima disso (barra extra, orbes, munição, modo despertado). |
| **Grand Chase** | Setas movem e pulam, um botão de ataque repetido faz o combo, → → corre, pulo e corrida têm golpes próprios. Skills por barra de MP em teclas fixas (A, S, D, F na versão com 4 barras). | Arma e classe trocam o combo inteiro e o alcance. Alguns personagens têm um botão extra para trocar de "conjunto" de golpes. |
| **Lost Saga** | Atacar, pular e defender iguais para todos; dois toques na seta correm. | Cada herói tem 4 habilidades próprias e o golpe carregado muda de herói para herói. |
| **Brawlhalla** | Golpes leves e aéreos **iguais para todos que usam a mesma arma**. | Só os golpes pesados no chão (as "assinaturas") são exclusivos de cada lutador. Já foram iguais para todos e mudaram para dar identidade. |
| **Dungeon Fighter** | Botão de ataque, pulo, corrida e skills em atalho. Skills também podem sair por **comando de setas**. | Árvore de skills e cancelamentos liberados por classe. |

**O padrão:** o jogador aprende os botões uma vez. A "frase" (Z Z Z, correndo + Z, no ar + Z) é a mesma, mas cada personagem responde diferente a ela.

## 2. Como diferenciam personagens nos mesmos botões

Em ordem do mais fraco para o mais forte em criar identidade:

1. **Visual e números** (dano, velocidade). Só isso faz parecer que é o mesmo boneco com outra roupa.
2. **Forma do combo**: quantos golpes, cadência, onde o golpe pesado cai, se o golpe avança ou fica no lugar.
3. **Propriedade dos golpes**: tira do chão, derruba, empurra, puxa, atravessa a fileira.
4. **Regras de cancelamento diferentes**: um personagem cancela golpe em esquiva, outro não, outro cancela em pulo.
5. **Movimento no combo**: anda enquanto bate, flutua no ar, dá um passo pra trás atirando.
6. **Recurso próprio** (o mais forte): uma segunda barra ou contador que só aquele personagem tem e que muda como você joga minuto a minuto. No Elsword isso aparece como sistemas exclusivos por personagem (barra que enche a cada golpe e libera um modo, orbes que se gastam, munição etc.).
7. **Assinatura**: 1 ou 2 comandos que só aquele personagem tem (Brawlhalla resolve a identidade inteira assim).

## 3. Skills, recursos e cancelamentos

- **Faixas de custo**: Elsword divide skills em faixas de MP crescente e uma suprema à parte (hoje com tecla própria). Grand Chase clássico gasta 1, 2, 3 ou 4 barras de MP, e na versão com teclas fixas cada barra tem recarga própria (10, 20, 30 e 45 s).
- **Recarga + recurso**: os dois juntos. O recurso diz "quantas vezes", a recarga diz "não repita a mesma". Skill interrompida perde o MP e já começa a recarga.
- **Recurso enche lutando**: no Elsword a MP sobe batendo e apanhando, o que empurra o jogador para a briga.
- **Cancelamentos**: a regra comum é "golpe fraco cancela em mais forte, e qualquer golpe cancela em skill". No Dungeon Fighter os cancelamentos são **liberados na progressão**, o que transforma "aprender a cancelar" em recompensa.
- **Modo despertado**: uma barra extra que, cheia, deixa o personagem mais forte por alguns segundos e muda alguns golpes.

## 4. Combo aéreo, lançamento, quique, derrubada e limite

| Peça | Como funciona nas referências |
|------|-------------------------------|
| **Lançador** | Um golpe específico (normalmente pra cima) tira o inimigo do chão. A partir dele o combo continua no ar. |
| **Combo aéreo** | O herói pula atrás e bate com Z no ar. Cada golpe segura o inimigo um pouco no ar. |
| **Quique** | Golpe que joga o inimigo no chão e ele quica de volta, dando mais uma janela de golpes. |
| **Derrubada** | Inimigo cai, fica um tempo no chão e levanta com um instante invulnerável. |
| **Limite de combo** | Elsword usa um **contador de derrubada** por inimigo: cada golpe soma; no PvE o limite é perto de 20 acertos, e no acerto seguinte o inimigo cai. Depois o contador zera. Lançamentos verticais esticam esse limite um pouco. |
| **Firmeza de chefe** | Chefes têm um número de golpes que aguentam antes de ficar com **superarmadura** (param de reagir por um tempo). Isso impede travar um chefe para sempre. |

Num jogo coop de 4 isso é ainda mais importante: sem limite, 4 jogadores prendem qualquer inimigo no ar para sempre.

## 5. Progressão e desbloqueio de golpes

- **Grand Chase**: skills compradas numa árvore por nível; troca de classe abre combos novos.
- **Elsword**: troca de classe em etapas, cada uma com skills e às vezes ramos novos de combo; pontos de skill sobem o nível de cada skill.
- **Dungeon Fighter**: subclasse cedo, "despertar" mais tarde com skill nova; pontos (SP) sobem skills e liberam cancelamentos.

**O que vale levar:** o básico (Z, pulo, corrida) vem pronto; o que é **técnica** (direcionais, cancelamentos, ramos extras) e o que é **poder** (níveis de skill) se compram. Isso já existe no Blightborn: a aba Combos da árvore tranca os direcionais até o 1º grau.

---

## 6. Proposta para o Blightborn

### 6.1 Esqueleto de comandos (igual para todos os heróis)

| # | Comando | Papel fixo em todo herói | Aurélio hoje |
|---|---------|--------------------------|--------------|
| 1 | Z, Z, Z | combo básico com fecho | ✅ `c.combo` (3 golpes) + giro de fecho (`combo_finishers`) |
| 2 | ↑ + Z | **lançador** (tira do chão) | ✅ `rising_cut` com `SkillKit.fell` |
| 3 | ↓ + Z | **golpe de chão** (crava, área, derruba) | ✅ `grave_stab` |
| 4 | ← ← / → → (no combo) | **reposição** (vira ou muda de lado batendo) | ✅ `side_cut` |
| 5 | correndo + Z | **investida** | ✅ `attack_run` |
| 6 | no ar + Z | golpe aéreo (emenda depois do lançador) | ✅ `attack_air` |
| 7 | no ar + ↓ + Z | **mergulho / quique** | ✅ `attack_down_air` (falta o quique) |
| 8 | **Z segurado** | **ASSINATURA do herói** (o comando que mais muda de um para outro) | ❌ não existe |
| 9 | A S D F | 4 skills em faixas (I a IV) | ✅ |

Regra: **o papel do comando é fixo, a forma é do herói.** "↑ + Z sempre lança", mas um herói lança na diagonal, outro gira, outro atira pra cima.

**Sobre o golpe em diagonal que você sugeriu:** não recomendo como comando novo do esqueleto. No teclado, ↑ + → + Z fica quase igual a ↑ + Z andando, e o jogador vai soltar o golpe errado. Melhor: a diagonal vira **a forma do ↑ + Z de um herói específico** (ex.: a lanceira abaixo). Dá a diagonal sem botão novo.

### 6.2 O comando de assinatura: Z segurado
Por que esse botão: não gasta tecla nova, não briga com os comandos existentes (apertar e soltar rápido continua sendo o combo) e todo jogador entende "segurar = algo especial" (era assim no Grand Chase antigo). Cada herói usa esse slot para a **mecânica exclusiva dele**, ligada a um **recurso próprio** mostrado na HUD perto da mana.

### 6.3 Regras de identidade (o "orçamento" de cada herói)
Para que trocar de herói mude o jogo sem virar bagunça:

1. **Mesmos 9 comandos** com o mesmo papel. Ninguém tem botão a mais.
2. **1 recurso próprio** (contador, carga, postura, munição). Ele muda o que o jogador faz a cada segundo.
3. **Até 2 quebras de regra** do esqueleto. Exemplos: "cancela golpe em esquiva", "anda enquanto bate", "não é derrubado no chão", "pode atacar de costas".
4. **1 pergunta de jogo** que o herói faz ao jogador. Aurélio: "quando eu gasto o calor?". Se o herói não tem uma pergunta, ele não tem identidade.
5. Continua valendo o **orçamento de 15 pontos** de [[Classes e Habilidades]].

### 6.4 Quatro arquétipos aplicados (heróis hipotéticos)

**A. Aurélio, o General (espada, fogo) — "o equilibrado que aquece"**
- Recurso: **Brasa**, 0 a 3. Cada golpe do combo que acerta aquece um pouco; o fecho do combo vale uma brasa inteira. Esfria sozinha se parar de bater.
- Z segurado (**Atiçar**): crava a lâmina e gasta as brasas. Com 1 = corte em chamas; com 3 = coluna de fogo que queima de verdade (hoje só a skill IV queima).
- Quebra de regra: o golpe de fecho cancela em esquiva (ninguém mais tem isso). Hoje o golpe pesado **não** cancela.
- Pergunta: "gasto a brasa agora ou junto 3?"

**B. Lanceira (alcance, diagonal) — "a que controla o espaço"**
- Combo de 4 estocadas longas e lentas; cada uma avança pouco e alcança longe.
- ↑ + Z = **estocada em diagonal pra cima** (a sua ideia do golpe diagonal mora aqui).
- No ar + ↓ + Z = **quique na lança**: acerta e ela salta de volta (ricochete), dá para ficar no ar.
- Z segurado (**Guarda**): postura parada. Se for atingida nela, apara e contra-ataca. Isso fecha a decisão antiga de "aparar só como mecânica de herói".
- Recurso: nenhum extra; a identidade é a postura.
- Quebra: não corre atacando (investida vira recuo com estocada).

**C. Malhador (marreta, terra) — "o que não para"**
- Combo de 2 golpes muito lentos e pesados. **Superarmadura** durante o golpe: não é interrompido nem derrubado no chão.
- Z segurado (**Carga**): 3 níveis de carga; o nível 3 racha o chão em linha.
- ↓ + Z = treme o chão e **lança os leves** (o lançador dele é por baixo, não por cima).
- Recurso: **Ímpeto**, sobe enquanto ele está apanhando sem cair; deixa a carga mais rápida.
- Quebra: a esquiva é um passo curto (ruim de fugir).
- Pergunta: "aguento apanhar para carregar?"

**D. Besteira (besta, veneno) — "a que joga de longe e gerencia munição"**
- Z atira virotes; **6 virotes** no pente (recurso próprio na HUD).
- ← ← / → → = **recuo atirando** (pula pra trás e dispara).
- ↓ + Z = planta uma armadilha no chão.
- Z segurado (**Recarregar**): recarrega parada; recarga perfeita (soltar no tempo certo) deixa o próximo virote atravessar.
- Quebra: atira de costas enquanto anda.
- Pergunta: "quando eu paro para recarregar?"

Note que nos 4 o **papel** de cada comando é o mesmo (↑ + Z sempre tira do chão, ↓ + Z sempre é golpe de chão), então o jogador troca de herói sem reaprender os botões, mas joga de outro jeito.

### 6.5 Sistema que falta para os combos aéreos: Peso no ar
Hoje há o peso fixo do inimigo (`Enemy.heft`, em `src/combat/displacement.gd`) e os deslocamentos `LIFT`, `HANG` e `SLAM`, mas **nenhum limite de combo**.
- **Carga de queda** por inimigo: cada acerto soma pontos (golpe leve 1, pesado 3, skill 5). Ao passar de ~20 no ar, o inimigo cai e **levanta invulnerável** (0,6 s). Zera depois da queda.
- **Lançar e quicar** somam mais que golpe comum; isso premia variar em vez de repetir.
- Em coop, a carga é **compartilhada** (os 4 jogadores enchem o mesmo contador).
- **Firmeza de chefe**: depois de X acertos em poucos segundos, o chefe fica com superarmadura por alguns segundos. Colosso e Mãe das Carcaças primeiro.
- **Quique**: novo tipo de deslocamento `BOUNCE` (vai ao chão e volta à altura do peito), ligado ao mergulho ↓ + Z no ar.

### 6.6 O que muda no Aurélio de hoje
| O que | Hoje | Proposta |
|------|------|----------|
| ↑ + Z no chão | só no meio do combo | manter. Funciona como lançador (já leva o inimigo junto). |
| ↓ + Z no ar | mergulho que acerta ao pousar | ganhar **quique** quando acerta inimigo no ar. |
| Z segurado | não existe | **Atiçar** (gasta Brasa). |
| Recurso próprio | só mana | **Brasa 0-3**, pequena, ao lado da mana. |
| Fogo | só a skill IV queima | Atiçar e skills com brasa queimam de verdade. |
| Fecho do combo | não cancela em esquiva | **cancela em esquiva** (quebra de regra dele). |
| Limite de combo | não há | Peso no ar compartilhado (vale para todos). |
| Árvore, aba Combos | direcionais trancados no grau 1 | Atiçar e o cancelamento do fecho entram na mesma aba. |

### 6.7 Ordem sugerida
1. **Peso no ar + quique** (base para todos, e o coop precisa).
2. **Z segurado + Brasa do Aurélio** (prova que o slot de assinatura funciona).
3. Definir os próximos heróis já escolhendo 1 recurso, até 2 quebras e a pergunta de cada um.

## Questões em aberto
- Z segurado conflita com quem segura Z esperando o combo seguir sozinho? Proposta: segurar > 0,35 s vira assinatura; toques curtos seguem o combo.
- Brasa esfria sozinha ou só ao sair de combate?
- Os nomes dos arquétipos (Lanceira, Malhador, Besteira) são só rótulos; os heróis de verdade são do Italo.
- Números todos provisórios.

## Fontes
- Elsword, combos e corrida/pulo de corrida: [elwiki — Combos](https://elwiki.net/w/Combos); lista de comandos (japonês): [wikiwiki.jp — Elsword](https://wikiwiki.jp/ersword/%E3%82%A8%E3%83%89/%E3%82%B3%E3%83%B3%E3%83%9C)
- Elsword, faixas de MP e slot da suprema: [elwiki — Skills](https://elwiki.net/w/Skills), [Wikipedia — Elsword](https://en.wikipedia.org/wiki/Elsword)
- Elsword, sistemas exclusivos por personagem: [elwiki — Dynamo Point System](https://elwiki.net/w/Dynamo_Point_System/es), [Gameforge — personagens](https://gameforge.com/en-GB/games/elsword-characters.html)
- Elsword, contador de derrubada e firmeza de chefe: [elwiki — Stoic Thresholds](https://elwiki.net/w/Stoic_Thresholds) e página de Knockdown counter do elwiki (números da comunidade, podem ter mudado)
- Grand Chase, barras de MP, teclas A S D F e recargas: [Grand Chase Wiki — Action-Mana Point System](https://grandchase.fandom.com/wiki/Action-Mana_Point_System); controles: [StrategyWiki — Grand Chase](https://strategywiki.org/wiki/Grand_Chase/Gameplay), [defkey — atalhos](https://defkey.com/grand-chase-shortcuts)
- Lost Saga: [Lost Saga guide](https://www.cyberly.org/game-cheats/pc-walkthroughs/lost-saga-guide.html), [Daily Collegian](https://dailycollegian.com/2010/10/is-lost-saga-like-super-smash-brothers-brawl)
- Brawlhalla, golpes iguais por arma e assinaturas por lutador: [Brawlhalla Wiki — Weapons](https://brawlhalla.wiki.gg/wiki/Weapons), [Unused Content/Signature Attacks](https://brawlhalla.wiki.gg/wiki/Unused_Content/Signature_Attacks)
- Dungeon Fighter, despertar e progressão: [Engadget (2010)](https://www.engadget.com/2010-04-23-dungeon-fighter-online-introduces-awakening-subclass-options.html), [DNF Duel — Giant Bomb](https://giantbomb.com/wiki/Games/DNF_Duel)

## Relacionados
- [[Classes e Habilidades]]
- [[Maquina de Estados do Heroi]]
- [[Deslocamento de Inimigos]]
- [[Niveis e Arvore de Habilidades]]
- [[Sistemas - Indice]]
