---
tags: [blightborn, sistemas, online, arquitetura]
status: rascunho
---

# Arquitetura Online

Estudo pedido pelo Italo em 2026-12-02: como colocar o Blightborn online, com salas livres de até 50 jogadores, de um jeito viável e barato. Complementa [[Mundo Vivo Online]] (o design) e [[Mundo e Salas]] (as salas que já existem offline).

> [!info] Status
> Tudo aqui é **proposta** até o Italo aprovar. As decisões que dependem dele estão em [[#Decisões para o Italo]].

## Resumo em 6 linhas

1. **Um servidor dedicado**, que é o próprio jogo em Godot rodando sem tela, num VPS Linux em São Paulo.
2. **O servidor é dono do mundo**: inimigos, vida de todo mundo, dano, drops, cinzas, praga, obras, chefe global.
3. **Cada jogador é dono só do movimento do próprio herói**, e o servidor confere se o que ele manda é plausível. É isso que mantém o combate responsivo sem um netcode caríssimo.
4. **Só as salas com gente dentro são simuladas.** Missão é a mesma coisa que uma sala do Mundo, só que privada do grupo.
5. **Custo:** R$ 0 enquanto for protótipo (servidor no PC do Italo) e por volta de **R$ 45 a R$ 80 por mês** quando abrir para os ~25 jogadores.
6. **Antes de construir tudo, um protótipo de risco:** uma sala com 50 heróis falsos para medir banda e CPU de verdade.

## O que foi pedido

- Jogo só online, um servidor só.
- No Mundo, todos na sala se veem e lutam juntos, até ~50 por sala. No começo, ~25 jogadores no total.
- Nas Missões, só o grupo.
- Estado da região (praga 0 a 100, obras, eventos, chefe global com uma vida só para todos) mora no servidor.

## Modelos de rede considerados

| Modelo | Como funciona | Problema para o Blightborn |
|---|---|---|
| **Um jogador hospeda (P2P / host)** | O PC de um jogador é o servidor da sala. | Não existe "mundo único": o estado da região sumiria quando o host sai. Descartado. |
| **Servidor dono de tudo, com predição** | O servidor simula até o herói; o cliente "adivinha" e corrige. | É o mais seguro contra trapaça, mas a Godot não traz predição nem rollback prontos. Em combate de plataforma com esquiva no tempo certo, é o caminho mais caro e arriscado de todos (2 a 3 vezes mais trabalho). |
| **Servidor dono do mundo, cliente dono do próprio herói** (recomendado) | O servidor simula inimigos e guarda tudo que tem valor. O cliente move o próprio herói na hora e avisa o servidor. | Um trapaceiro conseguiria se mover rápido demais ou "não levar" um golpe. Dá para limitar com checagens. Como o jogo é 100% PvE, o estrago é pequeno. |

**Recomendação: o terceiro.** É o modelo usado pela maioria dos jogos de ação cooperativos. O herói responde no mesmo quadro em que o jogador aperta o botão, a esquiva é decidida na tela de quem esquiva, e tudo que importa de verdade (vida dos inimigos, drops, cinzas, praga) continua fora do alcance do cliente.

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

- **O meu herói:** roda no meu PC exatamente como hoje (entrada, estados, física). 20 vezes por segundo manda posição, velocidade, lado, estado e animação. Golpes e habilidades vão como eventos ("comecei o golpe 2 do combo").
- **Os heróis dos outros:** são "fantoches". Não têm entrada nem máquina de estados, só recebem os dados e desenham com um atraso de ~100 ms para o movimento ficar liso (interpolação).
- **O servidor confere:** velocidade máxima, se está dentro da sala, recarga e mana das habilidades. O cliente nunca manda número de dano, só "qual golpe"; o dano sai da tabela do servidor.

### Inimigos

- **Só o servidor pensa.** A máquina de estados do inimigo (ronda, perseguição, ataque) roda só lá.
- Os clientes recebem ~20 retratos por segundo (posição, estado, lado, vida) e desenham fantoches interpolados.
- **Começo de ataque é um evento com hora marcada.** Todos os clientes mostram o aviso (os 0,55 s de antecipação) no mesmo instante. Essa antecipação longa, que já é regra do jogo, absorve bem o atraso da rede.
- **Alvo:** hoje o inimigo mira "o herói". Passa a escolher entre os heróis da sala (o mais perto, ou quem mais bateu nele). A fila de ataque passa a valer por herói alvo.

### Dano

| Quem bate em quem | Quem detecta | Quem decide |
|---|---|---|
| **Herói no inimigo** | O cliente de quem bateu (o hitbox dele encostou no fantoche). Mostra faísca e hitstop na hora. | O servidor confere (inimigo vivo, golpe válido para o herói, distância plausível, ritmo plausível), calcula o dano e avisa todos. |
| **Inimigo no herói** | O cliente do herói atingido testa o golpe contra o próprio herói, com a própria esquiva. | O servidor aplica o dano da tabela dele. Quem esquivou na própria tela, esquivou. |
| **Morte, drops, cinzas** | | Só o servidor. |

- **Chefe global com uma vida só:** sai de graça nesse modelo, porque a vida do chefe já mora no servidor.
- **Elementos e reações:** as marcas ficam no inimigo, no servidor. Dois heróis de elementos diferentes batendo no mesmo inimigo geram a reação lá.

### Estado da região

Praga, obras, eventos, relógio do chefe global e travas de 2 horas rodam num relógio do servidor (uma vez por segundo é suficiente) e são gravados em disco. O cliente só recebe o resultado para mostrar.

### Contas e progresso

- Hoje o progresso fica em `user://profile.json` no PC do jogador. Online, isso **precisa ir para o servidor**, senão qualquer um edita o arquivo.
- Começo simples: um arquivo por conta no servidor, gravado de forma segura e com cópia diária, atrás de uma interface (`Storage`). Trocar por SQLite ou Postgres quando passar de algumas centenas de contas não muda o resto do código.
- Login: ver [[#Decisões para o Italo]].

## Dá para ter 50 na sala?

Conta aproximada (o protótipo de risco confirma):

| Cenário | Por jogador | Saída do servidor | No mês (4 h por dia) |
|---|---|---|---|
| 25 jogadores na mesma sala + 30 inimigos | ~14 KB/s | ~350 KB/s | ~150 GB |
| 50 jogadores na mesma sala + 30 inimigos | ~20 KB/s | ~1 MB/s (8 Mbps) | ~430 GB |

- Base da conta: ~12 bytes por personagem, 20 retratos por segundo, um pacote por cliente.
- **Banda:** cabe com folga nos planos de VPS, que incluem de 1 a 8 TB por mês.
- **CPU:** 50 fantoches de herói e algumas dezenas de inimigos 2D por sala é leve para a Godot. Como só salas com gente são simuladas, 25 jogadores espalhados custam menos ainda.
- **O risco real não é o servidor, é a tela:** 50 heróis soltando habilidades com efeitos quadro a quadro na mesma sala. Vai precisar reduzir os efeitos dos outros jogadores (menos partículas, sem tremor de câmera, sem hitstop alheio).
- **Recomendação técnica:** montar os retratos à mão (um pacote compacto por sala) em vez de usar um `MultiplayerSynchronizer` por personagem. O nó pronto da Godot é ótimo para protótipo, mas manda um pacote por personagem e não tem interpolação.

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

Extras baratos: um domínio (~R$ 40 por ano) para o endereço do servidor não mudar, e cópia diária das contas para fora do VPS.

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
| `WorldState` (autoload) | Única fonte de verdade, na máquina do jogador. Já tem `report_kill`, `snapshot`, `apply_snapshot`. | No cliente vira espelho do que o servidor manda. A lógica vai para o servidor. Os `report_*` viram pedidos de rede, como o código já previa. |
| `room.gd` | Troca de cena local ao cruzar a borda. | Pede a viagem ao servidor e monta a sala com o retrato recebido. |
| `Enemy` | Pensa e desenha no mesmo nó. Mira `get_first_node_in_group("hero")`. Usa grupos globais (`enemies`, `enemy_attacking`). | Divide em simulação (só servidor) e fantoche (cliente). Alvo escolhido entre os heróis da sala. Listas por sala, não grupos globais. |
| `Hero` | Lê herói, classe e níveis direto do `Profile`. | Recebe esses dados de fora, para dar para montar o herói dos outros. Novo `RemoteHero` (fantoche). |
| `Hitbox` / `Hurtbox` | Aplica o dano na hora. | Detecta local e pede ao servidor. A vida vem do servidor. |
| `GameFeel` (hitstop) | Usa `Engine.time_scale`, que congela o jogo inteiro. | Congela só a animação de quem bateu e de quem apanhou. O mundo online não pode parar. |
| `PauseLayer` | Esc pausa a árvore toda. | Esc abre o menu, mas o mundo continua (fora do Refúgio o herói fica vulnerável). |
| `Profile` | Grava em disco local. | Espelho do que o servidor guarda. Comprar talento ou provisão vira pedido ao servidor. |
| Sorteios (`randf`) na IA | Em qualquer lugar. | Só no servidor. Sorteio puramente visual continua local. |
| Efeitos (`Vfx`, `Sfx`) | Sempre no máximo. | Versão reduzida para ações dos outros jogadores. |

O que **não** muda: a máquina de estados do herói local, os dados (`AttackData`, `SkillData`, classes), os layouts das salas, a câmera, a HUD, os menus do Refúgio e toda a arte.

### Regras para o código novo a partir de agora

Seguindo estas quatro regras, a IA dos inimigos e as salas novas podem continuar sendo feitas sem esperar a rede:

1. Inimigo nunca lê entrada do jogador, `Profile` nem a câmera.
2. Inimigo nunca procura "o herói": pede o alvo a uma função que recebe a lista de heróis da sala.
3. Lógica de jogo (quem morre, quanto de dano, o que dropa) fica separada do desenho e do som.
4. Nada de `Engine.time_scale` nem pausa da árvore em código novo.

## Plano de etapas

| # | Etapa | Entrega | Tamanho |
|---|---|---|---|
| 0 | **Protótipo de risco** | Servidor sem tela + 2 clientes se vendo numa sala, mais 50 heróis falsos. Mede banda, CPU e como fica a tela. | Pequeno |
| 1 | **Fundação de rede** | Conectar, checar versão, instâncias de sala, trocar de sala, heróis dos outros como fantoches. Servidor local embutido no `.exe`. | Médio |
| 2 | **Inimigos e combate no servidor** | IA no servidor, fantoches, alvo entre vários heróis, dano conferido, chefe com vida única. | Grande |
| 3 | **Contas e progresso** | Login, perfil no servidor, cinzas, poções por saída, regra de morte no Mundo. | Médio |
| 4 | **Servidor no ar** | VPS, script de publicação, registros, cópia de segurança, bloqueio de versão antiga. | Pequeno |
| 5 | **Região viva** | Praga, obras, eventos e chefe global no relógio do servidor. | Médio |
| 6 | **Missões** | Instâncias privadas, grupo, sinal de socorro e Quadro de Chamados. | Médio |
| 7 | **Endurecimento** | Checagens contra trapaça, reconexão, teste de carga com 50, efeitos reduzidos. | Médio |

A etapa 0 vem antes de qualquer decisão cara: se a sala de 50 não ficar boa, descobre-se em dias, não em meses.

## Decisões para o Italo

1. **Modelo de autoridade.** Recomendo "servidor dono do mundo, cliente dono do próprio herói". A alternativa (servidor dono de tudo) é mais segura contra trapaça, mas custa 2 a 3 vezes mais trabalho e deixa o combate menos responsivo.
2. **Hospedagem.** Recomendo PC do Italo no protótipo e Hostinger KVM 2 em São Paulo quando abrir. Confirmar se os jogadores são mesmo do Brasil.
3. **Login.** Recomendo começar com uma chave gerada no primeiro uso mais um apelido (zero atrito para os testes) e trocar por login da Steam se o jogo for para lá. A alternativa é e-mail e senha próprios desde já.
4. **Refúgio.** Compartilhado (os jogadores se veem no lobby, bom para o Quadro de Chamados) ou cada um no seu? Recomendo compartilhado: é só mais uma sala, sem inimigos.
5. **Sala cheia.** Recomendo abrir uma segunda camada da sala em vez de fila de espera.
6. **Ordem do trabalho.** Recomendo fazer a etapa 0 agora e deixar a IA dos inimigos seguir em paralelo, respeitando as quatro regras acima.

## Questões em aberto (design, não bloqueiam)

- A vida e a quantidade de inimigos crescem com o número de jogadores na sala?
- Com 50 na sala, de quem é o drop do inimigo comum? Sugestão: drop individual para quem causou dano.
- Jogador que cai da conexão no meio do Mundo: conta como morte ou volta ao Refúgio com o que tinha?

## Fontes

- [Godot: exportar para servidor dedicado](https://docs.godotengine.org/en/4.4/tutorials/export/exporting_for_dedicated_servers.html)
- [Godot: mudanças de multijogador na 4.0 (replicação)](https://godotengine.org/article/multiplayer-changes-godot-4-0-report-4)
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
