---
tags: [blightborn, sistema]
status: rascunho
---

# Dano e Defesa

> [!summary] Resumo
> Como um golpe vira número: peso do golpe × Dano de Ataque (ou Especial) × Brasa × crítico, abatido pela Defesa de quem apanha, sempre tirando pelo menos 1. Também cobre a mana que o golpe dá, a invulnerabilidade depois de apanhar e o julgamento do golpe no servidor.
> **Camada:** núcleo · **Prioridade:** cap. 1 · **Depende de:** [[Atributos do Heroi]], [[Assinatura e Brasa]], [[Areas de Acerto]], [[Arquitetura Online]]

Primeiro GDD escrito com a skill `design-system` (modo guiado, 2026-12-17). Todos os números vêm do código de hoje (main `afde8fa`); o que é proposta está marcado.

## Visão geral

Todo acerto do jogo passa pelo mesmo caminho: uma área de golpe (`Hitbox` ou `StrikeArea`) encosta numa área de corpo (`Hurtbox`), o servidor confere se valeu (invulnerável? escudo? saiu de perto?) e a vida (`HealthComponent`) desce. Do lado do herói, o tamanho do golpe cresce com o nível e o equipamento; do lado de quem apanha, a Defesa corta uma fração. Sem este sistema não existe combate; é ele que decide se o pilar **Desvantagem constante** se sustenta com o herói subindo de nível.

## Fantasia do jogador

Cada golpe tem peso: o pesado do combo tira mais que dois cortes, a Brasa queimada se sente na barra do inimigo, e o herói nunca "atropela" a sala (anti-pilar: não é power fantasy). Ver a checagem dos pilares no fim: hoje essa promessa **quebra** quando o herói passa muito do nível da região.

## Regras

### Regras centrais

1. **Uma vez por alvo por golpe.** Cada ativação de área acerta cada corpo no máximo uma vez (`Hitbox._already_hit`).
2. **Mesma facção não se fere.** Inimigo não acerta inimigo da mesma facção; Saqueadores e Carcaças se ferem.
3. **Crítico sorteado por alvo**, só em golpe do herói com dano > 0.
4. **Ordem do julgamento** (`Hurtbox._judge`): invulnerável → esquivou (sem dano, pode dar esquiva perfeita); escudo (`blocker`, portão do Colosso) → bloqueou; senão valeu → dano.
5. **Defesa abate, mas todo golpe tira pelo menos 1** (`HealthComponent.take_damage`).
6. **Golpe do Z usa Dano de Ataque; batida de habilidade usa Dano Especial.** O Z segurado (Atiçar) conta como Z.
7. **A Brasa queimada multiplica tudo** que o herói solta (combo, direcionais, habilidades, o próprio Atiçar), +10% por brasa.
8. **Mana vem do peso do golpe, não do dano final**: subir de nível ou dar crítico não enche a barra mais rápido. Só o combo básico (e o giro do Quarto Golpe) enche; habilidade não se paga sozinha.
9. **Depois de apanhar**, 0,7 s de invulnerabilidade (`hurt_mercy`); no ar, ou com golpe que derruba, o herói cai.
10. **Socorro da habilidade**: apertar habilidade até `skill_rescue` segundos depois de apanhar faz a habilidade sair e devolve a vida daquele golpe.
11. **No online, quem manda na vida é o servidor.** Ele espera o atraso do jogador (`judge_delay`) antes de julgar; se o herói se afastou mais de 16 px do ponto do golpe nesse meio tempo, ou quem bateu morreu, o golpe não vale.
12. **Introdução**: a vida para em 1 (`floor_one`). **Modo Deus**: o golpe entra (tranco, número), a vida não desce.

### Estados e transições (do lado de quem apanha)

