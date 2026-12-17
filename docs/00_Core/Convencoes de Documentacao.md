---
tags: [blightborn, core]
status: em-progresso
---

# Convenções de Documentação

## Vault
- A pasta `docs/` é o vault do Obsidian.
- Pastas:
  - `00_Core` — visão geral, pilares, convenções, questões em aberto
  - `01_Lore` — mundo, praga, facções, história
  - `02_Herois` — heróis, talentos, combos
  - `03_Bestiario` — criaturas e chefes
  - `04_Sistemas` — sistemas de jogo
  - `_templates` — modelos de nota (configure como pasta de templates no Obsidian)

## Frontmatter obrigatório
Toda nota começa com:

```yaml
---
tags: [blightborn, <categoria>]
status: rascunho | em-progresso | finalizado
---
```

| Pasta          | Categoria   |
|----------------|-------------|
| `00_Core`      | `core`      |
| `01_Lore`      | `lore`      |
| `02_Herois`    | `heroi`     |
| `03_Bestiario` | `bestiario` |
| `04_Sistemas`  | `sistema`   |

### Status
- `rascunho` — ideia inicial, pode mudar totalmente.
- `em-progresso` — em desenvolvimento ativo, estrutura estável.
- `finalizado` — aprovado; mudanças exigem revisão.

## Nomes de arquivo
- Sem acentos e sem caracteres especiais no nome do arquivo (portabilidade entre sistemas e Git); acentos ficam no título e em aliases: `[[Herois - Indice|Heróis]]`.
- Nomes únicos no vault inteiro, para que wikilinks não fiquem ambíguos.
- Índices de seção: `<Secao> - Indice`.

## Links
- Use **wikilinks** (`[[Nota]]`) entre notas do vault.
- Toda nota termina com uma seção **Relacionados**.
- Toda nota nova deve ser linkada a partir do índice da sua seção.

## Documento de sistema (GDD)
- Sistemas novos ou revisados seguem [[Template - Sistema]], escrito pela skill `design-system` (`.claude/skills/design-system/SKILL.md`): fórmulas com tabela de variáveis e limites testados, casos-limite com resultado exato, parâmetros com faixa segura e critérios de aceite DADO/QUANDO/ENTÃO.
- Critério marcado `[auto]` vira teste em `tools/tests/`.
- O mapa dos sistemas e a ordem dos próximos fica em [[Sistemas - Indice]].

## Relacionados
- [[Home]]
