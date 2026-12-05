---
tags: [blightborn, sistema, mapa, level-design]
status: rascunho
---

# Mapa Metroidvania

> Proposta de game design, pedida por Italo em 2026-12-05. **Nada aqui está implementado.** Os nomes, números e a ordem das relíquias são sugestões para ele cortar, trocar e aprovar. O que já existe no jogo está descrito em [[Mundo e Salas]].

## Objetivo
Transformar a região (hoje 5 salas em linha, com 5 a 10 inimigos cada) num mapa **bem metroidvania**: interligado, com travas de habilidade, atalhos que voltam para casa e segredos, mas com duas marcas próprias do Blightborn:

1. **Toda sala é abarrotada de inimigos.** A exploração é feita abrindo caminho à força, não passeando.
2. **O mundo é de todo mundo.** Um servidor só, até ~50 pessoas por sala, inimigos compartilhados que renascem. Nenhuma regra pode supor um jogador sozinho.

Reforça os [[Pilares de Design]]: herói em desvantagem, longe de casa, e só fica com o que consegue trazer de volta.

## O que os melhores ensinam

Estudo dos jogos de referência. Para cada um: o que ele faz melhor que os outros e o que isso vira no Blightborn.

| Jogo | O que ele faz melhor | O que levamos |
|---|---|---|
| **Super Metroid** | Ensina sem texto. A sala onde se ganha um item só deixa sair usando o item. Mostra a tranca muito antes da chave (a porta colorida que você vê na primeira hora). | **Saída-prova**: toda relíquia fica numa sala cuja saída exige a relíquia. **Tranca à vista**: as argolas, rachaduras e paredes altas aparecem já nas primeiras salas. |
| **Symphony of the Night** | O castelo é um lugar de verdade (biblioteca, capela, relojoaria), com salas de formatos muito diferentes. E o castelo invertido: o mesmo mapa, virado, vale por dois. | Cada ala é um pedaço reconhecível do castelo e do vale. **A praga é o nosso castelo invertido**: a mesma sala muda de moradores e de rotas conforme a região está Contida, Disputada ou Tomada. |
| **Hollow Knight** | Um centro (a cidade e as Encruzilhadas) de onde tudo sai e para onde tudo volta. Depois da primeira habilidade o mapa abre em várias direções e cada um faz a sua ordem. Bancos, atalhos de mão única, áreas opcionais perigosas visíveis cedo. | **Cisterna como centro** com 6 saídas. Depois da 1ª relíquia, **dois ramos em qualquer ordem**. Ossário alcançável cedo e perigoso de propósito. |
| **Silksong** | Mundo vertical (sobe-se o reino). Salas de emboscada que trancam e soltam ondas. Mural de pedidos que manda o jogador de volta a lugares conhecidos. | Eixo vertical forte: muralhas em cima, catacumbas embaixo. **Portões de Sangue** em poucas salas-chave. O mural do Refúgio já existe e passa a apontar para salas do mapa. |
| **Ori** | Travessia é prazer, não só chave. O melhor truque: usar o inimigo e o projétil dele como trampolim. | Com sala cheia de bicho, **o inimigo vira plataforma**: o mergulho (↓↓ no ar) quica em quem acerta. Custa pouco e muda tudo. |
| **Blasphemous** | Atalhos estilo Dark Souls (o portão que só abre por dentro, o elevador). Relíquias que mudam o mundo em vez de dar um movimento. Lição negativa: espinho que mata na hora irrita. | Atalhos abertos **pelo lado de lá**. Nada de morte instantânea por cenário: queda e espinho tiram vida e devolvem ao último chão firme. |
| **Dead Cells** | O combate dita o desenho: cada pedaço de fase tem um propósito e um "orçamento" de inimigos; cada bioma tem combinações de inimigos pensadas para se cobrirem. Runas permanentes abrem ramos. | **Moldes de sala** com propósito e orçamento (ver abaixo). Inimigos colocados por **função**, em duplas que se completam. |
| **Ender Lilies** | Habilidades vêm de chefes. O mapa pinta a sala de outra cor quando não sobra nada para achar nela. Descanso com viagem rápida farta. | Relíquias guardadas por minichefes. **Sala completa muda de cor no mapa.** |
| **Castlevania: Harmony of Despair** e **MapleStory** | Os únicos da lista com muita gente no mesmo mapa lateral. Harmony: um mapa só, visto inteiro, cada um por um caminho. Maple: salas de vários andares em **anel**, com bichos renascendo em todos os andares, para o povo circular sem fila. | **Regra do anel**: toda sala de combate tem pelo menos um circuito fechado (caminho de cima e de baixo). Renascimento **por ninho**, visível, sem bicho brotando do nada. |

