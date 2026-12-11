---
tags: [blightborn, sistema, progressao, recursos]
status: em-progresso
---

# Progressão e Recursos

> [!note] Arena de ondas removida (2026-12-11)
> O `WaveDirector`, a cena `test_arena`, o `WavePanel` e a `ReturnBreach` saíram do código: eram o teste de antes das salas interligadas e nada mais chegava neles. O que este documento diz sobre ondas fica como histórico.

## Objetivo
Dar motivo para voltar à arena e peso para a decisão de sair dela. Uma única moeda, as **cinzas**, liga tudo: ganha-se lutando, só fica com quem volta vivo, e gasta-se no Refúgio nos nós da árvore (permanentes) e em provisões (uma incursão). Sustenta os pilares de escassez e desvantagem do [[Pilares de Design]]: nada é dado, e morrer custa.

## Regras
### Cinzas
- Cada abate vale 1 cinza; limpar a onda N vale mais N.
- As cinzas recolhidas ficam **com o herói** até ele sair da arena.
- **Voltar pela Brecha** (abre a cada 3 ondas, por 14 s, no círculo de giz) guarda tudo no Refúgio.
- **Morrer** perde tudo o que estava carregado. A Vela Votiva salva metade.
- Referência de ritmo: sair na onda 3 rende 15 cinzas; na onda 6, 48.

### Talentos
Substituídos pela árvore de [[Niveis e Arvore de Habilidades]]: o herói ganha nível matando, cada nível dá um ponto, e cada grau de um nó custa pontos e cinzas. As cinzas continuam sendo a moeda; o nível só decide o que já pode ser comprado.

### Provisões (a Coletora)
| Provisão | Preço | Limite | Efeito |
|---|---|---|---|
| Atadura | 6 | 12 no estoque | `Q` recupera 35 de vida. Cada pessoa sai do Refúgio com no máximo 3 |
| Vela Votiva | 8 | 1 | Se morrer na próxima saída, metade das cinzas volta |

**Poções contadas.** O que se compra fica no estoque do Refúgio, a salvo. Ao sair (mundo ou missão), cada pessoa leva um número fixo de ataduras (`SupplyCatalog.BANDAGE_CARRY`, 3); o resto continua guardado. Quem volta vivo devolve as que sobraram ao estoque. Quem morre perde as ataduras e as cinzas que carregava desde a última volta ao Refúgio. Online a conta é do servidor (`ServerPlayer.begin_run` e `finish_run`); cair a conexão não é fuga: o herói fica na sala por 3 minutos.

A vela é gasta ao sair, usando ou não. O Óleo de Lâmina saiu do jogo: dano extra vem de elemento e de árvore, não de frasco.

### Progresso gravado
Herói escolhido, cinzas, nível e árvore de cada herói, provisões e o recorde ficam em `user://profile.json` (no Windows: `%APPDATA%\Godot\app_userdata\Blightborn`). Grava a cada mudança.

## Interações com outros sistemas
- [[Lobby e Fluxo de Jogo]] — onde se gasta (fogueira, santa, Coletora) e por onde se sai e volta.
- [[IA de Inimigos]] — o `WaveDirector` abre a Brecha de volta e avisa abates e ondas.
- [[Maquina de Estados do Heroi]] — o herói lê a ficha (`HeroData`) e os bônus (`HeroStats`) ao entrar na cena.

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Faixa | Observação |
|-----------|---------------|-------|------------|
| Cinzas por abate | 1 | 1–3 | `RunLedger.ashes_per_kill` |
| Bônus por onda limpa | número da onda | — | `RunLedger._on_wave_cleared` |
| Brecha de volta a cada | 3 ondas | 2–5 | `WaveDirector.retreat_every` |
| Tempo da Brecha aberta | 14 s | 8–20 | `WaveDirector.retreat_time` |
| Cura da atadura | 35 | 20–50 | `SupplyCatalog.BANDAGE_HEAL` |
| Ataduras levadas por saída | 3 | 2–5 | `SupplyCatalog.BANDAGE_CARRY` |
| Ataduras no estoque | 12 | 6–20 | `SupplyCatalog.BANDAGE_STOCK` |
| Fração salva pela vela | 0,5 | 0,25–0,75 | `SupplyCatalog.CANDLE_KEEP` |
| Preços | ver tabelas | — | `roster/*.gd` e `supply_catalog.gd` |

## Notas técnicas
| Script | Papel |
|---|---|
| `src/core/app/profile.gd` | Autoload `Profile`: o que persiste; grava e lê o JSON |
| `src/core/app/run_record.gd` | Autoload `RunRecord`: a incursão em andamento e o fecho da conta |
| `src/systems/progression/hero_stats.gd` | `HeroStats`: soma talentos e provisões em bônus por chave |
| `src/systems/progression/supply_catalog.gd` | O que a Coletora vende |
| `src/actors/heroes/data/hero_data.gd`, `talent_data.gd` | Ficha do herói e talento (só dados) |
| `src/actors/heroes/roster/` | Um script por herói + `HeroRoster` |
| `src/world/arena/run_ledger.gd` | Converte abates e ondas em cinzas; aplica a atadura |
| `src/world/arena/return_breach.gd` | A Brecha de volta |

Um nó da árvore é só `{ chave, valor por grau }`. Efeito novo = chave nova em `HeroStats` + um lugar que a leia. A lista de chaves está no cabeçalho de `hero_stats.gd`.

## Questões em aberto
- Mais de uma moeda? Hoje as cinzas pagam tudo, o que força escolher entre ficar forte e ir preparado.
- A Coletora deveria ter estoque limitado por visita?
- Balanceamento dos preços depois de jogar de verdade.

## Relacionados
- [[Sistemas - Indice]]
- [[Niveis e Arvore de Habilidades]]
- [[Lobby e Fluxo de Jogo]]
