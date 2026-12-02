---
tags: [blightborn, sistema]
status: em-progresso
---

# Missões e Sinal de Socorro

Missões predefinidas, repetíveis, com objetivo e falas fixas. São o jeito de enfrentar o que o estado do mundo não está pondo de pé agora. Desenho em [[Mundo Vivo Online]]; rede em [[Arquitetura Online]].

## Como funciona
- **Onde:** na Brecha do Refúgio (o arco de pedra). Interagir abre o mural: Sinais de Socorro acesos em cima, missões embaixo.
- **Começar:** escolher uma missão toca o recado fixo da Coletora e o servidor leva o herói para a sala da missão.
- **A sala é só do grupo:** uma cópia de uma sala do mundo, com as passagens fechadas. Ninguém entra andando, quem cai não volta a se erguer, e a praga da região não muda com o que acontece lá.
- **Ataduras:** quem começa leva as ataduras contadas de sempre (até 3, tiradas do estoque).
- **Sinal de Socorro:** em missão, a tecla `V` acende o sinal e a missão aparece no mural de todos. Quem responde entra com **metade das ataduras** (2) e fica até o fim. O grupo tem até 4 pessoas.
- **Cumprir:** bateu o objetivo, todos de pé guardam o que carregam, recebem o prêmio (cinzas guardadas e experiência) e voltam ao Refúgio em 4 segundos. A conta guarda quantas vezes cada missão foi cumprida.
- **Abandonar:** a tecla `B` duas vezes (a primeira só pergunta). Volta ao Refúgio com as ataduras que sobraram, mas sem as cinzas juntadas na missão e sem prêmio. A missão segue para quem ficou.
- **Morrer:** como no mundo. Perde as ataduras e as cinzas carregadas e volta ao Refúgio; a missão segue para quem ficou. Sala vazia, missão desfeita.

## Missões
| Missão | Sala | Objetivo | Prêmio |
|---|---|---|---|
| Últimos Ritos | Estrada dos Enforcados | Derrubar todas as carcaças | 12 cinzas, 30 XP |
| Dívida de Ossos | Ossário | Limpar até o último | 18 cinzas, 45 XP |
| Um Corpo Só | Nave do Colosso | Derrubar o Colosso | 40 cinzas, 120 XP |

Conteúdo provisório: títulos, falas e prêmios estão em `src/systems/missions/mission_catalog.gd`, para o Italo trocar.

## Parâmetros ajustáveis
| Parâmetro | Valor | Onde |
|---|---|---|
| Tamanho do grupo | 4 | `ServerMission.GROUP_MAX` |
| Ataduras de quem responde | metade, para cima (2) | `ServerMission.helper_bandages()` |
| Volta ao Refúgio depois de cumprir | 4 s | `room.gd` `MISSION_LINGER` |

## Notas técnicas
| Arquivo | Papel |
|---|---|
| `src/systems/missions/mission_data.gd`, `mission_catalog.gd` | As missões (só dados) |
| `src/net/server/server_mission.gd` | Missão em andamento: sala, progresso, sinal |
| `src/net/server/net_server.gd` (bloco Missões) | Abrir, chamar, entrar, premiar, mural |
| `src/ui/lobby/mission_menu.gd` | O mural da Brecha |
| `src/core/app/world_state.gd` | Missão em curso e mural, no cliente |

- Quem manda é o servidor. Pedidos: `mission_start` e `sos_answer` (só no Refúgio), `sos_call` e `mission_leave` (só em missão). Pacotes: `MISSION_GO`, `MISSION_END`, `SOS_BOARD`.
- A sala de missão usa `RoomLayout.sealed`: as passagens viram parede no servidor e no cliente.
- Teste com dois robôs: `--net-bot=wait --net-ask='{"do":"mission_start","id":"last_rites"};{"do":"sos_call"}'` e, no outro, `--net-ask='{"do":"sos_answer","key":""}'`.
- A antiga arena de ondas não é mais alcançada pelo jogo: a Brecha agora abre as missões.

## Em aberto
- Missões com várias salas e falas no meio.
- Fila de espera quando o grupo está cheio.
