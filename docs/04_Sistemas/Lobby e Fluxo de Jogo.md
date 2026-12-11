---
tags: [blightborn, sistema, lobby, fluxo]
status: em-progresso
---

# Lobby e Fluxo de Jogo

> [!note] Arena de ondas removida (2026-12-11)
> O `WaveDirector`, a cena `test_arena`, o `WavePanel` e a `ReturnBreach` saíram do código: eram o teste de antes das salas interligadas e nada mais chegava neles. O que este documento diz sobre ondas fica como histórico.

## Objetivo
Dar ao jogador um lugar seguro antes do combate. O jogo deixa de abrir direto na arena: o herói surge no **Refúgio**, anda livre e só entra em combate quando decide atravessar a **Brecha**. O Refúgio é o respiro entre incursões e o lugar onde, no futuro, entram escolha de herói, talentos e recursos. Reforça o tom do [[GDD - Visao Geral]]: o abrigo é pobre, o fogo é pequeno e as covas no canto lembram quem não voltou.

## Regras
- **O jogo começa no Refúgio.** Cena principal: `src/world/lobby/lobby.tscn`.
- **Não há inimigos no Refúgio.** O herói pode andar, atacar e esquivar à vontade (serve de treino).
- **A Brecha leva à arena.** Perto do arco no muro do fundo aparece o convite; a ação `interact` (E, Enter ou Y no controle) começa a incursão. Nada acontece por encostar: entrar é sempre uma escolha.
- **A ponta direita leva ao mundo.** Sem torre daquele lado: quem passa da beirada sai andando para a Estrada dos Enforcados, e quem volta por ali guarda as cinzas. Ver [[Mundo e Salas]].
- **Dá para sair vivo.** A cada 3 ondas a Brecha de volta abre no círculo de giz por 14 s. Interagir encerra a incursão e leva as cinzas para o Refúgio; ficar é apostar tudo de novo.
- **Morrer devolve ao Refúgio.** A tela de morte mostra onda, abates e as cinzas perdidas; no ataque, o herói volta ao Refúgio com a vida cheia.
- **No Refúgio se prepara a próxima incursão**, em três pontos de interação: a **fogueira** (escolher o herói), a **santa** (a árvore do herói, ver [[Niveis e Arvore de Habilidades]]) e **Abigail, a Coletora** (provisões, ver [[Progressao e Recursos]]).
- **O Refúgio lembra.** A HUD mostra as cinzas guardadas, a última incursão e a que foi mais longe. Tudo fica gravado em disco.
- **Menus param o herói, não o mundo.** Com um menu aberto o herói não anda nem ataca, mas o fogo continua queimando.
- **Toda troca de lugar escurece a tela** (0,45 s para sair, 0,6 s para entrar).

```
Refúgio --[E na Brecha]--> Arena (ondas) --[Brecha de volta, a cada 3 ondas]--> Refúgio (com as cinzas)
                                         --[morte + ataque]----------------> Refúgio (sem as cinzas)
```

## O mapa: O Refúgio

O Refúgio é um **castelo tomado pelos sobreviventes** (2026-12-03): 1792 px de muralha com ameias (56 peças, duas vezes o acampamento antigo) e **três andares** ligados por escadas em rampa (ver [[Escadas]]). Layout em `src/world/map/layouts/refuge.gd`; as peças novas saem de `tools/art/props_castle.py`.

| Andar | O que tem | Pontos nomeados |
|---|---|---|
| **Canto de trabalho** (no térreo, entre as barracas e a capela; o andaime e a escada saíram em 2026-12-04, a pedido do Italo) | passagem para o Pátio de Treino, sino de alarme (as obras foram para o mural em 2026-12-09) | `training`, `bell` |
| **Térreo** | barracas, capela com a santa (talentos), torre de menagem com a fogueira grande (heróis), estandarte, mural das missões entre dois braseiros (o portal da Brecha saiu a pedido do Italo em 2026-12-04), farol da praga (interagir abre o estado da região), poço, torre do portão (saída) | `camp_tents`, `camp_pot`, `shrine`, `campfire`, `banner`, `mission_board`, `beacon` |
| **Rua dos lojistas** (no térreo, entre a Brecha e a saída; pedido do Italo em 2026-12-03) | bancas de Tobias (ferreiro), Matias (comerciante) e Abigail, com um vão de uns 50 px entre elas (nem coladas, nem longe); Tobias e Matias por enquanto só conversam (ShopkeeperTalk) | `collector`, `stall_smith`, `stall_merchant` |

O mapa do palco ([MapLayout]) ganhou para isso: `add_stairs`, `add_cellar` (porão com laje por cima) e `add_hatch` (alçapão de tábuas sobre o vão da laje). A câmera ([SideCamera]) desce a linha do chão quando o herói está no porão (`ArenaMap.camera_floor`). A adega saiu do Refúgio em 2026-12-03 (as lojas embaixo ficavam escondidas); `add_cellar` e `add_hatch` continuam no palco para outros mapas. Vindo do pátio, andar para a esquerda sobe a escada; para ir às barracas, segura-se "baixo" ao passar pelo pé.

