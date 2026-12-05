---
tags: [blightborn, sistema, mapa, level-design]
status: rascunho
---

# Mapa Metroidvania

> Proposta de game design, pedida por Italo em 2026-12-05 e **refeita no mesmo dia no formato de capítulos**, depois da explicação dele. **Nada aqui está implementado.** Nomes, números e a ordem das relíquias são sugestões para ele cortar, trocar e aprovar. O que já existe no jogo está descrito em [[Mundo e Salas]].

## Objetivo
Dar ao mundo uma estrutura **bem metroidvania, mas guiada**, feita para co-op:

1. **O jogo é dividido em capítulos.** Cada capítulo é uma área grande, com nome próprio, várias salas interligadas dentro dela e o seu próprio refúgio. *(direção do Italo)*
2. **Cada capítulo se fecha com duas grandes raids** (dungeons com desafio e chefe no fim) e as suas missões. Fechou, abre o capítulo seguinte. *(direção do Italo)*
3. **Toda sala é abarrotada de inimigos.** A exploração é feita abrindo caminho à força.
4. **O mundo é de todo mundo.** Um servidor só, até ~50 pessoas por sala, inimigos compartilhados que renascem.

Reforça os [[Pilares de Design]]: herói em desvantagem, longe de casa, e só fica com o que consegue trazer de volta.

## O que os melhores ensinam

Estudo dos jogos de referência. Para cada um: o que ele faz melhor que os outros e o que isso vira no Blightborn.

| Jogo | O que ele faz melhor | O que levamos |
|---|---|---|
| **Super Metroid** | Ensina sem texto. A sala onde se ganha um item só deixa sair usando o item. Mostra a tranca muito antes da chave (a porta colorida que você vê na primeira hora). | **Saída-prova**: toda relíquia fica numa sala cuja saída exige a relíquia. **Tranca à vista**: as argolas, rachaduras e paredes altas aparecem já nas primeiras salas. |
| **Symphony of the Night** | O castelo é um lugar de verdade (biblioteca, capela, relojoaria), com salas de formatos muito diferentes. E o castelo invertido: o mesmo mapa, virado, vale por dois. | Cada ala é um pedaço reconhecível do castelo e do vale. **A praga é o nosso castelo invertido**: a mesma sala muda de moradores e de rotas conforme a região está Contida, Disputada ou Tomada. |
| **Hollow Knight** | Um centro (a cidade e as Encruzilhadas) de onde tudo sai e para onde tudo volta. Depois da primeira habilidade o mapa abre em várias direções e cada um faz a sua ordem. Bancos, atalhos de mão única, áreas opcionais perigosas visíveis cedo. | Todo capítulo tem **uma sala-centro** com várias saídas (no cap. 1, o Poço da Guarda). Ossário alcançável cedo e perigoso de propósito. |
| **Silksong** | Mundo vertical (sobe-se o reino). Salas de emboscada que trancam e soltam ondas. Mural de pedidos que manda o jogador de volta a lugares conhecidos. | Eixo vertical forte: muralhas em cima, catacumbas embaixo. **Portões de Sangue** em poucas salas-chave. O mural do Refúgio já existe e passa a mostrar a jornada do capítulo. |
| **Ori** | Travessia é prazer, não só chave. O melhor truque: usar o inimigo e o projétil dele como trampolim. | Com sala cheia de bicho, **o inimigo vira plataforma**: o mergulho (↓↓ no ar) quica em quem acerta. Custa pouco e muda tudo. |
| **Blasphemous** | Atalhos estilo Dark Souls (o portão que só abre por dentro, o elevador). Relíquias que mudam o mundo em vez de dar um movimento. Lição negativa: espinho que mata na hora irrita. | Atalhos abertos **pelo lado de lá**. Nada de morte instantânea por cenário: queda e espinho tiram vida e devolvem ao último chão firme. |
| **Dead Cells** | O combate dita o desenho: cada pedaço de fase tem um propósito e um "orçamento" de inimigos; cada bioma tem combinações de inimigos pensadas para se cobrirem. Runas permanentes abrem ramos. | **Moldes de sala** com propósito e orçamento (ver abaixo). Inimigos colocados por **função**, em duplas que se completam. |
| **Ender Lilies** | Habilidades vêm de chefes. O mapa pinta a sala de outra cor quando não sobra nada para achar nela. Descanso com viagem rápida farta. | Relíquia é prêmio do chefe da 1ª raid. **Sala completa muda de cor no mapa.** |
| **Castlevania: Harmony of Despair** e **MapleStory** | Os únicos da lista com muita gente no mesmo mapa lateral. Harmony: um mapa só, visto inteiro, cada um por um caminho. Maple: salas de vários andares em **anel**, com bichos renascendo em todos os andares, para o povo circular sem fila. | **Regra do anel**: toda sala de combate tem pelo menos um circuito fechado (caminho de cima e de baixo). Renascimento **por ninho**, visível, sem bicho brotando do nada. |

