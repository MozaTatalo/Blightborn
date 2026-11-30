---
tags: [blightborn, core]
status: rascunho
---

# Blightborn

> *O mundo já morreu. Só falta alguém perceber.*

**Blightborn** é um ARPG **100% PvE** (single-player e co-op) com **combate técnico**, em **pixel art isométrica 2:1** de tom **grimdark** (referências: Ragnarok Online, Diablo II). Num mundo devastado por uma praga, heróis pré-definidos — cada um com sua história e seus traumas — lutam sempre em desvantagem, com recursos escassos.

## Status

🩸 **Pré-produção.** Engine ainda não definida (ver [Questões em Aberto](docs/00_Core/Questoes%20em%20Aberto.md)).

## Estrutura do repositório

```
Blightborn/
├── docs/                 # Vault Obsidian: GDD e documentação viva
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

A pasta do código-fonte será criada quando a engine for escolhida, seguindo arquitetura **modular** (nunca monolítica).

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
