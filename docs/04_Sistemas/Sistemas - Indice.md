---
tags: [blightborn, sistema]
status: rascunho
---

# Sistemas — Índice

Sistemas de jogo e seu status.

| Sistema               | Status      | Nota |
|-----------------------|-------------|------|
| Arquitetura (Godot 4) | em-progresso | [[Arquitetura do Projeto]] |
| Visão lateral (plataforma) | em-progresso | [[Visao Lateral]] |
| Máquina de estados do herói | em-progresso | [[Maquina de Estados do Heroi]] |
| Classes e habilidades | em-progresso | [[Classes e Habilidades]] |
| Gramática de combos e identidade dos heróis | rascunho | [[Gramatica de Combos e Identidade dos Herois]] |
| Combate (game feel)   | em-progresso | [[Game Feel e Impacto]] |
| Níveis, árvore e combos | em-progresso | [[Niveis e Arvore de Habilidades]] |
| Progressão do herói   | em-progresso | [[Niveis e Arvore de Habilidades]], [[Progressao e Recursos]] |
| Recursos e escassez   | em-progresso | [[Progressao e Recursos]] |
| Loot e itens          | não iniciado | —   |
| IA de inimigos        | em-progresso | [[IA de Inimigos]] |
| Online (rede e servidor) | rascunho | [[Arquitetura Online]] |
| Arte (pixel art gerada) | em-progresso | [[Pipeline de Arte]] |
| Retratos e diálogos | em-progresso | [[Retratos e Dialogos]] |
| Import de sprites | em-progresso | [[Import de Sprites]] |
| Mapa e cenário        | em-progresso | [[Mapa e Cenario]] |
| Lobby e fluxo de jogo | em-progresso | [[Lobby e Fluxo de Jogo]] |
| Mundo e salas         | em-progresso | [[Mundo e Salas]] |
| Mapa metroidvania (proposta) | rascunho | [[Mapa Metroidvania]] |

## Notas
- [[Mapa Metroidvania]] — estudo dos melhores metroidvanias, capítulos de mapa aberto com refúgio, 3 raids (as missões do jogo) e chave em partes, e regras de sala abarrotada (proposta)
- [[Arquitetura do Projeto]] — engine, configuração, pastas e princípios de código
- [[Visao Lateral]] — câmera de lado, pulo, gravidade, plataformas e controles
- [[Assinatura e Brasa]] — Z segurado + recurso próprio do herói (Brasa do Aurélio) e limite de golpes no ar
- [[Maquina de Estados do Heroi]] — Idle, Move, Air, Attack (combo), Skill, Dodge, Hurt, Dead
- [[Classes e Habilidades]] — quatro classes por herói, orçamento de equilíbrio, mana e as quatro habilidades
- [[Gramatica de Combos e Identidade dos Herois]] — pesquisa (Grand Chase, Elsword...) e proposta de comandos iguais para todos com assinatura e recurso próprio por herói
- [[Game Feel e Impacto]] — pesquisa, hitstop, tremor, sons e atmosfera
- [[Padrao de Efeitos]] — padrão de estética e caminho dos efeitos do PixelLab VFX
- [[IA de Inimigos]] — estados, aviso de ataque, fila de ataque e ondas
- [[Pipeline de Arte]] — especificações de sprites e tiles, paleta e como regerar a arte
- [[Retratos e Dialogos]] — retrato na HUD, caixa de diálogo, onde pôr cada imagem e como é o rosto de cada personagem
- [[Mapa e Cenario]] — como o mapa é montado, palco, andaimes, parallax e colisão
- [[Lobby e Fluxo de Jogo]] — o Refúgio, a Brecha e a ida e volta da arena
- [[Mundo e Salas]] — salas interligadas pelas bordas, moradores, chefe do mundo e o preparo para o co-op
- [[Niveis e Arvore de Habilidades]] — XP, nível 1 a 80, pontos e a árvore do herói (habilidades, combo, passivas)
- [[Progressao e Recursos]] — cinzas, provisões e progresso gravado
- [[Inventario e Equipamento]] — inventário na tecla I, casas de equipamento e o que saiu da HUD
- [[Atributos do Heroi]] — os 9 atributos que podem subir (decisão do Italo) e as regras de cada um
- [[Arquitetura Online]] — servidor dedicado, sincronização das salas, hospedagem e plano de etapas

Para documentar um sistema, use [[Template - Sistema]].

## Relacionados
- [[Home]]
- [[GDD - Visao Geral]]
- [[Escada de Mao]]: escada de mão entre andares (subir, descer, soltar) e como montar sala com ela
