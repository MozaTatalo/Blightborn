---
tags: [blightborn, sistema, arte, pixel-art]
status: em-progresso
---

# Pipeline de Arte

> [!warning] Visão lateral (2026-12-01)
> O jogo passou de isométrico para [[Visao Lateral|plataforma em visão lateral]]. O que vale hoje:
> - **Cenário**: `gen_stage.py` gera o chão em corte, os andaimes, o céu e os fundos de parallax em `assets/stage/`; `gen_props.py` desenha os props **de frente** (`voxel.render_front`), ampliados 2x, com a âncora na linha do chão. O gerador de chão isométrico (`gen_ground.py`) saiu.
> - **Personagens**: os geradores (`gen_hero.py` etc.) não foram refeitos; as folhas atuais são provisórias e os definitivos vêm do PixelLab, por [[Import de Sprites]].
> As seções abaixo sobre ladrilho isométrico e 8 direções ficam como histórico até a próxima revisão.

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
| Quadro | heróis 180×180 px; Carcaça 140×140 px; Coletora 140×160 px |
| Pivô (pés) | heróis (90, 138); Carcaça (70, 102); Coletora (70, 122) |
| Altura em pé | cerca de 65 px (a Carcaça, corcunda, fica um pouco abaixo) |
| Direções | o jogo usa só a primeira linha (olhando para a direita) e espelha; as folhas antigas ainda têm 8 linhas |
| Colunas | todos os quadros de todas as animações, em sequência |
| Arquivos | `<nome>.png` + `<nome>.json` (quadro, pivô, início/quantidade/fps de cada animação, marcadores) |

**Heróis** (`assets/sprites/heroes/wanderer` e `penitent`), 77 quadros por direção. Os dois usam as mesmas poses (`tools/art/hero_poses.py`); cada um tem a própria roupa (`gen_hero.py`, `gen_penitent.py`), o corpo vem de `anatomy.py` e os panos de `gear.py`.

**Classes** ([[Classes e Habilidades]]): cada classe tem a própria folha, igual à do herói mas com a arma dela: `wanderer_daggers`, `wanderer_shovel`, `wanderer_crossbow`, `penitent_censer`, `penitent_scourge`, `penitent_candle` (as de origem são `wanderer` e `penitent`). As armas ficam em `tools/art/weapons.py`; a variável de ambiente `BLIGHT_WEAPON` escolhe qual desenhar e `tools/art/render_classes.sh` gera as seis (cerca de 10 min por folha). Besta e círio trocam os três golpes por uma estocada/disparo (`hero_poses.thrust`); o círio fica em pé fora dos golpes.

| Animação | Quadros | Tempo |
|---|---|---|
| `idle` | 16 | 8 fps, em laço (uma respiração a cada 2 s) |
| `move` | 12 | 18 fps, em laço |
| `attack_1`, `attack_2` | 12 | 4 de antecipação, 3 ativos, 5 de recuperação |
| `attack_3` (pesado) | 13 | 5 de antecipação, 3 ativos, 5 de recuperação |
| `dodge` | 6 | acompanha a duração da esquiva |
| `hurt` | 3 | acompanha o atordoamento |
| `dead` | 6 | 9 fps, para no último |

**Carcaça** (`assets/sprites/enemies/husk`), 53 quadros por direção:

| Animação | Quadros | Tempo |
|---|---|---|
| `spawn` | 8 | sai do chão em 0,8 s |
| `idle` | 12 | 7 fps, em laço |
| `chase` | 12 | 13 fps, em laço |
| `windup` | 6 | o quadro segue o progresso do aviso |
| `strike` | 3 | 20 fps |
| `recover` | 4 | acompanha a recuperação |
| `stagger` | 2 | acompanha o atordoamento |
| `dead` | 6 | 10 fps, para no último e some |

### Marcadores
A folha dos heróis grava no JSON, para cada quadro e direção, onde ficam quatro pontos do corpo (em pixels do quadro): `head`, `weapon_base`, `weapon_tip` e `glow` (lanterna do Andarilho, velas da Penitente). A Carcaça usa os mesmos nomes para o braço da garra e a pústula acesa; a Coletora só tem `glow` (lamparina do cajado). O jogo lê com `ActorSheet.marker(...)` e prende efeitos neles. No gerador, basta chamar `scene.mark("nome", ponto)` dentro da roupa.

### Anatomia
O corpo não é feito de bolas e tubos soltos. O `rig.solve` resolve um esqueleto de verdade: braços e pernas têm **ossos de comprimento fixo** e dobram por cinemática inversa (`rig.two_bone`), então o cotovelo e o joelho ficam sempre no lugar certo, o braço não estica nem encolhe de um quadro para o outro. Por cima, `tools/art/anatomy.py` põe a carne:

| Peça | Função | O que desenha |
|---|---|---|
| Tronco | `torso`, `yoke` | Caixa torácica larga que afina na cintura, bacia, trapézio ligando pescoço e ombros. Enche com `Pose.breath` |
| Braço | `arm` | Deltoide, braço e antebraço afinando até o punho |
| Mão | `fist`, `open_hand` | Fechada em volta do cabo (dedos empilhados e polegar) ou solta, com palma, dedos e polegar. `grips` diz se a mão está no cabo |
| Perna | `leg`, `foot` | Coxa, patela, canela com panturrilha, pé com calcanhar e ponta |
| Cabeça | `head_frame`, `skull`, `eye`, `nose`, `mouth` | Crânio com maxilar e queixo; olho com branco, pupila e sobrancelha; nariz; boca |

