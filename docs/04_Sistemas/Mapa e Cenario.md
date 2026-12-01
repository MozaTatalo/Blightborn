---
tags: [blightborn, sistema]
status: em-progresso
---

# Mapa e Cenário

## Objetivo
Montar os palcos do jogo em [[Visao Lateral]] (plataforma 2D) a partir de dados, com cenário que conta onde o herói está: um pátio que a praga vem derrubando, um acampamento que ainda resiste.

## Regras
- **O mapa é dado, não cena.** Um `MapLayout` descreve tudo (comprimento, muro do fundo, plataformas, props, detalhes e pontos nomeados). O `ArenaMap` lê o layout e monta a cena. Mapa novo = um script em `src/world/map/layouts/` + uma linha em `MapLayouts`.
- **Palco reto.** O chão vai de x = 0 até `length`, em y = 0. As pontas são fechadas por torres (`tower_0/1`, 3 andares empilhados).
- **Camadas, de trás para a frente:** céu fixo, cidade morta e bosque seco em parallax (`StageBackdrop`), muro do fundo e props (`Scenery`), chão em corte e andaimes (`MapGround`), atores, mato do primeiro plano (`StageForeground`).
- **Só três coisas bloqueiam:** o chão, as pontas e as plataformas (de mão única: sobe por baixo, desce com baixo + pulo). Muro e props são enfeite.
- **Arte em perfil.** Toda peça é desenhada de lado, chapada (ver [[Pipeline de Arte]]). O muro do fundo é mais escuro e frio que os props, para os atores se destacarem.
- **Luz conta a história.** Braseiros, velas e a praga iluminam; o resto é escuro (`CanvasModulate`).
- **Pontos nomeados** (`markers`) dizem à cena onde ficam a Brecha, a fogueira etc., sem números soltos.

## Mapas
### Pátio em Ruínas (arena)
`RuinedCourtyard`, 1280 px. Da esquerda para a direita: capela (altar, santa), colunata com o primeiro andaime e um trecho de muro caído, o centro com a Brecha de volta, o poço e as provisões com o segundo andaime, o cemitério e a praga.

### O Refúgio (lobby)
`RefugeLayout`, 896 px. Santa e covas, barracas, fogueira, a Brecha no muro do fundo, provisões (com um andaime para testar o pulo), a Coletora e o poço. Ver [[Lobby e Fluxo de Jogo]].

## Notas técnicas
| Arquivo | Papel |
|---|---|
| `map_layout.gd` | Dados do mapa |
| `map_layouts.gd` | Registro nome -> layout |
| `arena_map.gd` | Monta cena, colisão e pontos; sorteia onde inimigos surgem |
| `map_ground.gd` | Desenha chão, andaimes e detalhes rasteiros |
| `stage_backdrop.gd` / `stage_foreground.gd` | Parallax de fundo e primeiro plano |
| `prop_catalog.gd` | Lê os atlas e JSON de `assets/tilesets` e `assets/stage` |

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Onde |
|-----------|---------------|------|
| Comprimento da arena / Refúgio | 1280 / 896 px | `LENGTH` de cada layout |
| Altura dos andaimes | 54 px | `LEDGE` |
| Andares das torres das pontas | 3 | `ArenaMap.TOWER_STOREYS` |
| Largura de uma peça de muro | 32 px | `MapLayout.BLOCK` |
| Parallax (longe / perto / frente) | 0,08 / 0,3 / 1,35 | `StageBackdrop.STRIPS`, `StageForeground.SCROLL` |
| Inimigo surge a | 110 a 330 px do herói | `WaveDirector` |

## Relacionados
- [[Visao Lateral]] — regras do movimento e da câmera
- [[Pipeline de Arte]] — como chão, props e fundos são gerados
- [[Arquitetura do Projeto]] — camadas de física
- [[Sistemas - Indice]]

## Questões em aberto
- Fases com altura (vários andares, buracos, escadas) e câmera vertical.
- Editar mapas no editor da Godot (hoje o layout é código).
- Props com que dá para interagir ou quebrar.
