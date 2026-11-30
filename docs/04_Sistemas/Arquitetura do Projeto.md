---
tags: [blightborn, sistema, arquitetura]
status: em-progresso
---

# Arquitetura do Projeto

> [!info] Decisão
> **Engine: Godot 4 (4.4+), GDScript tipado.** Decidido em 2026-11-30. Ver [[Questoes em Aberto#Decididas]].

## Por que Godot 4
- **2D de primeira classe**: `TileMapLayer` com formato isométrico nativo, `y_sort`, pixel snap e escala inteira de viewport.
- **Pixel art**: filtro *nearest* global e snap de transformações/vértices evitam *shimmering*.
- **Co-op**: API de multiplayer de alto nível (`MultiplayerSpawner`/`Synchronizer`) já embutida.
- **Licença MIT**, sem royalties; editor leve; GDScript rápido para iterar.

## Configuração base (`project.godot`)

| Item | Valor | Motivo |
|------|-------|--------|
| Resolução interna | 640×360 | Base de pixel art; escala inteira para 720p (×2), 1080p (×3), 1440p (×4) |
| Stretch | `viewport` + escala `integer` | Pixels sempre quadrados, sem borrão |
| Filtro de textura | Nearest | Pixel art nítido |
| Snap 2D | transformações e vértices | Sem subpixel |
| Renderer | GL Compatibility | Hardware amplo (inclusive Steam Deck e web) |
| Tile iso | 64×32 (provisório) | Em `IsoMath.TILE_SIZE`; ver [[Questoes em Aberto]] |
| Física | 60 ticks/s | Timings de combate determinísticos por frame |

### Input (Project Settings > Input Map)
| Ação | Teclado/mouse | Controle |
|------|---------------|----------|
| `move_*` | WASD / setas | Analógico esquerdo |
| `attack` | J / clique esquerdo (mira no cursor) | X (Xbox) / □ |
| `dodge` | Espaço / clique direito | B (Xbox) / ○ |

### Camadas de física
| # | Nome | Quem está |
|---|------|-----------|
| 1 | `world` | Paredes, obstáculos |
| 2 | `hero_body` | Corpo dos heróis |
| 3 | `enemy_body` | Corpo dos inimigos |
| 4 | `hero_hurtbox` | Área atingível dos heróis |
| 5 | `enemy_hurtbox` | Área atingível dos inimigos |

Hitbox do herói tem máscara `enemy_hurtbox`; hitbox de inimigo terá máscara `hero_hurtbox`.

## Estrutura de pastas

```
res://
├── project.godot
├── assets/              # Só arquivos de arte/áudio (sem lógica)
│   ├── sprites/{heroes,enemies}/
│   ├── tilesets/  vfx/  fonts/  shaders/
│   └── audio/{sfx,music}/
├── src/                 # Código e cenas, agrupados por domínio
│   ├── core/            # Genérico, sem regra de jogo
│   │   ├── state_machine/   # StateMachine + State
│   │   ├── feel/            # GameFeel (hitstop, tremor)
│   │   └── iso/             # IsoMath (projeção 2:1)
│   ├── components/      # Peças reutilizáveis: Health, Stamina, Hitbox, Hurtbox, InputBuffer
│   ├── actors/
│   │   ├── common/          # ActorSheet e SheetVisual (folhas de sprites)
│   │   ├── heroes/          # Hero, estados, dados de golpe
│   │   └── enemies/         # Enemy, estados de IA, cenas (Carcaça)
│   ├── camera/          # IsoCamera
│   ├── world/           # Arenas, ondas, luz e objetos de cenário
│   │   └── map/             # MapLayout, ArenaMap, NavGrid (ver Mapa e Cenario)
│   ├── audio/           # Sons (placeholder gerado em código)
│   ├── vfx/             # Partículas, números de dano, manchas
│   └── ui/              # HUD
├── tools/art/           # Geradores de pixel art em Python (ver Pipeline de Arte)
└── docs/                # Este vault (.gdignore: o Godot ignora)
```

## Princípios
1. **Composição, não herança profunda.** Entidades são montadas com componentes ([[Arquitetura do Projeto#Componentes|ver abaixo]]).
2. **Sinais sobem, chamadas descem.** Um nó chama métodos dos filhos e escuta sinais deles; nunca o contrário.
3. **Lógica separada de visual.** O `Hero` emite `animation_requested`; quem desenha só escuta. Trocar o visual (foi assim que os sprites entraram) não toca na lógica.
4. **Dados separados de código.** Golpes são `AttackData` (Resource), ajustáveis no Inspector.
5. **Um script, uma responsabilidade.** Nada de "God object".
6. **GDScript tipado.** O aviso `untyped_declaration` está ligado.

## Componentes
| Componente | Responsabilidade |
|------------|------------------|
| `StateMachine` / `State` | FSM genérica baseada em nós. Ver [[Maquina de Estados do Heroi]] |
| `HealthComponent` | Vida, dano, cura, morte (sinais `damaged`, `died`) |
| `Hurtbox` | Área que recebe golpes; `invulnerable` para i-frames |
| `Hitbox` | Área ofensiva; ligada só na fase ativa do golpe; acerta cada alvo uma vez |
| `InputBuffer` | Guarda inputs por ~0,2 s para encadear combos |
| `IsoMath` | Conversão chão ↔ tela, 8 direções, tile ↔ tela |
| `IsoCamera` | Segue um alvo com suavização independente de FPS |

## Movimento isométrico
A velocidade é calculada **no chão** (cartesiano) e projetada na tela (`IsoMath.screen_dir_to_velocity`). Resultado: "cima" no teclado anda para cima na tela, e a distância real percorrida é igual em todas as direções (na tela a horizontal fica ~1,41× mais rápida que a vertical, como deve ser em 2:1).

## Próximos passos técnicos
- [ ] Tileset isométrico real (`TileMapLayer`) e colisão de cenário.
- [ ] Sprites em 8 direções ligados a `animation_requested`.
- [ ] Primeiro inimigo com IA usando a mesma `StateMachine`.
- [ ] Desenho do co-op (local/online) antes de crescer o código de input.

## Relacionados
- [[Sistemas - Indice]]
- [[Maquina de Estados do Heroi]]
- [[GDD - Visao Geral]]
- [[Questoes em Aberto]]