As partes de um mesmo membro são fundidas com `Scene.blended` (união suave do `sdf.py`), como músculo, em vez de se cruzarem. Cada função recebe o material, então serve para pele, pano ou chapa de armadura. Regras do rosto: o olho é sempre um pixel claro ao lado de um escuro; quem usa elmo fechado tem as fendas de visão no lugar dos olhos; nenhum personagem pode ficar sem olhos legíveis no sprite.

A cabeça não acompanha toda a torção dos ombros (`head_frame`): o olhar fica no alvo enquanto o tronco enrola para o golpe.

### Fluidez das animações
Os golpes são escritos em **batidas**, não em quadros (`hero_poses.beat` e `sample`): 0 a 1 é a antecipação, 1 a 2 o corte, 2 a 3 a recuperação. Dá para mudar a quantidade de quadros de uma fase sem reescrever as poses.

- **Muitos quadros para chegar e para voltar, poucos no corte.** O olho completa o arco entre a antecipação e o golpe; quadro a mais ali só deixa o golpe mole. O que dá fluidez é a entrada lenta, o estalo, e a volta devagar.
- **A ordem do corpo**: o quadril e o pé da frente puxam, o ombro segue, o punho vem depois e a lâmina por último. Na tabela, isso é o "avanço da lâmina": negativo na antecipação e no meio do corte (a lâmina fica para trás do punho), positivo no fim (ela chicoteia à frente).
- **Peso**: no corte o corpo afunda na perna da frente (passada larga, joelho dobrado, perna de trás esticada) e o tronco deita para dentro do golpe; na antecipação o peso vai todo para a perna de trás.
- **Passa do ponto e segura**: depois do corte a arma vai um pouco além (batida 2,25), assenta (2,5) e só então recolhe.
- **Arcos, não retas**: o primeiro corte desce em diagonal, o segundo volta subindo de revés. Juntos fazem um "X".
- **O braço livre faz contrapeso**: vai à frente na antecipação e abre para trás no corte.
- **Parado não é congelado**: os pés ficam no chão, o peito enche (`Pose.breath`), os ombros sobem, e braços, espada e cabeça acompanham cada um com um atraso diferente. É o atraso que dá vida.
- **O pano atrasa**: capa, cachecol e saia têm `sway` (para trás) e `swirl` (para o lado) próprios, sempre um tempo depois do tronco.

**A arma na mão**: a mão fecha no meio do cabo (`anatomy.fist`), a guarda fica no plano da lâmina e o fio aponta para onde o golpe vai (`Pose.edge`, que vira `Skeleton.edge`): de lado nos cortes, para baixo no golpe pesado e quando a espada só está sendo carregada.

Referências de estudo (só princípios de movimento, nada de arte copiada): os 12 princípios de animação aplicados a jogos, guias de animação de golpes em pixel art e análises de jogos de luta sobre o que faz um golpe parecer fluido. A leitura do combate de Ragnarok, Grand Chase e Elsword foi usada só como referência de ritmo (antecipação curta, estalo, recuperação legível).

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
- **Novo personagem**: copie `gen_husk.py`, escreva as poses (`make_pose`) e a roupa (`dress`) usando as peças de `anatomy.py`, inclua em `build_all.py`. Na cena, o nó `Visual` aponta para a folha em `sheet_path`.
- **Nova arma de classe**: escreva a função em `tools/art/weapons.py` (grave os marcadores `weapon_base` e `weapon_tip`), registre em `DRAW` e `STYLES`, e rode `BLIGHT_WEAPON=<nome> python tools/art/gen_hero.py` (ou `gen_penitent.py`).
- **Nova animação**: acrescente em `ANIMATIONS` e trate em `make_pose`. O JSON se atualiza sozinho.

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Observação |
|-----------|---------------|------------|
| Escala do personagem | 2,0 (`SCALE`) | Subiu de 1,6 para caber mais detalhe; mexer exige rever quadro, pivô e `SWING_CENTER` |
| Ossos dos heróis | braço 5,7 + 5,5; perna 7,7 + 7,3 (`hero_poses.ARM_BONES`, `LEG_BONES`) | Comprimento fixo; o esqueleto dobra, não estica |
| Filete das uniões | 0,4 a 0,7 (`Scene.blended`) | Mais alto = formas mais fundidas, menos detalhe |
| Ladrilho do renderizador | 6 unidades (`sdf.TILE`) | Só afeta a velocidade da geração |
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
- [[Arquitetura do Projeto]] — viewport 640×360, filtro nearest, `SideView`
- [[Mapa e Cenario]] — quem usa os tiles e props
- [[Maquina de Estados do Heroi]] e [[IA de Inimigos]] — nomes das animações

## Pendências / Questões
- Poses de golpe próprias para a Penitente (hoje ela usa as do Andarilho com as duas mãos no cabo).
- Arte à mão para peças de destaque (chefes, retratos) quando houver direção de arte fechada.
- Paredes com portas e janelas, e peças de canto.
- Animação de água e de vegetação.
