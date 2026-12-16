---
tags: [blightborn, bestiario]
status: em-progresso
---
# Colosso do Portão

Chefe da raid 3 (**Portão do Castelo**, sala 5 "O Portão"). Um colosso fundido ao
portão levadiço do castelo: as correntes do portão saem do corpo dele.

- Cena: `src/actors/enemies/husk/colossus_gate.tscn` (herda o Colosso; 900 de vida, heft 3).
- Arte: PixelLab, personagem `a5b4bdd8` (create-character-pro 168, vista lateral).
  Brutos em `tools/art/pixellab_raw/colossus_gate`; montagem em
  `tools/art/import_colossus_gate.py` + `pack_frames.py enemies/colossus_gate`.

## Fase 1 (acima de 50% da vida)
- **Estocada** (`gate_thrust`): feixe de lanças na altura do peito; dá para pular por cima.
- **Pancada** (`gate_bash`): soco no chão com onda curta.

## Virada (abaixo de 50%)
- `gate_rage`: arranca o portão das costas (invulnerável durante a animação).
  Daí em diante andar e parado usam `guard_chase`/`guard_idle`.

## Fase 2 (portão como escudo)
- **Escudo**: com a guarda erguida, golpe que vem da FRENTE e abaixo de 140 px
  bate no portão (faísca, sem dano). Pelas costas ou pulando por cima, passa
  (`Enemy.blocks`, `Hurtbox.blocker`).
- **Aríete** (`gate_ram`): de longe, investe com o portão à frente. Se bater na
  parede, crava e fica **3 s preso** (`stuck`) de costas abertas, sem escudo
  (`EnemyMove.stick_time`, `charge_time`).
- **Tremor** (`gate_quake`): bate o portão no chão; onda larga (360 px) que pega
  também atrás quando a vida está abaixo de 25%. A guarda abre no fim.

## Teste
`godot --headless --fixed-fps 60 -s tools/tests/gate_colossus.gd`

Números provisórios.
