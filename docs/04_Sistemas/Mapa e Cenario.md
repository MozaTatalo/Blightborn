---
tags: [blightborn, sistema, mapa, cenario]
status: em-progresso
---

# Mapa e Cenário

## Objetivo
Trocar a arena de losangos por um lugar de verdade: chão variado, muros, ruínas e props, com profundidade correta e colisão. O cenário conta a história do mundo sem texto: a fé falhou, a praga entrou, alguém tentou conter e não conseguiu. Sustenta o tom do [[GDD - Visao Geral]].

## Regras
- **O mapa é dado, não cena.** Um `MapLayout` descreve tudo (terreno por tile, blocos de parede por célula, props e detalhes por posição). O `ArenaMap` lê o layout e monta a cena. Mapa novo = script novo em `src/world/map/layouts/` + uma linha em `map_layouts.gd`; a cena escolhe pelo nome (`ArenaMap.layout_id`). Hoje há dois: o pátio (arena) e o Refúgio (ver [[Lobby e Fluxo de Jogo]]).
- **Três grades** no plano do chão: tiles de 32 unidades (terreno), células de 16 unidades (paredes) e posições livres (props).
- **Profundidade por Y-sort.** Paredes e props entram no mesmo nó dos atores (`Entities`). Cada célula de parede é um sprite próprio, ordenado pelo centro da célula; por isso muros são feitos de blocos de meio tile e não de peças compridas.
- **O herói nunca some.** Peças altas que estão na frente dele ficam translúcidas (`OcclusionFader`).
- **Muros do fundo altos, da frente baixos.** Os da frente não podem tapar a luta.
- **Colisão sem emendas.** Células vizinhas viram um único retângulo de colisão por fileira; a muralha é fechada (onde está "quebrada" ainda há um toco).
- **Inimigos contornam paredes.** Linha reta quando há visão; sem visão, seguem um campo de fluxo (`NavGrid`) recalculado só quando o herói muda de célula.
- **Inimigos só surgem em chão livre** e alcançável a pé (`ArenaMap.random_spawn_point`).
- **Luz conta lugar.** Fogo (laranja) marca abrigo; os tumores da praga emitem luz verde-doente.

## O mapa atual: Pátio da Capela em Ruínas
Pátio murado de 16×16 tiles (`RuinedCourtyard`).

| Região | O que tem | Leitura |
|---|---|---|
| Canto de cima | Capela: piso em xadrez, altar com sangue, estátua da santa sem rosto, velas | A fé daqui não salvou ninguém |
| Saída da capela | Colunata, colunas quebradas e uma caída | O lugar já foi importante |
| Centro | Círculo de contenção a giz, chão queimado, quatro braseiros | Tentaram conter a praga aqui; é onde se luta |
| Canto esquerdo | Cemitério: lápides, covas, árvores mortas | Os primeiros mortos ainda foram enterrados |
| Canto direito | Poço, barris, caixotes | O que sobrou das provisões |
| Canto de baixo | Tumores da praga, veias no chão, forca, estacas | Por onde a praga entrou |
| Fora dos muros | Terra morta, árvores, escuridão | Não há para onde fugir |

## Peças do sistema
| Script | Papel |
|---|---|
| `map_layout.gd` | Dados do mapa e contas de grade |
| `layouts/ruined_courtyard.gd` | O layout do pátio (semente fixa) |
| `map_layouts.gd` | Registro nome -> layout |
| `arena_map.gd` | Monta chão, sprites, colisão, luzes e navegação |
| `map_ground.gd` | Desenha tiles e detalhes de chão |
| `prop_catalog.gd` | Lê os JSON dos atlas e entrega sprites com âncora |
| `nav_grid.gd` | Linha de visão e campo de fluxo |
| `occlusion_fader.gd` | Transparência de quem tapa o herói |

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Observação |
|-----------|---------------|------------|
| Semente do layout | 1347 (`ArenaMap.layout_seed`) | Muda ruína dos muros e miudezas |
| Tamanho do pátio | 16×16 tiles | `RuinedCourtyard.LO` / `HI` |
| Alfa de peça tapando o herói | 0,35 | `OcclusionFader.hidden_alpha` |
| Escuridão da cena | (0,60 0,62 0,72) | `CanvasModulate` da arena |
| Distância mínima de surgimento | 90 px | `WaveDirector.min_hero_distance` |

## Dependências
- [[Pipeline de Arte]] — tiles, props e especificações
- [[IA de Inimigos]] — perseguição usa `Enemy.direction_to_target()`
- [[Arquitetura do Projeto]] — `IsoMath`, camadas de física

## Pendências / Questões
- Editar mapas no editor da Godot (hoje o layout é código). Migrar para `TileMapLayer` quando houver mais de um mapa.
- Sombras projetadas pelas paredes (oclusores de luz).
- Objetos destrutíveis (barris, caixotes).
- Áreas maiores com transição entre mapas.