| Estado | Entra quando | Sai quando | Vai para |
|---|---|---|---|
| Vulnerável | nenhuma fonte de invulnerabilidade ligada | uma fonte liga (esquiva, mercê, habilidade, levantar, invisível) | Invulnerável |
| Invulnerável | qualquer fonte ligada | **todas** as fontes desligam | Vulnerável |
| Julgando (servidor) | golpe encostou e há atraso a esperar | passaram os passos de atraso | Vulnerável/Invulnerável (julga) |
| Morto | vida chega a 0 | reset (respawn, volta ao Refúgio) | Vulnerável |

### Interações com outros sistemas

- **Atributos do herói** (`HeroStats`) entrega: Dano de Ataque, Dano Especial, Defesa, chance e bônus de crítico, Ganho de Mana, regeneração.
- **Assinatura/Brasa** entrega o multiplicador `damage_mult()`; recebe o "aquecer" de cada golpe do combo que acerta (uma vez por golpe, não por alvo).
- **Inimigos** entregam `attack_damage` × `damage_scale` do golpe; não têm Defesa nem crítico. Golpes com `interrupt_damage` são cortados se o inimigo tomar esse tanto de dano no preparo.
- **Áreas de acerto** decidem onde o golpe pega; este sistema decide quanto tira.
- **HUD** mostra número de dano e nível do crítico; **Game feel** usa `hit_landed` para hitstop, tremor e som.

## Fórmulas

### Dano do golpe do herói

**dano_herói** = arred( peso × (Poder ÷ 10) × (1 + 0,10 × brasas) )

| Variável | Tipo | Faixa | Origem | O que é |
|---|---|---|---|---|
| peso | int | 8–30 | código (`general.gd`, ficha do golpe) | dano da ficha: corte 1 = 8, corte 2 = 10, pesado = 18, Atiçar 16/22/30 |
| Poder | float | 10–89+ | calculado (`HeroStats`) | Dano de Ataque (Z) ou Especial (habilidade): 10 + 1 por nível acima do 1 + equipamento |
| brasas | int | 0–3 | calculado (`SignatureGauge.burned`) | brasas queimadas ativas |
| 0,10 | float | — | ajustável (`SignatureData.burn_bonus`) | bônus por brasa |

**Saída:** nível 1 sem brasa: 8 a 30. Nível 80 com 3 brasas: 93 a 347.
**Exemplo:** nível 10, pesado, 1 brasa: 18 × 1,9 × 1,1 = 37,6 → **38**.
**Limites testados:** Poder 0 → dano 0, e golpe com dano 0 não tira vida (`take_damage` ignora ≤ 0) mas **ainda dá mana e aquece a Brasa** (ver Casos-limite). Poder não tem teto. Brasas 0 → ×1.

### Crítico

**nível_crítico** = mín(⌊chance⌋, 3) + (1 se sorteio < fração de chance), teto 3
**dano_crítico** = arred( dano × (1 + bônus)^nível_crítico )

| Variável | Tipo | Faixa | Origem | O que é |
|---|---|---|---|---|
| chance | float | 0–∞ | calculado (só equipamento) | acima de 1,0 vira crítico de 2º nível, acima de 2,0, de 3º |
| bônus | float | 0,05–1,0 | calculado (nasce +5%, teto +100%) | quanto cada nível multiplica |
| 3 | int | — | código (`MAX_CRIT_TIER`) | teto de níveis |

**Saída:** ×1,05 (base) até ×8 (3º nível com +100%).
**Exemplo:** pesado de 18, crítico de 1º nível com bônus base: 18 × 1,05 = 18,9 → **19**.
**Limites testados:** chance 0 → nunca. Chance 3,0 ou mais → sempre 3º nível (×8 com bônus cheio). **Bônus base com golpe pequeno some no arredondamento:** corte 1 (8) × 1,05 = 8,4 → **8**: o jogo mostra crítico e o dano é igual (ver Decisões pendentes).

### Defesa (dano recebido)

**dano_recebido** = máx( arred( dano × 100 ÷ (100 + Defesa) ), 1 )

