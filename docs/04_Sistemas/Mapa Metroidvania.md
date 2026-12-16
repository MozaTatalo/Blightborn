---
tags: [blightborn, sistema, mapa, level-design]
status: rascunho
---

# Mapa Metroidvania

> Proposta de game design, pedida por Italo em 2026-12-05. **Nada aqui está implementado.** O que está marcado como *decisão do Italo* já foi dito por ele; o resto (nomes, números, salas) é sugestão para ele cortar, trocar e aprovar. O que já existe no jogo está descrito em [[Mundo e Salas]].

## Objetivo
Dar ao mundo uma estrutura de **capítulos**, guiada e feita para co-op, com o desenho de salas dos melhores metroidvanias:

1. **O jogo é dividido em capítulos.** Cada capítulo é uma área grande, com nome próprio, várias salas interligadas e o seu próprio refúgio. *(decisão do Italo)*
2. **O mapa aberto do capítulo é 100% aberto.** Não existe sala que só se alcança com um item ou habilidade. *(decisão do Italo)*
3. **As missões são as raids.** Não há mais missão no mural: são 3 raids por capítulo, com porta no mapa, todas com chefe no fim e, às vezes, um objetivo junto. *(decisão do Italo)*
4. **Só duas coisas trancam:** cada raid abre a seguinte, e o capítulo seguinte só abre com a chave que as raids dão, uma parte em cada. *(decisão do Italo)*
5. **Toda sala é abarrotada de inimigos.** A exploração é feita abrindo caminho à força.
6. **O mundo é de todo mundo.** Um servidor só, até ~50 pessoas por sala, inimigos compartilhados que renascem.

Reforça os [[Pilares de Design]]: herói em desvantagem, longe de casa, e só fica com o que consegue trazer de volta.

## O que os melhores ensinam

Estudo dos jogos de referência. Para cada um: o que ele faz melhor que os outros e o que isso vira no Blightborn.

| Jogo | O que ele faz melhor | O que levamos |
|---|---|---|
| **Super Metroid** | Ensina sem texto. A sala onde se ganha um item só deixa sair usando o item. Mostra a tranca muito antes da chave (a porta colorida que você vê na primeira hora). | **Ensinar sem texto**: cada sala e cada raid apresenta a sua ideia com folga antes de cobrar. **A porta vista antes da chave**: o castelo e o portão dele ficam à vista ao fundo, trancados, desde cedo. A trava por habilidade, marca do gênero, ficou de fora por decisão do Italo. |
| **Symphony of the Night** | O castelo é um lugar de verdade (biblioteca, capela, relojoaria), com salas de formatos muito diferentes. E o castelo invertido: o mesmo mapa, virado, vale por dois. | Cada ala é um pedaço reconhecível do castelo e do vale. **A praga é o nosso castelo invertido**: a mesma sala muda de moradores e de rotas conforme a região está Contida, Disputada ou Tomada. |
| **Hollow Knight** | Um centro (a cidade e as Encruzilhadas) de onde tudo sai e para onde tudo volta. Depois da primeira habilidade o mapa abre em várias direções e cada um faz a sua ordem. Bancos, atalhos de mão única, áreas opcionais perigosas visíveis cedo. | Todo capítulo tem **uma sala-centro** com várias saídas (no cap. 1, o Posto Avançado, em cima da muralha). Cada saída do centro leva a um objetivo. |
| **Silksong** | Mundo vertical (sobe-se o reino). Salas de emboscada que trancam e soltam ondas. Mural de pedidos que manda o jogador de volta a lugares conhecidos. | Eixo vertical forte: muralhas em cima, ossário embaixo. **Portões de Sangue** em poucas salas-chave. O mural do Refúgio já existe e passa a mostrar a jornada do capítulo. |
| **Ori** | Travessia é prazer, não só chave. O melhor truque: usar o inimigo e o projétil dele como trampolim. | Com sala cheia de bicho, **o inimigo vira plataforma**: o mergulho (↓ + Z no ar) quica em quem acerta. Custa pouco e muda tudo. |
| **Blasphemous** | Atalhos estilo Dark Souls (o portão que só abre por dentro, o elevador). Relíquias que mudam o mundo em vez de dar um movimento. Lição negativa: espinho que mata na hora irrita. | Nada de morte instantânea por cenário: queda e espinho tiram vida e devolvem ao último chão firme. |
| **Dead Cells** | O combate dita o desenho: cada pedaço de fase tem um propósito e um "orçamento" de inimigos; cada bioma tem combinações de inimigos pensadas para se cobrirem. Runas permanentes abrem ramos. | **Moldes de sala** com propósito e orçamento (ver abaixo). Inimigos colocados por **função**, em duplas que se completam. |
| **Ender Lilies** | Habilidades vêm de chefes. O mapa pinta a sala de outra cor quando não sobra nada para achar nela. Descanso com viagem rápida farta. | A chave do capítulo é prêmio dos chefes das raids. **Sala completa muda de cor no mapa.** |
| **Castlevania: Harmony of Despair** e **MapleStory** | Os únicos da lista com muita gente no mesmo mapa lateral. Harmony: um mapa só, visto inteiro, cada um por um caminho. Maple: salas de vários andares em **anel**, com bichos renascendo em todos os andares, para o povo circular sem fila. | **Regra do anel**: toda sala de combate tem pelo menos um circuito fechado (caminho de cima e de baixo). Renascimento **por ninho**, visível, sem bicho brotando do nada. |

Fontes consultadas estão no fim. Três páginas (PC Gamer, o diário do designer de Dead Cells e a entrevista de Blasphemous na Game Developer) não abriram daqui por bloqueio de rede; o que está escrito sobre elas vem dos resumos da busca e do que conheço dos jogos.

### As sete regras que saem do estudo
1. **Um centro, vários raios, e todo raio acaba num objetivo** (raid, chefe global, próximo capítulo). Nenhum beco.
2. **Mapa aberto, porta à vista.** Nada no mundo aberto pede item. O que tranca (a 2ª raid, o próximo capítulo) é uma porta que o jogador vê cedo e sabe como abrir.
3. **Ensinar sem texto.** A sala apresenta a ideia com folga, depois aperta.
4. **Segredo é de olho e de mão, não de item.** Acha quem observa e alcança quem joga bem.
5. **Cada sala tem um formato, um propósito e uma lição.** Nada de "mais um corredor".
6. **Cada área tem uma cara e um marco** que se vê de longe (a caveira do Colosso, o sino, as forcas).
7. **Feito para muita gente.** Toda sala de briga tem circuito, entrada limpa e inimigo que nasce à vista.