Fontes consultadas estão no fim. Três páginas (PC Gamer, o diário do designer de Dead Cells e a entrevista de Blasphemous na Game Developer) não abriram daqui por bloqueio de rede; o que está escrito sobre elas vem dos resumos da busca e do que conheço dos jogos.

### As sete regras que saem do estudo
1. **Um centro, vários raios, e todo raio volta ao centro** por um atalho.
2. **Tranca antes da chave.** O jogador vê o obstáculo, guarda na cabeça, e volta.
3. **Saída-prova.** Quem pega a relíquia só sai usando a relíquia.
4. **Toda relíquia serve para andar e para bater.** Nunca uma chave disfarçada.
5. **Cada relíquia nova reabre o que ficou para trás.** Capítulos antigos guardam trancas de relíquias futuras.
6. **Cada sala tem um formato, um propósito e uma lição.** Nada de "mais um corredor".
7. **Cada ala tem uma cara e um marco** que se vê de longe (a caveira do Colosso, o sino, as forcas).

## A estrutura: capítulos

```
 CAPÍTULO 1                    CAPÍTULO 2                 CAPÍTULO 3
 Estrada dos Enforcados  ==>   Cisterna Seca       ==>    Adarve          ==>  ...
 refúgio: o Refúgio            refúgio próprio            refúgio próprio
 3 missões + 2 raids           3 missões + 2 raids        3 missões + 2 raids
 relíquia: Corrente            relíquia: Marreta          relíquia: Cravos
```

### O que todo capítulo tem
| Peça | Regra |
|---|---|
| **Um nome e uma cara** | Área grande com tema, paleta, inimigos e um marco próprios |
| **Um refúgio** | Zona segura e lobby do capítulo: guarda cinzas, repõe ataduras, tem mural, lojistas e gente. O do capítulo 1 é o Refúgio que já existe |
| **10 a 12 salas abertas** | Mundo compartilhado, interligadas pelas bordas, abarrotadas. Um centro com vários raios, como manda o gênero |
| **3 missões** | As do mural, só do grupo, como já são hoje |
| **2 raids** | Dungeons com porta **dentro do mundo**: é preciso achar a porta. Sequência de salas, desafio próprio e chefe no fim |
| **1 relíquia de travessia** | Prêmio da 1ª raid. Sem ela não se chega à porta da 2ª: é o que guia a ordem |
| **1 chefe global** | Do mundo aberto, para todos na sala, como a Mãe das Carcaças |
| **Praga, eventos e obras próprios** | Cada capítulo é uma região do [[Mundo Vivo Online]] |
| **Um portão para o próximo capítulo** | Abre para a conta que fez as 3 missões e as 2 raids |

### Como se fecha um capítulo
1. Chegar ao refúgio do capítulo. O mural mostra a **jornada**: 3 missões, 2 raids.
2. Explorar as salas abertas, fazer as missões, **achar a porta da 1ª raid** (o mural dá rumores, não um ponto no mapa).
3. Vencer a 1ª raid: ganha a **relíquia** do capítulo e o primeiro selo.
4. Com a relíquia, alcançar a parte do mapa que estava trancada e a porta da 2ª raid.
5. Vencer a 2ª raid: segundo selo. Com as missões feitas, o portão do próximo capítulo abre.

É metroidvania dentro do capítulo (tranca, relíquia, volta) e guiado entre capítulos (um depois do outro).