| Variável | Tipo | Faixa | Origem | O que é |
|---|---|---|---|---|
| dano | int | 1–58 hoje | inimigo: `attack_damage` × `damage_scale` | golpe que chegou |
| Defesa | float | 0–79+ | calculado (+1 por nível + equipamento; negativa vira 0) | armadura do herói |

**Saída:** nível 1: dano cheio. Nível 80 sem equipamento: 56% do dano.
**Exemplo:** pulo do Colosso (24 × 1,7 = 41) num herói nível 80: 41 × 0,559 = **23**.
**Limites testados:** Defesa 0 → ×1. Defesa 100 → metade. Defesa infinita → tende a 0, mas o piso de 1 segura. Divisão por zero impossível (Defesa negativa vira 0).

### Vida do herói

**vida_máx** = vida_da_classe + 5 × (nível − 1) + equipamento

General: 100 no nível 1, 495 no nível 80.

### Mana do golpe

**mana_por_acerto** = peso × 0,45 × (1 + Ganho de Mana) — **por alvo acertado**
**mana_por_dano_recebido** = dano_recebido × 0,3 × (1 + Ganho de Mana)
Esquiva perfeita: +10.

| Variável | Tipo | Faixa | Origem | O que é |
|---|---|---|---|---|
| peso | int | 8–18 (+giro) | código | ficha do golpe do combo |
| 0,45 / 0,3 | float | — | ajustável (`Hero.mana_per_damage`, `mana_per_damage_taken`) | taxa |
| Ganho de Mana | float | 0–1,0 | calculado (teto +100%) | equipamento |

**Saída:** combo inteiro num alvo: 16,2 de 100. Pesado em 5 Carcaças: 40,5.
**Limites testados:** sem teto de alvos: numa sala abarrotada, um pesado que pega 8 bichos dá 65 de mana (com +100% de Ganho, a barra enche num golpe). Laço positivo (mais bicho → mais mana → mais habilidade de área → mais bicho acertado) — ver Decisões pendentes.

### Regeneração

**cura_por_segundo** = mín(regen, 1%) × vida_máx, só depois de 5 s sem apanhar (`REGEN_PAUSE`).
Nível 80 com 1%: 4,95 por segundo, vida cheia em ~100 s.

## Casos-limite

- **Se** o golpe tem dano 0 (Poder 0): não tira vida, mas o acerto ainda conta para mana e Brasa. Hoje não acontece (Poder mínimo 10); fica registrado para heróis futuros.
- **Se** um golpe pega o mesmo alvo duas vezes na mesma ativação: só o primeiro conta.
- **Se** o herói está invulnerável por duas fontes (esquiva + habilidade): só volta a apanhar quando as duas soltam.
- **Se** quem bateu morre antes do servidor julgar o golpe: o golpe não vale ("o jogador foi mais rápido").
- **Se** o herói se afastou mais que a distância original + 16 px enquanto o servidor esperava: o golpe erra.
- **Se** o golpe que ativaria o socorro da habilidade matou o herói: sem socorro (morto não se cura).
- **Se** o socorro da habilidade devolve a vida: **a mana ganha por apanhar (×0,3) fica**. Apanhar e soltar habilidade logo em seguida dá mana de graça. Pequeno, mas é um laço repetível (ver Decisões pendentes).
- **Se** crítico de 1º nível com bônus base cai num golpe de peso ≤ 9 no nível 1: dano igual ao normal, mas o jogo mostra crítico.
- **Se** o herói está muito acima do nível da região: ver checagem dos pilares (corta Carcaça de um golpe a partir do nível 34; o pesado de nível 80 passa os 50/60 de `interrupt_damage` dos chefes num golpe só, então todo preparo de golpe com interrupção é cortado).
- **Se** golpe de inimigo bate no portão do Colosso (`blocker`): bloqueado, sem dano, sem esquiva perfeita.
- **Se** está na introdução: vida para em 1.

## Dependências

