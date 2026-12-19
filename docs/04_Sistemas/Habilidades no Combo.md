---
tags: [blightborn, sistema, combate]
status: rascunho
---

# Habilidades no Combo

> [!summary] Resumo
> As habilidades A S D F deixam de ser quatro ataques soltos em tamanhos e viram **peças de combo**: A abre, S emenda, D fecha e F é a Suprema (a bomba, uma ultimate à parte do combo). As peças saem no chão e no ar, cancelam golpe que acertou e valem uma vez por combo.
> **Camada:** núcleo · **Prioridade:** cap. 1 · **Depende de:** [[Combate Aereo]], [[Classes e Habilidades]], [[Deslocamento de Inimigos]], [[Assinatura e Brasa]]

**Estado:** protótipo na main desde 2026-12-18 (PR 24), só no Aurélio. As três peças têm animação e efeito próprios desde a segunda leva (ver Visual e som); o Italo sentiu no .exe e pediu o F fora do combo. Ligado por `General.COMBO_KIT` (`src/actors/heroes/roster/classes/general.gd`); falso devolve o kit antigo. Todos os números são provisórios.

## Visão geral

Pedido do Italo em 2026-12-18: as habilidades estavam "perdidas", presas à ideia de RPG, sem combar com nada. Ele quer que o jogo mantenha a essência de RPG (exploração, mapas, fases, coop) e que o **combate** vire jogo de luta estilo MUGEN. No card ele escolheu **3 peças de combo + Suprema**.

O que o código mostrava: as quatro habilidades eram a mesma coisa em tamanhos (escada I a IV), todas encerravam o combo (não cancelavam nada e arremessavam o alvo), só saíam no chão, e o Forte já fazia o papel de duas delas (o arrastão é o Corte de Passagem, o giro é a Meia-Lua).

A solução dá a cada casa **um papel fixo no combo**, igual para todo herói; o que muda de herói para herói é como ele cumpre o papel. Reforça o pilar 1 (combate técnico: a ordem e a hora de gastar cada peça é a decisão) e o pilar 3 (o kit conta quem é o herói). Ver [[Pilares de Design]].

Como outros jogos fazem (pesquisa de 2026-12-18): DNF Duel (habilidade num botão, gasta mana, cancela do golpe normal), Granblue Versus Rising (habilidade num botão com recarga própria), Elsword (Ativa curta que emenda x Especial que fecha x Hiper que é a bomba), Grand Chase (barras 1 a 3 + a quarta), Dragon Ball FighterZ (o Vanish: some, reaparece no alvo e relança) e Guilty Gear (Roman Cancel devolve os recursos do combo).

## Fantasia do jogador

Abrir de longe, trazer o bicho, lançar, subir junto, sumir em cinza e reaparecer em cima dele quando ele já ia cair, e fechar com um golpe que é tão grande quanto o combo foi bom. A habilidade é a vírgula e o ponto final do combo, não um intervalo nele.

## Regras

### Regras centrais