Fontes consultadas estão no fim. Três páginas (PC Gamer, o diário do designer de Dead Cells e a entrevista de Blasphemous na Game Developer) não abriram daqui por bloqueio de rede; o que está escrito sobre elas vem dos resumos da busca e do que conheço dos jogos.

### As sete regras que saem do estudo
1. **Um centro, vários raios, e todo raio volta ao centro** por um atalho.
2. **Tranca antes da chave.** O jogador vê o obstáculo, guarda na cabeça, e volta.
3. **Saída-prova.** Quem pega a relíquia só sai usando a relíquia.
4. **Toda relíquia serve para andar e para bater.** Nunca uma chave disfarçada.
5. **Depois da 1ª relíquia, o mapa abre em leque.** Ordem livre no meio, afunila no fim.
6. **Cada sala tem um formato, um propósito e uma lição.** Nada de "mais um corredor".
7. **Cada ala tem uma cara e um marco** que se vê de longe (a caveira do Colosso, o sino, as forcas).

## As relíquias de travessia

Hoje o herói tem pulo (~70 px, um degrau e meio), esquiva, combo com golpes direcionais e quatro habilidades. Proposta: **quatro relíquias na primeira região**, mais um ajuste de graça.

**Relíquia é da conta, não do herói.** Quando vierem outros heróis, ninguém refaz o mapa nem fica preso por trocar de personagem. Por isso nenhuma relíquia usa elemento.

| # | Relíquia | Travessia | Combate | Tranca que ela abre (como se vê) |
|---|---|---|---|---|
| 0 | **Ricochete** (de graça, é ajuste do ↓↓ no ar que já existe) | Acertar um inimigo ou um lampião pendurado com o mergulho devolve o herói para cima | Fica-se no ar por cima da multidão, de cabeça em cabeça | Nenhuma: é o tempero das salas cheias. Só segredos pedem ricochetes em sequência |
| 1 | **Corrente do Enforcado** | Lança a corrente numa **argola de ferro** e balança/puxa até ela | Puxa inimigo leve para perto; em inimigo pesado, puxa o herói até ele (usa o sistema de [[Deslocamento de Inimigos]]) | Vãos largos com argola no teto. **As forcas da Estrada têm argolas desde a primeira sala** |
| 2 | **Cravos de Escalada** | Agarra em parede e pula dela (sobe um poço batendo de parede em parede) | Golpe saindo da parede derruba; foge do chão lotado | Paredes altas demais. Chapa de **ferro liso** é a única parede que não segura (é como o level design diz "aqui não") |
| 3 | **Marreta do Capataz** | O mergulho (↓↓ no ar) quebra **piso rachado** e paredes rachadas por baixo | Onda de choque ao pousar: derruba quem está em volta | Pisos com rachadura que solta poeira; quase tudo que leva para as profundezas |
| 4 | **Asas de Cinza** | Segundo pulo no ar | Reinicia o Ricochete e estica combos aéreos | Beiradas a dois pulos de altura; todos os segredos de "quase alcanço"; o Portão do Norte (região 2) |

Ordem: **Corrente primeiro** (única obrigatória no começo). **Cravos e Marreta em qualquer ordem** (são os dois ramos do leque). **Asas por último**, atrás do chefe da região.

Por que essas e não outras: a Corrente nasce do tema (enforcados, forcas, argolas) e não é o "dash" que todo jogo dá primeiro. A Marreta é só deixar mais pesado um golpe que o Aurélio já tem. O pulo duplo fica para o fim de propósito: é a relíquia que mais estraga desafio de plataforma, então ela chega quando o mapa já foi vencido e serve para reabrir tudo com olhos novos.

## O mapa proposto: Vale dos Enforcados

20 salas (5 existem, 15 novas) mais o Refúgio, em 6 alas. As salas que já existem **não saem do lugar**.

