---
tags: [blightborn, sistema, arte, pixel-art]
status: em-progresso
---

# Pipeline de Arte

## Objetivo
Dar ao jogo pixel art de verdade (personagens e cenário) com um estilo único e coerente, sem depender de desenhar centenas de quadros à mão. Sustenta a direção visual do [[GDD - Visao Geral]]: isométrico 2:1, grimdark, dessaturado.

> [!info] Como a arte é feita hoje
> Toda a arte é **gerada por scripts** em `tools/art/` (Python + numpy + Pillow) e gravada como PNG em `assets/`. Os scripts são determinísticos: rodar de novo gera os mesmos arquivos. Arte desenhada à mão pode substituir qualquer PNG depois, desde que respeite as especificações abaixo.

Para regerar tudo: `python tools/art/build_all.py` (leva cerca de 15 minutos; as folhas dos heróis são a parte lenta).

## Regras de estilo
- **Luz sempre do alto à esquerda.** No cenário: topo claro, face esquerda média, face direita escura. Nos personagens: mesma direção.
- **Paleta única** em `tools/art/common.py` (`RAMPS`): cada material tem uma rampa de 7 tons, da sombra para a luz. Nada usa cor fora das rampas.
- **Cores com significado.** Carmesim e ouro = heróis e gente viva. Roxo = praga. Amarelo-esverdeado aceso = praga. Vermelho no chão = perigo (ver [[Game Feel e Impacto]]). Laranja = fogo, o único conforto.
- **Contorno escuro de 1 px** em personagens e props soltos; paredes não têm contorno (precisam emendar umas nas outras).
- **Sem suavização**: filtro *nearest*, sem anti-aliasing, sem gradiente.
- **Personagens em gótico dramático**: figuras altas e esguias, capas longas com forro de outra cor sempre ao vento, armadura de prata com filetes de ouro, carmesim como cor de destaque e contraste forte. As rampas `midnight`, `crimson`, `gold`, `silver`, `ivory`, `violet` e `teal` puxam a sombra para o azul/roxo e a luz para o quente. O cenário continua dessaturado: é isso que faz os personagens saltarem.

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
| Quadro | heróis 144×144 px; Carcaça 112×112 px; Coletora 112×128 px |
| Pivô (pés) | heróis (72, 110); Carcaça (56, 82); Coletora (56, 98) |
| Altura em pé | cerca de 55 px (a Carcaça, corcunda, fica um pouco abaixo) |
| Direções | 8, uma por linha: 0 = leste, depois sentido horário (igual a `IsoMath.direction_8`) |
| Colunas | todos os quadros de todas as animações, em sequência |
| Arquivos | `<nome>.png` + `<nome>.json` (quadro, pivô, início/quantidade/fps de cada animação, marcadores) |

**Heróis** (`assets/sprites/heroes/wanderer` e `penitent`), 48 quadros por direção. Os dois usam as mesmas poses (`tools/art/hero_poses.py`); cada um tem a própria roupa (`gen_hero.py`, `gen_penitent.py`) e os panos vêm de `gear.py`.

**Classes** ([[Classes e Habilidades]]): cada classe tem a própria folha, igual à do herói mas com a arma dela: `wanderer_daggers`, `wanderer_shovel`, `wanderer_crossbow`, `penitent_censer`, `penitent_scourge`, `penitent_candle` (as de origem são `wanderer` e `penitent`). As armas ficam em `tools/art/weapons.py`; a variável de ambiente `BLIGHT_WEAPON` escolhe qual desenhar e `tools/art/render_classes.sh` gera as seis (cerca de 7 min por folha). Besta e círio trocam os três golpes por uma estocada/disparo (`hero_poses.thrust`); o círio fica em pé fora dos golpes.

| Animação | Quadros | Tempo |
|---|---|---|
| `idle` | 6 | 5 fps, em laço |
| `move` | 8 | 12 fps, em laço |
| `attack_1`, `attack_2` | 7 | 2 de antecipação, 2 ativos, 3 de recuperação |
| `attack_3` (pesado) | 8 | 3 de antecipação, 2 ativos, 3 de recuperação |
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

### Marcadores
A folha dos heróis grava no JSON, para cada quadro e direção, onde ficam quatro pontos do corpo (em pixels do quadro): `head`, `weapon_base`, `weapon_tip` e `glow` (lanterna do Andarilho, velas da Penitente). A Carcaça usa os mesmos nomes para o braço da garra e a pústula acesa; a Coletora só tem `glow` (lamparina do cajado). O jogo lê com `ActorSheet.marker(...)` e prende efeitos neles. No gerador, basta chamar `scene.mark("nome", ponto)` dentro da roupa.