1. **Papéis** (`SkillData.role`): `OPEN` (A, abre), `EXTEND` (S, emenda), `FINISH` (D, fecha), `ULTIMATE` (F, Suprema). Os três primeiros são "peças de combo" (`SkillData.is_combo_piece`).
2. **Escada de cancelamento:** Z → Forte → peça de combo. Golpe que acertou cancela para a peça, nunca o contrário. A Suprema fica **fora** da escada: é uma ultimate à parte, sai inteira com a carga e nenhuma peça cancela nela (decisão do Italo em 2026-12-18, depois de jogar: "o F ficou meio perdido no combo, pode ser só uma ultimate mesmo"). O motor ainda sabe encaixar uma Suprema no combo, para um herói futuro que queira: `SkillData.chains` (com `combo_skip` para pular a carga).
3. **Abrir e Emendar devolvem o controle** (`hands_back`): se acertaram, a recuperação pode ser cortada por Z, Forte, pulo ou outra habilidade. **Fechar** e a **Suprema** encerram e nada as corta.
4. **Chão e ar:** toda peça tem forma de chão e de ar (`air_form`, `ground_form`). No ar o herói paira enquanto ela dura (`SkillState.HOVER_GRAVITY`).
5. **No ar sem combo:** uma habilidade por pulo (`Hero.air_skill_spent`). Com o combo conectado (já acertou alguém, `ComboMeter.connected`) essa trava não vale. É o que impede "pular e soltar tudo".
6. **Uma vez por combo** (`once_per_combo`, `per_combo`): no lugar da recarga em segundos. A casa volta quando o combo fecha (`ComboMeter.HOLD` s sem acertar).
7. **Custo:** cada peça custa um quarto da mana (`General.PIECE_COST`); a Suprema, a barra toda (`SkillData.TIER_COST[3]`) e segue com a recarga dela.
8. **Fechar rende pela nota do combo** (`by_grade`, `SkillData.for_grade`): a versão que sai depende da nota na hora do aperto.
9. **Nível dá propriedade, não duração:** os 3 níveis de cada peça mudam o que ela faz (queimar, pegar caído, valer duas vezes), não o tempo de encenação.
10. **Invulnerável durante a habilidade** continua valendo (decisão de 2026-12-04, ver [[Classes e Habilidades]]).
11. A Suprema (F) segue só de chão: no ar, com golpe conectado, ele mergulha e ela sai no pouso (`HeroState.try_skill_dive`).

### O kit do Aurélio (nomes provisórios)

| Tecla | Papel | Nome | O que faz | Nível 2 | Nível 3 |
|---|---|---|---|---|---|
| A | Abrir | **Contrafogo** | Lança um gancho de fogo preso a uma corrente de brasa; ele atravessa a fila e o Aurélio arranca de volta, trazendo quem o gancho tocou para a frente dele, em pé e tonto. No ar, traz o alvo para a altura dele. Alvo pesado demais (Colosso, chefe): é o Aurélio que desliza até ele. | Quem é puxado chega queimando | Sai para os dois lados |
| S | Emendar | **Passo de Cinza** | Some em cinza, reaparece colado no último inimigo acertado e sobe um corte que relança. Os Fortes de "uma vez por combo" e o salto no ar voltam. Não pesa no limite do ar. | O corte tira do chão até quem está caído | Vale duas vezes por combo |
| D | Fechar | **Sete Covas** | Cortes segurando o alvo, e o último crava no chão e estoura em volta (o alvo vira a bomba para quem está perto). Cortes, dano e alcance pela nota. No ar: corta no alto, desce cravando e estoura no pouso. | Estouro 30% maior | Libera a versão da nota S |
| F | Suprema | **Pira da Vila** | A mesma de antes do kit novo, inteira e com a carga. Não entra no combo (`chains` falso). | (como hoje) | (como hoje) |

Saíram do kit: Corte de Passagem e Meia-Lua (o arrastão e o giro do Forte já fazem os dois). O código antigo fica guardado atrás de `COMBO_KIT`.

### Estados e transições

| Estado | Entra quando | Sai quando | Vai para |
|---|---|---|---|
| Combo fechado | 1,6 s sem acertar | Um golpe acerta | Combo aberto |
| Combo aberto | Um golpe acerta | 1,6 s sem acertar | Combo fechado (casas e nota zeram) |
| Skill (Abrir/Emendar) | Tecla aceita (chão, ar, ou cancelando golpe que acertou) | Acertou + tecla na recuperação, ou fim das batidas | Attack, Jump, outra Skill, ou Idle/Fall |
| Skill (Fechar) | Idem | Fim das batidas | Idle |
| Skill (Suprema) | Tecla aceita no chão | Fim das batidas | Idle |

### Interações com outros sistemas

