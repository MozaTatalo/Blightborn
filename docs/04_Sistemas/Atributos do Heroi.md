---
tags: [blightborn, sistemas, combate, progressao]
status: em-progresso
---

# Atributos do herói

Pedido do Italo em 2026-12-08: levantar todos os atributos que um personagem pode ter. Ele leu a proposta e **fechou a lista em 2026-12-08**: só **9 atributos** podem subir (por armadura, acessório, arma ou nível/árvore). **Todo o resto fica fixo**, sem bônus nem penalidade. Nada disso está implementado ainda. Números de exemplo são provisórios.

## Decisão do Italo: o que pode subir

| # | Atributo | O que faz | Tipo |
|---|---|---|---|
| 1 | **Vida Máxima** | vida total | número |
| 2 | **Dano de Ataque** | dano de todos os golpes do Z (combo, direcionais, mergulho, Z segurado) | número |
| 3 | **Dano Especial** | dano das 4 habilidades (A S D F) | número |
| 4 | **Chance Crítica** | chance de crítico em tudo (Ataque e Especial) | % |
| 5 | **Dano Crítico** | quanto o crítico multiplica o dano | % |
| 6 | **Defesa** | diminui o dano de tudo que ele recebe | número |
| 7 | **Ganho de Mana** | mana ganha batendo | % |
| 8 | **Cooldown** | tempo de recarga das habilidades | % |
| 9 | **Recuperação de HP** | vida que volta sozinha com o tempo | % |

**Fixo para sempre** (não sobe nem desce): velocidade de andar, pulo, esquiva (recarga, alcance, janela), invulnerabilidade depois de apanhar, alcance da arma, empurrão, ganho de Brasa, mana máxima, ataduras por saída, cura da atadura, resistências, cinzas a mais, sorte.

## Como cada um funciona (proposta de regra, aguardando ok)

1. **Vida Máxima**: soma direto (Aurélio base 100).
2. **Dano de Ataque / Dano Especial como número**: o número da ficha é a base, e cada golpe tem um **peso** próprio (escondido). Ex.: Dano de Ataque 10 → 1º corte 80% = 8, 2º 100% = 10, pesado 180% = 18. Sem isso, "+5 de dano" daria +60% no corte fraco e +3% no golpe de 220 da Pira, e habilidade de muitas batidas pequenas ficaria quebrada. Hoje os golpes já têm dano fixo (8, 10, 18; habilidades de 8 a 220), então os pesos saem direto desses números.
3. **Chance Crítica**: começa em **5%** e **não tem teto** (Italo, 2026-12-08: pode e deve passar de 100%). Acima de 100% (✅ Italo, 2026-12-08) todo golpe é crítico e o excedente vira chance de **crítico de 2º nível**, com cor e número próprios. Ex.: 130% = sempre crítico + 30% de chance de 2º nível. Proposta de conta: o 2º nível aplica o Dano Crítico duas vezes (base 1,5 × 1,5 = 2,25x; no máximo 2 × 2 = 4x). A mesma regra pode seguir para 3º nível acima de 200%.
4. **Dano Crítico** (✅ Italo, 2026-12-08: no máximo 100%): é o **bônus** do crítico. Começa em **+50%** (crítico = 1,5x) e vai até **+100%** (crítico = 2x).
5. **Defesa como número** (✅ aprovado pelo Italo): dano recebido × **100 / (100 + Defesa)**. 50 de Defesa = leva 67%; 100 = 50%; 300 = 25%. Nunca chega a zero (sem imunidade), e cada ponto vale um pouco menos que o anterior.
6. **Ganho de Mana**: % a mais sobre a mana por golpe. Sugiro teto +60%.
7. **Cooldown**: % a menos na recarga. **Teto 30%**: a mana já limita, e recarga muito baixa vira repetir habilidade sem parar.
8. **Recuperação de HP** (✅ aprovado pelo Italo, com a pausa): **% da vida máxima por segundo**, e **para por 5 s depois de levar dano**. Volta entre lutas, não no meio delas. Sem a pausa, a atadura (e a escassez do jogo) perde o sentido. Sugiro base 0 e teto 1%/s.

## ⏳ Pendências (o que falta o Italo decidir)

Cada item tem a minha sugestão. Responda pelo número.

