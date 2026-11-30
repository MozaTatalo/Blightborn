---
tags: [blightborn, sistema, progressao, recursos]
status: em-progresso
---

# Progressão e Recursos

## Objetivo
Dar motivo para voltar à arena e peso para a decisão de sair dela. Uma única moeda, as **cinzas**, liga tudo: ganha-se lutando, só fica com quem volta vivo, e gasta-se no Refúgio em talentos (permanentes) e provisões (uma incursão). Sustenta os pilares de escassez e desvantagem do [[Pilares de Design]]: nada é dado, e morrer custa.

## Regras
### Cinzas
- Cada abate vale 1 cinza; limpar a onda N vale mais N.
- As cinzas recolhidas ficam **com o herói** até ele sair da arena.
- **Voltar pela Brecha** (abre a cada 3 ondas, por 14 s, no círculo de giz) guarda tudo no Refúgio.
- **Morrer** perde tudo o que estava carregado. A Vela Votiva salva metade.
- Referência de ritmo: sair na onda 3 rende 15 cinzas; na onda 6, 48.

### Talentos
- Cada herói tem a própria árvore: 2 ramos de 3 talentos, com 2 ou 3 níveis cada.
- Comprados com cinzas aos pés da santa. São permanentes e valem só para aquele herói.
- O segundo e o terceiro talento de um ramo exigem ao menos um nível do anterior.
- Preços por nível: 8 / 14 / 22 (primeiro), 16 / 26 (segundo), 24 / 36 (terceiro).
- As árvores estão em [[O Andarilho]] e [[A Penitente]].

### Provisões (a Coletora)
| Provisão | Preço | Limite | Efeito |
|---|---|---|---|
| Atadura | 6 | 3 | Na arena, `Q` recupera 35 de vida. As que sobram voltam se você sair vivo; perdidas na morte |
| Óleo de Lâmina | 10 | 1 | +20% de dano na próxima incursão |
| Vela Votiva | 8 | 1 | Se morrer na próxima incursão, metade das cinzas volta |

Óleo e vela são gastos ao atravessar a Brecha, usando ou não.

### Progresso gravado
Herói escolhido, cinzas, talentos, provisões e o recorde ficam em `user://profile.json` (no Windows: `%APPDATA%\Godot\app_userdata\Blightborn`). Grava a cada mudança.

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

Um talento é só `{ chave, valor por nível }`. Efeito novo = chave nova em `HeroStats` + um lugar que a leia. Chaves hoje: `max_health`, `max_stamina`, `damage_mult`, `heavy_mult`, `knockback_mult`, `dodge_discount`, `perfect_refund`, `heal_on_kill`, `wave_heal`, `mercy`, `ash_mult`.

## Questões em aberto
- Talentos que mudam o combo (golpes novos, habilidades ativas) em vez de só números.
- Mais de uma moeda? Hoje as cinzas pagam tudo, o que força escolher entre ficar forte e ir preparado.
- A Coletora deveria ter estoque limitado por visita?
- Balanceamento dos preços depois de jogar de verdade.

## Relacionados
- [[Sistemas - Indice]]
- [[Lobby e Fluxo de Jogo]]
