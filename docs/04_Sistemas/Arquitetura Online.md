---
tags: [blightborn, sistemas, online, arquitetura]
status: rascunho
---

# Arquitetura Online

Estudo pedido pelo Italo em 2026-12-02: como colocar o Blightborn online, com salas livres de até 50 jogadores, de um jeito viável e barato. Complementa [[Mundo Vivo Online]] (o design) e [[Mundo e Salas]] (as salas que já existem offline).

> [!info] Status
> **Decidido pelo Italo em 2026-12-02:** o servidor manda em tudo (inclusive no herói), o login é pelo Discord com o jogador escolhendo só o apelido, e tudo deve nascer pensado contra trapaça. O resto é proposta até ele aprovar. As decisões que faltam estão em [[#Decisões para o Italo]].

## Resumo em 6 linhas

1. **Um servidor dedicado**, que é o próprio jogo em Godot rodando sem tela, num VPS Linux em São Paulo.
2. **O servidor é dono do mundo**: inimigos, vida de todo mundo, dano, drops, cinzas, praga, obras, chefe global.
3. **O servidor manda também no herói** (decidido). O cliente só envia os botões apertados; para o herói não parecer atrasado, o cliente **prevê** o movimento na hora e corrige quando o servidor discorda.
4. **Só as salas com gente dentro são simuladas.** Missão é a mesma coisa que uma sala do Mundo, só que privada do grupo.
5. **Custo:** R$ 0 enquanto for protótipo (servidor no PC do Italo) e por volta de **R$ 45 a R$ 80 por mês** quando abrir para os ~25 jogadores.
6. **Antes de construir tudo, um protótipo de risco:** o herói previsto com atraso de rede falso (para sentir o combate) e uma sala com 50 heróis falsos (para medir banda e CPU).

## O que foi pedido

- Jogo só online, um servidor só.
- No Mundo, todos na sala se veem e lutam juntos, até ~50 por sala. No começo, ~25 jogadores no total.
- Nas Missões, só o grupo.
- Estado da região (praga 0 a 100, obras, eventos, chefe global com uma vida só para todos) mora no servidor.

## Modelos de rede considerados

| Modelo | Como funciona | Para o Blightborn |
|---|---|---|
| **Um jogador hospeda (P2P / host)** | O PC de um jogador é o servidor da sala. | Não existe "mundo único": o estado da região sumiria quando o host sai. Descartado. |
| **Servidor dono do mundo, cliente dono do próprio herói** | O servidor simula inimigos e guarda o que tem valor. O cliente move o próprio herói e avisa. | Mais barato e responsivo, mas um trapaceiro mexeria no próprio movimento e em "não levar" golpes. Era a minha recomendação; não foi a escolhida. |
| **Servidor manda em tudo, com predição** (escolhido) | O servidor simula até o herói. O cliente manda só os botões, prevê o resultado e corrige. | O mais seguro: o cliente não decide nada. Custa mais trabalho (a Godot não traz predição pronta) e a esquiva precisa de cuidado para não parecer atrasada. |

**Decisão do Italo (2026-12-02): servidor manda em tudo.** Faz sentido para um jogo só online, com mundo compartilhado, economia de cinzas e obras coletivas: nada do que um jogador faz na própria máquina vale sem o servidor concordar.

O preço dessa escolha, sem enfeite:
- As etapas 1 e 2 ficam maiores (ver [[#Plano de etapas]]).
- O código do herói precisa ser reorganizado para poder ser "rebobinado e refeito" (ver [[#O que muda no código atual]]).
- A sensação da esquiva vira o maior risco do projeto online, e é o que o protótipo testa primeiro.

## Visão geral

```mermaid
flowchart LR
    subgraph Jogadores
        C1[Cliente Godot<br/>Windows .exe]
        C2[Cliente Godot]
        C3[...]
    end
    subgraph VPS["VPS Linux em São Paulo"]
        S[Servidor Godot sem tela]
        S --> R1[Sala: Estrada]
        S --> R2[Sala: Cisterna]
        S --> M1[Missão do grupo A]
        S --> REG[Estado da região<br/>praga, obras, chefe, eventos]
        S --> DB[(Contas e progresso)]
    end
    C1 <-- ENet / UDP --> S
    C2 <-- ENet / UDP --> S
    C3 <-- ENet / UDP --> S
```

- **Mesmo projeto Godot para cliente e servidor.** O servidor é exportado com o modo "dedicated server" da Godot 4 (Linux, sem tela, sem texturas nem sons no pacote). Isso deixa reaproveitar a IA dos inimigos que já existe, sem reescrever em outra linguagem.
- **Transporte: ENet (UDP)**, que já vem na Godot. WebSocket só seria necessário se o jogo fosse rodar no navegador.
- **Sempre cliente e servidor, mesmo testando sozinho.** Sem servidor configurado, o `.exe` sobe um servidor local escondido e conecta nele. Assim existe um caminho só de código e o Italo continua testando pelo `.exe` como hoje.

## Como a sincronização funciona

### Salas no servidor

- Cada sala com jogadores vira uma **instância de sala** no servidor, com a física dela isolada das outras.
- Sala vazia é desligada. O que precisa sobreviver (quem morreu, chefe caído e quando volta) fica no estado da região, como o `WorldState` já faz hoje.
- **Missão = instância privada**, criada para o grupo e destruída no fim. O sinal de socorro só coloca mais um jogador nessa instância.
- **Trocar de sala:** o cliente avisa que cruzou a borda, o servidor tira o herói de uma instância, põe na outra e manda o retrato da sala nova.

### Heróis

- **O servidor simula todos os heróis**, com o mesmo código de estados e física que roda no cliente.
- **O cliente manda só a entrada**: direção e botões de cada quadro de física, numerados. Nunca posição, nunca dano.
- **Predição:** o cliente roda o próprio herói na hora com a mesma entrada, sem esperar a resposta. O herói responde no mesmo quadro, como hoje.
- **Correção:** o servidor devolve o estado oficial e o número da última entrada que processou. Se bater com o que o cliente previu, nada acontece. Se não bater (levou um golpe que não viu, foi empurrado), o cliente volta ao estado oficial e refaz as entradas que ainda não foram confirmadas. Bem feito, isso é invisível quase sempre.
- **Os heróis dos outros** são fantoches: desenhados com ~100 ms de atraso para o movimento ficar liso (interpolação).
- **Ferramenta:** existe um addon gratuito para Godot, o **netfox**, que já traz predição, correção e interpolação em GDScript. O protótipo decide entre usar o netfox ou escrever a nossa versão enxuta.

### Inimigos

- **Só o servidor pensa.** A máquina de estados do inimigo (ronda, perseguição, ataque) roda só lá.
- Os clientes recebem ~20 retratos por segundo (posição, estado, lado, vida) e desenham fantoches interpolados.
- **Começo de ataque é um evento com hora marcada.** Todos os clientes mostram o aviso (os 0,55 s de antecipação) no mesmo instante. Essa antecipação longa, que já é regra do jogo, absorve bem o atraso da rede.
- **Alvo:** hoje o inimigo mira "o herói". Passa a escolher entre os heróis da sala (o mais perto, ou quem mais bateu nele). A fila de ataque passa a valer por herói alvo.

### Dano

**Tudo é decidido no servidor.** Os hitboxes de heróis e inimigos existem lá e é lá que encostam.

| Situação | No servidor | Na tela do jogador |
|---|---|---|
| **Herói bate no inimigo** | O hitbox do herói simulado encosta no inimigo. Dano, empurrão e morte saem daí. | O golpe sai na hora (predição). Faísca e hitstop podem ser previstos; o número de dano e a vida só mudam com a confirmação (dezenas de ms depois). |
| **Inimigo bate no herói** | O servidor testa o golpe contra o herói, olhando se ele estava esquivando. | O aviso do ataque chega como evento com hora marcada, para todos verem a antecipação juntos. |
| **Morte, drops, cinzas** | Só o servidor. | |

**O cuidado com a esquiva.** O jogador vê o inimigo com atraso (rede + interpolação) e a esquiva dele ainda viaja até o servidor. Somando, dá uns 130 a 160 ms de desvantagem com ping de 30 a 60 ms. Sem tratamento, o jogador "esquiva na tela e leva o golpe mesmo assim". Três remédios, usados juntos:

1. **Compensação de atraso a favor de quem esquiva:** ao julgar o golpe, o servidor considera o que o jogador estava vendo naquele instante, com um teto (por exemplo 200 ms) para não virar brecha.
2. **Antecipação longa:** os 0,55 s de aviso que já são regra do jogo cobrem bem esse atraso. Golpe de inimigo sem aviso claro fica proibido.
3. **Janela da esquiva perfeita um pouco maior** do que seria offline.

- **Chefe global com uma vida só:** sai de graça, a vida do chefe já mora no servidor.
- **Elementos e reações:** as marcas ficam no inimigo, no servidor. Dois heróis de elementos diferentes batendo no mesmo inimigo geram a reação lá.

### Estado da região

Praga, obras, eventos, relógio do chefe global e travas de 2 horas rodam num relógio do servidor (uma vez por segundo é suficiente) e são gravados em disco. O cliente só recebe o resultado para mostrar.

### Contas e progresso

- Hoje o progresso fica em `user://profile.json` no PC do jogador. Online, isso **vai para o servidor**: o cliente não guarda nada que valha.
- Começo simples: um arquivo por conta no servidor, gravado de forma segura e com cópia diária, atrás de uma interface (`Storage`). Trocar por SQLite ou Postgres quando passar de algumas centenas de contas não muda o resto do código.

### Login pelo Discord (decidido)

O jogador entra com a conta do Discord e escolhe só o **apelido** dentro do jogo.

1. O jogo abre o navegador na tela de autorização do Discord, pedindo só a permissão `identify` (id e nome; nada de e-mail, amigos ou servidores).
2. O Discord devolve o jogador para um endereço **da própria máquina dele** (`http://127.0.0.1:24566/callback`), onde o jogo está ouvindo. O que chega é um código de uso único.
3. O jogo manda o código ao servidor, e é **o servidor** que o troca com o Discord e pergunta de quem é. O jogo nunca diz "eu sou fulano".
4. O servidor entrega ao jogo um passe de sessão. O jogo guarda esse passe para não pedir login toda vez.
5. No primeiro acesso o jogador escolhe o apelido.

- **A conta é o id do Discord**, que nunca muda. Uma conta do jogo por conta do Discord, uma conexão por vez.
- **Banir** vira banir o id do Discord, o que é bem mais difícil de contornar do que uma chave anônima.
- Como o jogo é um executável baixado, a volta do navegador é para a máquina do jogador. Com isso **não é preciso serviço web nem domínio com HTTPS** para o login (o domínio continua útil só para o endereço do servidor não mudar).
- Está feito: ver [[#Login pelo Discord feito (fim da etapa 4)]].

## Contra trapaça

Pedido do Italo: tudo já nasce pensado para evitar trapaça. A base é a decisão de autoridade: **o cliente só manda botões apertados**. Ele não consegue dizer onde está, quanto dano deu nem o que ganhou.

| Trapaça | Por que não funciona, ou como é contida |
|---|---|
| Andar rápido, teleportar, atravessar parede | Posição é calculada no servidor. |
| Dano alterado, golpe sem recarga, mana infinita | Dano, recarga e mana são do servidor. |
| Não morrer, não levar golpe | Vida e acertos são do servidor. |
| Duplicar item, editar cinzas, editar o save | Não existe save no cliente. Toda compra e todo ganho é uma operação do servidor, registrada. |
| Mandar entradas mais rápido para "acelerar o tempo" | O servidor consome uma entrada por jogador por passo, com fila curta. O excesso é descartado. |
| Fingir atraso para abusar da compensação da esquiva | A compensação tem teto (por exemplo 200 ms). Acima disso o jogador joga com o atraso que tem. |
| Abrir o jogo e ler o que está escondido | A Godot é fácil de abrir, então o cliente é tratado como público: nenhum segredo dentro dele, e o servidor só manda o que o jogador pode ver (a sala em que está; nada de tabela de drop, sorteio futuro ou outras salas). |
| Pacote malformado para derrubar o servidor | Todo pacote tem tamanho e valores conferidos; cliente de versão errada é recusado; limite de conexões e de mensagens por jogador. |
| Robô ou macro jogando sozinho | É o que nenhuma arquitetura elimina. Contenção: registro de ritmo de ganho por conta, alerta em padrões fora do humano e banimento pelo Discord. |
| Ficar parado para ganhar prêmio coletivo | Regra de design: prêmio de chefe global, evento e obra exige contribuição mínima. |

Regras de implementação que saem disso:
- O servidor nunca confia em número vindo do cliente, só em intenção ("apertei tal botão", "quero comprar tal coisa").
- Toda operação de valor (cinzas, itens, obras) é atômica e fica em registro, para investigar e desfazer.
- Sem programa anti-trapaça instalado na máquina do jogador: com o servidor mandando em tudo, não é necessário.

## Dá para ter 50 na sala?

Conta aproximada (o protótipo de risco confirma):

| Cenário | Por jogador | Saída do servidor | No mês (4 h por dia) |
|---|---|---|---|
| 25 jogadores na mesma sala + 30 inimigos | ~14 KB/s | ~350 KB/s | ~150 GB |
| 50 jogadores na mesma sala + 30 inimigos | ~20 KB/s | ~1 MB/s (8 Mbps) | ~430 GB |

- Base da conta: ~12 bytes por personagem, 20 retratos por segundo, um pacote por cliente.
- **Banda:** cabe com folga nos planos de VPS, que incluem de 1 a 8 TB por mês.
- **CPU:** o servidor agora simula também os heróis (estados, física e hitboxes). 50 heróis e algumas dezenas de inimigos 2D por sala ainda é leve para a Godot, mas é o número que o protótipo precisa confirmar. Como só salas com gente são simuladas, 25 jogadores espalhados custam bem menos.
- **Envio do cliente:** só os botões, 60 vezes por segundo, com as últimas entradas repetidas para aguentar perda de pacote. Coisa de 2 a 4 KB/s.
- **O risco real não é o servidor, é a tela:** 50 heróis soltando habilidades com efeitos quadro a quadro na mesma sala. Vai precisar reduzir os efeitos dos outros jogadores (menos partículas, sem tremor de câmera, sem hitstop alheio).
- **Recomendação técnica:** retratos compactos (um pacote por sala) em vez de um `MultiplayerSynchronizer` por personagem. O nó pronto da Godot manda um pacote por personagem e não tem predição nem interpolação.

## Resultado do protótipo (etapa 0)

Feito em 2026-12-02, em `prototypes/netcode` (apagado em 2026-12-11, está no histórico do git; projeto Godot separado do jogo, com os números de movimento do herói de verdade). Servidor que manda em tudo, cliente que só envia botões, predição e correção, compensação de atraso da esquiva, 30 inimigos e até 50 heróis na sala. Medido no modo sem tela, numa máquina de nuvem comum.

**Servidor com 50 heróis e 30 inimigos na sala**

| Medida | Resultado | Folga |
|---|---|---|
| Custo de um passo do servidor | ~0,5 ms | O limite é 16,6 ms: usa uns 3% de um núcleo. |
| Envio para cada jogador | 15,0 KB/s | Era a estimativa (20 KB/s). |
| Envio total com 50 jogadores de verdade | ~750 KB/s (6 Mbps) | Cabe em qualquer VPS da tabela. |

**Predição do herói**

- Com 100 ms de atraso e 5% de pacotes perdidos: 1 correção em 25 s, de 1,8 pixel. Na prática o herói responde como offline.
- Correção só acontece quando o servidor sabe de algo que o cliente não previu (levar um golpe, morrer).

**Esquiva** (jogador automático que esquiva 3 passos antes de o golpe aparecer na tela dele; 60 s, um atacante por vez)

| Atraso de ida e volta | Golpes levados COM compensação | SEM compensação |
|---|---|---|
| 0 ms | 2 | 39 |
| 50 ms | 0 | 41 |
| 100 ms | 1 | 43 |
| 150 ms | 15 | 33 |
| 250 ms | 34 | 31 |

O que isso mostra:
- **Sem compensação, servidor mandando em tudo é injogável**, mesmo com atraso zero: só o atraso de desenho dos inimigos (100 ms) já faz a esquiva certa na tela virar golpe levado.
- **Com compensação, até 100 ms fica como offline.** É a faixa esperada para jogadores do Brasil num servidor em São Paulo (10 a 60 ms).
- **Acima do teto (200 ms no total) volta a falhar.** Com 150 ms já falha em parte. Subir o teto para 250 ms cobriria quem joga com 150 ms, ao custo de uma brecha um pouco maior. Fica como ajuste.

**Conclusões**
1. A arquitetura escolhida é viável: banda e CPU sobram para 50 na sala.
2. A compensação de atraso da esquiva é **obrigatória**, não opcional.
3. O que tornou a predição simples foi ter as regras do herói como função pura (estado + botões), com tempos em passos. É exatamente o que a etapa 1 precisa fazer no herói do jogo. O herói de hoje usa `CharacterBody2D` e lê o teclado direto; a decisão entre reescrever as regras nesse formato ou usar o netfox por cima do `CharacterBody2D` fica para o começo da etapa 1.
4. O protótipo não mede o peso na tela de 50 heróis com a arte e os efeitos de verdade. Isso só dá para medir dentro do jogo.

## Etapa 1 feita: herói pronto para a rede

Feito em 2026-12-02, ainda offline. O jogo se comporta igual: a mesma sequência de 1000 quadros de botões (andar, pular, combo, corrida, investida, esquiva, golpe no ar, duas habilidades) dá o mesmo resultado, quadro a quadro, antes e depois da mudança.

- **Entrada em pacote:** `HeroInput` (direcional + botões, 24 bits). O herói avança só por `Hero.tick(entrada, delta)`; o teclado é apenas uma das fontes (`HeroInput.from_device()`). Nenhum estado lê `Input`.
- **Tempos no passo de física:** `InputBuffer` e `DoubleTap` contam passos em vez de relógio; acertos atrasados de golpes saíram do `create_timer` para uma fila do herói.
- **Salvar e restaurar:** `Hero.save_state()` e `load_state()` guardam posição, velocidade, estado atual com sua fase e tempos, recargas, buffer de entrada, vida e mana. A máquina de estados ganhou `physics_step()` (passo manual) e `restore()`.
- **Efeitos por evento:** todo som, partícula, tremor e pausa de impacto do herói mora em `HeroFeedback`. Refazendo passos (`Hero.replaying`), nada toca de novo e nenhum acerto novo nasce.
- **Chão guardado:** `Hero.grounded` substitui `is_on_floor()` na lógica, porque faz parte do momento salvo.

Escolha feita: manter o `CharacterBody2D` e os estados como nós, com passo manual, em vez de reescrever as regras como função pura ou adotar o netfox. O `move_and_slide` aceita ser chamado várias vezes no mesmo quadro, e o teste abaixo mostra que refazer dá o mesmo resultado.

Testes (em `tools/tests`, rodam sem tela):

| Teste | O que prova | Resultado |
|---|---|---|
| `hero_trace.gd` | Grava o herói quadro a quadro para uma sequência fixa; comparar dois arquivos mostra se o comportamento mudou. | Idêntico ao de antes da etapa. |
| `hero_replay.gd` | A cada 23 quadros volta 15 passos, refaz as entradas e confere o momento. | 43 conferências, 0 divergências. |
| `smoke_room.gd` | Meio minuto de combate numa sala com inimigos, atrás de erro de script. | Sem erros. |

Ficou para depois: trocar o hitstop por `Engine.time_scale` por um efeito só visual (etapa 3).

## Etapa 2 feita: Refúgio online

Feito em 2026-12-02. O Refúgio agora é uma sala do servidor: os jogadores se veem lá, e o herói de cada um é mandado pelo servidor, com predição e correção. As salas do mundo, com inimigos, continuam locais até a etapa 3 (levar só o herói para o servidor sem os inimigos quebraria o combate).

**Como funciona**
- `Net` (autoload, `src/net/client/net_client.gd`): ao abrir, o jogo conecta num servidor. Sem `--connect=ENDEREÇO`, sobe um servidor embutido só desta máquina. Se a porta já está ocupada por outro jogo aberto, entra nele: **abrir o jogo duas vezes no mesmo PC já mostra os dois heróis**.
- `NetServer` (`src/net/server`): recebe só `HeroInput`, simula o herói oficial de cada jogador numa `ServerRoom` e manda retratos 20 vezes por segundo. Cada sala tem o próprio mundo de física, então a sala do servidor embutido não esbarra na cena que o jogador vê.
- Predição: o cliente roda o herói na hora e guarda o momento de cada passo. Quando o retrato chega, confere o passo que o servidor confirmou; se discordar, volta a ele, aceita a posição, a vida e o estado do servidor e refaz as entradas seguintes. O desenho desliza de volta em vez de pular.
- Outros jogadores (`RemoteHeroes`): bonecos sem colisão nem regra, desenhados 100 ms no passado, com o apelido em cima.
- `HeroLoadout`: a ficha (herói, classe, árvore, níveis de habilidade) viaja ao entrar e quando muda. O servidor limita os valores, mas ainda confia neles; isso acaba na etapa 4, quando o progresso passa a morar no servidor.
- Versão: o servidor recusa cliente com `NetProtocol.VERSION` diferente.
- Sem servidor ao alcance, o jogo segue local como antes. O canto de cima mostra "Online" e quantos estão na sala.
- Com menu, diálogo ou pausa aberta, o herói online continua existindo (parado): o mundo não para.

**Como rodar**

| O quê | Comando |
|---|---|
| Jogar (servidor só desta máquina) | abrir o jogo normalmente |
| Só o servidor | `Blightborn.exe --headless -- --server` (porta UDP 24565) |
| Entrar num servidor | `Blightborn.exe -- --connect=ENDEREÇO` |
| Cliente de teste que anda sozinho | acrescentar `--net-bot --net-probe=SEGUNDOS` |

**Testado**
- Servidor sem tela + dois clientes de teste: um vê o outro entrar, andar, atacar e sair. 0 a 3 correções em 10 s (as do começo, enquanto a conexão assenta).
- Custo do servidor com dois heróis: 0,19 ms por passo.
- Os três testes da etapa 1 continuam passando (o comportamento offline não mudou).

**Limites conhecidos, por desenho desta etapa**
- No Refúgio o servidor ainda não solta projéteis nem áreas de golpe (não há o que acertar lá). Entra na etapa 3.
- Os bonecos dos outros não mostram rastro de arma nem efeitos de habilidade.
- O hitstop ainda usa `Engine.time_scale`; some junto com o combate indo para o servidor, na etapa 3.

## Etapa 3 feita: salas do mundo e combate no servidor

Feito em 2026-12-02. As salas do mundo agora são salas do servidor. Os inimigos vivem lá, é lá que se decide quem acertou quem, e o cliente só mostra.

**O servidor virou um processo à parte, sempre**
- Abrir o jogo sem `--connect` abre o **mesmo executável uma segunda vez, sem tela**, como servidor só desta máquina (`--headless -- --server --local`), e conecta nele. Se já há um de pé (outro jogo aberto no mesmo PC), entra nele. Ele fecha sozinho 20 s depois de o último jogo sair.
- Motivo: o jogo roda **sempre do mesmo jeito que vai rodar no VPS**. Não existe mais "modo embutido" com regra diferente, e os nós do servidor não dividem grupos, som nem relógio com a cena do jogador.
- No processo do servidor, `Net.is_server` é verdadeiro: `Sfx` e `GameFeel` ficam calados e ninguém ganha experiência nem mexe em perfil.

**Salas e moradores**
- `ServerRoom` monta a colisão da sala (`RoomMap` com `collision_only`) e põe de pé os moradores da planta (`RoomLayout.spawns`), com a cena de inimigo de verdade e a IA de sempre.
- Vários heróis: o inimigo fica com quem notou até perdê-lo e então escolhe o mais perto (`Enemy.has_target`). O limite de atacantes ao mesmo tempo vale por herói. As buscas por grupo enxergam só a própria sala (`Scope`).
- Inimigo comum que cai volta em 120 s; o chefe, em 300 s. As quedas ficam guardadas no `NetServer`, não na sala: sair e entrar de novo não traz ninguém de volta antes da hora. Isto é provisório até a etapa 6 (região viva).
- Vida e mana do herói passam de uma sala do mundo para a outra pelo servidor. Voltar ao Refúgio zera.

**Dano e esquiva**
- Golpe do herói em inimigo: o hitbox do herói oficial acerta o inimigo oficial, no servidor. O cliente recebe o acontecimento e mostra faísca, sangue e número.
- Golpe de inimigo em herói: quando encosta, o servidor **espera antes de julgar** (`Hurtbox.judge_delay`): a ida e volta do jogador, mais os 100 ms com que ele vê os inimigos, mais a folga da fila, com teto de 250 ms. Na hora de julgar vale o que o herói está fazendo: esquivando, não apanha; andou para longe, o golpe erra; quem bateu morreu no meio tempo, o golpe não vale. É a compensação de atraso medida no protótipo.
- O cliente não prevê vida nem ganho de mana, só o gasto. A diferença para o servidor é somada ao herói sem refazer passos; se o estado também mudou (apanhou, morreu), aí sim corrige.
- A pausa de impacto (hitstop) nas salas do servidor é **só visual**: congela o desenho dos atores por até 140 ms, o tempo não para. Treino e arena, que são locais, seguem com a pausa de verdade.

**O que viaja (versão de rede 2)**
- No retrato, 20 vezes por segundo, cada inimigo ocupa 10 bytes: número do morador, posição, animação, lado, vida e quanto falta para o golpe.
- Acontecimentos confiáveis: inimigo apanhou, inimigo caiu (com a experiência), herói apanhou, esquiva perfeita, acerto próprio solto (projétil ou área, para os outros desenharem o efeito).
- O som dos inimigos sai da troca de animação no cliente (aviso rosna, golpe zune): não há pacote só para som.
- No cliente os inimigos são bonecos (`Enemy.make_puppet`, `RemoteEnemies`), desenhados 100 ms no passado junto com os outros jogadores. Continuam acertáveis só para o golpe do herói local ter som e peso na hora.

**Contra trapaça nesta etapa**
- Às salas do mundo só se chega andando: o servidor guarda por qual passagem o herói oficial saiu e só aceita a sala do outro lado dela. Ao Refúgio sempre se pode voltar.
- Trocar a ficha (classe, árvore) fora do Refúgio só vale na sala seguinte.
- Recompensa: quem está na sala quando o inimigo cai ganha a experiência e as cinzas. Elas ainda são guardadas no cliente; passam para o servidor na etapa 4.

**Como testar**

| O quê | Comando |
|---|---|
| Herói que joga sozinho (anda, bate, esquiva) | `-- --net-bot --net-probe=SEGUNDOS` |
| O mesmo, sem esquivar | `-- --net-bot=tank --net-probe=SEGUNDOS` |
| Atraso artificial de ida e volta | acrescentar `--net-lag=MS` |

**Testado** (clientes que jogam sozinhos, servidor em outro processo)
- Um herói limpa a Estrada dos Enforcados (5 inimigos), ganha as cinzas e a mana, atravessa para a Cisterna com a vida que tinha. 1 a 7 correções em 70 s, quase todas nos golpes que levou.
- Só esquivando, sem bater, por 50 s com dois inimigos em cima: **nenhum golpe levado com 0, 100 e 200 ms de atraso**, e a mana sobe pelas esquivas perfeitas.
- Sem esquivar e sem bater: apanha, morre, a tela de morte aparece.
- Dois jogadores na mesma sala (um com 80 ms de atraso): veem um ao outro e os mesmos inimigos, os dois recebem o abate, e passam juntos para a sala seguinte.
- Custo do servidor: 0,08 ms por passo com um jogador e 5 inimigos, 0,15 ms com dois.
- Os testes da etapa 1 continuam iguais (traço do herói idêntico ao de antes, 43 conferências de refazer passos sem divergência).

**Limites conhecidos**
- Os bonecos dos outros jogadores mostram projéteis e áreas, mas ainda não o rastro da arma nem o brilho de conjuração.
- O sangramento e a queimadura aparecem como número, sem as brasas e o sangue pingando.

## Etapa 4, primeira parte: conta e progresso no servidor

Feito em 2026-12-02. O que o jogador guarda (cinzas, nível, árvore, provisões, herói e classe) agora mora no servidor. Falta só trocar a identificação provisória pelo login do Discord, que depende de o Italo criar o aplicativo lá.

**Como funciona**
- `AccountState` (`src/core/app/account_state.gd`): os números da conta e **todas as regras** para mexer neles (comprar nó, refazer a árvore, comprar provisão, somar experiência). Sem nós, sem sinais, sem disco. O mesmo código roda no servidor (a conta de verdade) e no cliente (o espelho que as telas leem).
- `Profile` e `HeroProgress` continuam sendo o que as telas chamam, mas viraram uma casca sobre o `AccountState`. Nenhuma tela mudou.
- Online, toda mudança é um **pedido** (`Net.request`): o cliente aplica na hora no espelho, para a tela responder sem esperar, e manda o pedido. O servidor aplica com as mesmas regras na conta de verdade e devolve a conta como ficou. **A do servidor sempre vence.** Pedido impossível (sem cinzas, sem nível) simplesmente não acontece lá, e o espelho volta ao que era.
- `ServerAccounts` (`src/net/server/server_accounts.gd`): uma conta por arquivo em `user://server/accounts`, gravada de 5 em 5 segundos e na saída, com troca de arquivo para não corromper.
- Pedidos só valem no Refúgio (é onde ficam a santa e a Coletora).
- A ficha do herói oficial sai da conta (`HeroLoadout.from_account`). **O servidor não confia mais em nada que o cliente diga sobre o próprio herói.**

**Experiência, cinzas e a regra de morte**
- Inimigo caiu: quem está na sala ganha a experiência direto na conta, e as cinzas vão para a bolsa da incursão, no servidor.
- Voltou andando e vivo ao Refúgio: a bolsa é guardada. **Morreu, ou saiu do mundo de qualquer outro jeito (inclusive fechando o jogo): perde o que carregava** desde a última volta ao Refúgio. A vela votiva salva metade. A experiência fica.
- Eventos de região e missões com Sinal de Socorro rodam no servidor: ver [[Mundo Vivo Online]] e [[Missoes e Sinal de Socorro]]. Versão de rede 12.
- Ataduras e provisões da incursão saem da conta quando o herói deixa o Refúgio. A atadura é um botão da entrada do herói (`HeroInput.ITEM`), e quem cura é o servidor.

**Quem é quem (provisório)**
- O jogo gera uma chave secreta na primeira vez e guarda em `user://account.json`. O servidor acha a conta por ela (`device:CHAVE`). Com o Discord, a identidade passa a ser `discord:ID`, e nada mais muda no servidor.
- Apelido: na primeira entrada o jogo pergunta ("Como você quer ser chamado?") e o servidor guarda na conta.
- No servidor da própria máquina, a primeira conta **herda o progresso que o jogador já tinha** (`user://profile.json`). Online, o arquivo local não é mais tocado.
- Os atalhos do Pátio de Treino (subir nível, ganhar cinzas) só funcionam no servidor da própria máquina.

**Testado**
- Conta criada com o progresso antigo; abate sobe a experiência e o nível no servidor; voltar andando guarda as cinzas; o arquivo da conta confere.
- Comprar nó da árvore e atadura pelo pedido: cinzas descontadas no servidor, atadura levada para a incursão, usada (cura feita pelo servidor) e gasta.
- Dois jogos no mesmo PC: cada um com a própria conta.
- Com menu ou diálogo aberto no Refúgio, o herói online segue na física (antes dava erro no console).

**Falta nesta etapa**
- Poções com número fixo por saída e a metade para quem responde um chamado: entram com as missões (etapa 7).

## Etapa 5 preparada: publicar o servidor

Feito em 2026-12-02. Tudo que não depende de contratar a máquina está pronto e testado.

- Preset de exportação **"Linux Server"** (`export_presets.cfg`): servidor dedicado, sem imagens nem som, um arquivo só (~73 MB). Testado: o executável exportado roda sem tela e um cliente joga uma sala inteira conectado nele.
- `tools/server/install.sh`: prepara um VPS Ubuntu ou Debian. Cria o usuário `blightborn`, instala o executável em `/opt/blightborn`, registra o serviço (`blightborn.service`, reinicia sozinho se cair), abre a porta UDP 24565 e agenda a cópia de segurança. Rodar de novo publica uma versão nova sem tocar nas contas.
- `tools/server/backup.sh`: cópia diária das contas em `/var/backups/blightborn`, guarda 14 dias.
- Versão antiga do jogo já é recusada pelo servidor (`NetProtocol.VERSION`).

**Passo a passo quando o VPS existir**
1. Exportar: `godot --headless --export-release "Linux Server" exports/server/blightborn-server.x86_64`.
2. Copiar para o VPS o executável e os três arquivos de `tools/server`.
3. No VPS: `sudo bash install.sh`.
4. Pôr o endereço do VPS em `NetProtocol.DEFAULT_HOST` e exportar o jogo: o `.exe` que o jogador baixa já abre ligado no servidor. Até lá, `-- --connect=ENDEREÇO`.
5. Pôr o Client Secret do Discord em `/etc/blightborn/discord.env` e reiniciar o serviço.

**Falta, e depende do Italo:** contratar o VPS em São Paulo e o domínio (ver [[#Hospedagem]]).

## Etapa 6, primeira parte: a praga da região

Feito em 2026-12-02. A região tem um estado que é de todos e que o servidor guarda: a praga. É a base onde as obras, os eventos e o chefe global vão se apoiar. Desenho em [[Mundo Vivo Online]].

**Como funciona** (`src/net/server/server_region.gd`)
- A praga vai de 0 a 100. Sobe sozinha com o tempo e quando um herói morre; desce a cada inimigo abatido e bastante quando o chefe cai.
- Faixas: **Contida** (abaixo de 30), **Disputada**, **Tomada** (acima de 70).
- Trava de 2 horas, como o Italo decidiu: praga que chega a 100 não baixa por 2 h; praga que chega a 0 não volta por 2 h.
- É contada pelo relógio de verdade e guardada em disco: com o servidor desligado ela continua subindo.
- **Já muda o mundo:** os inimigos comuns voltam em 240 s com a região Contida, 120 s Disputada e 60 s Tomada.
- Todo jogador vê a praga e a faixa no canto da tela. O servidor só reenvia quando o número muda.
- Lápide do chefe: quem entra na sala com o chefe caído vê em quanto tempo ele volta e de quem foi o golpe final.

**Números provisórios, para o Italo ajustar**

| O quê | Valor de hoje |
|---|---|
| Subida sozinha | 0,3 por minuto (de 0 a 100 em cerca de 5 h e meia) |
| Inimigo comum abatido | -0,5 |
| Chefe abatido | -10 |
| Herói morto | +1,5 |
| Limites das faixas | 30 e 70 |

**Falta nesta etapa** (depende de conteúdo e de números do Italo)
- Faixa mudando quem aparece nas salas (saqueadores contra a praga) e a força dos inimigos.
- Obras da região, eventos (Surto da Praga e os outros), espólio da região limpa, guerreiros aliados.
- Chefe global com janela de nascimento própria. Hoje o Colosso já é um só para todos e volta em 5 minutos.

## Login pelo Discord feito (fim da etapa 4)

Feito em 2026-12-02, com o aplicativo que o Italo criou (id `1577706076806062171`, em `NetProtocol.DISCORD_CLIENT_ID`). O id é público; a "chave pública" que o portal mostra não é usada (serve para bots).

**Como ficou**
- `DiscordLogin` (jogo): abre o navegador, ouve a volta em `127.0.0.1:24566` e confere o `state`. Usa PKCE: o código só vale junto de um verificador que nasceu naquele jogo.
- `LoginPrompt`: a tela "Entrar com Discord". Aparece só quando o servidor não reconhece o jogador.
- `ServerAuth` (servidor): troca o código com o Discord, pergunta o id e descarta o passe do Discord. Cria a **sessão**: um número aleatório que o jogo guarda em `user://account.json` (uma por servidor). O servidor guarda só o resumo (sha256), vale 30 dias sem uso, até 3 máquinas por conta.
- Mensagens novas: `LOGIN` (jogo manda o código), `AUTH_NEEDED` (servidor pede login, com o motivo se recusou) e `AUTH_OK` (a sessão). Versão de rede 6.
- **Uma conta, uma conexão:** entrou de outro lugar, a conexão antiga cai com o aviso "Sua conta entrou em outro lugar". Se o herói estava no Mundo, a conexão nova assume ele onde está.
- **Suspensão:** uma id do Discord por linha em `user://server/banned.txt`.
- Quem conecta e não se identifica em 6 minutos é derrubado; 5 tentativas de login por conexão.

**O segredo do aplicativo**
- Com segredo (recomendado no VPS): vai em `/etc/blightborn/discord.env` (`BLIGHTBORN_DISCORD_SECRET=...`), lido só pelo serviço. Nunca no chat, no repositório ou no `.exe`.
- Sem segredo: o servidor troca o código só com o PKCE, e o aplicativo precisa estar como **Public Client** no portal. É o jeito de testar no PC sem guardar segredo nenhum.

**Servidor de desenvolvimento** (o que o jogo abre sozinho, `--local`)
- **Abre direto, sem login** (decidido pelo Italo em 2026-12-02: ele segue testando o jogo pelo `.exe` do jeito prático e valida o online depois). O jogo entra pela chave da máquina.
- Com `-- --discord` ele pede o login do Discord também aqui, para testar a tela. Na primeira vez, o progresso que estava na chave da máquina passa para a conta do Discord.
- Só ele aceita a chave da máquina, deixa abrir duas janelas com a mesma conta e libera os atalhos do Pátio de Treino. Nada disso existe no servidor de verdade.

**O que o Italo precisa fazer no portal** (uma vez): em OAuth2, adicionar o redirect `http://127.0.0.1:24566/callback` e ligar "Public Client".

**Testado** com um Discord de mentira (`tools/tests/fake_discord.py`, porque o ambiente de teste não alcança o discord.com): login completo com a volta do navegador, `state` errado recusado, código inventado recusado, sessão guardada entra sem navegador, sessão falsa volta para a tela de login, chave da máquina recusada no servidor de verdade, mesma conta duas vezes derruba a primeira. **Falta o teste com o Discord de verdade**, que só dá para fazer no PC do Italo.

**Ainda aberto:** o tráfego do jogo não é cifrado. A sessão passa em claro, então alguém na mesma rede do jogador poderia copiá-la. O ENet aceita DTLS; entra junto com o VPS.

## Simular o VPS no PC

Decidido pelo Italo em 2026-12-02: o VPS será da Hostinger, mas só depois. Até lá, o servidor roda no PC **do mesmo jeito que rodaria lá**.

- `Simular VPS.bat` abre o servidor de verdade (sem `--local`: só Discord, sem atalhos, sem herdar progresso) e o jogo ligado nele com a rede de quem joga do Brasil num servidor em São Paulo: `--net-lag=40 --net-jitter=10 --net-loss=1` (40 ms de ida e volta, 10 ms de variação, 1% de perda).
- Opções novas do servidor: `--bind=127.0.0.1` (não abre a porta para fora, evita o aviso do firewall) e `--quit-when-empty` (fecha sozinho quando o jogo sai).
- No contêiner de teste roda o executável Linux, que é o mesmo arquivo que vai para a Hostinger.

## Queda de conexão e teste de carga (parte da etapa 8)

Feito em 2026-12-02.

**Tolerância para reconectar (decidido pelo Italo em 2026-12-02)**
- A conexão caiu com o herói no Mundo: o servidor **segura o herói na sala por 3 minutos** (`NetProtocol.RECONNECT_GRACE`), parado e podendo apanhar.
- O jogo tenta voltar sozinho nesse tempo, mostrando "Reconectando...", com o herói parado na tela. Voltou: retoma na mesma sala, com a vida, a mana e as cinzas que tinha.
- Fechou o jogo e abriu de novo a tempo: o jogo abre direto na sala onde o herói ficou esperando.
- Passou do prazo, ou o herói morreu enquanto esperava: conta como não ter voltado e perde o que carregava.
- Por que o herói fica vulnerável: se sumisse da sala, puxar o cabo seria um jeito de fugir da morte.
- No Refúgio não há o que segurar: quem cai lá só entra de novo.

**Testado:** queda no meio da luta e volta em 2 s com tudo mantido; fechar e abrir dentro do prazo volta para a mesma sala com as cinzas; depois do prazo, volta ao Refúgio sem elas.

**Teste de carga:** um servidor com 16 jogadores automáticos (atrasos de 10 a 160 ms), a maioria na mesma sala lutando: **0,9 ms por passo** do servidor, de um orçamento de 16,7 ms. Bate com a medida do protótipo e deixa folga para os 50 por sala. Falta repetir com 50 de verdade num VPS.

## Hospedagem

O que importa: **data center em São Paulo** (ping de 10 a 60 ms para o Brasil), porta UDP liberada, 2 núcleos, 2 GB ou mais de memória e tráfego incluso generoso.

| Opção | Plano | Preço mensal | Observação |
|---|---|---|---|
| **PC do Italo** | servidor local | R$ 0 | Só para o protótipo e testes com 1 ou 2 amigos. |
| **Hostinger VPS** (recomendada) | KVM 2: 2 núcleos, 8 GB | ~R$ 39 a 43 no contrato de 24 meses; **~R$ 78 na renovação**. Mês a mês sai bem mais caro. | Melhor custo por máquina, cobra em reais. Conferir no checkout que o data center é São Paulo. |
| Hostinger VPS | KVM 1: 1 núcleo, 4 GB | ~R$ 28 a 30 na promoção; ~R$ 60 na renovação | Aguenta os primeiros testes, mas 1 núcleo fica justo. |
| Akamai (Linode) São Paulo | 1 núcleo, 2 GB, 2 TB | US$ 16,80 (cobra por hora, sem contrato) | Bom para testar um mês e cancelar. O de 1 GB sai US$ 7. |
| Vultr São Paulo | 1 núcleo, 1 a 2 GB | US$ 9 a 15 (por hora, sem contrato) | Mesmo perfil da Akamai. |
| AWS Lightsail São Paulo | a partir de US$ 5 | Tráfego incluso menor em São Paulo e excedente a US$ 0,15/GB | Risco de conta surpresa. Não recomendo. |
| Oracle Cloud (camada grátis) | até 4 núcleos ARM, 24 GB | R$ 0 | Existe em São Paulo e Vinhedo, mas costuma faltar vaga e a Oracle pode desligar a máquina. Só como brinde, não como plano. |
| Hetzner, Contabo | muito baratos | | Sem data center no Brasil: ping de 150 ms ou mais. Descartados. |

Preços consultados em 2026-12-02 em comparadores e páginas dos provedores; mudam com promoção e câmbio, conferir na hora de contratar.

**Recomendação:**
1. **Agora (protótipo):** nada contratado, servidor no PC do Italo.
2. **Primeiro teste com amigos pela internet:** um mês de Akamai ou Vultr em São Paulo, pago por hora (US$ 7 a 17), para medir de verdade sem compromisso.
3. **Quando abrir para os ~25:** Hostinger KVM 2 em São Paulo, no contrato longo. É mais máquina do que o jogo precisa nessa fase, pelo menor preço.

Extras: um **domínio** (~R$ 40 por ano), opcional, para o endereço do servidor não mudar (o login do Discord não precisa dele), e cópia diária das contas para fora do VPS.

## Como escalar depois

| Fase | Jogadores ao mesmo tempo | O que muda |
|---|---|---|
| 1 | até ~100 | Um processo, um VPS. Nada muda. |
| 2 | ~100 a 500 | Um processo por região no mesmo VPS (ou num maior), com uma "portaria" que encaminha o jogador. Contas e estado da região num banco de verdade. |
| 3 | 500+ | Regiões em máquinas diferentes. Para o jogador continua sendo um servidor só. |

- **Sala cheia (o 51º jogador):** abrir uma segunda "camada" da mesma sala. As duas camadas compartilham o estado da região e a vida do chefe global.
- Nada da fase 1 precisa ser jogado fora para chegar à 2 ou à 3, desde que as salas nunca conversem direto entre si, só pelo estado da região.

## O que muda no código atual

Base: o mundo de salas do PR #13 (`src/world/rooms`, `WorldState`).

| Onde | Hoje | Passa a ser |
|---|---|---|
| `Hero` e estados | Leem o teclado direto (`Input`), usam `InputBuffer` e `DoubleTap` ligados ao teclado. | Recebem um pacote de entrada (direção e botões do quadro). O mesmo pacote vem do teclado no cliente e da rede no servidor. **É a mudança mais importante.** |
| `Hero` (estado) | Estado espalhado em variáveis e temporizadores. | Precisa saber **salvar e restaurar** tudo que afeta o jogo (posição, velocidade, estado atual, tempos, recargas, mana) para a correção funcionar. |
| `Hero` (dados) | Lê herói, classe e níveis direto do `Profile`. | Recebe esses dados de fora (o servidor monta o herói de qualquer jogador). Novo `RemoteHero` (fantoche) para os outros. |
| `WorldState` (autoload) | Única fonte de verdade, na máquina do jogador. Já tem `report_kill`, `snapshot`, `apply_snapshot`. | No cliente vira espelho do que o servidor manda. A lógica vai para o servidor. |
| `room.gd` | Troca de cena local ao cruzar a borda. | O servidor nota que o herói cruzou a borda e muda ele de instância; o cliente monta a sala com o retrato recebido. |
| `Enemy` | Pensa e desenha no mesmo nó. Mira `get_first_node_in_group("hero")`. Usa grupos globais (`enemies`, `enemy_attacking`). | Divide em simulação (só servidor) e fantoche (cliente). Alvo escolhido entre os heróis da sala. Listas por sala, não grupos globais. |
| `Hitbox` / `Hurtbox` | Aplicam o dano na hora, no cliente. | Só valem no servidor. No cliente servem, no máximo, para prever a faísca. |
| `GameFeel` (hitstop) | Usa `Engine.time_scale`, que congela o jogo inteiro. | Efeito só visual, em quem bateu e em quem apanhou. O tempo da simulação nunca para. |
| `PauseLayer` | Esc pausa a árvore toda. | Esc abre o menu, mas o mundo continua (fora do Refúgio o herói fica vulnerável). |
| `Profile` | Grava em disco local. | Espelho do que o servidor guarda. Comprar talento ou provisão vira pedido ao servidor. |
| Sorteios (`randf`) | Em qualquer lugar. | Lógica de jogo sorteia só no servidor. Sorteio puramente visual continua local. |
| Efeitos (`Vfx`, `Sfx`) | Disparados de dentro da lógica, sempre no máximo. | Disparados por eventos, para não repetirem quando o cliente refaz entradas. Versão reduzida para ações dos outros jogadores. |

O que **não** muda: o desenho geral da máquina de estados, os dados (`AttackData`, `SkillData`, classes), os layouts das salas, a câmera, a HUD, os menus do Refúgio e toda a arte. Os números de movimento e combate continuam os mesmos.

### Regras para o código novo a partir de agora

Seguindo estas regras, a IA dos inimigos, as habilidades e as salas novas podem continuar sendo feitas sem esperar a rede:

1. Lógica de herói e de inimigo nunca lê teclado, `Profile` nem câmera. Recebe a entrada e os dados de fora.
2. Inimigo nunca procura "o herói": pede o alvo a uma função que recebe a lista de heróis da sala.
3. Todo tempo de jogo (recarga, duração de golpe, invulnerabilidade) é contado no passo de física, com `delta`. Nada de `create_timer`, `Tween` ou `await` decidindo regra de jogo.
4. Lógica de jogo (quem morre, quanto de dano, o que dropa) fica separada do desenho e do som, que só reagem a eventos.
5. Nada de `Engine.time_scale` nem pausa da árvore em código novo.

## Plano de etapas

| # | Etapa | Entrega | Tamanho |
|---|---|---|---|
| 0 | **Protótipo de risco** (feito em 2026-12-02) | Ver [[#Resultado do protótipo (etapa 0)]]. | Médio |
| 1 | **Herói pronto para a rede** (feito em 2026-12-02) | Ver [[#Etapa 1 feita: herói pronto para a rede]]. | Grande |
| 2 | **Fundação de rede** (feita em 2026-12-02, no Refúgio) | Ver [[#Etapa 2 feita: Refúgio online]]. As salas do mundo entram no servidor junto com os inimigos, na etapa 3. | Grande |
| 3 | **Inimigos e combate no servidor** (feita em 2026-12-02) | Ver [[#Etapa 3 feita: salas do mundo e combate no servidor]]. | Grande |
| 4 | **Contas e progresso** (primeira parte feita em 2026-12-02) | Ver [[#Etapa 4, primeira parte: conta e progresso no servidor]]. Login pelo Discord feito: ver [[#Login pelo Discord feito (fim da etapa 4)]]. Falta só testar com o Discord de verdade. | Médio |
| 5 | **Servidor no ar** (preparada em 2026-12-02) | Ver [[#Etapa 5 preparada: publicar o servidor]]. Falta contratar o VPS e o domínio. | Pequeno |
| 6 | **Região viva** (primeira parte feita em 2026-12-02) | Ver [[#Etapa 6, primeira parte: a praga da região]]. Faltam obras, eventos e facções. | Médio |
| 7 | **Missões** | Instâncias privadas, grupo, sinal de socorro e Quadro de Chamados. | Médio |
| 8 | **Endurecimento** | Reconexão, teste de carga com 50, efeitos reduzidos, registros e alertas contra robôs. | Médio |

As defesas contra trapaça não são uma etapa: entram em cada etapa junto com o que ela constrói.

A etapa 0 vem antes de qualquer trabalho caro: se a esquiva com o servidor mandando não ficar boa, ou se a sala de 50 pesar, descobre-se em dias, não em meses. A etapa 1 não depende de rede e já melhora o código, então nada dela se perde.

## Decisões para o Italo

1. ~~Modelo de autoridade.~~ **Decidido em 2026-12-02: servidor manda em tudo.**
2. **Hospedagem.** Jogadores do Brasil (**decidido em 2026-12-02**), então o servidor fica em São Paulo. Falta só contratar na hora certa: recomendo PC do Italo no protótipo e Hostinger KVM 2 em São Paulo quando abrir.
3. ~~Login.~~ **Decidido em 2026-12-02: pelo Discord, jogador escolhe só o apelido.**
4. ~~Refúgio.~~ **Decidido em 2026-12-02: compartilhado.** É mais uma sala, sem inimigos; os jogadores se veem no lobby.
5. ~~Aplicativo no Discord.~~ **Criado pelo Italo em 2026-12-02.** Falta no portal: adicionar o redirect `http://127.0.0.1:24566/callback` e ligar "Public Client". O segredo (Client Secret) não vai para o chat nem para o repositório: fica só no servidor.
6. ~~Queda de conexão no Mundo.~~ **Decidido em 2026-12-02: tolerância para reconectar.** Feita, com **3 minutos** a pedido do Italo (ver [[#Queda de conexão e teste de carga (parte da etapa 8)]]).
7. **Sala cheia.** Recomendo abrir uma segunda camada da sala em vez de fila de espera.
8. ~~Ordem do trabalho.~~ **Decidido em 2026-12-02: começar já pelo protótipo (etapa 0).** A IA dos inimigos segue em paralelo, respeitando as cinco regras acima.

## Questões em aberto (design, não bloqueiam)

- A vida e a quantidade de inimigos crescem com o número de jogadores na sala?
- Com 50 na sala, de quem é o drop do inimigo comum? Sugestão: drop individual para quem causou dano.

## Fontes

- [Godot: exportar para servidor dedicado](https://docs.godotengine.org/en/4.4/tutorials/export/exporting_for_dedicated_servers.html)
- [Godot: mudanças de multijogador na 4.0 (replicação)](https://godotengine.org/article/multiplayer-changes-godot-4-0-report-4)
- [Discord: OAuth2](https://discord.com/developers/docs/topics/oauth2)
- [netfox: predição, correção e interpolação para Godot](https://github.com/foxssake/netfox)
- [Akamai Cloud: preços em São Paulo](https://www.akamai.com/pt/cloud/pricing/sao-paulo)
- [AWS Lightsail: franquia de transferência](https://docs.aws.amazon.com/lightsail/latest/userguide/amazon-lightsail-faq-data-transfer-allowance.html)
- [Oracle Cloud: recursos sempre grátis](https://docs.oracle.com/iaas/Content/FreeTier/resourceref.htm)
- [Hostinger VPS: preço de vitrine e de renovação](https://dev.to/sinalaberto/r-2999-na-vitrine-r-5999-na-renovacao-a-conta-do-vps-da-hostinger-1bnd)
- [Comparativo de VPS em São Paulo (2026)](https://valebyte.com/en/blog/best-vps-in-sao-paulo-2026-review-and-prices/)

## Relacionados

- [[Mundo Vivo Online]]
- [[Mundo e Salas]]
- [[IA de Inimigos]]
- [[Arquitetura do Projeto]]
- [[Sistemas - Indice]]