- **[[Combate Aereo]]**: usa o "cancelar no acerto" e os Fortes de uma vez por combo (`Hero.combo_spent`); o Passo de Cinza zera essa lista.
- **[[Deslocamento de Inimigos]]**: dois campos novos em `Displacement`: `level` (o arrastado vem para a altura de quem arrasta) e `stun` (solto no chão, fica tonto em pé). `PULL` passou a respeitar `follow_height`.
- **[[Assinatura e Brasa]]**: o Fecho devolve Brasa (`ember_gain`).
- **HUD**: casa riscada = já saiu neste combo; a casa do Fecho mostra a nota (`src/ui/hud/skill_bar.gd`). O contador do Pátio de Treino lê a nota do herói.
- **Rede**: o combo (`ComboMeter`) é do herói e entra no `save_state/load_state` do replay do cliente. O teleporte do Passo de Cinza depende da posição do alvo, que o cliente só conhece interpolada: pode dar correção pequena no online. **Não testado em rede.**

## Fórmulas

**pontos do combo** = acertos + VARIETY × golpes_diferentes

| Variável | Tipo | Faixa | Origem | O que é |
|---|---|---|---|---|
| acertos | int | 0 a ~60 | calculado (`ComboMeter.hits`) | Acertos desde que o combo abriu |
| golpes_diferentes | int | 0 a ~20 | calculado (`ComboMeter.moves`) | Ids de golpe e de habilidade distintos no combo |
| VARIETY | int | 2 | código (`ComboMeter.VARIETY`) | Pontos por golpe diferente |

**Saída:** 0 a ~100. Sem teto no código; quem limita é o limite de golpes no ar por inimigo (20) e o alvo morrer.
**Exemplo:** rota de teste (A, Z, Forte, pulo, Z Z Z, Forte, S, Z Z, D) chega em 9 acertos e 8 golpes diferentes na hora do D: 9 + 2 × 8 = 25, nota A (a Sete Covas sai com 5 cortes). Os acertos da própria Sete Covas levam o combo a 18 acertos e 12 golpes diferentes: 42, nota S.
**Limites testados:** 0 acertos = 0 pontos (sem nota). Só Z repetido 34 vezes (3 golpes diferentes) = 40, nota S: bater igual também chega na S, só demora o triplo. VARIETY 0 = só conta acerto.

**nota** = maior faixa cujo mínimo ≤ pontos

| Nota | Mínimo de pontos | Origem |
|---|---|---|
| sem nota | 0 | |
| C | 6 | `ComboMeter.GRADE_POINTS` |
| B | 14 | |
| A | 24 | |
| S | 34 | |

**dano da Sete Covas** = entrada + cortes × dano_do_corte + cravada + estouro

| Nota | Cortes | Cravada | Estouro | Alcance do estouro (px) | Total no alvo | Brasa devolvida |
|---|---|---|---|---|---|---|
| sem nota | 2 | 26 | 8 | 34 | 62 | 0 |
| C | 3 | 30 | 10 | 34 | 77 | 0 |
| B | 4 | 36 | 16 | 52 | 98 | 0,5 |
| A | 5 | 42 | 24 | 72 | 121 | 1 |
| S | 6 | 50 | 36 | 100 | 160 | 1 |

| Variável | Tipo | Faixa | Origem | O que é |
|---|---|---|---|---|
| entrada | int | 10 | código (`General._graves`) | O golpe que agarra |
| dano_do_corte | int | 9 | código | Cada corte segurando o alvo |
| cortes, cravada, estouro, alcance | int/float | tabela | código (`General._graves`) | Pela nota |

**Saída:** 62 a 160 no alvo principal; quem está em volta leva só o estouro (8 a 36) e queima.
**Exemplo:** nota A = 10 + 5 × 9 + 42 + 24 = 121.
**Limites testados:** sem combo nenhum sai a de 62 (pior que três Z, de propósito: fechar sem combo é desperdício). Antes do nível 3 a nota S solta a versão A (121). Com as Brasas queimadas o dano ainda ganha os +10% por brasa da assinatura.

