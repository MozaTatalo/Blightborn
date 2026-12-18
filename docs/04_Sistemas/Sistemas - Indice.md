---
tags: [blightborn, sistema]
status: em-progresso
---

# Sistemas — Índice

Mapa dos sistemas do jogo, do que depende de quê e de qual documento já está no
formato completo da skill `design-system` (fórmulas com limites testados,
casos-limite, parâmetros com faixa segura, critérios de aceite). Para escrever
ou completar um, peça "design-system <nome>" ou siga [[Template - Sistema]].

**GDD**: ✅ completo no formato novo · 🟡 doc antigo (falta fórmulas/casos/critérios) · ⚠️ doc desatualizado · — sem doc.
**Ordem**: próximos a passar pela skill (1 = primeiro). Critério: sistemas com
mais números provisórios e que travam o fechamento do cap. 1.

## Base (outros dependem destes)

| Sistema | Depende de | Doc | GDD | Ordem |
|---|---|---|---|---|
| Arquitetura do projeto (Godot 4) | — | [[Arquitetura do Projeto]] | 🟡 | — |
| Online (servidor, sincronia, autoridade) | Arquitetura | [[Arquitetura Online]] | 🟡 | — |
| Visão lateral (pulo, gravidade, plataformas) | Arquitetura | [[Visao Lateral]] | 🟡 | — |
| Máquina de estados do herói | Visão lateral | [[Maquina de Estados do Heroi]] | 🟡 | — |

## Núcleo (o combate)

| Sistema | Depende de | Doc | GDD | Ordem |
|---|---|---|---|---|
| **Dano e defesa** | Atributos, Brasa, Áreas de acerto, Online | [[Dano e Defesa]] | ✅ rascunho | feito |
| Áreas de acerto | Visão lateral | [[Areas de Acerto]] | 🟡 | — |
| Classes e habilidades (pesos, mana, recargas) | Dano e defesa | [[Classes e Habilidades]] | 🟡 | 4 |
| Assinatura e Brasa | Dano e defesa | [[Assinatura e Brasa]] | 🟡 | 5 |
| Combate aéreo e botão Forte | Áreas de acerto, Deslocamento | [[Combate Aereo]] | 🟡 | — |
| Habilidades como peças de combo (abrir, emendar, fechar, Suprema) | Combate aéreo, Classes e habilidades, Deslocamento | [[Habilidades no Combo]] | ✅ rascunho | — |
| Deslocamento de inimigos | Áreas de acerto | [[Deslocamento de Inimigos]] | 🟡 | — |
| IA e números dos inimigos | Dano e defesa | [[IA de Inimigos]], [[Bestiario - Indice]] | 🟡 | 3 |
| Game feel e impacto | Dano e defesa | [[Game Feel e Impacto]] | 🟡 | — |

## Progressão e economia

| Sistema | Depende de | Doc | GDD | Ordem |
|---|---|---|---|---|
| Atributos do herói | Níveis, Equipamento | [[Atributos do Heroi]] | 🟡 | — |
| Níveis, XP e árvore (+ faixa de nível por capítulo) | Dano e defesa | [[Niveis e Arvore de Habilidades]] | 🟡 | 1 |
| Cinzas, ataduras e estoque (o que entra e o que sai) | Níveis, Mundo vivo | [[Progressao e Recursos]] | 🟡 | 2 |
| Inventário e equipamento | Atributos | [[Inventario e Equipamento]] | 🟡 | 7 |
| Saque (loot) | Equipamento, Cinzas | — | — | 8 |

## Mundo

| Sistema | Depende de | Doc | GDD | Ordem |
|---|---|---|---|---|
| Mundo e salas interligadas | Visão lateral | [[Mundo e Salas]] | 🟡 | — |
| Mapa em capítulos e raids | Mundo e salas | [[Mapa Metroidvania]] | 🟡 | — |
| Mundo vivo (praga, eventos, obras, chefe global) | Online, Mundo e salas | [[Mundo Vivo Online]] | 🟡 | 6 |
| Missões e Sinal de Socorro | — | [[Missoes e Sinal de Socorro]] | ⚠️ missões viraram raids e o Socorro saiu do design (2026-12-06) | — |
| Refúgio e fluxo de cenas | Mundo e salas | [[Lobby e Fluxo de Jogo]] | ⚠️ Brecha e arena saíram | — |
| Ciclo do dia | Mundo e salas | [[Ciclo do Dia]] | 🟡 | — |
| Escadas e escada de mão | Visão lateral | [[Escadas]], [[Escada de Mao]] | 🟡 | — |
| Mapa e cenário | Mundo e salas | [[Mapa e Cenario]] | 🟡 | — |

## Apresentação

| Sistema | Depende de | Doc | GDD | Ordem |
|---|---|---|---|---|
| Pipeline de arte e import de sprites | — | [[Pipeline de Arte]], [[Import de Sprites]] | 🟡 | — |
| Padrão de efeitos (PixelLab VFX) | Pipeline de arte | [[Padrao de Efeitos]] | 🟡 | — |
| Retratos e diálogos | — | [[Retratos e Dialogos]] | 🟡 | — |
| Efeitos sonoros | — | [[Efeitos Sonoros]] | 🟡 | — |

## Notas
- [[Dano e Defesa]] — primeiro GDD no formato novo: fórmulas do golpe, crítico, defesa e mana, com teste em `tools/tests/damage_formulas.gd`
- [[Mapa Metroidvania]] — capítulos de mapa aberto com refúgio, raids e regras de sala abarrotada
- [[Arquitetura do Projeto]] — engine, configuração, pastas e princípios de código
- [[Visao Lateral]] — câmera de lado, pulo, gravidade, plataformas e controles
- [[Combate Aereo]] — botão Forte, cancelar no acerto, lançador, corrente no ar, martelo com quique e a Carcaça de treino
- [[Habilidades no Combo]] — A abre, S emenda, D fecha pela nota do combo e F é a Suprema; chão e ar, uma vez por combo (protótipo no Aurélio)
- [[Assinatura e Brasa]] — Z segurado + recurso próprio do herói (Brasa do Aurélio) e limite de golpes no ar
- [[Maquina de Estados do Heroi]] — Idle, Move, Air, Attack (combo), Skill, Dodge, Hurt, Dead
- [[Classes e Habilidades]] — classes, orçamento de equilíbrio, mana e as quatro habilidades
- [[Game Feel e Impacto]] — hitstop, tremor, sons e atmosfera
- [[Padrao de Efeitos]] — estética e caminho dos efeitos do PixelLab VFX
- [[IA de Inimigos]] — estados, aviso de ataque, cérebro por pontuação
- [[Pipeline de Arte]] — sprites, tiles, paleta
- [[Retratos e Dialogos]] — retrato na HUD, caixa de diálogo
- [[Mapa e Cenario]] — como o mapa é montado, parallax e colisão
- [[Lobby e Fluxo de Jogo]] — o Refúgio e as cenas
- [[Mundo e Salas]] — salas interligadas pelas bordas, chefe do mundo, co-op
- [[Niveis e Arvore de Habilidades]] — XP, nível 1 a 80, pontos e árvore
- [[Progressao e Recursos]] — cinzas, provisões e progresso gravado
- [[Inventario e Equipamento]] — inventário na tecla I e casas de equipamento
- [[Atributos do Heroi]] — os 9 atributos que sobem e as regras de cada um
- [[Arquitetura Online]] — servidor dedicado, sincronia, hospedagem
- [[Escada de Mao]] — subir, descer, soltar e como montar sala com ela

## Relacionados
- [[Home]]
- [[GDD - Visao Geral]]
- [[Template - Sistema]]