1. **Peso de cada golpe no dano.** Com o mesmo Dano de Ataque, o corte fraco dá menos que o pesado. Sugestão: os pesos saem dos números de hoje: 1º corte 80%, 2º corte 100%, pesado 180%, corte de lado 110%, mergulho 120%. Nas habilidades, cada uma recebe o seu peso sobre o Dano Especial. Sem isso, um bônus fixo quebra as habilidades de muitas batidas.
2. **Teto do Cooldown.** Sugestão: 30%.
3. **Teto do Ganho de Mana.** Sugestão: +60%.
4. **Teto da Recuperação de HP.** Sugestão: 1% da vida por segundo, com pausa de 5 s depois de apanhar.
5. **Crítico na queimadura** (o dano que vai pingando). Sugestão: não, o crítico vale só para golpe direto.
6. **Crítico de 2º nível.** Sugestão: o Dano Crítico é aplicado duas vezes (de 2,25x a 4x). Existe um 3º nível acima de 200%? Sugestão: sim, com a mesma regra.
7. **O que cada nível dá** (1 a 80). Sugestão provisória: +5 de Vida, +1 de Dano de Ataque, +1 de Dano Especial e +1 de Defesa por nível. No nível 1: Vida 100, Ataque 10, Especial 10, Defesa 0, crítico 5%, dano crítico +50%. Crítico, mana, cooldown e recuperação vêm só de equipamento.
8. **Que atributo cada casa de equipamento dá.** Sugestão de atributo principal por casa: Arma = Dano de Ataque ou Dano Especial; Cabeça = Defesa; Corpo = Vida; Mãos = Chance Crítica; Pés = Recuperação de HP; Amuleto = Ganho de Mana ou Cooldown; Anel = Dano Crítico. Cada peça tem ainda 1 ou 2 atributos secundários sorteados entre os 9.
9. **Os inimigos crescem junto?** O nível sobe Ataque e Defesa, então os inimigos dos capítulos 2 e 3 precisam de mais vida e dano. Sugestão: cada capítulo tem uma faixa de nível, e os números dos inimigos são feitos para essa faixa.

✅ **Já decidido:** os 9 atributos; o resto fixo; a árvore só com destraves; Defesa em número com a fórmula; Recuperação com pausa; Chance Crítica sem teto (acima de 100% vira 2º nível); Dano Crítico até +100%.

## Árvore só com destraves (decisão do Italo, 2026-12-08)

A árvore **não dá mais atributo nenhum**. Os 9 atributos sobem só por **nível** (crescimento automático) e **equipamento**. Na árvore ficam só destraves: graus das habilidades, golpes direcionais, Quarto Golpe, Pulo Duplo.

Saem da árvore (pontos devolvidos): aba Atributos inteira (Vida, Ataque, Defesa), Investida Longa, Queda de Lâmina, Golpe de Misericórdia, Mãos Rápidas, Passo de Lado, Passo Largo, Teimosia, Preço de Sangue, Reflexo de Quem Sobrou, Brasa Guardada, Mão Firme, Recarga Curta, Primeira Brasa, Mais Brasa.

Consequência: o nível precisa dar Vida, Dano de Ataque, Dano Especial e Defesa sozinho a cada nível (curva a definir); crítico, mana, cooldown e recuperação vêm só de equipamento.

## O que já existe no código (main f2f4f53)

Tudo soma no `HeroStats` (`src/systems/progression/hero_stats.gd`). A árvore, o equipamento e as provisões usam as mesmas chaves, então um atributo novo serve para os três de uma vez.

| Chave | O que faz | Onde aparece hoje |
|---|---|---|
| `max_health` | vida máxima (+fixo; base do Aurélio = 100) | Atributos > Vida |
| `damage_mult` | +% dano em tudo | Atributos > Ataque |
| `defense` | −% dano recebido, **teto 60%** | Atributos > Defesa |
| `heavy_mult`, `dash_mult`, `air_mult` | +% dano do golpe pesado / correndo / no ar | Golpes > Técnica |
| `skill_mult` | +% dano das habilidades | Habilidades > Brasa |
| `attack_speed` | combo mais rápido | Técnica |
| `knockback_mult` | empurra mais longe | nenhum nó (sobra) |
| `mana_gain`, `start_mana`, `perfect_mana` | mana por golpe / quartos no começo / mana na esquiva perfeita | Habilidades e Estrada |
| `cooldown_discount` | recarga das habilidades | Habilidades |
| `signature_slots` | casas de Brasa | Habilidades |
| `dodge_haste`, `dodge_reach` | recarga e alcance da esquiva | Estrada |
| `mercy` | tempo invulnerável depois de apanhar | Estrada |
| `heal_on_kill` | vida por abate | Estrada |
| `ash_mult` | +% cinzas | provisões / equipamento de teste |
| `wave_heal` | cura por onda da Arena | ⚠️ a Arena não é mais alcançada |
| `double_jump`, `combo_finisher`, `unlock_*` | destraves (vale 1 ou 0) | Estrada e Golpes |

