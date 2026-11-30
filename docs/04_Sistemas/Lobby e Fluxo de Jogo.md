---
tags: [blightborn, sistema, lobby, fluxo]
status: em-progresso
---

# Lobby e Fluxo de Jogo

## Objetivo
Dar ao jogador um lugar seguro antes do combate. O jogo deixa de abrir direto na arena: o herói surge no **Refúgio**, anda livre e só entra em combate quando decide atravessar a **Brecha**. O Refúgio é o respiro entre incursões e o lugar onde, no futuro, entram escolha de herói, talentos e recursos. Reforça o tom do [[GDD - Visao Geral]]: o abrigo é pobre, o fogo é pequeno e as covas no canto lembram quem não voltou.

## Regras
- **O jogo começa no Refúgio.** Cena principal: `src/world/lobby/lobby.tscn`.
- **Não há inimigos no Refúgio.** O herói pode andar, atacar e esquivar à vontade (serve de treino).
- **A Brecha leva à arena.** Perto do arco no muro do fundo aparece o convite; a ação `interact` (E, Enter ou Y no controle) começa a incursão. Nada acontece por encostar: entrar é sempre uma escolha.
- **Morrer devolve ao Refúgio.** A tela de morte mostra onda e abates; no ataque, o herói volta ao Refúgio com a vida cheia.
- **O Refúgio lembra.** A HUD mostra a última incursão e a que foi mais longe (só nesta sessão; ainda não grava em disco).
- **Toda troca de lugar escurece a tela** (0,45 s para sair, 0,6 s para entrar).

```
Refúgio --[E na Brecha]--> Arena (ondas) --[morte + ataque]--> Refúgio
```

## O mapa: O Refúgio
Pátio murado de 10×10 tiles (`RefugeLayout`), montado pelo mesmo sistema da arena (ver [[Mapa e Cenario]]).

| Região | O que tem | Leitura |
|---|---|---|
| Centro | Fogueira, sacos de dormir, um toco | O pouco de calor que sobrou |
| Muro do fundo | A Brecha: arco com a passagem tomada pela praga, dois braseiros, estaca de aviso | A saída é também a ameaça |
| Canto esquerdo | Barracas remendadas | Gente ainda dorme aqui |
| Canto direito | Caixotes, barris, o poço | Provisões contadas |
| Canto de baixo | Quatro covas, velas, espada quebrada | Os que não voltaram |
| Canto de cima | A santa, com velas acesas | Alguém ainda reza |

## Interações com outros sistemas
- [[Mapa e Cenario]] — `ArenaMap` agora escolhe o layout por nome (`layout_id`) e os layouts têm pontos nomeados (`markers`).
- [[Pipeline de Arte]] — peças novas em `tools/art/gen_props.py`: `gate_arch`, `tent`, `bedroll`, `campfire`.
- [[IA de Inimigos]] — o `WaveDirector` continua só na arena; a tela de morte informa o resultado ao `RunRecord`.
- [[Game Feel e Impacto]] — `SceneFlow` zera o hitstop ao trocar de cena.

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Faixa | Observação |
|-----------|---------------|-------|------------|
| Alcance da Brecha | 30 px | 20–50 | `ArenaGate.reach` |
| Escurecer / clarear | 0,45 s / 0,6 s | 0,2–1,0 | `SceneFlow.FADE_OUT` / `FADE_IN` |
| Semente do Refúgio | 2203 | — | `ArenaMap.layout_seed` na cena do lobby |
| Tamanho do Refúgio | 10×10 tiles | — | `RefugeLayout.LO` / `HI` |
| Escuridão da cena | (0,56 0,56 0,66) | — | `CanvasModulate` do lobby |

## Notas técnicas
| Script | Papel |
|---|---|
| `src/core/app/scene_flow.gd` | Autoload `SceneFlow`: único lugar que conhece os caminhos das cenas; troca com escurecimento |
| `src/core/app/run_record.gd` | Autoload `RunRecord`: última e melhor incursão (só números) |
| `src/world/lobby/lobby.gd` | Põe o herói no ponto de partida do layout |
| `src/world/lobby/arena_gate.gd` | `ArenaGate`: área em frente à Brecha; emite `hero_near_changed` e chama `SceneFlow.go_to_arena()` |
| `src/ui/lobby/lobby_panel.gd` | HUD do Refúgio (nome do lugar, incursões, convite, controles) |
| `src/world/map/layouts/refuge.gd` | O layout do Refúgio |
| `src/world/map/map_layouts.gd` | Registro nome -> layout |
| `src/world/props/campfire.tscn` | Fogueira (mesmo script do braseiro, base e altura diferentes) |

Ninguém além do `SceneFlow` chama `change_scene_to_file`. A Brecha não conhece a HUD e a HUD não conhece a arena: tudo passa por sinais e pelos dois autoloads.

## Questões em aberto
- **Sair vivo da arena.** Hoje a incursão só termina na morte. Opções: uma Brecha de volta que abre a cada N ondas (arriscar mais ou sair com o que tem), ou um número fixo de ondas com vitória.
- **O que se faz no Refúgio.** Candidatos: escolha de herói, árvore de talentos, um NPC que troca recursos, baú. Cada um é um sistema próprio (ver [[Sistemas - Indice]]).
- **Gravar o progresso em disco** (hoje o `RunRecord` zera ao fechar o jogo).
- **Co-op:** o Refúgio é o lugar natural para os jogadores se juntarem antes da incursão.

## Relacionados
- [[Sistemas - Indice]]
- [[Mapa e Cenario]]
- [[Questoes em Aberto]]