## Casos-limite

- **Se** A, S ou D é apertado no ar sem ter acertado ninguém no pulo e outra habilidade já saiu nesse pulo: a casa pisca vermelho e nada é gasto.
- **Se** a peça já saiu neste combo: casa pisca vermelho, nada é gasto.
- **Se** o Passo de Cinza sai sem alvo no combo (ou o alvo está a mais de `CHASE_REACH` 420 px, ou morreu): ele não teleporta; é só um passo curto com o corte que sobe.
- **Se** há parede entre ele e o ponto de chegada do Passo de Cinza: tenta o outro lado do alvo; se também não dá, não teleporta.
- **Se** o Contrafogo pega um alvo que não pode ser puxado (peso): o alvo fica, e o Aurélio desliza até ele na recuperação (`ZIP_SPEED` 520 px/s, no máximo `ZIP_TIMEOUT` 0,6 s).
- **Se** o Contrafogo erra: recuperação inteira (0,30 s), sem cancelar. A casa conta como usada até o "combo" de 1,6 s fechar.
- **Se** a nota muda no meio da Sete Covas: vale a versão do aperto.
- **Se** a Sete Covas de ar não acha chão em `LAND_TIMEOUT` 0,8 s: o fecho sai onde ele estiver.
- **Se** o alvo morre no meio do combo: o combo segue vivo (é do herói, não do alvo); o Passo de Cinza perde o alvo.
- **Se** dois jogadores batem no mesmo alvo: cada um tem a própria nota e as próprias casas.
- **Laço a vigiar:** combo bom → Fecho nota A/S → 1 Brasa → golpes +10% → combo melhor. O que segura: mana (um quarto por peça, só enche batendo) e o limite de golpes no ar. Ver Decisões pendentes.

## Dependências

| Sistema | Direção | Forte/fraca | O que passa |
|---|---|---|---|
| [[Combate Aereo]] | depende de | forte | Cancelar no acerto, Fortes por combo, corrente aérea, limite no ar |
| [[Classes e Habilidades]] | substitui parte | forte | Escada I a IV e recarga por degrau deixam de valer para as peças |
| [[Deslocamento de Inimigos]] | depende de | forte | PULL, CARRY, SLAM, LIFT; campos `level` e `stun` |
| [[Assinatura e Brasa]] | alimenta | fraca | Brasa devolvida pelo Fecho |
| [[Niveis e Arvore de Habilidades]] | alimenta | fraca | 3 níveis por peça (propriedades) |
| HUD | alimenta | fraca | Casa riscada, nota no Fecho |

## Parâmetros ajustáveis

Todos são `const` no código hoje (nenhum em `.tres`).

| Parâmetro | Valor atual | Faixa segura | Se alto demais | Se baixo demais | Onde |
|---|---|---|---|---|---|
| Tempo para o combo fechar | 1,6 s | 1,0 a 2,5 | Casa demora a voltar; nota não zera | Combo fecha no meio de um pulo | `ComboMeter.HOLD` |
| Pontos por golpe diferente | 2 | 1 a 4 | Nota S com 8 golpes | Misturar não compensa | `ComboMeter.VARIETY` |
| Mínimo das notas | 6 / 14 / 24 / 34 | S entre 28 e 45 | Ninguém vê a S | Toda Sete Covas é a S | `ComboMeter.GRADE_POINTS` |
| Custo da peça | 25 de mana | 15 a 35 | Um combo completo seca a barra | Mana deixa de ser decisão | `General.PIECE_COST` |
| Puxão do Contrafogo | 560 px/s, 0,6 s, tonto 0,7 s | tonto 0,4 a 1,0 | Abertura de graça de qualquer lugar | Não dá tempo de emendar o Z | `General._backdraft_form` |
| Alcance do Contrafogo | 215 px | 150 a 260 | Puxa a sala inteira | Vira golpe de perto | idem |
| Relançar do Passo de Cinza | 420 chão / 250 ar | ar 200 a 300 | Alvo passa por cima dele | Cai antes do Z | `General._ash_step_form` |
| Alcance do teleporte | 420 px | 250 a 500 | Atravessa a sala | Não alcança o lançado | `SkillState.CHASE_REACH` |
| Usos do Passo por combo | 1 (2 no nível 3) | 1 a 2 | Combo sem fim | — | `SkillData.per_combo` |
| Gravidade pairando | 0,2 | 0,1 a 0,4 | Cai no meio da habilidade | Flutua | `SkillState.HOVER_GRAVITY` |