Fora do `HeroStats`, mas são "atributos" fixos do herói ou do sistema: velocidade de andar (105), pulo (372, sobe ~68 px), esquiva (0,28 s invulnerável, recarga 0,45 s), mana (100 em 4 quartos, não regenera sozinha), Brasa (ganho por golpe 0,15, fecho 0,35, esquiva perfeita 0,5, some depois de 6 s sem acertar), queimadura (2 por pulso, 4 pulsos, não acumula) e sangramento (1 por pulso, 6 pulsos, até 3 pilhas), limite de "carga no ar" por inimigo (leve 1, pesado 3, habilidade 5), 3 ataduras por saída.

**Não existe hoje**: crítico, postura/firmeza, resistências, elemento como número, cura de atadura, velocidade de movimento como bônus.

---

## Histórico: proposta inicial do Claude (substituída pela decisão acima)

> Mantida só como referência. Onde ela diverge da decisão do Italo, vale a decisão.

### Lista completa proposta

#### 2.1 Ofensivos

| Atributo | O que faz | Fonte | Tipo | Hoje | Veredito |
|---|---|---|---|---|---|
| **Ataque** | +% dano de tudo | Árvore, Equip. | % | ✅ | **Manter.** É o "dano" geral. |
| **Força do Golpe** (dano por tipo: pesado, correndo, no ar, habilidades) | +% só num tipo de golpe | Árvore, Equip. (secundário) | % | ✅ | **Manter**, é o que cria *build* (quem vive no ar, quem vive de habilidade). |
| **Ritmo** (velocidade de golpe) | combo mais rápido | Árvore, Equip. | % | ✅ | **Manter com teto baixo (~+20%)**. Muito rápido quebra a leitura das animações e o "peso" do golpe. |
| **Punição** 🆕 | +% dano contra inimigo **cambaleando, derrubado, no ar ou de costas** | Árvore, Equip. | % | 🆕 | **Recomendo no lugar do crítico.** Premia jogar bem (derrubar, jogar pro alto, contornar) em vez de sorte. |
| **Peso** 🆕 (quebra de postura) | quanto cada golpe enche a barra de postura do inimigo até ele cambalear/cair | Base por herói, Árvore, Equip. (arma) | % | 🆕 (o `knockback_mult` vira parte disto) | **Destaque.** Diferencia heróis (espada x malho) e dá sentido ao "golpe pesado". Pede a barra de postura nos inimigos. |
| Crítico (chance + dano) | golpe aleatório que dá mais dano | — | % | 🆕 | **Cortar.** Aleatório briga com combate técnico e é o atributo que mais infla número. Se quiser o "número amarelo", usar o *crítico garantido* abaixo. |
| *Crítico garantido* (variante) | o 1º golpe depois de uma esquiva perfeita sempre é crítico; atributo = quanto ele dá | Árvore | % | 🆕 | Opcional. Junta com Punição se ficar redundante. |
| Penetração de armadura | ignora defesa do inimigo | — | — | — | **Cortar.** Inimigo não tem armadura em número; seria camada sem efeito visível. |
| Roubo de vida (% do dano vira vida) | cura batendo | — | — | — | **Cortar.** Mata a escassez (ataduras contadas). O `heal_on_kill` pequeno já cobre o gosto. |
| Alcance da arma | lâmina pega mais longe | Base (arma) | fixo | parcial (`reach` da classe) | **Só base por herói/arma**, nunca bônus. A área de acerto é medida no desenho; aumentar sem mudar o desenho mente pro jogador. |

#### 2.2 Defensivos