```
                          [Campanário]
                               |V
 [Torre do  ]--[Passadiço ]--[Adarve]-----------.------------[Claustro]==> Portão do Norte (A)
 [Carrasco ①]  [dos Corvos]     |               : C, só desce     |A
      :                         |               v                 |
      : C (saída-prova)         |      [Átrio]-V-[Nave do ]--[Relicário ④]
      v                         |     /        [Colosso ☠]
 [Refúgio]--[Estrada dos ]--[Cisterna]--C--[Galeria das]--C--[Aqueduto]--[Câmara das ②]
            [Enforcados  ]   [Seca    ]<..V.[Comportas  ]    [Partido ]  [Águas       ]
                 |C              |  ^..........V (atalho)..........................:
            [Vala Comum]     [Ossário]              ^
                 |               |M                 :V (atalho)
            [Pedreira dos]   [Catacumbas]--[Poço das Raízes]
            [Saqueadores ]   [Baixas    ]        |M
                 |               ^           [Ventre da Mãe ☠☠]
            [Barracão do ③]......: M (saída-prova)
            [Capataz      ]

 C = Corrente   V = Cravos   M = Marreta   A = Asas   ①②③④ = onde se ganha cada relíquia
 ☠ chefe da região   ☠☠ chefe global   ....: passagem só de ida ou atalho
```