Interagem: custo da peça × mínimo das notas (quanto de mana um combo S devolve batendo) e usos do Passo × limite de golpes no ar.

## Visual e som

Cada peça tem animação e efeito **próprios** desde 2026-12-18 (pedido do Italo depois de jogar o protótipo). Animações: PixelLab com **16 desenhos por geração** (`tools/art/gen_combo_moves.py` → `import_combo_moves.py` → `pack_frames.py` → `gen_blade_fire.py`); a primeira leva tinha 8 e foi refeita no mesmo dia (ver **Fluidez** abaixo). Efeitos: folhas lisas em cinza de `tools/art/gen_smooth_fx.py`, pintadas pela rampa do elemento (ver [[Efeitos por Elemento]]).

| Peça | Animação | Efeito |
|---|---|---|
| A · Contrafogo | `skill_backdraft` (arma por cima do ombro, lança como quem joga uma corrente com gancho, segura o braço esticado, agarra com as duas mãos e arranca para trás com o corpo todo) e `skill_backdraft_air` (no ar a lâmina dá uma volta de laço antes de lançar) | O gancho é uma meia-lua pequena voando na ponta de uma **corrente de brasa** que sai da lâmina (`fire_backdraft`; `FireTether`, folha `smooth_tether`): solta e ondulando enquanto voa. Quando pega alguém, a corrente estica de uma vez da lâmina até o alvo e a meia-lua, virada, abraça o alvo por trás até ele chegar (`BackdraftFx`). No nível 3 o gancho das costas sai do peito |
| S · Passo de Cinza | `skill_ash_step` (agacha com a lâmina atrás e sobe num arco só, do chão até acima da cabeça; paira, pousa e assenta) e `skill_ash_step_air` | Onde ele some fica o vulto se desfazendo em cinza (`AshGhostFx`) e um sopro (`smooth_ash_puff`); onde reaparece sobe uma presa curva de fogo (`fire_ash_fang`, `smooth_ash_fang`) |
| D · Sete Covas | cortes `skill_graves_cut_a`/`_b` (no ar `_air_a`/`_air_b`): metades de um mesmo movimento em oito, o fim de um corte é o começo do outro; e o fecho `skill_graves_end` (gira a espada, ergue, crava e ajoelha com a capa assentando) | No fecho o chão abre covas em leque, de dentro para fora, uma labareda por cova (`fire_graves`, `smooth_grave_fang`): de 3 a 7 covas, conforme o alcance do estouro |

Regras de desenho que valeram aqui: rastro **reto** de lâmina não deve acender (vira uma barra de fogo atravessando o herói; `gen_blade_fire.COLD` lista os quadros que ficam frios, hoje nenhum); rastro gordo de corte esfria para dentro em vez de virar uma chapa amarela lisa (`FAT_COOL`, vale também para os Fortes); fogo opaco sempre atrás dos atores.

### Fluidez (regra para todo herói)

Pedido do Italo em 2026-12-18, depois de jogar a primeira leva: o Contrafogo "não dá a impressão de que vai puxar", o Passo de Cinza "não parece liso e fluido" e a Sete Covas "parece mais slides do que movimentos". E a regra: **"fluidez é a palavra", para todos os movimentos e golpes especiais, de todos os personagens que vierem.**

