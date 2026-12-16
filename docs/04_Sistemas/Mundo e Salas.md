---
tags: [blightborn, sistema]
status: em-progresso
---

# Mundo e Salas

## Objetivo
Trocar a arena de ondas (que era um banco de testes de combate) por um **mundo de salas interligadas**: o herói sai do Refúgio andando, e cada borda de sala (lados, teto, chão) leva à vizinha. As salas de fora são grandes, com plataformas para subir e descer, inimigos espalhados que dá para matar ou deixar para trás, e algumas guardam um **chefe do mundo**. A estrutura já nasce pensada para o co-op PvE (várias pessoas na mesma sala), sem nenhuma rede implementada ainda. Pedido por Italo em 2026-12-02. Reforça os [[Pilares de Design]]: o herói está sempre em desvantagem, longe de casa, e só guarda o que consegue trazer de volta.

## Regras
- **Sair é andar.** A ponta direita do Refúgio não tem torre: quem passa dela cai na Estrada dos Enforcados. Não há tela de escolha nem botão.
- **Borda = passagem.** Porta numa lateral, vão no teto (sai-se pulando) ou poço no chão (cai-se por ele). Setas brancas pulsando marcam todas. Onde não há passagem, há parede.
- **Toda passagem tem volta**, menos as quedas: o que só desce avisa pelo desenho (um rombo sem andaime por baixo).
- **Os inimigos moram na sala.** Cada um tem um lugar e uma ronda. Só perseguem quem chega perto e desistem de quem se afasta: atravessar correndo é uma escolha válida, e cara, porque eles continuam lá na volta.
- **Cinzas só valem em casa.** Sair do Refúgio começa a incursão; cada abate dá cinzas; elas só ficam guardadas quando o herói **volta andando** ao Refúgio. Morrer perde tudo (a vela votiva salva metade), como já era na arena. Ver [[Progressao e Recursos]].
- **O mundo se refaz no descanso.** Inimigos comuns mortos ficam mortos enquanto o herói está fora; voltam quando ele chega ao Refúgio ou morre.
- **O chefe é do mundo, não de quem entra.** A sala dele nunca tranca: quem estiver lá luta junto. Caiu, fica caído para todos por 5 minutos de relógio, e a sala mostra a contagem.
- **Vida e mana seguem o herói** de uma sala para a outra. No Refúgio a mana continua infinita (treino); lá fora começa do valor normal.
- **O Pátio de Treino continua** onde estava. **A arena de ondas continua como modo extra** pela Brecha (ver Questões em aberto).

## O mundo hoje
```
                         [Adarve]-----------.
                            |               | queda (só desce)
[Refúgio]--[Estrada]--[Cisterna Seca]--[Nave do Colosso]
                            |
                        [Ossário]
```

| Sala | Tamanho (px) | O que é | Moradores |
|---|---|---|---|
| Estrada dos Enforcados | 1920 x 440, céu aberto | A primeira sala: aclive em degraus, dois andaimes | 5 carcaças |
| Cisterna Seca | 1344 x 880 | O grande poço vertical: 18 degraus em ziguezague, porta a meia altura, vão no teto, poço no chão | 7 carcaças |
| Ossário | 1600 x 284 | Cripta baixa e comprida, beco sem saída; entra-se caindo, sai-se pela torre do meio | 6 carcaças |
| Adarve | 1700 x 420, céu aberto | O alto da muralha; no fim o piso cedeu e a queda dá na sala do chefe | 5 carcaças |
| Nave do Colosso | 1100 x 520 | Sala do chefe: chão liso, dois andaimes baixos | O Colosso de Carcaças |

O chefe é provisório: a [[Carcaca]] em tamanho 1,9x, com 520 de vida, golpe mais lento e mais largo, e que não é interrompida por golpe leve.

## O mapa da região

A tecla do mapa (padrão **M** ou **Tab**, trocável na tela de controles) abre a carta da região no Refúgio e em qualquer sala.