### Peso das animações
- **Antecipação funda**: antes do corte o corpo enrola para o lado contrário e abaixa.
- **Passo largo no quadro ativo** e a arma **passa do ponto** antes de voltar (3 quadros de recuperação).
- **O pano atrasa**: capa, cachecol e saia têm `sway` (para trás) e `swirl` (para o lado) próprios por quadro, sempre um tempo depois do tronco.

### Efeitos presos aos atores
| Efeito | Onde | O que faz |
|---|---|---|
| Rastro da arma | `common/weapon_trail.gd` | Fita aditiva que segue a lâmina de verdade (marcadores), em arco em volta do peito. Cor por herói (`HeroData.trail_color`) |
| Luz carregada | `common/actor_glow.gd` | Clarão tremulando na lanterna/velas, brasas subindo, e a arma acende enquanto o golpe pesado é erguido. Cor em `HeroData.glow_color`. Apaga quando o herói morre |
| Impacto do pesado | `hero_sprite_visual.gd` | Anel, poeira e faíscas no chão onde a arma desce |
| Carcaça | `enemy_sprite_visual.gd` | Pústula com clarão doente e esporos subindo; a garra avermelha junto com o aviso do ataque e deixa rastro no golpe |
| Coletora | `npc_visual.gd` | Clarão e brasas na lamparina do cajado |

## Regras
- **A jogabilidade manda no tempo da animação.** Os quadros de golpe seguem as fases do `AttackData`; mudar os números do combate não desalinha o sprite.
- **O visual só escuta.** `SheetVisual` (base), `hero_sprite_visual.gd` e `enemy_sprite_visual.gd` ouvem `animation_requested`; o ator não conhece o sprite.
- **Avisos continuam em código.** Marca vermelha de ataque, rastro da arma, barra de vida e rastro da esquiva são desenhados por cima do sprite: são informação de jogo, não arte.
- **Atores recebem menos luz** (40%, no shader `sprite_flash`), senão o herói estoura de claro debaixo da própria lanterna.

## Como fazer
- **Nova peça de cenário**: escreva uma função em `tools/art/gen_props.py` que monte um `VoxelModel`, registre com `register(...)` e rode o gerador. Depois use o nome no layout do mapa (ver [[Mapa e Cenario]]).
- **Novo personagem**: copie `gen_husk.py`, escreva as poses (`make_pose`) e a roupa (`dress`), inclua em `build_all.py`. Na cena, o nó `Visual` aponta para a folha em `sheet_path`.
- **Nova arma de classe**: escreva a função em `tools/art/weapons.py` (grave os marcadores `weapon_base` e `weapon_tip`), registre em `DRAW` e `STYLES`, e rode `BLIGHT_WEAPON=<nome> python tools/art/gen_hero.py` (ou `gen_penitent.py`).
- **Nova animação**: acrescente em `ANIMATIONS` e trate em `make_pose`. O JSON se atualiza sozinho.

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Observação |
|-----------|---------------|------------|
| Escala do personagem | 1,6 (`SCALE`) |
| Comprimento das pernas | 1,3 (`hero_poses.LEG_SCALE`) | Figura mais alta e esguia; 1,0 volta à proporção atarracada |
| Contraste | ligado (`DRAMATIC`) | Sombra um tom mais funda e luz um tom mais alta |
| Vento na capa | 0,9 a 1,0 (`ripple` em `gear.cape`) | Onda que corre pelo pano; a fase vem de `Pose.flutter` | Altura em tela; mexer exige rever pivô e hurtbox |
| Brilho do metal | 0,9 (`sdf.SPECULAR_AT`) | Mais baixo = mais área de aço brilhando |
| Luz de recorte | ligada nos heróis (`RIM_LIGHT`) | Filete claro na borda do lado da sombra; destaca a silhueta no escuro |
| Duração do rastro | 0,16 s (`WeaponTrail.LIFE`) | O golpe pesado dura 60% a mais |
| Superamostragem | 3×3 (`sdf.SUPERSAMPLE`) | Mais alto = contorno mais estável, geração mais lenta |
| Luz nos atores | 0,4 (`light_gain`) | Subir deixa os atores mais claros perto do fogo |
| Tons por face (voxel) | topo 4, esquerda 3, direita 1 | Contraste do cenário |

## Dependências
- [[Arquitetura do Projeto]] — viewport 640×360, filtro nearest, `IsoMath`
- [[Mapa e Cenario]] — quem usa os tiles e props
- [[Maquina de Estados do Heroi]] e [[IA de Inimigos]] — nomes das animações

## Pendências / Questões
- Poses de golpe próprias para a Penitente (hoje ela usa as do Andarilho com as duas mãos no cabo).
- Arte à mão para peças de destaque (chefes, retratos) quando houver direção de arte fechada.
- Paredes com portas e janelas, e peças de canto.
- Animação de água e de vegetação.
