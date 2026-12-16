---
tags: [blightborn, sistema]
status: em-progresso
---

# Missões e Sinal de Socorro

Missões predefinidas, repetíveis, com objetivo e falas fixas. São o jeito de enfrentar o que o estado do mundo não está pondo de pé agora. Desenho em [[Mundo Vivo Online]]; rede em [[Arquitetura Online]].

## Como funciona
- **Onde:** no mural das missões do Refúgio, entre os dois braseiros (até 2026-12-04 era o portal da Brecha, que saiu). Interagir abre o mural: Sinais de Socorro acesos em cima, missões embaixo.
- **Começar:** escolher uma missão toca o recado fixo da Abigail e o servidor leva o herói para a primeira sala.
- **Sequência de salas:** cada missão tem de 3 a 6 salas próprias, só do grupo. Não são salas do mundo e não entram no mapa.
- **Limpar para passar:** a passagem da frente (à direita) fica fechada por uma grade até cair o último morador da sala. Limpou, a grade sobe e o sino toca.
- **Todos na porta:** a passagem só leva o grupo quando **todos os vivos** estão encostados nela (escolha do Italo, 2026-12-04). A tela mostra quantos já chegaram. Quem caiu ou perdeu a conexão não segura o grupo: fica para trás.
- **Sem volta:** não dá para voltar a uma sala anterior, e nada renasce nas salas já limpas.
- **Final:** a última sala guarda um **chefe** (derrubá-lo cumpre a missão) ou uma **defesa** (ver abaixo). O prêmio só sai ali.
- **Em missão todos descem:** os moradores notam o grupo mesmo em alturas diferentes, para ninguém ficar escondido no alto travando a passagem.
- **Ataduras:** quem começa leva as ataduras contadas de sempre (até 3, tiradas do estoque). Valem para a missão inteira.
- **Sinal de Socorro:** em missão, a tecla `V` acende o sinal e a missão aparece no mural de todos, com a sala em que o grupo está. Quem responde entra **nessa sala**, com **metade das ataduras** (2), e fica até o fim. O grupo tem até 4 pessoas.
- **Cumprir:** todos de pé guardam o que carregam, recebem o prêmio (cinzas guardadas e experiência) e voltam ao Refúgio em 4 segundos. A conta guarda quantas vezes cada missão foi cumprida.
- **Abandonar:** a tecla `B` duas vezes (a primeira só pergunta). Volta ao Refúgio com as ataduras que sobraram, mas sem as cinzas juntadas na missão e sem prêmio. A missão segue para quem ficou.
- **Morrer:** como no mundo. Perde as ataduras e as cinzas carregadas e volta ao Refúgio; a missão segue para quem ficou. Sem ninguém, a missão é desfeita.

## Final de defesa
- No meio da última sala há algo a guardar (hoje, **a Pira dos Mortos**), com vida própria e barra em cima.
- As carcaças chegam em ondas pelas duas pontas, em horários fixos. Cada uma vai em quem estiver mais perto quando chega: alguém do grupo ou a pira. Só a praga fere a pira.
- Segurou até o relógio zerar, a missão está cumprida e o que sobrou de pé cai junto.
- A pira caiu, a **missão está perdida**: todos voltam com as ataduras que sobraram, sem as cinzas de lá e sem prêmio.

## Missões
| Missão | Salas | Final | Prêmio |
|---|---|---|---|
| Últimos Ritos | 3: O Desvio (4), A Vala Comum (6), A Pira dos Mortos | Defender a pira por 90 s (5 ondas, 15 carcaças) | 12 cinzas, 30 XP |
| Dívida de Ossos | 4: Boca do Ossário (4), Galeria dos Nichos (6), Poço dos Novos (7), Câmara do Guardião | Chefe: O Guardião do Ossário, com 2 carcaças | 18 cinzas, 45 XP |
| Portão do Castelo (`castle_gate`, no lugar de Um Corpo Só desde 2026-12-16) | 5: A Ponte (8 + 2 Vigias), O Fosso (9 + 2), Casa da Guarda (9 + 2), Corredor das Lanças (10 + 3), O Portão | Chefe: O Colosso do Portão (por ora, o Colosso de Carcaças) | 40 cinzas, 120 XP |