## A estrutura: capítulos

```
 CAPÍTULO 1                    CAPÍTULO 2                 CAPÍTULO 3
 Estrada dos Enforcados  ==>   Cisterna Seca       ==>    Adarve          ==>  ...
 refúgio: o Refúgio            refúgio próprio            refúgio próprio
 mapa aberto + 3 raids         mapa aberto + 3 raids      mapa aberto + 3 raids
 chave em 3 partes             chave em 3 partes          chave em 3 partes
```

### O que todo capítulo tem
| Peça | Regra |
|---|---|
| **Um nome e uma cara** | Área grande com tema, paleta, inimigos e um marco próprios |
| **Um refúgio** | Zona segura e lobby do capítulo: guarda cinzas, repõe ataduras, tem mural, lojistas e gente. O do capítulo 1 é o Refúgio que já existe |
| **8 a 10 salas abertas** | Mundo compartilhado, interligadas pelas bordas, abarrotadas. **Todas alcançáveis desde o primeiro minuto** |
| **Nenhum beco** | Todo caminho termina num objetivo: uma raid, a sala do chefe global ou o portão do próximo capítulo *(decisão do Italo)* |
| **3 raids** | São as missões do jogo *(decisão do Italo)*. Não existe mais missão escolhida no mural: o jogador **vai até a porta da raid**, no mapa, e entra. Toda raid tem chefe no fim, e pode ter um objetivo junto |
| **1 chave em três partes** | Cada chefe de raid dá uma parte. Juntas viram um item só, que abre o próximo capítulo *(o Italo decidiu a chave em partes, uma por raid; com 3 raids, ficam 3 partes)* |
| **1 chefe global** | Do mundo aberto, para todos na sala, como a Mãe das Carcaças |
| **Praga, eventos e obras próprios** | Cada capítulo é uma região do [[Mundo Vivo Online]] |

### As únicas trancas
1. **Cada raid abre a seguinte.** As raids são em fila: só se faz a seguinte depois de vencer a anterior *(decisão do Italo)*. Como mostrar: a parte da chave que o chefe dá é o que destranca a porta seguinte. A sala onde a porta fica é aberta a todos; só a porta espera.
2. **O portão do próximo capítulo só abre com a chave inteira.** *(decisão do Italo)*

Fora isso, o jogador vai aonde quiser no mapa aberto, na ordem que quiser.

### Todo caminho leva a um objetivo *(decisão do Italo)*
Saindo do centro do capítulo, cada direção tem um destino claro, e o jogador entende isso andando: três caminhos acabam nas três raids, um na sala do chefe global (às vezes ele não está lá, mas a sala é dele) e um no portão do próximo capítulo.

### Como se fecha um capítulo
1. Chegar ao refúgio do capítulo. O mural mostra a **jornada**: as três raids e as partes da chave.
2. Explorar à vontade e **achar a porta da raid 1** (o mural dá rumores, não um ponto no mapa).
3. Vencer a raid 1: **primeira parte da chave**. A porta da raid 2 passa a abrir.
4. Vencer a raid 2: **segunda parte**. A porta da raid 3 passa a abrir.
5. Vencer a raid 3: **terceira parte**. As três se juntam num item só.
6. Levar a chave ao portão do capítulo. Abre o capítulo seguinte, com refúgio novo.

No capítulo 1 é a **chave do castelo**: a argola, a haste e os dentes.

### Entrada da raid: a fogueira *(decisão do Italo, 2026-12-06)*
- A raid tem a **sua própria área de entrada**, alcançada por uma saída comum da sala aberta. Exemplo: no Cemitério, uma saída para a esquerda leva à entrada do Coveiro.
- Nessa área há uma **porta grande ou um buraco grande** que deixa claro que é ali, e **uma fogueira**. O jogador **interage (tecla de interagir) e senta na fogueira**; várias pessoas podem sentar juntas.
- Sentado, abre o **painel de salas da raid**: criar a própria sala ou entrar numa sala aberta. Quando a sala está pronta, o grupo entra na raid.
- **A área de entrada é zona segura:** nenhum inimigo, só a fogueira (e a porta). Os jogadores podem ficar lá esperando grupo à vontade. Não tem loja *(Italo)*.
- Vale para as três raids (Coveiro no Cemitério, Carrasco no fim do Passadiço, Colosso no fundo da Barbacã).

### O que é uma raid
- **É a missão do jogo.** As missões do mural deixam de existir como modo separado; o conteúdo delas passa para dentro das raids.
- **Porta no mundo.** Uma entrada grande e reconhecível numa sala aberta, com um átrio limpo na frente onde o grupo se junta. Depois de achada, aparece no mapa e no mural.
- **Só do grupo, até 4 pessoas** por enquanto *(decisão do Italo)*. Dentro vale a regra das ataduras contadas.
- **O grupo se junta na porta.** O Sinal de Socorro saiu do jogo *(decisão do Italo)*. Proposta: quem está no átrio da porta entra junto, e quem chega sozinho pode esperar ali por mais gente ou entrar.
- **Sempre tem chefe no fim.** *(decisão do Italo)* E chefe com mecânica, não só mais vida: é o lugar dos chefes desmontáveis e do chefe parado que fica invulnerável por fases.
- **Pode ter um objetivo junto com o chefe.** *(decisão do Italo)* Exemplo dele: defender a fogueira enquanto se enfrenta o chefe. Outros: soltar prisioneiros antes que morram, calar ninhos, levar uma carga até o fim.
- **3 a 6 salas**, crescendo da raid 1 para a 3: limpar, atravessar, ondas, um desafio que pede cooperação (duas alavancas, um segura e outro passa), um minichefe no meio.
- **Repetível.** A primeira vitória dá a parte da chave; as seguintes dão o espólio da raid.
- **Em grupo:** cada um precisa ter vencido a raid anterior para passar pela porta.
- Tecnicamente é o sistema de missões que já existe (sequência de salas com grade, pira, chefe), com a entrada trocada do mural para uma porta no mundo.

### O mural do refúgio, sem missões
Deixa de ser onde se começa missão e não tem mais Sinal de Socorro. Passa a mostrar a jornada do capítulo e os rumores de onde ficam as portas.

