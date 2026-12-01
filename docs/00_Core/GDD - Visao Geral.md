---
tags: [blightborn, core]
status: rascunho
---

# GDD — Visão Geral

> [!info] Documento vivo
> Visão de alto nível do jogo. Cada tópico aqui aponta para uma nota detalhada. Itens marcados como *placeholder* ainda não foram decididos.

## 1. Conceito em uma frase
ARPG isométrico grimdark em que heróis quebrados enfrentam um mundo consumido por uma praga, com combate técnico e recursos sempre escassos.

## 2. Ficha técnica

| Campo          | Definição                                                   |
|----------------|-------------------------------------------------------------|
| Gênero         | Action RPG (ARPG)                                           |
| Modo           | 100% PvE — single-player e co-op                            |
| Perspectiva    | Isométrica 2:1                                              |
| Estilo visual  | Pixel art: cenário grimdark (ref. Diablo II) e personagens chibi de anime, de cores vivas (ref. Ragnarok Online, Grand Chase, Elsword) |
| Tom narrativo  | Adulto, cruel, sem heroísmo fácil                           |
| Personagens    | Heróis pré-definidos (sem criação de personagem)            |
| Engine         | **Godot 4** (GDScript) — ver [[Arquitetura do Projeto]]     |
| Plataforma     | **Em aberto** — ver [[Questoes em Aberto]]                  |

## 3. Pilares
Resumo — detalhes em [[Pilares de Design]].
1. **Combate técnico** — leitura de inimigo, posicionamento e execução importam mais que números.
2. **Desvantagem constante** — o jogador nunca está confortável; recursos são escassos.
3. **Heróis com peso** — cada herói é uma pessoa com passado e trauma, não uma classe genérica.
4. **Mundo que já perdeu** — a praga venceu; a narrativa é sobre o que resta.

## 4. Experiência do jogador
*Placeholder.* Descrever o que o jogador deve sentir minuto a minuto (tensão, alívio curto, perda) e sessão a sessão.

## 5. Loop principal
*Placeholder.* Proposta inicial para discussão:
`Explorar zona → Enfrentar ameaças → Coletar recursos escassos → Retornar a um refúgio → Evoluir herói → Avançar`

Detalhamento futuro em [[Sistemas - Indice]].

## 6. Mundo e narrativa
Mundo devastado por uma praga. Narrativa adulta e cruel; vitórias custam caro.
Desenvolvimento em [[Lore - Indice]].

## 7. Heróis
- Sem criação de personagem: heróis **pré-definidos**, com história e traumas próprios.
- Cada herói tem **árvore de talentos exclusiva**, **habilidades** e **combos desbloqueáveis**.
- Lista e fichas em [[Herois - Indice]]; modelo em [[Template - Heroi]].

## 8. Inimigos
Criaturas afetadas pela praga e o que mais sobreviveu a ela.
Catálogo em [[Bestiario - Indice]]; modelo em [[Template - Criatura]].

## 9. Sistemas
Visão geral e status de cada sistema em [[Sistemas - Indice]].

## 10. Direção de arte
- Pixel art em projeção isométrica 2:1.
- Resolução interna 640×360 com escala inteira; tile 64×32 provisório (ver [[Arquitetura do Projeto]]).
- Paleta e linguagem visual grimdark — *placeholder* (paleta, resolução de sprite e tile a definir; ver [[Questoes em Aberto]]).

## 11. Escopo e produção
*Placeholder.* Definir escopo da primeira fatia vertical (vertical slice).

## Relacionados
- [[Home]]
- [[Questoes em Aberto]]
- [[Arquitetura do Projeto]]