O que estava errado e o que passa a valer:

- **O jogo só mostrava o começo da animação.** Animação de habilidade rodava no fps da folha (8 por segundo), sem olhar o tempo do golpe: num corte de 0,13 s aparecia **um** desenho; no Contrafogo, 4 de 7. Agora a animação marcada com `"beat": true` no `meta.json` segue as fases da batida, igual aos golpes Z e X (`ActorSheet.follows_beat`, `HeroSpriteVisual._follows_beat`): todos os desenhos aparecem, cada fase estica ou encolhe os dela. Toda animação de habilidade nova entra marcada (o `import_combo_moves.py` marca sozinho as `skill_*`).
- **16 desenhos por geração, não 8** (`animate-pixminimax` aceita de 4 a 40, de 4 em 4; custa a mesma geração). Dá para ter antecipação, o rastro em dois ou três desenhos e a volta do corpo.
- **Um golpe emenda no outro**: golpes em sequência saem de uma geração só, em laço (primeiro e último quadro iguais), e são cortados em metades. Assim o fim de um corte é o começo do próximo.
- **O gesto tem de contar o que o golpe faz.** Puxar tem de parecer puxar: antecipação, algo visível ligando quem puxa a quem é puxado (a corrente), e o corpo indo para trás na hora do tranco. Cortar reto e o alvo vir "sozinho" não lê.
- Toda animação nova passa pela conferência quadro a quadro no jogo (`combo_routes.gd --shots=PASTA --shots-step=1` ou `vfx_shots.gd ... 1`, com `[ar]` para a forma aérea) antes de ser mostrada.

Ainda **emprestado**: a entrada da Sete Covas (corrida e risco do cometa) e o mergulho final dela no ar. Os sons do Contrafogo, do Passo de Cinza e da parada da Suprema vieram na 14ª leva (`art_src/audio/sons14.json`). O Italo ouviu as opções na página dos sons e escolheu os números em 2026-12-19 (`Sfx.CHOSEN`). A Sete Covas fica com os sons que ele já tinha aprovado.

| Onde | Som | Quem toca | Versão escolhida |
|---|---|---|---|
| Contrafogo: lançar o gancho | `chain_cast` | o efeito `fire_backdraft` (`SkillSounds`) | nº 2 |
| Contrafogo: o tranco | `chain_yank` | `HeroFeedback.pulled`, uma vez por lançamento | nº 6 |
| Passo de Cinza: sumir | `ash_vanish` | `HeroFeedback.vanished` | nº 2 (de 6: duas saíram mudas do modelo e foram descartadas) |
| Passo de Cinza: corte que sobe | `ash_rise` | o efeito `fire_ash_fang` | nº 7 |
| Parada da Suprema: clarão | `super_flash` | `HeroFeedback._ultimate_pause` | nº 4 |
| Parada da Suprema: o ar sendo puxado | `super_inhale` | `HeroFeedback._ultimate_pause`, junto do clarão e mais baixo | nº 2 |

Ele mandou número para os dois sons da parada; li como "os dois juntos" (o ar puxado por baixo, o clarão por cima). Se a ideia era só um, é tirar uma linha.

### Ícones

Contrafogo e Passo de Cinza têm ícone próprio desde 2026-12-18 (`assets/ui/skills/backdraft.png` e `ash_step.png`): gancho de ferro numa corrente de brasa em volta, e uma chama que sobe torcida da cinza com a lâmina atrás. Saíram do PixelLab (`generate-image-v2` a 32 px com o símbolo da Meia-Lua como estilo; 64 variações por pedido, 10 gerações cada) e passam pelo fundo padrão de `tools/art/skill_icons.py`. As variações que ficaram em segundo lugar estão em `tools/art/pixellab_raw/skill_icons/`.

### Parada da Suprema

Pedido do Italo em 2026-12-18 ("parada de tela no F, estilo super de jogo de luta"). Quando a Suprema é aceita:

