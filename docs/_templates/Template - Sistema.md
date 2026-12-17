---
tags: [blightborn, sistema]
status: rascunho
---

# {{title}}

> [!summary] Resumo
> 2 a 4 linhas: o que é, para que serve, o que o jogador sente.
> **Camada:** base | núcleo | recurso | apresentação · **Prioridade:** cap. 1 | depois · **Depende de:** [[...]]

Modelo seguido pela skill `design-system` (`.claude/skills/design-system/SKILL.md`).
Seções marcadas com * são obrigatórias.

## Visão geral *
Um parágrafo que um estranho entende. Que problema de design resolve e qual
pilar reforça (ver [[Pilares de Design]]).

## Fantasia do jogador
O que o jogador deve sentir, preso a um momento do jogo e a um pilar.

## Regras *
### Regras centrais
### Estados e transições
| Estado | Entra quando | Sai quando | Vai para |
|---|---|---|---|

### Interações com outros sistemas
O que entra, o que sai, quem é dono de cada dado (servidor ou cliente).

## Fórmulas *
**nome** = expressão

| Variável | Tipo | Faixa | Origem | O que é |
|---|---|---|---|---|
|  |  |  | código (const) / ajustável / calculado |  |

**Saída:** faixa normal e o que acontece nos extremos.
**Exemplo:** conta com números reais.
**Limites testados:** cada variável no mínimo, no máximo e em 0.

## Casos-limite *
- **Se** condição: resultado exato.

## Dependências *
| Sistema | Direção | Forte/fraca | O que passa |
|---|---|---|---|

## Parâmetros ajustáveis *
| Parâmetro | Valor atual | Faixa segura | Se alto demais | Se baixo demais | Onde |
|---|---|---|---|---|---|

## Visual e som
Retorno visual e sonoro de cada evento (obrigatório em combate, IA, movimento e HUD).

## Sensação (game feel)
Tempos, peso, resposta (obrigatório em combate, movimento e HUD).

## Critérios de aceite *
- **DADO** ..., **QUANDO** ..., **ENTÃO** ... `[auto]` ou `[jogando]`

## Decisões pendentes
Escolhas que são do Italo, cada uma com a opção recomendada.

## Questões em aberto

## Relacionados
- [[Sistemas - Indice]]