| Atributo | O que faz | Fonte | Tipo | Hoje | Veredito |
|---|---|---|---|---|---|
| **Vida** | vida máxima | Base, Árvore, Equip. | fixo | ✅ | **Manter.** Fixo é mais fácil de ler que %. |
| **Defesa** | −% dano recebido, teto 60% | Árvore, Equip. | % | ✅ | **Manter**, mas sugiro baixar o teto de equipamento+árvore para **40%** (sobra 20% para habilidades/eventos). Com 60% o grimdark "sempre em desvantagem" some. |
| **Firmeza** 🆕 (postura do herói) | aguenta mais pancada sem cambalear; com firmeza alta golpe leve não interrompe o combo. Derrubada continua só por golpe pesado (Colosso, Mãe) | Base por herói, Árvore, Equip. (corpo) | fixo (pontos de postura) | 🆕 | **Destaque.** É a defesa do "tanque" sem virar esponja de dano. Liga direto com o [[Maquina de Estados do Heroi]] (derrubado). |
| **Esquiva Perfeita** 🆕 (janela) | hoje esquiva perfeita = desviar de um golpe durante os 0,28 s da esquiva. Atributo = mais tempo de invulnerabilidade | Árvore (só) | fixo (+0,02 s por grau, teto +0,08) | 🆕 | **Destaque, mas só na árvore e bem pequeno.** É a habilidade do jogador; bônus grande vira muleta. |
| **Teimosia** (tempo invulnerável depois de apanhar) | | Árvore | fixo (s) | ✅ (`mercy`) | Manter só na árvore. Não colocar em equipamento. |
| **Resistências** 🆕 (uma por elemento/mal: queimadura, sangramento, praga...) | reduz **duração e acúmulo** do mal, não o dano do golpe | Equip., Prov. (antídoto) | % | 🆕 | **Manter, mas esperar a lista de elementos do Italo.** Ideal: poucas (3-4), e servir pra preparar a saída ("vou pra Cisterna, levo resistência à praga"). |
| Bloqueio / aparar | | — | — | — | Fora: aparar ficou como mecânica de herói específico, não atributo. |

#### 2.3 Recursos (mana, assinatura, ataduras)

| Atributo | O que faz | Fonte | Tipo | Hoje | Veredito |
|---|---|---|---|---|---|
| **Mana por golpe** | enche mana mais rápido batendo | Árvore, Equip. | % | ✅ | **Manter.** É o ritmo das habilidades. |
| **Recarga** | habilidades voltam mais rápido | Árvore, Equip. | % | ✅ | Manter, **teto 30%**. Mana já limita; recarga muito baixa vira spam. |
| Mana inicial | quartos de mana ao sair | Árvore | fixo | ✅ | Só árvore (1 grau). |
| Mana na esquiva perfeita | | Árvore | fixo | ✅ | Manter, conversa com Esquiva Perfeita. |
| Mana máxima | mais de 100 | — | — | — | **Cortar.** Os 4 quartos são leitura fácil (skill N custa N quartos). |
| **Calor** 🆕 (ganho da assinatura) | a Brasa (e o recurso dos outros heróis) enche mais rápido | Árvore, Equip. | % | 🆕 (hoje `hit_gain` fixo) | **Destaque.** É o atributo da identidade: genérico no código, mas cada herói lê como o seu recurso ("Calor" no Aurélio). |
| **Brasa Viva** 🆕 (tempo até esfriar) | o bônus da Brasa dura mais sem acertar (hoje 6 s) | Árvore | fixo (s) | 🆕 | Bom nó de árvore. |
| Casas de assinatura | | Árvore | fixo | ✅ | Manter só na árvore. |
| **Cura da Atadura** 🆕 | atadura cura mais (ou mais rápido) | Equip., Árvore | % | 🆕 | **Manter.** Melhora sem quebrar a escassez. |
| Ataduras carregadas | levar mais de 3 | — | — | — | **Cortar como atributo.** O número fixo por saída é decisão de design do Italo (e o SOS usa metade). |
| Vida por abate | | Árvore | fixo | ✅ | Manter pequeno, só árvore. |

#### 2.4 Mobilidade

| Atributo | O que faz | Fonte | Tipo | Hoje | Veredito |
|---|---|---|---|---|---|
| Recarga da esquiva | | Árvore, Equip. (pés) | % | ✅ | Manter, teto ~25%. |
| Alcance da esquiva | | Árvore | % | ✅ | Manter só na árvore. |
| Velocidade de andar | | Base por herói | fixo | parcial | **Não dar bônus.** Muda o *timing* de todo pulo e da IA. Diferença só entre heróis. |
| Altura/força do pulo | | — | — | — | **Cortar.** As salas foram medidas com pulo de ~68 px e degrau de 46 px; bônus quebra o level design. |
| Pulo duplo | destrave | Árvore | sim/não | ✅ | Manter. |

#### 2.5 Elementais e males

Aurélio = fogo. Cada herói aplica **um** elemento; elementos combinam em reações; criaturas têm forte/fraco. A lista de elementos ainda vem do Italo, então aqui só o molde:

