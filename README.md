---
tags: [blightborn, core]
status: rascunho
---

# Blightborn

> *O mundo já morreu. Só falta alguém perceber.*

**Blightborn** é um ARPG **100% PvE** (single-player e co-op) com **combate técnico**, em **pixel art 2D de visão lateral (plataforma)** de tom **grimdark** (referências: Ragnarok Online, Diablo II). Num mundo devastado por uma praga, heróis pré-definidos — cada um com sua história e seus traumas — lutam sempre em desvantagem, com recursos escassos.

## Status

🩸 **Pré-produção.** Engine: **Godot 4.4+** (GDScript). Arquitetura em [Arquitetura do Projeto](docs/04_Sistemas/Arquitetura%20do%20Projeto.md).

## Rodando

1. Instale o [Godot 4.4+](https://godotengine.org/download) (versão padrão, não .NET).
2. No Project Manager, **Import** → selecione `project.godot` na raiz do repositório.
3. **F5** abre a arena de teste: setas movem e pulam, Z ataca (combo de 3), X esquiva, Q W E R são as habilidades.

### Gerando o executável (Windows)

Com os export templates instalados (Editor → Manage Export Templates):

```
godot --headless --export-release "Windows Desktop" exports/windows/Blightborn.exe
```

O preset está em `export_presets.cfg`; a pasta `exports/` não é versionada.

## Estrutura do repositório

```
Blightborn/
├── project.godot         # Projeto Godot 4
├── assets/               # Sprites, tilesets, áudio, fontes, shaders
├── src/                  # Código e cenas por domínio (core, components, actors, camera, world, ui)
├── docs/                 # Vault Obsidian: GDD e documentação viva (.gdignore)
│   ├── 00_Core/          # Visão geral, pilares, convenções, questões em aberto
│   ├── 01_Lore/          # Mundo, praga, facções, história
│   ├── 02_Herois/        # Heróis pré-definidos, talentos, combos
│   ├── 03_Bestiario/     # Criaturas e chefes
│   ├── 04_Sistemas/      # Combate, progressão, loot, co-op, IA
│   └── _templates/       # Templates de notas (Herói, Criatura, Sistema)
├── .gitignore
├── .gitattributes
└── README.md
```

O código segue arquitetura **modular** (composição de componentes, máquina de estados genérica, dados em Resources). Detalhes em [Arquitetura do Projeto](docs/04_Sistemas/Arquitetura%20do%20Projeto.md).

## Documentação

A documentação é um vault [Obsidian](https://obsidian.md): abra a pasta `docs/` como vault e comece por **[Home](docs/00_Core/Home.md)**.

Toda nota `.md` começa com frontmatter YAML:

```yaml
---
tags: [blightborn, <categoria>]
status: rascunho | em-progresso | finalizado
---
```

Detalhes em [Convenções de Documentação](docs/00_Core/Convencoes%20de%20Documentacao.md).

## Convenções de commit

Commits semânticos ([Conventional Commits](https://www.conventionalcommits.org/pt-br/)):

| Tipo       | Uso                                            |
|------------|------------------------------------------------|
| `feat`     | Nova funcionalidade de jogo/código             |
| `fix`      | Correção de bug                                |
| `docs`     | Documentação / GDD                             |
| `art`      | Sprites, tilesets, VFX (assets visuais)        |
| `refactor` | Mudança de código sem alterar comportamento    |
| `chore`    | Configuração, build, manutenção                |
| `test`     | Testes                                         |

Escopo opcional: `docs(herois): ...`, `feat(combate): ...`.