| Sistema | Direção | Forte/fraca | O que passa |
|---|---|---|---|
| [[Atributos do Heroi]] | este depende | forte | Poder, Defesa, crítico, Ganho de Mana, regen |
| [[Assinatura e Brasa]] | os dois | forte | multiplicador da brasa; aquecer por golpe |
| [[Areas de Acerto]] | este depende | forte | onde o golpe encosta |
| [[IA de Inimigos]] | este depende | forte | `attack_damage`, `damage_scale`, `interrupt_damage` |
| [[Arquitetura Online]] | este depende | forte | servidor julga e manda na vida |
| [[Niveis e Arvore de Habilidades]] | este depende | forte | nível dá Poder, Defesa e vida |
| [[Game Feel e Impacto]] | depende deste | fraca | `hit_landed` para hitstop, tremor, som |
| [[Classes e Habilidades]] | depende deste | forte | peso de cada golpe e habilidade |

## Parâmetros ajustáveis

| Parâmetro | Valor atual | Faixa segura | Se alto demais | Se baixo demais | Onde |
|---|---|---|---|---|---|
| Poder base | 10 | fixo (é o divisor) | — | — | `HeroStats.BASE_POWER` |
| Poder por nível | 1 | 0,3–1 | nível vira o único jeito de vencer | nível não se sente | `HeroStats.LEVEL_POWER` |
| Vida por nível | 5 | 2–5 | herói vira tanque | nível não protege | `HeroStats.LEVEL_HEALTH` |
| Defesa por nível | 1 | 0,3–1 | junto com vida, sobrevivência ×9 no nível 80 | — | `HeroStats.LEVEL_DEFENSE` |
| Bônus da brasa | 0,10 | 0,05–0,20 | queimar sempre é certo | não vale juntar | `SignatureData.burn_bonus` |
| Bônus base do crítico | 0,05 | 0,05–0,5 | — | crítico some no arredondamento | `HeroStats.BASE_CRIT_DAMAGE` |
| Mana por dano causado | 0,45 | 0,3–0,6 | habilidade toda hora | habilidade rara demais | `Hero.mana_per_damage` |
| Mana por dano recebido | 0,3 | 0–0,4 | apanhar vira estratégia | — | `Hero.mana_per_damage_taken` |
| Mercê pós-dano | 0,7 s | 0,4–1,0 | dá para trocar golpe sem medo | encadeiam golpes no herói | `Hero.hurt_mercy` |
| Folga do julgamento | 16 px | 8–24 | golpe longe ainda pega | esquiva no tempo falha no online | `Hurtbox.JUDGE_SLACK` |
| Pausa da regen | 5 s | 3–10 | regen nunca liga em luta | regen cura no meio da luta | `Hero.REGEN_PAUSE` |

Interagem: **Poder por nível × vida dos inimigos** (sem faixa de nível por capítulo, um anula o outro) e **mana por dano causado × quantidade de bichos na sala**.

## Visual e som

Já existe e não muda: número de dano por acerto com cor do nível do crítico; hitstop e tremor da ficha do golpe; som de garra pesada nº 5 nos bichos de garra; brilho de esquiva perfeita. Proposta: crítico que não aumentou o dano não deveria mostrar o selo de crítico (ou o crítico sempre soma pelo menos 1).

## Sensação (game feel)

Pesado tem hitstop de 0,12 s e tremor 0,55; cortes 0,05–0,06 s. Mercê de 0,7 s. O golpe tem que **parecer** maior quanto mais pesado: a ordem dos pesos (8 < 10 < 18) já garante isso em qualquer nível, porque o multiplicador é o mesmo para os três.

## Critérios de aceite