| Atributo | O que faz | Fonte | Tipo | Hoje | Veredito |
|---|---|---|---|---|---|
| **Potência Elemental** 🆕 | dano do mal do seu elemento (pulso da queimadura) | Árvore, Equip. | % | 🆕 | **Manter.** Um só, vale para o elemento do herói. |
| **Acúmulo** 🆕 | quanto cada golpe enche a barra elemental do inimigo até "pegar fogo" (em vez de chance %) | Árvore, Equip. | % | 🆕 | **Recomendo** a barra no lugar de chance: previsível, combina com combate técnico. |
| Dano contra fraqueza | +% em criatura fraca ao seu elemento | Equip. | % | 🆕 | Talvez. Só se o "forte/fraco" for marcante; senão é número escondido. |
| Força de Reação 🆕 | reações (fogo + outro) fazem mais | Árvore | % | 🆕 | **Bom pro co-op**: premia jogar junto. Depende das reações existirem. |
| Dano por elemento extra (+fogo no gelo etc.) | | — | — | — | **Cortar.** Cada herói tem 1 elemento; arma "de gelo" no Aurélio apaga a identidade. |

#### 2.6 Utilidade, economia e co-op

| Atributo | O que faz | Fonte | Tipo | Hoje | Veredito |
|---|---|---|---|---|---|
| Cinzas a mais | | Prov. | % | ✅ | **Só provisão, tirar de equipamento.** Peça de "farm" faz o jogador trocar de roupa pra coletar, e no online vira obrigação. |
| Sorte / chance de drop | | — | — | — | **Cortar.** Mesmo problema, e ainda nem há drop. |
| XP a mais | | — | — | — | Cortar (no máximo evento de região). |
| Cura por onda | | — | — | ⚠️ | **Remover do código** (Arena saiu). |
| **Socorro** 🆕 | levantar aliado caído mais rápido / dividir atadura | Árvore | fixo | 🆕 | Ideia para o co-op; só se houver "caído" antes de morrer. |
| Empurrão | | — | — | ✅ | **Juntar no Peso** e apagar a chave solta. |

---

### Crítica geral e o que eu recomendo

1. **Poucos atributos, todos visíveis no combate.** Corte crítico aleatório, roubo de vida, sorte, penetração, mana máxima, pulo e velocidade. Cada um infla número sem mudar como se joga.
2. **Os três que dão identidade** e eu faria primeiro: **Peso** (quebra postura do inimigo), **Firmeza** (postura do herói) e **Calor** (ganho da assinatura). Os três mudam o jeito de lutar, não só o tamanho do número.
3. **Punição no lugar de crítico.** Derrubar, jogar pro alto e contornar viram dano. Isso puxa o jogador para os golpes direcionais que ele destranca na árvore.
4. **Separar o que vai em cada fonte:**
   - *Base por herói*: vida, Peso, Firmeza, alcance, velocidade (é aqui que um herói futuro difere do Aurélio).
   - *Árvore*: tudo que mexe na técnica (esquiva perfeita, Teimosia, destraves, Brasa Viva).
   - *Equipamento*: só os "números de build" (Ataque, Vida, Defesa, Força do Golpe, Ritmo, Mana por golpe, Recarga, Calor, Resistências, Potência, Acúmulo, Cura da Atadura).
   - *Provisão*: efeitos de uma saída (cinzas a mais, antídoto).
5. **Equipamento com atributo principal fixo por casa** para não virar loteria: Arma = Ataque ou Peso; Corpo = Vida ou Firmeza; Cabeça = Defesa ou Resistência; Mãos = Ritmo ou Força do Golpe; Pés = recarga da esquiva; Amuleto = Calor ou Mana; Anel = Potência ou Acúmulo. Mais 1 secundário sorteado de uma lista curta.
6. **Nível não dá atributo sozinho** (hoje dá ponto). Manter assim: quem cresce é o que o jogador escolhe.
7. **Tetos**: Defesa 40% (equip.+árvore), Ritmo +20%, Recarga 30%, recarga da esquiva 25%, janela de esquiva +0,08 s.

### Próximos passos (antigos) (quando o Italo escolher)

- Ele marca o que fica, o que sai e os nomes finais.
- Mandar a lista de elementos e males para fechar a seção 2.5.
- Implementar primeiro os que já são só chave nova no `HeroStats`; Peso e Firmeza pedem barra de postura (inimigo e herói), que é trabalho maior.

## Relacionados
- [[Niveis e Arvore de Habilidades]]
- [[Inventario e Equipamento]]
- [[Assinatura e Brasa]]
- [[Classes e Habilidades]]
- [[Sistemas - Indice]]
