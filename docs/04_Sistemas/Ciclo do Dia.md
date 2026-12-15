---
tags: [blightborn, sistemas]
status: em-progresso
---

# Ciclo do Dia

O mundo aberto tem dia, tarde e noite. Esta é a **versão simples**: muda só o tom da tela e o céu do fundo. Não há escuridão de verdade, luz dinâmica nem regra de jogo que dependa da hora (isso fica para uma versão futura).

## Regras

- A hora é do **servidor** e é a mesma para todos. Ela sai do relógio da máquina do servidor, então não precisa ser gravada e continua certa depois de um reinício.
- Um dia inteiro dura **24 minutos** (provisório): um minuto de relógio para cada hora do mundo. O valor fica em `DayCycle.CYCLE_SECONDS`.
- Vale no **Refúgio**, no **Pátio de Treino** e nas **salas do mundo**. As **missões fechadas não mudam**: ficam com a cor em que foram pintadas.
- A mudança é gradual, sem saltos.

## Momentos

| Hora do mundo | Momento | Tom |
| --- | --- | --- |
| 20h30 a 4h30 | Noite | azul escuro, céu da arte com a lua |
| 4h30 a 8h | Amanhecer | rosado, clareando |
| 8h a 15h | Dia | claro, céu cinza pálido |
| 15h a 19h | Tarde | dourado, horizonte laranja |
| 19h a 20h30 | Anoitecer | roxo, escurecendo |

As cores ficam na tabela `DayCycle.MOMENTS`.

## Sol e lua

O sol e a lua andam pelo céu em arco: nascem no horizonte à esquerda, sobem e se põem à direita. Estão sempre em lados opostos: o sol das 6h às 18h, a lua das 18h às 6h. Perto do horizonte o sol avermelha. Nas missões fechadas a lua fica parada no alto, como antes.

As peças são `assets/stage/moon.png` e `sun.png` (feitas por `tools/art/gen_stage.py`); o arco fica em `StageBackdrop.ORBIT`.

## Onde fica

- `src/world/lighting/day_cycle.gd` (`DayCycle`): a conta da hora e as cores.
- `src/world/lighting/day_tint.gd` (`DayTint`): pinta a cena; entra pelo `lobby.gd`, `training.gd` e `room.gd` (este só fora de missão).
- `src/world/map/stage_backdrop.gd`: o céu da hora, pintado em faixas por cima do céu noturno da arte.
- Rede: mensagem `NetProtocol.CLOCK` (ao entrar e a cada 20 s); entre uma e outra o relógio anda sozinho no jogo.

## Teste

- `godot --headless -s tools/tests/day_cycle.gd`
- No servidor da própria máquina, o pedido `{"do":"debug_hour","value":17.5}` acerta a hora do mundo.

## Em aberto

- Duração do ciclo e proporção entre dia e noite.
- Versão futura: noite escura de verdade, luz das tochas importando, inimigos ou eventos que mudam com a hora.

## Chuva

Chove no mundo aberto inteiro, só nas salas a céu aberto (e no Refúgio), nas horas de `DayCycle.RAIN_HOURS` (provisório: da 1h às 4h e das 9h30 às 12h do mundo). Como sai da hora do servidor, todos veem a mesma chuva, sem mensagem de rede nova. Ela engrossa e passa aos poucos (`RAIN_RAMP`), e enquanto chove a cinza e as brasas do ar somem. Missões e salas fechadas não têm chuva. Quem desenha é o `AmbientMotes`; os riscos param na linha do piso.