- o cenário apaga quase todo (`Vfx.superpause` → `StageDim` a 0,9, entra em 0,04 s e volta em 0,2 s);
- todo mundo **congela no desenho**, menos quem soltou (`GameFeel.superpause(segundos, estrela)`); é só visual, a simulação não para, então vale igual sozinho e online;
- um clarão em cruz com um anel que fecha abre na lâmina erguida (`smooth_super_spark`, pintado pelo elemento do herói);
- a câmera dá um tranco de zoom (`GameFeel.punch`, `SideCamera.punch`).

Dura `HeroFeedback.ULTIMATE_PAUSE` (0,42 s) e cabe **dentro** da carga que a Pira da Vila já tinha (0,60 s; 0,90 s no nível 3): não alonga nem atrasa o golpe. O clarão todo mundo na sala vê; apagar a tela, congelar e o tranco de zoom só acontecem na tela de quem soltou (a Suprema dos outros não pode parar a minha tela). A faixa com o retrato e o nome da habilidade já existia e segue igual. Som: `super_inhale` + `super_flash` (ver a tabela de sons acima). De quebra, a concentração da Suprema saía em riscos cinza, sem a cor do elemento (ela não acende a lâmina, então o efeito ficava sem rampa); agora toda habilidade que carrega fogo pinta a concentração (`HeroFeedback._fiery`).

## Sensação (game feel)

- Abrir e Emendar são curtas: Contrafogo 0,07 + 0,10 + 0,30 s; Passo de Cinza 0,05 + 0,10 + 0,20 s. Acertou, a recuperação corta.
- O teleporte é instantâneo (sem quadro de viagem): some, reaparece, corta.
- O Fecho é o único lugar onde a encenação cresce (nota S: escurece e segura a lâmina 0,45 s antes do último corte, só no chão).
- Não mexe no tempo dos golpes Z e X nem na folga de emenda (o Italo pediu para manter).

## Critérios de aceite

- **DADO** a Carcaça a ~200 px, **QUANDO** aperta A, **ENTÃO** ela chega a menos de 30 px, tonta, e o Z conecta. `[auto]` `combo_skills.gd --case=open`
- **DADO** o herói no ar, **QUANDO** aperta A, **ENTÃO** sai a forma de ar, ele paira (varia menos de 15 px) e o alvo sobe até ele. `[auto]` `--case=openair`
- **DADO** um combo com Forte gasto e o alvo lançado, **QUANDO** aperta S, **ENTÃO** ele reaparece colado no alvo, o alvo é relançado e os Fortes voltam. `[auto]` `--case=extend`
- **DADO** a nota 0 a 4, **QUANDO** aperta D, **ENTÃO** sai a versão da nota, o alvo termina cravado e as notas B, A e S devolvem Brasa. `[auto]` `--case=finish`, `--case=finishair`
- **DADO** uma peça já usada no combo, **QUANDO** aperta de novo, **ENTÃO** é negada sem gastar mana e volta quando o combo fecha. `[auto]` `--case=once`
- **DADO** o herói no ar sem ter acertado ninguém, **QUANDO** aperta A e depois S, **ENTÃO** só a primeira sai. `[auto]` `--case=airspam`
- **DADO** a Sete Covas acertando, **QUANDO** aperta F, **ENTÃO** o Fecho não é cortado; depois dele, o F sai inteiro, com a carga. `[auto]` `--case=ultimate`
- **DADO** o Pátio de Treino, **QUANDO** roda a rota A, Z, X, ↑, Z Z Z, X, S, Z Z, D, **ENTÃO** as três peças saem, o D sai na nota A e o combo termina na S. `[auto]` `combo_routes.gd --route=kit`
- **DADO** um jogador no .exe, **QUANDO** tenta a rota na mão, **ENTÃO** consegue sem ler doc, e a casa riscada e a nota no D se entendem sozinhas. `[jogando]`
- **DADO** duas pessoas online, **QUANDO** uma usa o Passo de Cinza num alvo que a outra está batendo, **ENTÃO** ele chega no alvo sem correção visível. `[jogando]` (não testado)

