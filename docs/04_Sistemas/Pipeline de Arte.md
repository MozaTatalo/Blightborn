---
tags: [blightborn, sistema, arte, pixel-art]
status: em-progresso
---

# Pipeline de Arte

## Objetivo
Dar ao jogo pixel art de verdade (personagens e cenário) com um estilo único e coerente, sem depender de desenhar centenas de quadros à mão. Sustenta a direção visual do [[GDD - Visao Geral]]: isométrico 2:1, grimdark, dessaturado.

> [!info] Como a arte é feita hoje
> Toda a arte é **gerada por scripts** em `tools/art/` (Python + numpy + Pillow) e gravada como PNG em `assets/`. Os scripts são determinísticos: rodar de novo gera os mesmos arquivos. Arte desenhada à mão pode substituir qualquer PNG depois, desde que respeite as especificações abaixo.

Para regerar tudo: `python tools/art/build_all.py` (leva cerca de 3 minutos).

## Regras de estilo
- **Luz sempre do alto à esquerda.** No cenário: topo claro, face esquerda média, face direita escura. Nos personagens: mesma direção.
- **Paleta única** em `tools/art/common.py` (`RAMPS`): cada material tem uma rampa de 7 tons, da sombra para a luz. Nada usa cor fora das rampas.
- **Cores com significado.** Vermelho do cachecol = herói. Amarelo-esverdeado aceso = praga. Vermelho no chão = perigo (ver [[Game Feel e Impacto]]). Laranja = fogo, o único conforto.
- **Contorno escuro de 1 px** em personagens e props soltos; paredes não têm contorno (precisam emendar umas nas outras).
- **Sem suavização**: filtro *nearest*, sem anti-aliasing, sem gradiente.

## Especificações

### Chão
| Item | Valor |
|---|---|
| Tile | losango 64×32 px (2:1) |
| Unidade de chão | 1 tile = 32×32 unidades; 1 unidade = 1 px na vertical da tela |
| Arquivos | `assets/tilesets/ground_<terreno>.png` + `ground.json` |
| Organização | grade de células 64×32; o tile (x, y) usa a célula (x mod N, y mod N) |

Cada terreno é uma textura **contínua** que se repete a cada N tiles (pátio: 8, terra: 4, capela: 4). As pedras atravessam a borda dos tiles, por isso a grade não aparece.

| Terreno | Uso |
|---|---|
| `courtyard` | Pátio de lajes gastas, com falhas de terra e musgo |
| `earth` | Terra morta fora dos muros |
| `chapel` | Piso em xadrez da capela |

### Paredes e props
| Item | Valor |
|---|---|
| Escala | 1 voxel = 2 px de largura × 1 px de altura (mesma escala do chão) |
| Célula de parede | 16×16 unidades (meio tile), em tela um losango 32×16 |
| Alturas de muro | `wall_full` 42, `wall_high` 34, `wall_mid` 24, `wall_low` 14, `wall_stub` 7 px (3 variações cada) |
| Arquivos | `assets/tilesets/props.png` + `props.json` |
| Âncora | pixel do sprite que fica no ponto de chão da peça (centro da pegada) |
| Pegada | retângulo de colisão em unidades de chão (`footprint`) |

Detalhes planos de chão (sangue, ossos, veias da praga, círculo de giz) ficam em `decals.png` + `decals.json`. O fogo é `assets/vfx/flame.png`: 8 quadros de 16×20, âncora na base ao centro.

### Personagens
| Item | Valor |
|---|---|
| Quadro | 64×64 px |
| Pivô (pés) | pixel (32, 46) |
| Altura em pé | cerca de 34 px |
| Direções | 8, uma por linha: 0 = leste, depois sentido horário (igual a `IsoMath.direction_8`) |
| Colunas | todos os quadros de todas as animações, em sequência |
| Arquivos | `<nome>.png` + `<nome>.json` (quadro, pivô, início/quantidade/fps de cada animação) |

**Herói** (`assets/sprites/heroes/wanderer`), 43 quadros por direção:

| Animação | Quadros | Tempo |
|---|---|---|
| `idle` | 4 | 4 fps, em laço |
| `move` | 8 | 12 fps, em laço |
| `attack_1`, `attack_2` | 6 | 2 de antecipação, 2 ativos, 2 de recuperação |
| `attack_3` (pesado) | 7 | 3 de antecipação, 2 ativos, 2 de recuperação |
| `dodge` | 4 | acompanha a duração da esquiva |
| `hurt` | 2 | acompanha o atordoamento |
| `dead` | 6 | 9 fps, para no último |

**Carcaça** (`assets/sprites/enemies/husk`), 34 quadros por direção:

| Animação | Quadros | Tempo |
|---|---|---|
| `spawn` | 6 | sai do chão em 0,8 s |
| `idle` | 4 | 4 fps, em laço |
| `chase` | 8 | 9 fps, em laço |
| `windup` | 4 | o quadro segue o progresso do aviso |
| `strike` | 2 | 16 fps |
| `recover` | 2 | acompanha a recuperação |
| `stagger` | 2 | acompanha o atordoamento |
| `dead` | 6 | 10 fps, para no último e some |

## Regras
- **A jogabilidade manda no tempo da animação.** Os quadros de golpe seguem as fases do `AttackData`; mudar os números do combate não desalinha o sprite.
- **O visual só escuta.** `SheetVisual` (base), `hero_sprite_visual.gd` e `enemy_sprite_visual.gd` ouvem `animation_requested`; o ator não conhece o sprite.
- **Avisos continuam em código.** Marca vermelha de ataque, arco do golpe, barra de vida e rastro da esquiva são desenhados por cima do sprite: são informação de jogo, não arte.
- **Atores recebem menos luz** (40%, no shader `sprite_flash`), senão o herói estoura de claro debaixo da própria lanterna.

## Como fazer
- **Nova peça de cenário**: escreva uma função em `tools/art/gen_props.py` que monte um `VoxelModel`, registre com `register(...)` e rode o gerador. Depois use o nome no layout do mapa (ver [[Mapa e Cenario]]).
- **Novo personagem**: copie `gen_husk.py`, escreva as poses (`make_pose`) e a roupa (`dress`), inclua em `build_all.py`. Na cena, o nó `Visual` aponta para a folha em `sheet_path`.
- **Nova animação**: acrescente em `ANIMATIONS` e trate em `make_pose`. O JSON se atualiza sozinho.

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Observação |
|-----------|---------------|------------|
| Escala do personagem | 1,2 (`SCALE`) | Altura em tela; mexer exige rever pivô e hurtbox |
| Superamostragem | 3×3 (`sdf.SUPERSAMPLE`) | Mais alto = contorno mais estável, geração mais lenta |
| Luz nos atores | 0,4 (`light_gain`) | Subir deixa os atores mais claros perto do fogo |
| Tons por face (voxel) | topo 4, esquerda 3, direita 1 | Contraste do cenário |

## Dependências
- [[Arquitetura do Projeto]] — viewport 640×360, filtro nearest, `IsoMath`
- [[Mapa e Cenario]] — quem usa os tiles e props
- [[Maquina de Estados do Heroi]] e [[IA de Inimigos]] — nomes das animações

## Pendências / Questões
- Sprites do herói ainda são do **andarilho provisório**: cada herói definitivo terá a própria folha.
- Arte à mão para peças de destaque (chefes, retratos) quando houver direção de arte fechada.
- Paredes com portas e janelas, e peças de canto.
- Animação de água e de vegetação.