### A região dentro do Refúgio

O que antes era texto no topo da tela (medidor da praga, estado, evento, chefe global) agora mora no pátio:

- **Farol da praga** (abre o `RegionBoardMenu`, `src/ui/lobby/region_board_menu.gd`): painel só de leitura com a praga (número, tubo com as faixas e o que a faixa muda), o chamado em curso (meta e relógio), o chefe global e as obras de pé.
- **Farol da praga** (`PlagueBeacon`): a chama diz a faixa de longe. Quase apagada = Contida; verde = Disputada; vermelha e alta = Tomada.
- **Sino** (no andaime) e **estandarte de guerra** (`RefugeSignals`): o sino dá três badaladas quando um evento começa ou o chefe global desperta; o estandarte fica solto no mastro enquanto o chefe está de pé.
- **Na tela** fica só o **selo da região** (`RegionSeal`, `src/ui/hud/region_seal.gd`): um medalhão pequeno no alto, ao centro, com o líquido na cor e na altura da praga, a palavra da faixa e, só quando há, o evento e o chefe. No mundo o selo mostra também a meta e o relógio do evento.

## Interações com outros sistemas
- [[Mapa e Cenario]] — `ArenaMap` agora escolhe o layout por nome (`layout_id`) e os layouts têm pontos nomeados (`markers`).
- [[Pipeline de Arte]] — peças novas em `tools/art/gen_props.py`: `gate_arch`, `tent`, `bedroll`, `campfire`.
- [[IA de Inimigos]] — o `WaveDirector` continua só na arena; a tela de morte informa o resultado ao `RunRecord`.
- [[Game Feel e Impacto]] — `SceneFlow` zera o hitstop ao trocar de cena.

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Faixa | Observação |
|-----------|---------------|-------|------------|
| Escurecer / clarear | 0,45 s / 0,6 s | 0,2–1,0 | `SceneFlow.FADE_OUT` / `FADE_IN` |
| Semente do Refúgio | 2203 | — | `ArenaMap.layout_seed` na cena do lobby |
| Comprimento do Refúgio | 2336 px (cresceu para caber as barracas e bancas grandes, 2026-12-04) | — | `RefugeLayout.LENGTH` |
| Escuridão da cena | (0,56 0,56 0,66) | — | `CanvasModulate` do lobby |

## Notas técnicas
| Script | Papel |
|---|---|
| `src/core/app/scene_flow.gd` | Autoload `SceneFlow`: único lugar que conhece os caminhos das cenas; troca com escurecimento |
| `src/core/app/run_record.gd` | Autoload `RunRecord`: a incursão em andamento e o resultado da última |
| `src/world/interact/interactable.gd` | `Interactable`: ponto de interação genérico (foco quando o herói está perto, sinal `interacted`) |
| `src/world/lobby/lobby.gd` | Põe herói, pontos e a Coletora nos marcadores do layout e liga cada ponto ao seu menu |
| `src/world/lobby/arena_gate.gd` | `ArenaGate` (um `Interactable`): começa a incursão e chama `SceneFlow.go_to_arena()` |
| `src/world/arena/return_breach.gd` | `ReturnBreach` (um `Interactable`): a saída da arena |
| `src/ui/common/interact_prompt.gd` | Convite na tela do ponto em foco (Refúgio e arena) |
| `src/ui/menu/list_menu.gd` | `ListMenu`: base dos menus de lista (teclado e controle) |
| `src/ui/lobby/*_menu.gd` | Escolha de herói, árvore e troca |
| `src/actors/npcs/` | Abigail, a Coletora (cena, visual que olha para o herói) |
| `src/ui/lobby/lobby_panel.gd` | HUD do Refúgio (nome do lugar, herói, cinzas, incursões, controles) |
| `src/world/map/layouts/refuge.gd` | O layout do Refúgio |
| `src/world/map/map_layouts.gd` | Registro nome -> layout |
| `src/world/props/campfire.tscn` | Fogueira (mesmo script do braseiro, base e altura diferentes) |

Ninguém além do `SceneFlow` chama `change_scene_to_file`. Os pontos de interação não conhecem a HUD nem os menus: tudo passa por sinais e pelos autoloads.

## Questões em aberto
- **Fim da arena.** A incursão é infinita; falta um objetivo final (chefe, número de ondas) além de sair com as cinzas.
- **Mais gente no Refúgio.** Os heróis não escolhidos poderiam aparecer sentados junto ao fogo; NPCs com falas.
- **Pausa e opções** (volume, tela) ainda não existem.
- **Co-op:** o Refúgio é o lugar natural para os jogadores se juntarem antes da incursão.

## Relacionados
- [[Sistemas - Indice]]
- [[Mapa e Cenario]]
- [[Questoes em Aberto]]
