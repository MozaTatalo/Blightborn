---
tags: [blightborn, sistema, arquitetura]
status: em-progresso
---

# Arquitetura do Projeto

> [!info] Decisão
> **Engine: Godot 4 (4.4+), GDScript tipado.** Decidido em 2026-11-30. Ver [[Questoes em Aberto#Decididas]].

## Por que Godot 4
- **2D de primeira classe**: `TileMapLayer`, física 2D de plataforma, pixel snap e escala inteira de viewport.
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
| Câmera | visão lateral (plataforma) | Ver [[Visao Lateral]] |
| Física | 60 ticks/s | Timings de combate determinísticos por frame |

### Input (Project Settings > Input Map)
Só teclado e controle, sem mouse. Tabela completa em [[Visao Lateral]].

| Ação | Teclado | Controle |
|------|---------|----------|
| `move_*` | setas | Analógico esquerdo |
| `jump` | seta ↑ / Espaço | A (Xbox) / ✕ |
| `attack` | Z | X (Xbox) / □ |
| `dodge` | X / Shift | B (Xbox) / ○ |
| `skill_1..4` | A S D F | RB, LT, RT, R3 |
| `interact` / `use_item` | C ou Enter / Q | Y / Start |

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
│   │   └── view/            # SideView (regras da visão lateral)
│   ├── components/      # Peças reutilizáveis: Health, Stamina, Hitbox, Hurtbox, InputBuffer
│   ├── actors/
│   │   ├── common/          # ActorSheet e SheetVisual (folhas de sprites)
│   │   ├── heroes/          # Hero, estados, dados de golpe
│   │   └── enemies/         # Enemy, estados de IA, cenas (Carcaça)
│   ├── camera/          # SideCamera
│   ├── world/           # Arenas, ondas, luz e objetos de cenário
│   │   └── map/             # MapLayout, ArenaMap (ver Mapa e Cenario)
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
| `SideView` | Lado para onde olhar, velocidade de corrida, camada das plataformas |
| `SideCamera` | Segue o alvo na horizontal, altura fixa, para nas pontas do palco |

## Movimento
Plataforma 2D em visão lateral: andar para os lados, pular e cair com gravidade. Todo estado move o corpo por `Hero.step` / `Enemy.step`. Detalhes em [[Visao Lateral]].

## Próximos passos técnicos
- [ ] Fases com altura de verdade (vários andares) e `TileMapLayer`.
- [ ] Sprites definitivos (PixelLab), uma direção, ver [[Import de Sprites]].
- [ ] Primeiro inimigo com IA usando a mesma `StateMachine`.
- [ ] Desenho do co-op (local/online) antes de crescer o código de input.

## Relacionados
- [[Sistemas - Indice]]
- [[Maquina de Estados do Heroi]]
- [[GDD - Visao Geral]]
- [[Questoes em Aberto]]

## Contorno do que é interativo

Tudo com que o herói interage tem um contorno branco de 1 px, sempre visível, que fica cheio e pulsa quando ele está ao alcance. `Interactable.mark(sprite)` liga o ponto ao sprite que o representa (`InteractOutline`, shader `assets/shaders/silhouette.gdshader`); peça do cenário se acha com `ArenaMap.prop_sprite(nome, posição)`. A Brecha é um bloco inteiro de muro, então desenha o próprio contorno em arco (`ArenaGate._draw`), e a Brecha de volta ganha um aro branco. Ponto interativo novo precisa marcar o seu.

## Controles configuráveis

Esc pausa o jogo em qualquer cena e abre a tela de controles (`PauseLayer` + `ControlsMenu`). Cada ação tem duas teclas (principal e alternativa; ← → escolhem qual, Delete esvazia a alternativa), trocadas na hora; tecla já usada troca de lugar com a outra ação, nenhuma ação fica sem tecla, e Esc e F11 são do jogo. `KeyBindings` (autoload) aplica no mapa de entrada e grava em `user://controls.json`. As dicas da tela leem o mapa de entrada (`Controls`), então acompanham sozinhas. Ação nova que o jogador deva poder trocar entra em `KeyBindings.ACTIONS`. O `ListMenu` agora rola quando a lista não cabe no painel.