Entre parênteses, quantas carcaças cada sala tem. Conteúdo provisório: títulos, falas e prêmios estão em `src/systems/missions/mission_catalog.gd`, e as salas em `src/world/rooms/layouts/missions/`, para o Italo trocar. O Guardião do Ossário é um chefe provisório (o Colosso menor e mais claro, 360 de vida) até ter arte própria.

## Parâmetros ajustáveis
| Parâmetro | Valor | Onde |
|---|---|---|
| Tamanho do grupo | 4 | `ServerMission.GROUP_MAX` |
| Ataduras de quem responde | metade, para cima (2) | `ServerMission.helper_bandages()` |
| Volta ao Refúgio depois de cumprir | 4 s | `room.gd` `MISSION_LINGER` |
| Salas e final de cada missão | 3, 4 e 6 | `mission_catalog.gd` |
| Tempo da defesa | 90 s | `MissionData.defend_seconds` |
| Vida da pira | 320 | `MissionWard.MAX_HEALTH` |
| Horário e tamanho das ondas | 2, 18, 36, 54 e 72 s | `last_rites_rooms.gd` (`MissionRooms.wave`) |
| Distância que conta como "na porta" | 56 px | `RoomLayout.GATE_ZONE` |
| Altura em que os moradores notam o grupo | 200 px | `ServerRoom.MISSION_AGGRO_HEIGHT` |

## Notas técnicas
| Arquivo | Papel |
|---|---|
| `src/systems/missions/mission_data.gd`, `mission_catalog.gd` | As missões (só dados): quantas salas, qual final |
| `src/systems/missions/mission_rooms.gd` | Quais salas existem, a casca comum delas e a conferência |
| `src/world/rooms/layouts/missions/*.gd` | As salas, um script por missão |
| `src/world/missions/room_gate.gd` | A grade da passagem da frente |
| `src/world/missions/mission_ward.gd` | O que se defende (a pira) |
| `src/net/server/server_mission.gd` | Missão em andamento: sala de agora, progresso, sinal |
| `src/net/server/net_server.gd` (bloco Missões) | Abrir, juntar o grupo na porta, passar de sala, premiar, mural |
| `src/ui/lobby/mission_menu.gd` | O mural das missões |
| `src/core/app/world_state.gd` | Missão em curso e mural, no cliente |

- Quem manda é o servidor. Pedidos: `mission_start` e `sos_answer` (só no Refúgio), `sos_call` e `mission_leave` (só em missão). Pacotes: `MISSION_GO` (com a marca de "já está na missão, só muda de sala"), `MISSION_END` (cumprida, sem você, abandonada, perdida), `SOS_BOARD` e o acontecimento `EV_GATE` (a grade abriu). Rede versão 42.
- A sala `n` da missão `x` se chama `x_n`. Toda sala tem a chegada `in` à esquerda (sempre parede) e, menos a última, a passagem `out` à direita. Sala nova: um caso a mais no script da missão e `rooms` maior no catálogo.
- No servidor só existe uma sala viva por missão. Quando o grupo se junta na porta, a seguinte nasce e cada um é chamado para ela; a anterior some quando esvazia.
- A sala de missão usa `RoomLayout.sealed`: as passagens são parede, menos a da frente, que a grade fecha. Ninguém atravessa andando: `exit_crossed` não vale em sala fechada.
- Testes: `godot --headless -s tools/tests/mission_rooms.gd` confere as 13 salas. Com robôs: `--net-bot=wait --net-ask='{"do":"mission_start","id":"bone_debt"};{"do":"sos_call"}'` e, no outro, `--net-ask='{"do":"sos_answer","key":""}'`. Em missão o robô anda sempre para a frente.
- A antiga arena de ondas não é mais alcançada pelo jogo: a Brecha agora abre as missões.

## Em aberto
- Falas no meio da missão (entre uma sala e outra).
- Arte própria do Guardião do Ossário e da pira.
- Mais tipos de final (escoltar, sobreviver, quebrar algo).
- Fila de espera quando o grupo está cheio.