- **DADO** herói nível 1 sem equipamento e sem brasa, **QUANDO** o pesado acerta, **ENTÃO** tira 18. `[auto]`
- **DADO** herói nível 10, **QUANDO** o pesado acerta com 1 brasa queimada, **ENTÃO** tira 38. `[auto]`
- **DADO** Defesa 0, **QUANDO** chega golpe de 41, **ENTÃO** a vida desce 41. **DADO** Defesa 100, **ENTÃO** desce 21 (20,5 arredondado). `[auto]`
- **DADO** Defesa 10000, **QUANDO** chega golpe de 1, **ENTÃO** a vida desce 1. `[auto]`
- **DADO** chance de crítico 0, **QUANDO** 1000 sorteios, **ENTÃO** nenhum crítico. **DADO** chance 3,5, **ENTÃO** todos de 3º nível. **DADO** chance 1,0, **ENTÃO** todos de 1º nível. `[auto]`
- **DADO** bônus de crítico +100%, **QUANDO** 3º nível em golpe de 10, **ENTÃO** 80. `[auto]`
- **DADO** nível 80 sem equipamento, **ENTÃO** Poder 89, Defesa 79, vida extra 395. `[auto]`
- **DADO** a vida na introdução, **QUANDO** um golpe maior que a vida chega, **ENTÃO** a vida fica em 1. **DADO** Modo Deus, **ENTÃO** a vida não desce e o sinal de dano sai. `[auto]`
- **DADO** um golpe que pega duas Carcaças, **QUANDO** acerta, **ENTÃO** cada uma apanha uma vez e a Brasa aquece uma vez só. `[jogando]`
- **DADO** dois jogadores no online com 150 ms, **QUANDO** um esquiva no tempo certo de um golpe da Carcaça, **ENTÃO** não perde vida. `[jogando]` (cruza com [[Arquitetura Online]])

Os `[auto]` estão em `tools/tests/damage_formulas.gd`.

## Decisões pendentes

1. **Faixa de nível por capítulo (pilar).** Hoje os inimigos têm números fixos e o herói não tem teto por região. No nível 34 o primeiro corte já mata uma Carcaça (34 de vida); no nível 80 o herói bate 8,9× mais e aguenta ~8,9× mais do que no nível 1 (≈ 79× mais forte contra o mesmo bicho), e qualquer pesado corta os golpes com interrupção dos chefes. Opções: (a) **recomendado**: cada capítulo tem uma faixa de nível e o herói acima dela tem o dano e a defesa "encostados" no teto da faixa enquanto estiver lá (estilo nível sincronizado, combina com jogo só online e com quem volta para ajudar amigo); (b) inimigos sobem com o nível de quem está na sala; (c) deixar como está e só garantir que a XP do cap. 1 não leve longe do nível dele.
2. **Crítico que some** no arredondamento: recomendado garantir +1 de dano em todo crítico (`maxi(..., amount + tier)`).
3. **Mana por alvo** em sala abarrotada: recomendado manter por alvo (premia entrar no meio do grupo, que combina com combate técnico) mas com teto por golpe, por exemplo até 3 alvos contam.
4. **Mana do golpe devolvido** pelo socorro da habilidade: recomendado devolver também essa mana (tira o laço).

## Checagem dos pilares

Veredito: **RESSALVAS**.
- **Desvantagem constante** e anti-pilar **não é power fantasy**: quebrados pela soma "Poder +1/nível, Defesa +1/nível, vida +5/nível" com inimigos de número fixo (Fórmulas: dano do herói e Defesa). Decisão pendente 1.
- **Combate técnico**: servido pelo peso escondido de cada golpe, esquiva perfeita dando mana e crítico sem teto só por equipamento; enfraquecido pelo crítico ser sorte. A ideia de **Punição** em [[Atributos do Heroi]] (bônus contra inimigo derrubado/no ar/de costas) serviria melhor esse pilar que o crítico.
- [[Pilares de Design]] está desatualizado (pergunta sobre i-frames já respondida, jogo agora é só online): vale o Italo revisar.

## Relacionados
- [[Sistemas - Indice]]
- [[Atributos do Heroi]]
- [[Assinatura e Brasa]]
- [[Areas de Acerto]]
- [[Pilares de Design]]
