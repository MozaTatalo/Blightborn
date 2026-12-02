---
tags: [blightborn, sistemas, online]
status: rascunho
---

# Mundo Vivo Online

Resumo do design que desenvolve as mecânicas aprovadas pelo Italo em 2026-12-02 a partir da [[Pesquisa - Mecanicas Diferentes]].
Versão completa: [Blightborn: mundo vivo online (design)](https://claude.ai/artifact/Fz4R6qPDtTa3jBhd3xzuV1).

Decidido pelo Italo: o jogo é só online; existem o Mundo e as Missões predefinidas; missões têm poções contadas e sinal de socorro; cada herói aplica um único elemento e as criaturas têm forte e fraco.
Números, nomes e tabelas abaixo são propostas ainda não aprovadas.

## Princípio

Tudo que é "do mundo" pertence à região e fica no servidor, nunca ao jogador: praga, eventos, Algozes, chefe global e obras são um estado único que todos leem e alteram.

## Dois modos

- **Mundo:** regiões de salas interligadas, sempre abertas, mudam com o tempo.
- **Missões:** fases fixas escolhidas no Refúgio, objetivo claro, lore com diálogos e desfechos sempre iguais.

## Região viva

- **Praga (0 a 100) por região.** Sobe com o tempo e com mortes; desce com abates de criaturas da praga, focos destruídos e eventos vencidos. Tem piso e teto: o jogo nunca para.
- **Faixas:** Contida (saqueadores dominam, recursos abundantes), Disputada (as duas facções em guerra), Tomada (praga mais forte, recursos naturais apodrecem, materiais raros da praga).
- **Ecossistema:** nos mapas centrais, praga e saqueadores se atacam. A praga define a chance de o chefe ser criatura especial da praga ou saqueador especial.
- **Guerreiros aliados:** região mantida em Contida por um tempo ganha NPCs que limpam as primeiras salas.
- **Eventos de região:** Noite das Pragas, Invasão dos Saqueadores e outros, com prêmio próprio e peso de sorteio ligado à faixa.

## Algozes

Pertencem à região. Morte de jogador para inimigo comum tem chance de promovê-lo. Ele ronda a zona para todos os grupos, sobe de posto a cada tantas mortes e tem "vidas": cada grupo que vence tira uma, até morrer de vez. Prêmio para quem venceu, bônus de vingança para as vítimas. Absorve a ideia dos Túmulos.

## Chefes

- **Global:** único por região, nasce de tempos em tempos, vida única no servidor, cada grupo luta na sua cópia. Lápide com hora, golpe final e janela do próximo. Prêmio por participação.
- **Tipos:** Desmontável (só alguns), Fortaleza (parado, com períodos invulnerável), Caçador.

## Missões

- Poções de cura em número fixo por missão.
- **Sinal de socorro:** aceso dentro da missão, aparece no Quadro de Chamados do Refúgio; quem responde entra na luta em andamento com poções reduzidas e ganha recompensa própria.
- **Flagelos:** penitências opcionais, só nas missões.

## Elementos

- Um elemento por herói (Aurélio = Fogo). Proposta inicial: Fogo, Gelo, Raio, Peste.
- Golpes acumulam marca; elemento diferente em inimigo marcado gera reação.
- Reações propostas: Estilhaço (Fogo+Gelo), Detonação (Fogo+Raio), Miasma (Fogo+Peste), Paralisia (Gelo+Raio), Necrose (Gelo+Peste), Contágio (Raio+Peste).
- Roda proposta: Fogo vence Gelo, Gelo vence Raio, Raio vence Peste, Peste vence Fogo.
- Sozinho: óleo de lâmina dá segundo elemento temporário; inimigos e cenário também marcam.
- Aparar fica como mecânica de um herói específico.

## Obras da região

Banco de investimento coletivo: doações batem a meta, a obra vale para todos por 24 a 48 horas e é consumida. Exemplos: fogueira avançada, barricada, posto de guerreiros, torre do sino, forja de campanha.

## Refúgio que reage

Falas por prioridade: últimos minutos do jogador, momento da história, estado da região, conversa de fundo. Substitui a Podridão. Não vale dentro das missões.

## Trauma

Pessoal. Gatilho do herói enche uma barra; barra cheia dispara uma Crise de cerca de 60 s, só numérica e de dois gumes. Aliados por perto encurtam (Amparo). Superar crises libera lore e talento. Recomendado deixar para depois das histórias dos heróis.

## Perguntas em aberto

1. Dentro da sala você vê só o seu grupo (proposta) ou desconhecidos ao vivo?
2. Quantos elementos no lançamento?
3. Sangramento continua como estado físico fora dos elementos?
4. Qual o custo pessoal de morrer no Mundo?
5. Missões podem ser repetidas?