### O que é uma raid
- **Porta no mundo.** Uma entrada grande e reconhecível numa sala aberta, com um átrio limpo na frente onde o grupo se junta. Depois de achada, aparece no mapa e no mural.
- **Só do grupo.** Até 6 pessoas (sugestão), com Sinal de Socorro como nas missões. Dentro vale a regra das ataduras contadas.
- **5 a 6 salas**, cada uma com uma ideia: limpar, atravessar, ondas, um desafio que pede cooperação (duas alavancas, um segura e outro passa), um minichefe no meio e o **chefe no fim**.
- **Chefe com mecânica**, não só mais vida: é o lugar dos chefes desmontáveis e do chefe parado que fica invulnerável por fases, que o Italo já tinha pedido.
- **Repetível.** A primeira vitória dá relíquia e selo; as seguintes dão o espólio da raid.
- Tecnicamente é uma missão maior: usa a mesma sequência de salas com grade que já existe.

### Voltar a capítulos antigos
- De qualquer refúgio aberto viaja-se para outro refúgio aberto.
- Todo capítulo guarda **2 ou 3 trancas de relíquias futuras** (uma parede alta, um piso rachado). Quem volta com a relíquia nova acha salas e tesouros que não alcançava. É o "volto depois" do gênero, sem travar o caminho principal.
- Veterano responde Sinal de Socorro de capítulo antigo: mantém as primeiras áreas vivas e os novatos acompanhados.

## As relíquias de travessia

Hoje o herói tem pulo (~70 px, um degrau e meio), esquiva, combo com golpes direcionais e quatro habilidades. Proposta: **uma relíquia por capítulo**, mais um ajuste de graça.

**Relíquia é da conta, não do herói.** Quando vierem outros heróis, ninguém refaz os capítulos nem fica preso por trocar de personagem. Por isso nenhuma relíquia usa elemento.

| Capítulo | Relíquia | Travessia | Combate | Tranca que ela abre (como se vê) |
|---|---|---|---|---|
| desde o começo | **Ricochete** (ajuste do ↓↓ no ar que já existe) | Acertar um inimigo ou um lampião pendurado com o mergulho devolve o herói para cima | Fica-se no ar por cima da multidão, de cabeça em cabeça | Nenhuma: é o tempero das salas cheias |
| 1 | **Corrente do Enforcado** | Lança a corrente numa **argola de ferro** e balança até ela | Puxa inimigo leve para perto; em inimigo pesado, puxa o herói até ele (usa o [[Deslocamento de Inimigos]]) | Vãos largos com argola no teto. **As forcas têm argolas desde a primeira sala** |
| 2 | **Marreta do Capataz** | O mergulho (↓↓ no ar) quebra **piso rachado** | Onda de choque ao pousar: derruba quem está em volta | Pisos com rachadura que solta poeira |
| 3 | **Cravos de Escalada** | Agarra em parede e pula dela | Golpe saindo da parede derruba; foge do chão lotado | Paredes altas demais. Chapa de **ferro liso** é a única que não segura |
| 4 | **Asas de Cinza** | Segundo pulo no ar | Reinicia o Ricochete e estica combos aéreos | Beiradas a dois pulos de altura |

O pulo duplo fica para o fim de propósito: é a relíquia que mais estraga desafio de plataforma.

## Capítulo 1: Estrada dos Enforcados

Engloba **tudo o que existe hoje** (o castelo, a parte de cima, a de baixo, o chefe) e cresce para 11 salas abertas, 2 raids e o Refúgio. As salas atuais não saem do lugar; três mudam de nome porque o nome delas passa a ser de capítulo.

```
                              [Campanário]  (volta com os Cravos, cap. 3)
                                   |V
 [RAID 1          ]--[Passadiço ]--[Muralha  ]-----------------.
 [Torre do Carrasco]  [dos Corvos]  [Quebrada ]                : C, só desce
                                       |                       v
                                       |    .--[Descida das]==> CAPÍTULO 2 (selos)
                                       |   /   [Águas      ]
 [Refúgio]--[Pátio das]--[Poço da Guarda]--C--[Ponte Caída]--[Átrio dos ]--[RAID 2             ]
            [Forcas   ]   (centro)                           [Penitentes]  [Catedral do Colosso]
                 |C            |
            [Vala Comum]   [Ossário ☠☠]
                               |M
                           [Catacumbas]  (volta com a Marreta, cap. 2)

 C = Corrente   M = Marreta   V = Cravos   ☠☠ chefe global
```