- Mostra só as salas em que o herói **já pisou** (o Refúgio sempre aparece). Passagem para sala desconhecida vira um toco com "?".
- Cada sala é um retângulo pequeno na proporção do tamanho dela (sala maior, retângulo maior), sem o terreno dentro. A posição das salas sai das passagens (`WorldChart`): sala nova no atlas entra no mapa sozinha. Só a sala escolhida mostra o nome.
- Marca onde o herói está (ponto piscando), o chefe de cada sala (vermelho = de pé) e o chefe global quando desperta.
- No topo, a praga da região; embaixo, os detalhes da sala escolhida com as setas, o evento em curso e o chefe global.
- O jogo não para. O herói fica parado com o mapa aberto, e levar um golpe fecha o mapa.
- As salas conhecidas ficam na conta (`AccountState.explored`), marcadas pelo servidor quando o herói entra na sala. Sala de missão não conta.

Código: `src/world/rooms/world_chart.gd`, `src/ui/map/world_map_screen.gd`, autoload `MapLayer`. Teste: `tools/tests/map_screen.gd`.

## Como se faz uma sala
- **A sala é dado, não cena.** Um `RoomLayout` descreve tudo; o `RoomMap` monta. Existe uma cena só (`room.tscn`) para todas as salas. Sala nova = um script em `src/world/rooms/layouts/` + uma linha no `WorldAtlas`.
- **Medidas.** A sala é um retângulo; o chão de baixo fica em y = 0 e escreve-se tudo em **altura acima do chão**.
- **Terreno maciço** (`add_ground`, `add_block`): chão, degraus e lajes de pedra. Bloqueia por todos os lados.
- **Chão da sala** (`room.floor`): `stone` (lajes), `earth` (lajes gastas com terra, só pátio de castelo como o Refúgio) ou `soil` (terra batida). **Tudo que é do lado de fora da muralha é `soil`** (Arredores, Cemitério, Área do Coveiro, introdução, Acampamento, raid do Coveiro, adro): o chão (`add_ground`) vira terra com raízes, pedrinhas e capim seco passando da linha do chão; lajes soltas (`add_block`), degraus de pedra (`ledge`) e paredes da borda continuam de pedra. Árvore só em chão `soil` (Italo, 2026-12-16). Textura em `tools/art/gen_soil.py`.
- **Andaime** (`add_platform`): madeira, de mão única, como no resto do jogo (ver [[Visao Lateral]]).
- **Regra do degrau:** cada degrau sobe 46 px (`RoomLayout.STEP`); o pulo do herói sobe cerca de 70. Andaime pode ficar por cima do degrau de baixo (pula-se por dentro); laje precisa de ar livre ao lado.
- **Passagens** (`add_side_exit`, `add_top_exit`, `add_bottom_exit`): dizem para qual sala e qual passagem levam. Debaixo de um vão no teto vai sempre um andaime a no máximo 54 px dele, que serve de pouso para quem cai e de trampolim para quem sobe.
- **Moradores** (`add_spawn`, `add_boss`): cada um com um **id fixo**.
- `WorldAtlas.check()` confere o mundo inteiro: toda passagem leva a outra que existe e que traz de volta.

## Pensado para o co-op
Nada de rede foi escrito. O que foi feito é separar, desde já, o que é **do mundo** do que é **do jogador**:

| Do mundo (um dia, do servidor) | Do jogador (fica no cliente) |
|---|---|
| `WorldState`: quem morreu em cada sala, chefe de pé ou caído e desde quando | Em que sala ele está e por onde entrou |
| `RoomLayout` / `WorldAtlas`: a forma das salas (igual para todos) | Câmera, HUD, vida e mana carregadas |
| `RoomPopulation`: quem existe na sala agora | Notar que cruzou uma borda (`room.gd`) |

- **Uma fonte de verdade.** A sala nunca decide quem está vivo: pergunta ao `WorldState` ao montar e avisa por `report_kill` / `report_boss_defeated`. No co-op esses avisos viram pedidos ao servidor e o resto não muda.
- **Identidade estável.** Todo inimigo é `sala/id`. É assim que duas máquinas vão falar do mesmo inimigo.
- **Estado que viaja.** `RoomState` vira dicionário e volta (`WorldState.snapshot()` / `apply_snapshot()`): é o que um servidor mandaria a quem entra numa sala já em andamento.
- **Tempo de relógio.** O chefe volta por hora do sistema, não por tempo de sessão: vale igual para quem estava e para quem acabou de chegar.
- **O que falta mudar quando a rede vier:** o inimigo escolhe o primeiro herói do grupo `hero` (terá de escolher o mais próximo); a câmera segue um alvo só; a fila de ataque conta os inimigos da cena, que já é por sala.