## Decisões pendentes

Escolhas do Italo, com a recomendação:

1. **Tirar a recarga em segundos das peças** (fica só "uma vez por combo" + mana). Recomendo: sim, já está assim no protótipo.
2. **Aposentar Corte de Passagem e Meia-Lua** como habilidades. Recomendo: sim; o Forte já faz os dois.
3. **Nomes**: Contrafogo e Passo de Cinza são provisórios meus.
4. **Passo de Cinza duas vezes por combo no nível 3**. Recomendo testar jogando: é o que mais pode deixar o combo longo demais.
5. **Brasa devolvida pelo Fecho** (0,5 na B, 1 na A e na S). Recomendo manter e medir: três combos bons já dão o F despertado.
6. **Nota do combo fora do Pátio de Treino**: hoje só aparece na casa do D. Recomendo mostrar o contador pequeno em qualquer sala quando passar de 5 acertos.
7. ~~Animações próprias no PixelLab para as três peças~~: feito em 2026-12-18 a pedido dele e refeito no mesmo dia com 16 desenhos (ele achou a primeira leva dura). Falta ele ver a segunda.
8. ~~Ícone próprio do Contrafogo e do Passo de Cinza~~: feito em 2026-12-18. ~~Sons próprios~~: escolhidos por ele em 2026-12-19.
9. ~~"Parada" de ultimate no F~~: feita em 2026-12-18 a pedido dele (ver **Parada da Suprema**). Falta ele ver jogando; os números (0,42 s, zoom 1,3, tela a 0,9) são proposta.
10. **Nível 3 do Contrafogo** ("sai para os dois lados"): com corrente e gancho fica estranho lançar para as costas. Recomendo trocar por "o gancho pega mais um" ou "quem é puxado chega lançado no ar"; hoje segue os dois lados, com a corrente das costas saindo do peito.
11. **Segurar a pose até o gancho pegar** (como a lança do Scorpion: lança, espera o tranco, arranca). Hoje o arranque sai no tempo fixo do golpe; de longe o alvo começa a vir quando o corpo já está voltando. Recomendo testar: é só desenho, não muda o tempo do combo.
12. **Passar a mesma régua no F e nas animações antigas** (as do kit antigo e do F ainda rodam no fps da folha). Recomendo só quando ele pedir: o F foi aprovado como está. Os quatro golpes fortes que eram emprestados (giro, corte que sobe, estaca, 1º corte no ar) ganharam animação própria em 2026-12-18, ver [[Combate Aereo]].
13. **Faixa do nome por cima da parada**: hoje a faixa "Pira da Vila" entra junto com a tela apagada. Jogos de luta costumam mostrar o retrato grande atravessando a tela nesse instante. Recomendo testar um retrato grande do Aurélio quando o Italo tiver o retrato definitivo.

## Questões em aberto

- Passo de Cinza no online: quanto o teleporte corrige com atraso real?
- Inimigos grandes (Colosso, chefes): o Contrafogo leva o herói até eles, mas Passo de Cinza e Sete Covas não lançam nem cravam. Falta a regra de firmeza de chefe (ver [[Combate Aereo]], "próximos").
- Combo em dupla no coop: as peças de um jogador deveriam abrir janela para o outro?
- A rota nova ainda não passou no robô de "mão de gente" (ele só existe no ramo da folga de tempo, que não foi para a main).

## Relacionados

- [[Sistemas - Indice]]
- [[Combate Aereo]]
- [[Classes e Habilidades]]
- [[Deslocamento de Inimigos]]
- [[Assinatura e Brasa]]
- [[Gramatica de Combos e Identidade dos Herois]]
- [[Efeitos por Elemento]]