Versão desenhada, com as travas em cores e um simulador de relíquias: [Mapa do Vale dos Enforcados](https://claude.ai/artifact/U7yFYDzsQM7CAetyqbxumt).

### As alas

| Ala | Salas | Cara | Marco visível | Quem mora |
|---|---|---|---|---|
| **Baixada** | Refúgio, Estrada dos Enforcados | Céu aberto, lama, forcas | As forcas | Carcaças |
| **Águas Mortas** (centro) | Cisterna Seca, Galeria das Comportas, Aqueduto Partido, Câmara das Águas | Pedra úmida, arcos, canos | O grande poço da Cisterna | Praga x saqueadores disputando |
| **Muralhas** | Adarve, Passadiço dos Corvos, Torre do Carrasco, Campanário Rachado | Vento, ameias, madeira podre | O sino rachado | Corvos da praga, besteiros |
| **Catedral** | Átrio dos Penitentes, Nave do Colosso, Relicário, Claustro Murado | Vitral, velas vermelhas, ossos | A caveira do Colosso | Elites da praga, o Colosso |
| **Pedreira** | Vala Comum, Pedreira dos Saqueadores, Barracão do Capataz | Rocha cortada, guindastes, fogueiras | O guindaste | Saqueadores (a praga toma quando a região cai) |
| **Profundezas** | Ossário, Catacumbas Baixas, Poço das Raízes, Ventre da Mãe | Breu, raízes, verde doente | O brilho verde subindo do poço | Tudo que há de pior; a Mãe das Carcaças |

### O caminho, passo a passo
1. **Refúgio → Estrada → Cisterna.** Livre. A Estrada ensina a brigar com bando e a quicar. O jogador passa por baixo de argolas que ainda não alcança. Na Cisterna ele vê seis saídas e só três servem.
2. **Cisterna → Adarve → Passadiço → Torre do Carrasco.** Livre, subindo. No topo, o minichefe **O Carrasco** usa uma corrente contra os jogadores (o inimigo ensina o que a relíquia faz). Prêmio: **Corrente**. A saída é um vão com argolas que despeja o jogador na Estrada, ao lado do Refúgio, e destranca por dentro o portão da base da torre. Primeiro "ah, voltei para casa".
3. **O leque** (qualquer ordem):
   - **Ramo das águas:** Cisterna → Galeria das Comportas → Aqueduto Partido → Câmara das Águas (sala de ondas) → **Cravos**. Saída escalando até uma beirada alta da Cisterna.
   - **Ramo da pedreira:** Estrada → Vala Comum → Pedreira → Barracão, minichefe **O Capataz** → **Marreta**. Saída quebrando o piso do barracão, que cai nas Catacumbas.
4. **O Colosso.** Entrada nobre pelo Átrio (precisa dos Cravos para alcançar a porta alta) ou entrada suja pela queda do Adarve (precisa da Corrente para chegar ao rombo). Vencido uma vez, o Relicário abre para aquela conta: **Asas de Cinza**. Saída pelo Claustro, que devolve ao Adarve.
5. **Fim de região.** Com Marreta: Ossário → Catacumbas → Poço das Raízes → **Ventre da Mãe** (chefe global). Com Asas: Portão do Norte, a porta da próxima região, e o topo do Campanário.

### Ficha das salas

"Tela" = 640 x 360 (o que a câmera mostra). Inimigos: com 1 jogador na sala → teto com a sala cheia de gente.

| Sala | Molde | Tamanho | Inimigos | A ideia de construção |
|---|---|---|---|---|
| Estrada dos Enforcados *(existe)* | Corredor de matança | 3 x 1,2 telas | 16 → 36 | Três pátios de forca, um bando em cada. Rota alta de argola em argola (depois da Corrente) passa por cima de tudo. Poço com tábuas para a Vala |
| Cisterna Seca *(existe)* | Centro vertical | 2 x 2,5 | 18 → 40 | Um bando por patamar; cuspidores nas lajes altas cobrindo quem sobe. Com Cravos, a parede vira via expressa. Fogo de vigia no meio |
| Adarve *(existe)* | Ponte | 2,7 x 1,2 | 14 → 30 | Corvos mergulhando e besteiros atrás de ameias. O rombo do fim fica depois de um vão com argola |
| Passadiço dos Corvos | Ponte estreita | 2,5 x 1 | 12 → 26 | Pranchas sobre o vazio, ninhos de corvo nas vigas. Sala de Ricochete: quem quica bem atravessa pelo ar. Fogo de vigia |
| Torre do Carrasco | Poço subindo + arena | 1,5 x 3 | 14 → 30 + minichefe | Sobe-se em espiral com enforcados que despencam do teto. Arena redonda no topo |
| Campanário Rachado | Poço de escalada | 1 x 3,5 | 12 → 24 | Só parede e viga. No topo, o sino (ver "Propostas a mais") |
| Galeria das Comportas | Arena em anéis | 2 x 2 | 20 → 44 | Três andares ligados nas pontas: o melhor lugar da região para brigar em grupo. Três ninhos |
| Aqueduto Partido | Ponte sobre abismo | 3,5 x 1,5 | 16 → 34 | Arcos quebrados, argolas, cuspidores em cima dos pilares. Fogo de vigia |
| Câmara das Águas | Portão de Sangue | 1,5 x 1,5 | 3 ondas | Tranca a saída da frente, solta três ondas, entrega os Cravos |
| Átrio dos Penitentes | Corredor + Portão de Sangue | 2,5 x 1,5 | 22 → 48 | Fileiras de bancos como degraus, elites guardando a porta alta da Nave |
| Nave do Colosso *(existe)* | Chefe | 1,7 x 1,5 | chefe + reforços | Com 5 ou mais na sala, carcaças entram pelas laterais durante a luta |
| Relicário | Santuário | 1 x 1 | 0 | Silêncio. As Asas. Saída a dois pulos de altura |
| Claustro Murado | Arena em anéis | 2 x 1,5 | 18 → 40 | Galeria em volta de um pátio; Portão do Norte fechado ao fundo. Fogo de vigia |
| Vala Comum | Câmara de ninho | 2 x 1,2 | 20 → 44 | Montes de corpos de onde saem rastejantes. Calar os ninhos abre a Pedreira. Fogo de vigia na entrada |
| Pedreira dos Saqueadores | Arena em anéis, alta | 3 x 2,5 | 22 → 48 | Bancadas de pedra em degraus, guindastes com argola, escudeiros embaixo e besteiros em cima |
| Barracão do Capataz | Minichefe | 1,7 x 1,2 | minichefe + capangas | Piso de tábua rachado no meio: é por ele que se sai |
| Ossário *(existe)* | Corredor baixo | 2,5 x 0,8 | 18 → 38 | Teto baixo, não dá para fugir pelo ar. Piso rachado no fundo |
| Catacumbas Baixas | Labirinto de 3 andares | 3 x 2 | 24 → 50 | Alçapões e pisos rachados ligam os andares; escuro. Fogo de vigia |
| Poço das Raízes | Poço descendo | 1,5 x 3,5 | 18 → 38 | Raízes da praga como plataformas; inchados que explodem em cadeia |
| Ventre da Mãe | Chefe global | 2,5 x 1,5 | chefe + ninhada | Arena de três andares pensada para 50 pessoas |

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
| **Santuário** | Pequeno | Respiro: fogo de vigia, relíquia, segredo |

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
| **Minichefes e relíquias** | Minichefe é do mundo, como o Colosso: quem está na sala luta junto, volta em poucos minutos. A relíquia sai para toda conta que participou e ainda não tinha. |
| **Morte** | Regra do Italo mantida: perde o que juntou desde a última volta ao Refúgio. |
| **Custo no servidor** | Risco real: 40 inimigos com IA por sala vezes várias salas. Sala sem jogador não simula (conferir no código antes de subir a densidade) e a primeira etapa mede isso nas salas atuais. |

### Fogos de vigia
Seis pontos de descanso: Cisterna, Passadiço, Aqueduto, Vala Comum, Catacumbas e Claustro.
- Acender (por conta) permite **sair do Refúgio direto para aquele fogo**. É viagem rápida só de ida.
- **Não guarda cinzas nem repõe ataduras.** Guardar continua sendo voltar andando ao Refúgio. Entrar fundo fica fácil; voltar vivo é o jogo.
- Com a região **Tomada**, os fogos das alas mais fundas apagam até a praga recuar.

### O mapa (tecla M)
Soma ao que já existe:
- **Tranca vista fica anotada sozinha**: o toco "?" vira o ícone da tranca (argola, parede, rachadura, beirada). Resolve a queixa clássica de Hollow Knight, em que o mapa vira lista de tarefas que ninguém lembra.
- **Sala completa muda de cor** (nada mais para achar ali).
- Fogos de vigia acesos, salas quietas e minichefes de pé.

## Propostas a mais
Coisas que ninguém pediu e que acho que valem:

1. **A praga redesenha rotas.** Com a região Tomada, raízes crescem em 3 ou 4 pontos marcados e viram plataformas ou tapam passagens. Contida, a água volta a correr num trecho do Aqueduto e outra rota abre. O mesmo mapa com três leituras, e um motivo para o grupo querer mexer na praga.
2. **Atalhos grandes como obras.** A ponte que falta no Aqueduto e o guindaste da Pedreira entram no sistema de obras que já existe: construídos por todos, valem para todos, e caem se ninguém cuidar.
3. **O sino do Campanário.** Quem chega ao topo pode tocar: as salas da ala acordam em dobro por 60 s para quem estiver lá, com cinzas em dobro. Horda por escolha, e um motivo para subir de novo.
4. **O Cevado.** Quando alguém morre, o bicho mais próximo come as cinzas largadas e vira uma elite marcada para todos. Quem matar divide com o dono, se ele voltar a tempo. É a ideia dos túmulos que o Italo curtiu, casada com a corrida ao corpo dos metroidvanias.
5. **Segredos de dupla.** Uns poucos tesouros pedem duas pessoas (um segura a alavanca, o outro passa). Nunca no caminho principal.
6. **Rota de veterano.** Em toda sala, um caminho pelo alto que só quem domina Ricochete e Corrente faz sem tocar o chão. Não dá prêmio: dá velocidade para atravessar sala conhecida.

## Etapas sugeridas
Nenhuma começa sem o ok do Italo.

1. **Prova do abarrotado** nas 5 salas atuais: bandos, bocas de ninho, fichas de ataque, entrada limpa, Ricochete. Mede servidor e diversão antes de construir sala nova.
2. **Primeiro anel:** Passadiço, Torre do Carrasco, Corrente, argolas, atalho para a Estrada.
3. **O leque:** ramo das águas (Cravos) e ramo da pedreira (Marreta), com os inimigos novos de cada um.
4. **Catedral:** Átrio, Relicário, Claustro, Asas; Colosso com reforços.
5. **Profundezas:** Catacumbas, Poço das Raízes, Ventre; mudança do chefe global.
6. **Camada viva:** fogos de vigia, rotas da praga, obras-atalho, sino, Cevado, mapa com trancas.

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

## Notas técnicas
Só o que a proposta pediria do código, para dimensionar:
- `RoomLayout`: `add_nest` (bando + boca), `add_ring` (argola), `add_cracked` (piso/parede rachada), `add_shortcut` (portão por conta), zona de entrada limpa. `WorldAtlas.check()` passa a conferir também que nenhuma sala fica inalcançável com as relíquias previstas.
- Servidor: relíquias e atalhos em `AccountState`; bandos e ninhos em `ServerRoom`; fichas de ataque por herói; escala por jogadores presentes.
- Herói: estados novos (corrente, parede, segundo pulo) na [[Maquina de Estados do Heroi]]; Ricochete e Marreta são variações do `grave_stab` aéreo.
- Portão de Sangue reaproveita a grade das missões (`room_gate.gd`).

## Questões em aberto
Decisões do Italo:
- **Relíquias da conta** (valem para todo herói)? Recomendo que sim.
- **A Mãe das Carcaças desce** do Ossário para o Ventre (atrás da Marreta)? Hoje qualquer um chega nela; ele disse que chefe global é "quase endgame".
- **Colosso alcançável só com a Corrente** (pela queda do Adarve) ou só depois dos dois ramos?
- **Atalho deixa o amigo passar junto?**
- **Fogos de vigia** como ponto de partida, sem guardar cinzas?
- **Tamanho:** 20 salas para a primeira região é o alvo certo?
- Nomes de salas, relíquias e inimigos: todos provisórios.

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