## Interações com outros sistemas
- [[Lobby e Fluxo de Jogo]] — o Refúgio ganhou a beirada (`RefugeBorder`); o `SceneFlow` ganhou `go_to_room()` com escurecimento curto.
- [[Mapa e Cenario]] — as salas usam as mesmas peças, luzes e parallax; `MapLayout` ganhou `open_left` / `open_right`.
- [[IA de Inimigos]] — o inimigo ganhou percepção (`aggro_range`, `leash_factor`), a ronda (`enemy_roam_state.gd`) e `unflinching` para chefes. Na arena nada mudou (`aggro_range` = 0).
- [[Progressao e Recursos]] — mesmas cinzas, mesma atadura, mesma tela de morte.
- [[Pipeline de Arte]] — `gen_stage.py` gera `block.png` (recheio do terreno) e `backwall.png` (parede do fundo das salas fechadas).

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Faixa | Observação |
|-----------|---------------|-------|------------|
| Degrau | 46 px | 40–56 | `RoomLayout.STEP` |
| Distância em que a carcaça nota o herói | 150 px | 100–260 | `husk_roamer.tscn`, `aggro_range` |
| Desistência | 2,4x | 1,5–4 | `leash_factor` |
| Ronda | 50–110 px | 0–200 | por morador, no layout |
| Cinzas por abate / pelo chefe | 1 / 30 | — | `RoomPopulation` |
| Volta do chefe | 300 s | 60–3600 | `WorldState.BOSS_RESPAWN` |
| Vida / dano do Colosso | 520 / 24 | — | `husk_colossus.tscn` |
| Escurecimento entre salas | 0,2 s + 0,28 s | — | `SceneFlow.QUICK_OUT/IN` |

## Notas técnicas
| Arquivo | Papel |
|---|---|
| `src/core/app/world_state.gd` | Autoload `WorldState`: sala atual, viagem, estado das salas, relógio do chefe |
| `src/world/rooms/world_atlas.gd` | `WorldAtlas`: lista das salas, ligação com o Refúgio, `check()` |
| `src/world/rooms/room_layout.gd`, `room_exit.gd`, `room_spawn.gd`, `room_state.gd` | Dados |
| `src/world/rooms/layouts/*.gd` | Uma sala por arquivo |
| `src/world/rooms/room_map.gd`, `room_terrain.gd`, `room_exit_signs.gd` | Montagem: colisão, desenho do terreno, setas |
| `src/world/rooms/room_population.gd` | Põe na cena os moradores vivos e avisa o mundo dos abates |
| `src/world/rooms/room.gd` + `room.tscn` | A cena única das salas (parte do jogador local) |
| `src/world/rooms/refuge_border.gd` | A beirada do Refúgio |
| `src/camera/room_camera.gd` | `RoomCamera`: a `SideCamera` com vertical e quatro limites |
| `src/ui/hud/room_panel.gd` | Nome da sala, cinzas, barra e relógio do chefe |
| `src/actors/enemies/husk/husk_roamer.tscn`, `husk_colossus.tscn` | Carcaça que ronda; chefe provisório |

## Questões em aberto
- **A arena de ondas fica?** Hoje continua pela Brecha, como modo extra. Pode sair, ou virar um desafio dentro do mundo.
- **Chefe de verdade.** O Colosso é a Carcaça aumentada: falta desenho, golpes próprios e fases.
- **Atalhos** que se abrem entre salas; no mapa, mostrar outros jogadores e marcações próprias.
- **Pontos de descanso** fora do Refúgio (guardar cinzas no meio do caminho?).
- **Inimigos que sobem.** A carcaça pula um degrau e desce de andaime, mas não sabe escalar um ziguezague atrás do herói.
- **Volta do chefe.** 5 minutos é para teste; num mundo compartilhado deve ser bem mais.
- **Recompensa do Ossário.** É beco sem saída: pede um motivo além das cinzas.

## Relacionados
- [[Sistemas - Indice]]
- [[Lobby e Fluxo de Jogo]]
- [[Mapa e Cenario]]
- [[IA de Inimigos]]
- [[Visao Lateral]]