Versão desenhada, com simulador: [Mapa do Blightborn em capítulos](https://claude.ai/artifact/U7yFYDzsQM7CAetyqbxumt).

### Salas abertas

"Tela" = 640 x 360. Inimigos: com 1 jogador na sala → teto com a sala cheia de gente.

| Sala | Molde | Tamanho | Inimigos | A ideia de construção |
|---|---|---|---|---|
| Refúgio *(existe)* | Refúgio | — | 0 | O castelo dos sobreviventes; lobby do capítulo |
| Pátio das Forcas *(é a sala "Estrada dos Enforcados" de hoje)* | Corredor de matança | 3 x 1,2 telas | 16 → 36 | Três pátios de forca, um bando em cada. As argolas já estão lá, fora de alcance. Poço com tábuas para a Vala |
| Poço da Guarda *(é a "Cisterna Seca" de hoje)* | Centro vertical | 2 x 2,5 | 18 → 40 | O centro do capítulo, cinco saídas. Um bando por patamar, cuspidores no alto |
| Muralha Quebrada *(é o "Adarve" de hoje)* | Ponte | 2,7 x 1,2 | 14 → 30 | Corvos mergulhando, besteiros nas ameias. O rombo do fim fica depois de um vão com argola e cai no Átrio |
| Passadiço dos Corvos | Ponte estreita | 2,5 x 1 | 12 → 26 | Pranchas sobre o vazio, ninhos nas vigas. No fim, **a porta da Torre** |
| Ossário *(existe)* | Corredor baixo | 2,5 x 0,8 | 18 → 38 | Teto baixo. A Mãe das Carcaças continua aqui. No fundo, um piso rachado |
| Vala Comum | Câmara de ninho | 2 x 1,2 | 20 → 44 | Montes de corpos de onde saem rastejantes. Calar os ninhos deixa a sala quieta |
| Ponte Caída | Ponte sobre abismo | 3 x 1,5 | 16 → 34 | Arcos quebrados, argolas, cuspidores em cima dos pilares. É a prova da Corrente |
| Átrio dos Penitentes | Arena em anéis | 2,5 x 1,5 | 22 → 48 | Bancos como degraus, elites. Ao fundo, **a porta da Catedral** |
| Descida das Águas | Respiro | 1,5 x 1 | 4 → 10 | A escadaria que desce para a Cisterna, fechada pelo portão dos dois selos |
| Campanário Rachado | Poço de escalada | 1 x 3,5 | 12 → 24 | Só se sobe com os Cravos (cap. 3). No topo, o sino |
| Catacumbas Baixas | Labirinto de 3 andares | 3 x 2 | 24 → 50 | Só se entra com a Marreta (cap. 2). A sala mais cheia do capítulo |

### Raid 1: Torre do Carrasco
Porta no fim do Passadiço dos Corvos. Alcançável sem relíquia. Prêmio da primeira vitória: **Corrente do Enforcado** e o 1º selo.

| # | Sala | Ideia |
|---|---|---|
| 1 | Portaria | Limpar. Apresenta o enforcado que despenca do teto |
| 2 | Escada das Celas | Subida em espiral; celas que se abrem e soltam bandos |
| 3 | Sala das Roldanas | Desafio de grupo: duas alavancas ao mesmo tempo sobem a grade. Minichefe **Carcereiro**, que puxa os heróis |
| 4 | Cadafalso | Ondas num palco estreito com alçapões |
| 5 | Terraço do Carrasco | **O Carrasco**: usa a corrente contra o grupo (o chefe ensina a relíquia). De tempos em tempos pendura um herói, e os outros têm de cortar a corda |

### Raid 2: Catedral do Colosso
Porta no fundo do Átrio dos Penitentes, que só se alcança com a Corrente. Prêmio: o 2º selo.

| # | Sala | Ideia |
|---|---|---|
| 1 | Nártex | Limpar. Elites em fila |
| 2 | Galeria dos Vitrais | Travessia de argola em argola sobre o vazio, sob cuspidores |
| 3 | Cripta dos Sinos | Ninhos que só se calam tocando três sinos em ordem |
| 4 | Coro | Minichefe em dupla: um escudo e um atirador |
| 5 | Transepto | Ondas, com o Colosso batendo na parede ao fundo |
| 6 | Nave do Colosso *(a sala existe)* | **O Colosso** como chefe desmontável: braços e costas caem em fases, e cada pedaço arrancado solta um bando |

## Próximos capítulos (esboço)

Só a espinha, para mostrar que o formato se repete. Detalhar um de cada vez.

| | Capítulo 2: Cisterna Seca | Capítulo 3: Adarve |
|---|---|---|
| **Cara** | Debaixo do castelo: pedra úmida, arcos, canos, breu | O alto das muralhas: vento, madeira podre, céu aberto |
| **Refúgio** | A Comporta: acampamento num reservatório seco | A Torre de Vigia: sobreviventes entrincheirados num torreão |
| **Quem mora** | Saqueadores disputando com a praga | Corvos da praga, desertores |
| **Salas abertas** (ideias) | Galeria das Comportas, Aqueduto Partido, Pedreira dos Saqueadores, Poço das Raízes, Câmara das Águas | Passarelas, torreões em sequência, pontes de corda |
| **Raid 1 (dá a relíquia)** | Barracão do Capataz → **Marreta** | Ninho da Rainha → **Cravos** |
| **Raid 2** | Reservatório Negro: chefe parado, invulnerável por fases | Fortaleza do Estandarte: chefe a definir |
| **Volta a capítulos antigos** | Marreta abre as Catacumbas do cap. 1 | Cravos abrem o Campanário do cap. 1 |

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
| **Portão de Sangue** | Fechado | Ondas; guarda relíquia ou chefe |
| **Centro** | Muitas saídas | Orientação; menos bicho |
| **Santuário** | Pequeno | Respiro: segredo, vista, porta de raid |

### Gramática de construção
- **Regra do anel.** Sala de combate tem pelo menos um circuito (por cima e por baixo). Com dez pessoas e trinta bichos, corredor de fila única vira engarrafamento.
- **Chão de briga largo.** Plataforma onde se luta tem no mínimo 150 px; andaime estreito é só passagem.
- **Teto alto onde se luta.** Dois degraus livres (92 px) acima de todo chão de briga, para o corte que sobe e os lançamentos.
- **Entrada limpa.** Os primeiros 120 px depois de cada porta não têm inimigo nem ninho: ninguém chega apanhando, muito menos numa sala que outros já acordaram.
- **Começo, teste, virada, prêmio.** A sala apresenta a ideia com folga, repete apertado, vira a ideia de lado (o mesmo bicho, agora em cima de você) e paga com cinzas, atalho ou vista.
- **Degrau continua 46 px**; vão sem relíquia até 110 px; vão de Corrente de 180 a 320 px; parede de Cravos acima de 3 degraus; beirada de Asas a 2,5 degraus.
- **Cenário não mata na hora.** Queda no vazio ou espinho: tira vida e devolve ao último chão firme.
- **Um respiro a cada 3 ou 4 salas** (santuário ou centro).

### Quanto bicho cabe
- **Pressão alvo:** 6 a 9 inimigos por tela em zona de briga, 2 a 4 em zona de passagem. Hoje a Estrada tem menos de 2 por tela.
- **Bando, não indivíduo.** A unidade de desenho é o bando de 4 a 7: uns 60% de carne de canhão, 25% de especialistas, 15% de elite.
- **Cresce com a sala.** Cada jogador a mais aumenta os bandos em uns 25%, até 2,5 vezes o tamanho de base. O número de **ninhos ativos** também sobe.
- **Fichas de ataque.** A sala pode ter 40 bichos, mas contra cada herói só **2 corpo a corpo e 1 à distância** atacam ao mesmo tempo; o resto cerca, ameaça e espera. É o que faz multidão ser tensa em vez de injusta. (Soma-se à fila de ataque que já existe.)
- **Renasce pelo ninho.** Todo bando tem uma **boca de ninho** visível (monte de corpos, bueiro, porta de cela, fenda com raízes). Bando morto volta por ali depois de 40 a 60 s, com 1,2 s de animação saindo, vulnerável. Ninguém brota do nada ao lado de um jogador. O fator da praga e dos eventos que já existe continua multiplicando esse tempo.
- **Calar a sala.** Em salas de ninho, as bocas têm vida e podem ser destruídas. Todas caladas: a sala fica **quieta por 5 minutos para todo mundo**, paga um bônus, conta para baixar a praga e aparece no mapa. É o objetivo de grupo de cada sala.

### Elenco por função
A Carcaça sozinha não segura sala cheia. Funções que faltam (os desenhos ficam com o Italo no PixelLab):

| Função | Proposta | Onde fica | O que cobra do jogador |
|---|---|---|---|
| Carne de canhão | Carcaça *(existe)* | Chão, em bando | Controle de grupo |
| Rasteiro | Carcaça rastejante | Sai dos montes; passa por baixo de golpe alto | Golpe baixo, ↓↓ |
| Artilharia fixa | Cuspidor (o cuspe já existe) | Laje alta | Subir até ele |
| Voador | Corvo da praga | Pontes e poços | Ricochete, corte que sobe |
| Emboscada | Enforcado que despenca | Teto, forcas | Olhar para cima |
| Bomba | Inchado | No meio do bando | Matar longe ou usar contra o bando (casa com o fogo do Aurélio) |
| Escudo | Escudeiro saqueador | Gargalos | Dar a volta, lançar, puxar com a Corrente |
| Atirador | Besteiro saqueador *(saqueador existe)* | Atrás de cobertura | Fechar distância |
| Elite | Carcereiro | Guardando saída ou tesouro | Luta de verdade; ele puxa o herói |

Duplas que se completam: escudeiro + besteiro; cuspidor no alto + rastejantes embaixo; inchado no meio de carcaças; corvos sobre ponte estreita.

## O que muda por ser online

| Questão | Proposta |
|---|---|
| **De quem é a relíquia?** | Da conta. O servidor confere: sem a relíquia, a argola não responde e o piso não quebra. |
| **Veterano carrega novato?** | Pela trava de habilidade, não: cada um precisa da sua. Pelo atalho, **sim**: o portão fecha 3 s depois de quem abriu passar, e quem estiver junto passa. Ajudar amigo é o espírito do jogo, e o risco de estar fundo demais é dele. |
| **Atalho aberto para quem?** | Por conta. Para quem já abriu, o portão cede ao chegar perto; para os outros está trancado. |
| **Piso que a Marreta quebra** | Quebra para todos e se refaz em 20 s (tábuas e entulho voltam). Quem tem a relíquia abre a passagem para o grupo descer junto. |
| **Portão de Sangue com gente entrando e saindo** | Só a saída **da frente** tranca; a porta por onde se entra nunca fecha. Quem chega no meio entra na onda em curso. Limpo, fica aberto 5 minutos para todos. |
| **Sala já acordada por outros** | Entrada limpa (regra acima) + inimigos escolhem o herói mais próximo, com teto de fichas por herói. |
| **Correr puxando a sala inteira** | A desistência (leash) que já existe resolve; bicho que desiste volta ao bando andando, não some. |
| **Raids e relíquias** | A raid é só do grupo (como as missões). A relíquia e o selo saem para toda conta do grupo que ainda não tinha, inclusive quem entrou pelo Sinal de Socorro. |
| **Amigos em capítulos diferentes** | Quem está na frente sempre pode voltar e ajudar. Quem está atrás não passa do portão do capítulo. O Sinal de Socorro de qualquer capítulo aparece no mural de todos os refúgios. |
| **Morte** | Regra do Italo mantida: perde o que juntou desde a última volta ao Refúgio. |
| **Custo no servidor** | Risco real: 40 inimigos com IA por sala vezes várias salas. Sala sem jogador não simula (conferir no código antes de subir a densidade) e a primeira etapa mede isso nas salas atuais. |

### O mapa (tecla M)
Soma ao que já existe:
- **Tranca vista fica anotada sozinha**: o toco "?" vira o ícone da tranca (argola, parede, rachadura, beirada). Resolve a queixa clássica de Hollow Knight, em que o mapa vira lista de tarefas que ninguém lembra.
- **Sala completa muda de cor** (nada mais para achar ali).
- Porta de raid descoberta, salas quietas, e a **jornada do capítulo** no canto (missões e raids feitas).

## Propostas a mais
Coisas que ninguém pediu e que acho que valem:

1. **Jornada do capítulo no mural.** Um quadro só com o que falta para fechar o capítulo (3 missões, 2 raids) e um rumor sobre onde fica cada porta. Deixa o jogo guiado sem pôr seta na tela.
2. **Veterano no mural de novato.** O Sinal de Socorro de qualquer capítulo aparece em todos os refúgios, e quem ajuda em capítulo antigo ganha em moeda do capítulo dele. Com poucos jogadores no começo, é o que impede o capítulo 1 de esvaziar.
3. **A praga redesenha rotas.** Com o capítulo Tomado, raízes crescem em pontos marcados e viram plataformas ou tapam passagens. O mesmo mapa com três leituras.
4. **Atalhos grandes como obras.** A ponte que falta na Ponte Caída entra no sistema de obras que já existe: construída por todos, vale para todos, e cai se ninguém cuidar.
5. **O Cevado.** Quando alguém morre, o bicho mais próximo come as cinzas largadas e vira uma elite marcada para todos. É a ideia dos túmulos que o Italo curtiu.
6. **Rota de veterano.** Em toda sala, um caminho pelo alto que só quem domina Ricochete e Corrente faz sem tocar o chão. Dá velocidade para atravessar sala conhecida.

## Etapas sugeridas
Nenhuma começa sem o ok do Italo.

1. **Prova do abarrotado** nas 5 salas atuais: bandos, bocas de ninho, fichas de ataque, entrada limpa, Ricochete. Mede servidor e diversão antes de construir sala nova.
2. **Moldura de capítulo:** jornada no mural, selos na conta, portão do capítulo, nomes novos das salas.
3. **Raid 1:** Passadiço, porta da Torre, as 5 salas, o Carrasco, a Corrente e as argolas.
4. **Resto do capítulo 1:** Vala Comum, Ponte Caída, Átrio, Descida das Águas.
5. **Raid 2:** Catedral e o Colosso de verdade. Capítulo 1 fechado de ponta a ponta.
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
| Vão de Corrente | 180–320 px | — | Alcance da corrente ~200 px |
| Piso quebrado se refaz | 20 s | 10–60 | |
| Portão de atalho aberto | 3 s | 2–6 | Quem estiver junto passa |
| Salas abertas por capítulo | 10–12 | 8–16 | Fora o refúgio e as raids |
| Raids por capítulo | 2 | 1–2 | Direção do Italo |
| Salas por raid | 5–6 | 4–8 | Chefe na última |
| Grupo de raid | até 6 | 4–8 | Missão hoje é até 4 |

## Notas técnicas
Só o que a proposta pediria do código, para dimensionar:
- `RoomLayout`: `add_nest` (bando + boca), `add_ring` (argola), `add_cracked` (piso/parede rachada), `add_shortcut` (portão por conta), zona de entrada limpa. `WorldAtlas.check()` passa a conferir também que nenhuma sala fica inalcançável com as relíquias previstas.
- Servidor: relíquias e atalhos em `AccountState`; bandos e ninhos em `ServerRoom`; fichas de ataque por herói; escala por jogadores presentes.
- Herói: estados novos (corrente, parede, segundo pulo) na [[Maquina de Estados do Heroi]]; Ricochete e Marreta são variações do `grave_stab` aéreo.
- Portão de Sangue reaproveita a grade das missões (`room_gate.gd`).
- Raid = missão maior: mesma sequência de salas (`MissionRooms`, `ServerMission`), com porta no mundo em vez de só o mural.
- Capítulo: `WorldAtlas` passa a ter um atlas por capítulo; refúgio por capítulo; selos e capítulo aberto em `AccountState`; praga, eventos, obras e chefe global por capítulo (`ServerRegion` já é por região).

## Questões em aberto
Decisões do Italo:
- **Nomes.** Se o capítulo 1 se chama Estrada dos Enforcados e os próximos Cisterna Seca e Adarve, as salas de hoje com esses nomes precisam de outro. Sugestão no texto: Pátio das Forcas, Poço da Guarda e Muralha Quebrada.
- **Tamanho do grupo de raid:** até 6 (sugestão), 4 como as missões, ou mais?
- **Raid sozinho:** pode entrar sozinho, com a dificuldade ajustada? Sugiro que sim enquanto o servidor tiver pouca gente.
- **Uma relíquia por capítulo**, ganha na primeira raid e exigida para chegar na segunda?
- **O Colosso** vira o chefe da segunda raid do capítulo 1? Hoje ele é chefe de sala aberta e também o final da missão "Um Corpo Só", que precisaria de outro final.
- **O que fecha o capítulo:** as 2 raids e as 3 missões, ou só as raids?
- **Relíquias da conta** (valem para todo herói)? Recomendo que sim.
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