### Voltar a capítulos antigos
- De qualquer refúgio aberto viaja-se para outro refúgio aberto.
- Veterano pode voltar e entrar numa raid antiga com quem está começando: basta ir até a porta junto.
- Raids antigas continuam repetíveis, pelo espólio.

## Travessia: sem trancas

O herói anda pelo mapa inteiro com o que já tem hoje: pulo (~70 px, um degrau e meio), esquiva e golpes direcionais. As relíquias de travessia que eu tinha proposto como chave (corrente, escalada, marreta, pulo duplo) **saíram**, por decisão do Italo.

Fica uma sugestão só, que não tranca nada:

- **Ricochete.** O mergulho que o Aurélio já tem (↓ + Z no ar), ao acertar um inimigo, devolve o herói para cima. Em sala abarrotada, quem joga bem atravessa por cima da multidão, de cabeça em cabeça. Todo mundo tem desde o começo.

## Capítulo 1: Estrada dos Enforcados

> Reescrito em 2026-12-06 com o Italo: o capítulo conta uma história pelo mapa. A história completa está em [[Capitulo 1 - Estrada dos Enforcados]].

**O capítulo 1 é o cerco do castelo visto de fora.** Ninguém no castelo causou a praga: o castelo é uma fatia pequena de um mundo que já acabou, e o herói, que acordou sem memória, descobre o que houve ali sala por sala. O caminho vai **de fora para dentro, em três anéis**, e cada anel termina numa raid:

1. **Fora dos muros:** a estrada, as forcas e o cemitério. Raid 1, o Coveiro.
2. **Na muralha:** o alto dos muros, o poço da guarda e o ossário por baixo. Raid 2, a Torre do Carrasco, que é **a porta da vila**.
3. **Dentro dos muros:** a vila tomada até o portão do castelo. Raid 3, o Colosso, que **é o portão**. O capítulo 2 se passa dentro do castelo *(a definir depois, decisão do Italo)*.

```
  FORA DOS MUROS              NA MURALHA                               DENTRO DOS MUROS (a vila)
                       [Muralha  ]--[Passadiço ]=====portão trancado====>[Praça do]--[Ponte  ]--[Barbacã]==[RAID 3     ]==> CAPÍTULO 2
                       [Quebrada ]  [dos Corvos]   (abre ao vencer a raid 2) [Mercado ]  [do Fosso]           [Portão do  ]    (o castelo)
                         |  : rombo      ||                                                                  [Castelo    ]
                         |  v (só desce) [RAID 2 Torre do Carrasco]                                           o Colosso
 [A Pilha]--[Refúgio]--[Pátio das]--[Posto Avançado]
  introdução            [Forcas   ]       |
                           |          [Ossário ☠☠]
             [RAID 1  ]--[Campo ]
             [Coveiro ]  [Santo ]

 == porta que espera a raid anterior     ☠☠ chefe global
```

