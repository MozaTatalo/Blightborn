---
name: design-system
description: "Escreve ou completa, seção por seção, o documento de design (GDD) de UM sistema do Blightborn em docs/04_Sistemas: fórmulas com tabela de variáveis testadas nos limites, casos-limite, parâmetros com faixa segura e critérios de aceite DADO/QUANDO/ENTÃO. Use quando pedirem para desenhar, documentar ou revisar um sistema de jogo."
argument-hint: "<nome do sistema> | completar <caminho do .md> [--modo guiado|colaborativo]"
user-invocable: true
---

# Design de Sistema (Blightborn)

Adaptado da skill `design-system` do projeto Claude-Code-Game-Studios
(Donchitos, licença MIT, ver `LICENSE-ORIGINAL.md`). Mudanças: em português,
grava no vault Obsidian (`docs/`) com o frontmatter do projeto, não depende de
hooks/scripts do framework original, não abre subagentes, e as perguntas viram
cartões de decisão ou mensagem (não existe `AskUserQuestion` aqui).

## Regras do projeto que valem aqui

- Tudo em português (BR), simples e direto. O Italo decide; pedidos dele são
  sugestões: julgue como especialista e traga alternativa melhor quando houver.
- Arquivo em `docs/04_Sistemas/<Nome Sem Acento>.md`, começando com:
  ```yaml
  ---
  tags: [blightborn, sistema]
  status: rascunho | em-progresso | finalizado
  ---
  ```
  Wikilinks entre notas, seção **Relacionados** no fim, nota nova linkada em
  `docs/04_Sistemas/Sistemas - Indice.md`. Modelo: `docs/_templates/Template - Sistema.md`.
- Nunca contradiga uma decisão do Italo já registrada (docs, memória do
  projeto) sem dizer onde está o conflito. Mostre de onde vem cada decisão.
- Números são do código quando o sistema já existe: leia o código e cite o
  arquivo e a constante. Número inventado é marcado **(proposta)**.

## Modos

- **colaborativo** (padrão quando o Italo está presente): uma seção por vez,
  rascunho → aprovação → grava. Escolhas de design vão num cartão de decisão
  (2 a 4 opções, uma recomendada).
- **guiado** (padrão quando ele está ausente ou pediu "aplique tudo"): escreve o
  documento inteiro com `status: rascunho`, e cada escolha que é dele vira uma
  linha em **Decisões pendentes** com a opção recomendada. Nada de mudar o jogo
  por conta de uma decisão pendente.

## Passo 1 — Entender o pedido

1. Nome do sistema obrigatório. Sem nome: abra `Sistemas - Indice.md` e
   proponha o próximo da coluna **Ordem** que ainda não tem GDD completo.
2. `completar <arquivo>` (ou o arquivo já existe): **modo completar**. Liste
   as seções presentes, as que faltam e as que são só esboço. Nunca reescreva
   seção já escrita; só preencha as que faltam (Edit pontual).

## Passo 2 — Ler antes de perguntar

Leia tudo isto antes da primeira pergunta (é a vantagem da skill: chegar
informado):

- `docs/00_Core/Pilares de Design.md` e `docs/00_Core/GDD - Visao Geral.md`.
- A linha do sistema em `Sistemas - Indice.md` (camada, depende de, dependentes).
- Dos sistemas de que ele depende e dos que dependem dele: só **Fórmulas**,
  **Casos-limite**, **Dependências** e **Parâmetros ajustáveis** (grep pelos
  títulos `^## `), não o arquivo inteiro.
- O código do sistema (`src/`), para tirar os números reais e os nomes das
  constantes. Anote as que estão fixas no código (`const`) e as que são
  `@export`/`.tres` (ajustáveis sem programar).
- A memória do projeto sobre o assunto (decisões do Italo).

Mostre um resumo curto: o que é, de quem depende, quem depende dele,
decisões já tomadas que precisam ser respeitadas, e o que está sem documento.

## Passo 3 — Seções (nesta ordem)

Seções obrigatórias: Resumo, Visão geral, Regras, Fórmulas (sempre que o
sistema tiver número que um balanceamento mexeria), Casos-limite,
Dependências, Parâmetros ajustáveis, Critérios de aceite. Para combate, IA,
movimento, HUD e menus também **Visual e som** e **Sensação (game feel)**.
Opcionais: Fantasia do jogador, Decisões pendentes, Questões em aberto.

Ciclo de cada seção: contexto → perguntas → opções → decisão → rascunho →
aprovação → grava (no modo guiado, aprovação vira "Decisões pendentes").

Antes de escrever cada seção, aplique a lente certa de
`references/lentes.md` (leia o arquivo uma vez):

| Seção | Lente |
|---|---|
| Fantasia do jogador | Direção criativa |
| Regras | Especialistas da tabela de roteamento (por tipo de sistema) |
| Fórmulas, Casos-limite, Parâmetros | Sistemas |
| Critérios de aceite | QA |
| Visual e som | Arte |
| Fim do documento | Checagem dos pilares |

### Formato obrigatório das fórmulas

```
**<nome>** = <expressão>

| Variável | Tipo | Faixa | Origem | O que é |
|---|---|---|---|---|
| ... | int/float | min–max | código (const) / ajustável (@export, .tres) / calculado | ... |

**Saída:** <min> a <max> no jogo normal; <o que acontece nos extremos>
**Exemplo:** <conta com números reais do jogo>
**Limites testados:** <cada variável no mínimo, no máximo e em 0, e o resultado>
```

Fórmula descrita só em texto, sem tabela, não vale.

### Formato dos casos-limite

- **Se** <condição>: <resultado exato>. (<por quê, se não for óbvio>)

Caso sem resolução vira Questão em aberto, nunca "tratar adequadamente".

### Formato dos critérios de aceite

- **DADO** <estado inicial>, **QUANDO** <ação>, **ENTÃO** <resultado medível>.
  Marque `[auto]` (dá teste automático em `tools/tests/`) ou `[jogando]`
  (precisa olhar ou sentir no .exe).

Pelo menos um por regra e um por fórmula; um que cruze com outro sistema.
Para os `[auto]`, ofereça escrever o teste em `tools/tests/<nome>.gd` (padrão
dos testes existentes: `extends SceneTree`, rodar com
`godot --headless -s tools/tests/<nome>.gd`; tipos do jogo que dependem de
autoload são carregados com `load()`).

## Passo 4 — Fechamento

1. **Resumo** no topo (2 a 4 linhas) + linha "Camada · Prioridade · Depende de".
2. **Autochecagem**: toda seção obrigatória com conteúdo real; toda fórmula
   com tabela e limites; todo caso-limite com resultado; critérios cobrindo
   regras e fórmulas.
3. **Checagem dos pilares** (lente de direção criativa, relendo o arquivo
   gravado, não a memória do rascunho): APROVA, RESSALVAS (quais seções) ou
   REJEITA. Achados entram em Decisões pendentes.
4. Atualize a linha do sistema em `Sistemas - Indice.md` (link e estado do GDD).
5. Commit semântico (`docs(sistemas): ...`; teste novo: `test(...)`).
6. Sugira o próximo: revisar este GDD numa sessão nova (olhar sem o viés de
   quem escreveu), e o próximo sistema da coluna **Ordem**.

## Nunca

- Gerar o documento inteiro no modo colaborativo e apresentar como pronto.
- Mudar código do jogo por conta própria a partir do GDD: achado que pede
  mudança no jogo vira decisão do Italo.
- Contradizer GDD aprovado (`status: finalizado`) sem apontar o conflito.