Versão desenhada: [Mapa do Blightborn em capítulos](https://claude.ai/artifact/U7yFYDzsQM7CAetyqbxumt).

### Nomes revistos pelo Italo (2026-12-06, 8h)
| Antes | Agora | Observação |
|---|---|---|
| Pátio das Forcas | **Arredores da Muralha** | fora dos muros |
| Campo Santo | **Cemitério** | a raid do Coveiro fica dentro dele |
| Poço da Guarda | **Posto Avançado** | um posto da guarda **fora** da muralha (passa para o anel de fora) |
| Ossário | **Túneis** | sala embaixo do Posto, morada da Mãe das Carcaças, que veio de fora por eles |
| Muralha Quebrada | **Passarela da Muralha** | sobe-se do Posto Avançado |
| Passadiço dos Corvos | **Falha na Muralha** | duas saídas: Torre do Carrasco e Casas do Reino (trancada até vencer o Carrasco) |
| Praça do Mercado | **Casas do Reino** | já dentro da muralha |
| Ponte do Fosso | **Praça do Reino** | a praça do reino |
| Barbacã | **Escadarias do Castelo** | embaixo da Praça do Reino: a escadaria; a raid 3 fica aqui. Vencida, sobe-se a escadaria e o capítulo 2 começa na porta do castelo |

**Regra dos nomes (Italo):** são os nomes simples que o povo do Refúgio deu aos lugares, não nomes épicos. Nada de "Cemitérios Esquecidos": é só "Cemitério".

O resto deste documento já usa os nomes novos onde a troca foi direta; Barbacã (Escadarias do Castelo) e Ossário (Túneis) seguem com o nome antigo nas seções abaixo até a decisão final.

### Introdução: A Pilha (3 telas)
Rápida, para o jogador logo chegar ao Refúgio *(decisão do Italo: 2 ou 3 telas no máximo, várias mecânicas por tela; roteiro de 3 telas aprovado em 2026-12-07)*. O texto de cada tecla aparece escrito no cenário, estilo Cuphead. Um guia (personagem que o Italo vai criar; hoje é só um vulto provisório, `src/world/rooms/intro_guide.gd`, falas em `IntroGuide.LINES`) espera em cada tela e fala em letreiro quando o herói chega perto.

| Tela | O que acontece | Aprende |
|---|---|---|
| 1. A Pilha | O herói acorda num monte de corpos jogados para fora da muralha *(aprovado pelo Italo)*. Mureta, muro com escada de mão, fenda. O guia espera depois da fenda | Andar, pular, subir escada, arranco no ar |
| 2. A Estrada | Dois corpos amarrados em poste servem de alvo (apanham e não caem); uma carcaça no chão; uma laje de pedra alta com outra carcaça embaixo | Combo Z Z Z e esquiva no brilho (corte de lado, ↑+Z, ↓+Z no combo e o mergulho ↓+Z no ar NÃO: o jogador desbloqueia na árvore, na ordem que quiser) |
| 3. Portão do Refúgio | Um alvo amarrado para encher o recurso próprio, a última carcaça, o portão | Z segurado do herói em uso: os letreiros leem o nome do recurso e do comando da ficha (SignatureData), porque a introdução é a mesma para todos os heróis (no Aurélio: "Brasa enche quando você acerta", "segure Z para atiçar") |

Regras: na introdução ninguém morre (a vida para em 1, `HealthComponent.floor_one`); conta nova começa na Pilha e a introdução não se repete; no Esc aparece **Pular introdução** (vai direto ao Refúgio). Teste: `godot --headless --fixed-fps 60 -s tools/tests/intro_targets.gd`.

### O Refúgio
Proposta: deixa de ser "castelo tomado" e vira **o forte de guarda da estrada, fora dos muros**, onde os sobreviventes se trancaram. A arte de pedra que existe serve; muda o nome e um pouco da fachada.

### Salas abertas
| Anel | Sala | No jogo hoje | O que a sala conta | O que se vê |
|---|---|---|---|---|
| Fora | **Arredores da Muralha** | sala "Estrada dos Enforcados" | Quando a praga chegou, os doentes foram enforcados na estrada para "segurar o mal". As carcaças são os enforcados que caíram das cordas | Forcas, cordas cortadas, plaquinha no pescoço com o "crime" ("tossiu"). **Ao fundo, a muralha cada vez mais perto** |
| Fora | **Cemitério** | nova | O cemitério fora dos muros. Enterraram aqui quem ainda respirava | Covas com unha arranhando a tampa, terra mexida, bichos saindo do chão. No fim, a capela da raid 1 |
| Muralha | **Posto Avançado** | sala "Cisterna Seca" (centro) | A torre-cisterna da muralha, onde a guarda vivia | **Em cima da muralha**: céu aberto, ameias, a vila e o castelo lá embaixo ao fundo; catres vazios, listas de nomes riscados |
| Muralha | **Passarela da Muralha** | sala "Adarve" | A guarda atirava em quem tentava fugir pela estrada | Besteiros mortos nas ameias, fugitivos caídos lá embaixo. O rombo do fim é uma queda de volta para fora |
| Muralha | **Falha na Muralha** | nova | Os corvos comem quem ficou pendurado no caminho da torre | Pranchas sobre o vazio, ninhos nas vigas. No fim, a porta da Torre do Carrasco |
| Muralha | **Ossário** | sala "Ossário" | A vala da guarnição, debaixo da muralha. Morada da Mãe das Carcaças, que **veio de fora**, subindo pelos esgotos | Ossos de gente que não é do castelo: roupas estrangeiras, marcas de outras terras |
| Vila | **Casas do Reino** | nova | A vila que o castelo deixou para trás quando fechou o portão | Bancas viradas, casas pregadas por fora, recados nas portas |
| Vila | **Praça do Reino** | nova *(era "Ponte Caída")* | A ponte sobre o fosso do castelo, com a multidão que pedia para entrar | Arcos quebrados, pilares, corpos no fosso |
| Vila | **Barbacã** | nova *(era "Átrio dos Penitentes")* | A praça fortificada na frente do portão: o último lugar onde a guarda resistiu | Barricadas, armas cravadas, elites. Ao fundo, a porta da raid 3 |

**A vila fica trancada até vencer o Carrasco** *(decisão do Italo, 2026-12-06)*. O Falha na Muralha tem **duas saídas**: uma para a Torre do Carrasco (a raid 2) e outra para a Casas do Reino, que fica **trancada para quem ainda não venceu o Carrasco**. A tranca tem de se explicar sozinha: um portão fechado, ou um vão sem chão, que se abre (ou cujo chão cai e vira passagem) para quem já venceu. Proposta: o portão de grade da vila, que o Carrasco fechava; vencido ele, a grade fica levantada para aquela conta.

Sem trancas fora isso, quem dá forma ao passeio é a **dificuldade**: perto do Refúgio as salas são mais leves, e as que ficam na porta de cada objetivo (Passadiço, Barbacã, Ossário) são as mais duras.

### A hierarquia: cada um no seu ofício, só que torto *(aprovado pelo Italo)*
A praga tomou o povo do castelo, mas os mais fortes ainda lembram quem foram e continuam fazendo o que faziam, do jeito errado.

| Quem | Onde | Era | Agora |
|---|---|---|---|
| **O Coveiro** | Raid 1 | Enterrava os mortos | Desenterra e põe de pé. As carcaças do Cemitério são "os filhos" dele; ainda fala, reza e chama cada um pelo nome. Ao ver o herói: *"eu te enterrei... por que você está de pé?"* (aprovado pelo Italo). É só o chefe da raid 1, não o centro do capítulo *(Italo)* |
| **O Carrasco** | Raid 2 | Executava os condenados na porta da vila | "Julga" quem passa. Na cabeça dele, enforcar é curar: quem morre na corda volta |
| **O Colosso** | Raid 3 | A guarnição, a ponta da lança do castelo | Uma amálgama de todos os soldados fundidos tentando segurar o portão. Ainda guarda o castelo, de todo mundo *(aprovado pelo Italo)* |
| **A Mãe das Carcaças** | Ossário, chefe global | Não é do castelo | Veio de fora. É o primeiro sinal de que o mundo lá fora está pior *(aprovado pelo Italo)* |

### Como a verdade chega para quem não lembra de nada
- **Boatos no Refúgio,** que se contradizem. O jogador sai sem saber em quem acreditar.
- **Ecos nas salas:** um objeto com contorno branco por sala (bilhete, placa, oração), 1 ou 2 frases. Alguns falam do mundo lá fora: carroças de gente fugindo *para dentro* do castelo, um céu que não é normal, "a capital já caiu".
- **Cada raid vencida confirma ou desmente um boato,** e os NPCs comentam na volta.
- **O mapa muda depois de cada raid:** vencido o Coveiro, as covas do Cemitério se fecham; vencido o Carrasco, as cordas do Pátio aparecem cortadas.

### Raid 1: O Coveiro *(Últimos Ritos)*
Entrada pela saída da esquerda do Cemitério: a área do Coveiro, com o buraco grande e a fogueira. Aberta desde o começo. Base: a missão "Últimos Ritos". Prêmio da primeira vitória: **a argola da chave**.

**Objetivo junto com o chefe:** manter a Pira dos Mortos acesa.

| # | Sala | Ideia |
|---|---|---|
| 1 | Adro | Limpar. Apresenta as covas de onde os bichos saem |
| 2 | Cripta da Capela | Carregar a brasa até a pira: quem leva não ataca, os outros escoltam |
| 3 | Pira dos Mortos | Defender a pira das ondas. No fim chega **O Coveiro**, que joga terra para apagar a pira e levanta mortos enquanto luta. Pira apagada, raid perdida |

### Raid 2: Torre do Carrasco *(a porta da vila)*
Entrada por uma das duas saídas do Falha na Muralha (a outra é o portão da vila). **A fogueira só abre o painel para quem venceu o Coveiro.** Base: as salas da missão "Dívida de Ossos", com chefe novo. Prêmio: **a haste da chave** e a passagem para a vila.

**Objetivo junto com o chefe:** soltar os prisioneiros da forca antes que morram.

| # | Sala | Ideia |
|---|---|---|
| 1 | Portaria | Limpar. Apresenta o enforcado que despenca do teto |
| 2 | Escada das Celas | Subida em espiral; celas que se abrem e soltam bandos |
| 3 | Sala das Roldanas | Duas alavancas ao mesmo tempo sobem a grade. Minichefe **Carcereiro**, que puxa os heróis |
| 4 | Cadafalso | Ondas num palco estreito com alçapões |
| 5 | Terraço do Carrasco | **O Carrasco**: laça os heróis com a corrente e pendura um de tempos em tempos; os outros cortam a corda. Vencido, o portão da vila no Passadiço passa a ficar aberto para quem venceu |

### Raid 3: Portão do Castelo
Porta no fundo da Barbacã. **Só abre para quem venceu a Torre.** Base: a missão "Um Corpo Só", que já termina no Colosso. Prêmio: **os dentes da chave**; a chave fica inteira e abre a portinhola do portão: o caminho para o capítulo 2.

**Objetivo junto com o chefe:** calar os sinos de alarme que acordam a guarnição.

| # | Sala | Ideia |
|---|---|---|
| 1 | Ponte Levadiça | Limpar. Elites em fila |
| 2 | Muro da Barbacã | Passarelas que desabam, sob besteiros e cuspidores |
| 3 | Torre dos Sinos | Ninhos que só se calam tocando três sinos em ordem |
| 4 | Corpo da Guarda | Minichefe em dupla: um escudo e um besteiro |
| 5 | Arco do Portão | Ondas, com o Colosso batendo no portão por dentro |
| 6 | Portão do Castelo *(é a sala "Nave do Colosso" de hoje, redecorada)* | **O Colosso** desmontável: braços e costas caem em fases, e cada pedaço arrancado solta um bando |

### Como as 5 salas de hoje viram isso (etapa visual, sem sala nova)
| Sala de hoje | Vira | O que muda |
|---|---|---|
| Estrada dos Enforcados | Arredores da Muralha | Fundo mostra a muralha ao longe, crescendo para o leste. A ponta leste é o pé da muralha |
| Cisterna Seca | Posto Avançado | Deixa de ser fundo todo de tijolo: em cima, céu aberto e ameias, com a vila e o castelo ao fundo; o tijolo fica só embaixo (high ground) |
| Adarve | Passarela da Muralha | Já é alto de muralha; ganha a vila e o castelo ao fundo |
| Ossário | Ossário | Fica embaixo da muralha; ganha os ossos estrangeiros |
| Nave do Colosso | sala final da raid 3 | Por ora continua no mundo aberto; mais tarde sai do mundo e vai para dentro da raid |

## Próximos capítulos (esboço)

> **Desatualizado (2026-12-06):** o capítulo 2 agora se passa **dentro do castelo**; o Italo vai pensar nele depois do capítulo 1. A tabela abaixo é o esboço antigo.

Só a espinha, para mostrar que o formato se repete. Detalhar um de cada vez.

| | Capítulo 2: Cisterna Seca | Capítulo 3: Adarve |
|---|---|---|
| **Cara** | Debaixo do castelo: pedra úmida, arcos, canos, breu | O alto das muralhas: vento, madeira podre, céu aberto |
| **Refúgio** | A Comporta: acampamento num reservatório seco | A Torre de Vigia: sobreviventes entrincheirados num torreão |
| **Quem mora** | Saqueadores disputando com a praga | Corvos da praga, desertores |
| **Salas abertas** (ideias) | Galeria das Comportas, Aqueduto Partido, Pedreira dos Saqueadores, Poço das Raízes, Câmara das Águas | Passarelas, torreões em sequência, pontes de corda |
| **Raids** (ideias) | Barracão do Capataz; Reservatório Negro, com chefe parado e invulnerável por fases; a terceira a definir | Ninho da Rainha; Fortaleza do Estandarte; a terceira a definir |
| **Chave** | A definir | A definir |

## Salas abarrotadas: como se constrói

### Os moldes
Toda sala nasce de um destes moldes. Dois vizinhos nunca repetem o molde.

| Molde | Formato | Propósito |
|---|---|---|
| **Corredor de matança** | Comprido, 2 andares | Abrir caminho; bandos em fila |
| **Poço** | Alto e estreito | Subir ou descer sob fogo |
| **Arena em anéis** | 2 a 3 andares em circuito | Briga de grupo; lugar de farmar |
| **Ponte** | Comprido sobre vazio | Travessia sob ataque à distância |
| **Câmara de ninho** | Qualquer um, com ninhos | Objetivo: calar a sala |
| **Portão de Sangue** | Fechado | Ondas; coisa de raid |
| **Centro** | Muitas saídas | Orientação; menos bicho |
| **Santuário** | Pequeno | Respiro: segredo, vista, porta de raid |

### Gramática de construção
- **Regra do anel.** Sala de combate tem pelo menos um circuito (por cima e por baixo). Com dez pessoas e trinta bichos, corredor de fila única vira engarrafamento.
- **Chão de briga largo.** Plataforma onde se luta tem no mínimo 150 px; andaime estreito é só passagem.
- **Teto alto onde se luta.** Dois degraus livres (92 px) acima de todo chão de briga, para o corte que sobe e os lançamentos.
- **Entrada limpa.** Os primeiros 120 px depois de cada porta não têm inimigo nem ninho: ninguém chega apanhando, muito menos numa sala que outros já acordaram.
- **Começo, teste, virada, prêmio.** A sala apresenta a ideia com folga, repete apertado, vira a ideia de lado (o mesmo bicho, agora em cima de você) e paga com cinzas ou com a vista do próximo objetivo.
- **Degrau continua 46 px** e todo vão do mundo aberto se vence com o pulo de hoje (até 110 px). Caminho mais difícil pode existir, mas sempre como alternativa a um caminho normal.
- **Cenário não mata na hora.** Queda no vazio ou espinho: tira vida e devolve ao último chão firme.
- **Um respiro por caminho**: um trecho de passagem, com pouco bicho, antes da porta de cada objetivo.

### Quanto bicho cabe
- **Pressão alvo:** 6 a 9 inimigos por tela em zona de briga, 2 a 4 em zona de passagem. Hoje a Estrada tem menos de 2 por tela.
- **Bando, não indivíduo.** A unidade de desenho é o bando de 4 a 7: uns 60% de carne de canhão, 25% de especialistas, 15% de elite.
- **Número fixo.** O bando não cresce com mais jogadores na sala *(decisão do Italo, 2026-12-06: a quantidade da Estrada nova está balanceada)*.
- **Fichas de ataque.** A sala pode ter 40 bichos, mas contra cada herói só **2 corpo a corpo e 1 à distância** atacam ao mesmo tempo; o resto cerca, ameaça e espera. É o que faz multidão ser tensa em vez de injusta. (Soma-se à fila de ataque que já existe.)
- **Renasce pelo ninho.** Todo bando tem uma **boca de ninho** visível (monte de corpos, bueiro, porta de cela, fenda com raízes). Bando morto volta por ali depois de 40 a 60 s, com 1,2 s de animação saindo, vulnerável. Ninguém brota do nada ao lado de um jogador. O fator da praga e dos eventos que já existe continua multiplicando esse tempo.
- **Calar a sala.** Em salas de ninho, as bocas têm vida e podem ser destruídas. Todas caladas: a sala fica **quieta por 5 minutos para todo mundo**, paga um bônus, conta para baixar a praga e aparece no mapa. É o objetivo de grupo de cada sala.

### Elenco por função
A Carcaça sozinha não segura sala cheia. Funções que faltam (os desenhos ficam com o Italo no PixelLab):

| Função | Proposta | Onde fica | O que cobra do jogador |
|---|---|---|---|
| Carne de canhão | Carcaça *(existe)* | Chão, em bando | Controle de grupo |
| Rasteiro | Carcaça rastejante | Sai dos montes; passa por baixo de golpe alto | Golpe baixo, ↓ + Z |
| Artilharia fixa | Cuspidor (o cuspe já existe) | Laje alta | Subir até ele |
| Voador | Corvo da praga | Pontes e poços | Ricochete, corte que sobe |
| Emboscada | Enforcado que despenca | Teto, forcas | Olhar para cima |
| Bomba | Inchado | No meio do bando | Matar longe ou usar contra o bando (casa com o fogo do Aurélio) |
| Escudo | Escudeiro saqueador | Gargalos | Dar a volta, lançar, derrubar |
| Atirador | Besteiro saqueador *(saqueador existe)* | Atrás de cobertura | Fechar distância |
| Elite | Carcereiro | Guardando saída ou tesouro | Luta de verdade; ele puxa o herói |

Duplas que se completam: escudeiro + besteiro; cuspidor no alto + rastejantes embaixo; inchado no meio de carcaças; corvos sobre ponte estreita.

## Sala grande em andares (lição do Blasphemous)

> [!info] Estado
> As cinco salas do mundo aberto seguem esta receita (2026-12-06). A Estrada foi aprovada pelo Italo jogando; as outras quatro aguardam o retorno dele.

No Blasphemous a tela vive cheia, mas quase nunca se luta com mais de três ou quatro de uma vez. O truque é a construção: a sala é empilhada em dois ou três andares ligados por escada de mão, e cada grupo de inimigos é dono do seu andar. Quem está embaixo vê o que o espera em cima, escolhe a hora de subir, e a escada vira o momento de tensão.

Regras que passam a valer para toda sala do mundo aberto:

1. **Tamanho**: de 4 a 6 telas de largura e pelo menos dois andares (a Estrada foi de 1920 x 440 para 3200 x 600).
2. **Andares de 138 px** (três degraus), sempre de andaime ou de terreno, nunca laje solta no ar.
3. **Dois caminhos**: o de baixo, mais cheio, e o de cima, pelos andaimes, que cruza a sala quase inteira com passos de um degrau. Toda escada fecha um laço (sobe por ela, desce pulando).
4. **Um bando por andar** (`RoomLayout.add_pack`): 2 a 4 moradores, número fixo (não cresce com mais jogadores: decisão do Italo). O bando só volta inteiro, 50 s depois de o último cair.
5. **Pontas limpas**: nada de inimigo nos primeiros 330 px nem nos últimos 150 px.
6. **Mirante**: cada sala tem um ponto alto sem inimigo, com vista. É onde entra recompensa, segredo ou fogueira de encontro.
7. **Fichas de ataque** (já existiam): no máximo 2 atacando o mesmo herói ao mesmo tempo e 1 cuspindo; o resto cerca.

Na Estrada: 18 carcaças (eram 5), em 7 bandos. A mecânica da escada está em [[Escada de Mao]].

| Sala | Tamanho (antes → agora) | Andares | Escadas | Carcaças (antes → agora) |
|---|---|---|---|---|
| Estrada dos Enforcados | 1920 x 440 → 3200 x 600 | chão, andaimes, mirante | 5 | 5 → 18 |
| Cisterna Seca | 1344 x 880 → 1920 x 900 | seis, com vão livre no meio e duas pontes | 11 | 7 → 23 |
| Ossário | 1600 x 284 → 2400 x 468 | torre de chegada de três lances e duas alas | 7 | 6 → 10 (mais o chefe global) |
| Adarve | 1700 x 420 → 3000 x 600 | muralha, ameias, galerias, mirante | 6 | 5 → 21 |
| Nave do Colosso | 1100 x 520 → 1600 x 560 | arena lisa e duas galerias de fôlego | 2 | só o Colosso |

Ferramenta para ver a sala inteira: `tools/tests/room_shots.gd` + `tools/tests/room_stitch.py`.

## O que muda por ser online

| Questão | Proposta |
|---|---|
| **De quem é a chave?** | Da conta. Cada pessoa do grupo que vence a raid ganha a sua parte, se ainda não tinha. |
| **Amigos em capítulos diferentes** | Quem está na frente sempre pode voltar e ajudar. Quem está atrás não passa do portão do capítulo. |
| **Porta de raid em grupo** | Cada um precisa ter vencido a raid anterior. O grupo vê na porta quem ainda não pode entrar. |
| **Portão de Sangue com gente entrando e saindo** | Só a saída **da frente** tranca; a porta por onde se entra nunca fecha. Quem chega no meio entra na onda em curso. Limpo, fica aberto 5 minutos para todos. Uso raro no mundo aberto; é coisa de raid. |
| **Sala já acordada por outros** | Entrada limpa (regra acima) + inimigos escolhem o herói mais próximo, com teto de fichas por herói. |
| **Correr puxando a sala inteira** | A desistência (leash) que já existe resolve; bicho que desiste volta ao bando andando, não some. |
| **Morte** | Regra do Italo mantida: perde o que juntou desde a última volta ao Refúgio. |
| **Custo no servidor** | Risco real: 40 inimigos com IA por sala vezes várias salas. Sala sem jogador não simula (conferir no código antes de subir a densidade) e a primeira etapa mede isso nas salas atuais. |

### O mapa (tecla M)
Soma ao que já existe:
- **Porta de raid descoberta** fica marcada, com o estado dela (aberta, trancada, vencida).
- **Jornada do capítulo** no canto: as três raids e quantas partes da chave a conta já tem.
- **Sala completa muda de cor** (nada mais para achar ali) e sala quieta aparece marcada.

## Propostas a mais
Coisas que ninguém pediu e que acho que valem:

1. **Jornada do capítulo no mural.** Um quadro só com o que falta para fechar o capítulo e um rumor sobre onde fica cada porta de raid. Deixa o jogo guiado sem pôr seta na tela.
2. **Ponto de encontro na porta da raid.** Sem Sinal de Socorro, a porta vira o lugar de achar grupo: uma fogueira no átrio onde quem senta fica visível como "esperando grupo" para quem passa. Com poucos jogadores no começo, ajuda ninguém ficar sem par.
3. **Habilidades de movimento como prêmio, nunca como tranca.** O chefe de raid pode dar, além da parte da chave, um movimento novo para a conta (um gancho, um segundo pulo). Como o mapa não exige nenhum, ele só dá velocidade, rota alternativa e opção de combate. Mantém o gosto de metroidvania sem barrar ninguém.
4. **A praga redesenha rotas.** Com o capítulo Tomado, raízes crescem em pontos marcados e viram plataformas a mais ou um desvio. Nunca fecham o único caminho.
5. **O Cevado.** Quando alguém morre, o bicho mais próximo come as cinzas largadas e vira uma elite marcada para todos. É a ideia dos túmulos que o Italo curtiu.
6. **Atalhos grandes como obras.** A ponte que falta na Praça do Reino entra no sistema de obras: sem ela atravessa-se pulando de pilar em pilar; com ela, andando.

## Etapas sugeridas
Nenhuma começa sem o ok do Italo.

1. **Prova do abarrotado** nas 5 salas atuais: bandos, bocas de ninho, fichas de ataque, entrada limpa, Ricochete. Mede servidor e diversão antes de construir sala nova.
2. **Moldura de capítulo:** as 3 missões de hoje ganham porta no mundo e chefe no fim; o mural vira jornada; o Sinal de Socorro sai; raids vencidas e chave na conta; portão do capítulo; nomes novos das salas.
3. **Raid 1 e raid 2:** Cemitério e os Últimos Ritos com o Coveiro; Passadiço e a Torre com o Carrasco.
4. **A vila:** Casas do Reino, Praça do Reino, Barbacã.
5. **Raid 3:** Portão do Castelo e o Colosso de verdade. Capítulo 1 fechado de ponta a ponta.
6. **Capítulo 2:** refúgio novo, viagem entre refúgios, e o desenho detalhado dele.

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Faixa | Observação |
|-----------|---------------|-------|------------|
| Inimigos por tela, zona de briga | 6–9 | 4–12 | Com 1 jogador |
| Tamanho do bando | 4–7 | 3–10 | 60/25/15 por função |
| Crescimento por jogador | +25% | 10–40% | Teto 2,5x |
| Fichas por herói | 2 perto + 1 longe | 1–4 | Somam por herói na sala |
| Renascimento do bando | 40–60 s | 20–120 | Hoje é 120 s por inimigo; fator da praga continua |
| Sala calada | 5 min | 2–15 | Para todos |
| Entrada limpa | 120 px | 80–200 | Sem inimigo nem ninho |
| Salas abertas por capítulo | 8–10 | 6–12 | Fora o refúgio e as raids; nenhum beco |
| Raids por capítulo | 3 | — | Decisão do Italo |
| Salas por raid | 3–6 | 3–8 | Chefe na última, sempre |
| Grupo de raid | até 4 | — | Decisão do Italo, por enquanto |

## Notas técnicas
Só o que a proposta pediria do código, para dimensionar:
- `RoomLayout`: `add_nest` (bando + boca de ninho) e zona de entrada limpa.
- Servidor: bandos e ninhos em `ServerRoom`; fichas de ataque por herói; escala por jogadores presentes.
- Herói: o Ricochete é uma variação do `grave_stab` aéreo, na [[Maquina de Estados do Heroi]].
- Portão de Sangue reaproveita a grade das missões (`room_gate.gd`).
- Raid = o sistema de missões de hoje (`MissionRooms`, `ServerMission`, `MissionData.goal`), com a entrada numa porta do mundo em vez do mural, e objetivo BOSS podendo somar com DEFEND na mesma sala.
- Capítulo: um atlas por capítulo no `WorldAtlas`; refúgio por capítulo; raids vencidas, partes da chave e capítulos abertos em `AccountState`; praga, eventos, obras e chefe global por capítulo (`ServerRegion` já é por região).

## Questões em aberto
Já decidido pelo Italo em 2026-12-05: raids em fila; nomes novos das três salas; grupo de até 4 por enquanto; a queda da Muralha fica; Sinal de Socorro sai do jogo.

Falta decidir:
- **Raid sozinho:** pode entrar sozinho, com a dificuldade ajustada? Sugiro que sim enquanto o servidor tiver pouca gente.
- **Como o grupo se forma** sem Sinal de Socorro: na porta, como proposto?
- **Sinal de Socorro no jogo de hoje:** ele já está implementado (tecla V, mural). Tirar do código é uma etapa à parte, a confirmar com o Italo na hora de implementar.
- **As 3 missões de hoje viram as 3 raids** do capítulo 1 (Últimos Ritos; Dívida de Ossos como base da Torre do Carrasco; Um Corpo Só como o Portão do Castelo)? O Colosso deixa de ser chefe de sala aberta.
- **Habilidades de movimento como prêmio** (ver "Propostas a mais"): quer ou não?
- Capítulos 2 e 3 são só esboço; o 4 em diante está em branco.

## Fontes
- [How to design a great Metroidvania map (PC Gamer, entrevista com a Team Cherry)](https://www.pcgamer.com/how-to-design-a-great-metroidvania-map)
- [The World Design of Hollow Knight (Boss Keys, transcrição)](https://amara.org/subtitles/1YBjcP2T6VPf/en/1/download/The%20World%20Design%20of%20Hollow%20Knight%20%20Boss%20Keys.en.txt)
- [Hollow Knight: the limits of design](https://hodure.github.io/Portfolio/designRemarks/hollowKnight.html)
- [Looking back at the level design triumphs of Super Metroid (Game Developer)](https://gamedeveloper.com/design/looking-back-at-the-level-design-triumphs-of-i-super-metroid-i-)
- [Super Metroid: A Masterclass in Curated Open-World Design](https://medium.com/austin-school-of-game-design/super-metroid-a-masterclass-in-curated-open-world-design-5988f4e68098)
- [Silksong: a primeira área só entrou depois (GamesRadar)](https://www.gamesradar.com/games/action/silksongs-first-area-was-only-added-after-team-cherry-realized-it-needed-a-softer-intro-were-trying-to-be-kind-of-respectful-to-the-player-were-not-trying-to-baby-them)
- [The Level Design of Dead Cells: a hybrid approach (Deepnight)](https://deepnight.net/tutorial/the-level-design-of-dead-cells-a-hybrid-approach/)
- [How Blasphemous' level design iterates on classic Metroidvanias (Game Developer)](https://gamedeveloper.com/design/how-i-blasphemous-i-level-design-iterates-on-classic-metroidvanias)
- [Ender Lilies review (Wireframe)](https://wireframe.raspberrypi.com/articles/ender-lilies-quietus-of-the-knights-review)
- [Co-Op in Metroidvania style games (Co-Optimus)](https://www.co-optimus.com/article/2170/Co-op_In_Metroidvania_Style_Games_Not_Yet__.html)

## Relacionados
- [[Mundo e Salas]]
- [[Mundo Vivo Online]]
- [[Missoes e Sinal de Socorro]]
- [[IA de Inimigos]]
- [[Sistemas - Indice]]

## Fechar o capítulo 1 (2026-12-16)

Decisões do Italo (2026-12-11): **não há chave nem item**. Cada raid vencida abre o trecho seguinte; o motivo de cada bloqueio na história é dele (o texto da placa mora em `WorldKeys.hint`).

| Vencer | Abre | Onde fica o bloqueio |
| --- | --- | --- |
| nada | Arredores, Cemitério, Túneis, Posto Avançado | |
| Raid 1, o Coveiro | Passarela, Falha, Acampamento, Pé da Torre | subida do Posto para a Passarela |
| Raid 2, o Carrasco | Casas do Reino, Praça do Reino, Escadarias, Frente do Portão | porta leste do Acampamento e poço dos Túneis |
| Raid 3, o Colosso | capítulo 2 | portão do castelo |

Ordem de construção: 1) Casas do Reino e as ligações; 2) Praça do Reino, Escadarias do Castelo e Frente do Portão (fogueira da raid 3); 3) raid 3 "Portão do Castelo" em salas; 4) o Colosso do Portão.

### Casas do Reino (`kingdom_houses`, feito)
- 3000x480, a céu aberto, vista `town` (castelo por cima dos telhados, a vila atrás).
- Três fileiras de sobrados geminados (fachadas `house_a/b/c` do PixelLab, de frente pura, `tools/art/gen_town.py`) separadas por um beco e pelo poço dos Túneis.
- Três alturas: rua; galeria de tábuas na frente do andar de cima (90 px, uma laje de pedra em cada ponta); cumeeira reta das `house_a` (238 px, plataforma `roof` sem desenho, escada de mão da galeria).
- 22 Carcaças em 8 bandos, 5 Vigias (cumeeiras e pontas das galerias), 2 Saqueadores no beco.
- Saídas: oeste para o Acampamento (porta leste dele, portão levadiço descido até vencer o Carrasco); poço no chão para a ponta leste dos Túneis (vão do teto trancado do lado dos Túneis); leste para a Praça do Reino. O poço é atalho: a carta do mundo (`WorldChart`) não usa `RoomExit.shortcut` para pôr salas no lugar, e sala que cairia em cima de outra desce na carta.

### Praça do Reino (`kingdom_square`, feito)
- 2800x480, a céu aberto, vista `town`. Peças do PixelLab em `tools/art/gen_square.py` (10 gerações): `fountain_king` (chafariz seco com o rei sem cabeça; a cabeça foi apagada à mão), `arcade` (três arcos, topo reto), `church_front`.
- Feira queimada (oeste), arcada com passeio a 137 px (lajes de pedra nas pontas), chafariz com a borda da bacia pisável (55 px), largo aberto, andaime de reparo (138 px, escada de mão) e a igreja fechada.
- 26 Carcaças, 4 Vigias (passeio, bacia, andaime), 3 Saqueadores (1 só na invasão).

### Escadarias do Castelo (`castle_stairs`, feito)
- 1900x1100, encosta do castelo como parede do fundo (com ameias e arcos abertos).
- Quatro lances de pedra cheia em zigue-zague (degrau de 46 px, 60 de largura) e três patamares (230, 460, 690); o terraço do alto (920) dá na Frente do Portão.
- Atalho: escada de mão do chão ao 2º patamar. 18 Carcaças, 5 Vigias; o terraço da chegada só tem um Vigia.

### Frente do Portão (`castle_front`, feito)
- 900x300, segura, a fogueira da raid 3 (só abre depois do Carrasco).

### Raid 3, Portão do Castelo (`castle_gate`, feito, provisório no chefe)
- Tomou o lugar da raid antiga da nave (`one_body`, apagada; está no histórico do git). Salas em `layouts/missions/castle_gate_rooms.gd`.
- 1 A Ponte (barricada, duas guaritas com Vigia no alto da torre), 2 O Fosso (desce pela escada da margem, briga no fundo de lama, sobe por lajes), 3 Casa da Guarda (salão e galeria dos besteiros), 4 Corredor das Lanças (baixo, três nichos de Vigia), 5 O Portão (sem escada, o chefe na frente da porta do castelo pregada).
- Chefe: o Colosso do Portão, fundido ao portão levadiço; abaixo de metade da vida usa o portão como escudo (ver [[Colosso do Portão]]).
- Falta: os cabrestantes como objetivo da Casa da Guarda (o PixelLab não deu um de lado em 2 gerações) e a tranca do capítulo 2 (só quando o capítulo 2 existir).
