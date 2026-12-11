---
tags: [blightborn, sistema, combate]
status: em-progresso
---

# Máquina de Estados do Herói

## Objetivo
Dar ao herói um controle **legível e punitivo**: cada ação tem início, meio e fim claros, e o jogador se compromete com ela. Reforça os pilares **Combate técnico** e **Desvantagem constante** (ver [[Pilares de Design]]).

## Regras

```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Move: input de movimento
    Move --> Idle: sem input
    Idle --> Attack: atacar
    Move --> Attack: atacar
    Idle --> Dodge: esquivar (fora do cooldown)
    Move --> Dodge: esquivar (fora do cooldown)
    Attack --> Attack: atacar no buffer (próximo golpe do combo)
    Attack --> Dodge: esquivar na recuperação (se o golpe permitir)
    Attack --> Idle: fim do golpe
    Dodge --> Idle: fim da esquiva
    Idle --> Hurt: dano
    Move --> Hurt: dano
    Idle --> Skill: habilidade (com mana)
    Move --> Skill: habilidade (com mana)
    Attack --> Skill: habilidade na recuperação
    Skill --> Idle: fim da habilidade
    Attack --> Hurt: dano
    Hurt --> Idle: fim do stagger
    Hurt --> Dead: vida zerada
    Air --> Knockdown: qualquer dano no ar
    Idle --> Knockdown: golpe que derruba
    Knockdown --> GetUp: fim do tempo caído
    GetUp --> Idle: de pé
    Dead --> [*]
```

| Estado | O que faz | Sai para |
|--------|-----------|----------|
| **Idle** | Parado no chão, desacelera | Move, Air, Attack, Skill, Dodge, Emote, Hurt |
| **Move** | Anda para os lados com aceleração | Idle, Air, Attack, Skill, Dodge, Hurt |
| **Air** | No ar (pulo ou queda): controle mais frouxo, pulo curto ao soltar o botão; ver [[Visao Lateral]] | Idle/Move (ao pousar), Attack, Skill, Dodge, Hurt |
| **Attack** | Golpe em 3 fases: *windup* → *active* → *recovery* | Attack (combo), Skill, Dodge, Idle/Move, Hurt |
| **Skill** | Habilidade: fila de batidas (golpes curtos com acertos próprios); não cancela e é **invulnerável** do começo ao fim | Idle/Move |
| **Emote** | Gesto das teclas 1 a 5 (ver abaixo); não luta nem anda | Move, Air, Attack, Skill, Dodge, Hurt, Emote (troca de gesto), Idle (gesto que acaba sozinho) |
| **Dodge** | Arranco reto para o lado com i-frames, no chão ou no ar; tem cooldown | Idle/Move/Air |
| **Hurt** | Stagger + knockback; perde o controle | Idle, Dead |
| **Knockdown** | Derrubado: voa de costas, bate no chão e fica caído; sem controle e **invulnerável** | GetUp |
| **GetUp** | Levantando; sem controle e **invulnerável**; ao ficar de pé sobra um resto de invulnerabilidade | Idle/Move |
| **Dead** | Terminal; emite `Hero.died` | — |

### Ataque e combo
- **Mira**: no início de cada golpe o herói vira para o lado do movimento pedido (se não houver, mantém o lado atual). Não há mira por mouse.
- **Windup** (antecipação): o golpe ainda não acerta.
- **Active**: hitbox ligado, pequeno avanço (*lunge*).
- **Recovery**: herói vulnerável. Só a esquiva cancela, e só se `dodge_cancelable`.
- Apertar atacar durante o golpe fica no **buffer** (0,2 s); no fim da recuperação encadeia o próximo golpe. O último golpe do combo básico é pesado e **não** cancela em esquiva.
- **Habilidade** entra de parado, andando ou na recuperação de qualquer golpe (é como o combo emenda nela). Regras em [[Classes e Habilidades]].
- Classes à distância usam o mesmo estado: o golpe dispara projéteis em vez de ligar o hitbox (`AttackData.strikes`).
- Levar dano interrompe qualquer fase (exceto durante a esquiva e as habilidades, que são invulneráveis).

### Golpes direcionais (seta + Z no combo)

Durante qualquer golpe do combo (no meio ou no fim), o golpe direcional pedido fica guardado e emenda assim que metade da recuperação passou. Para os lados são dois toques rápidos na seta; para cima e para baixo é **segurar a seta e apertar Z** (pedido do Italo em 2026-12-07, como no Hollow Knight; antes era ↑↑ / ↓↓). No chão eles **só valem no meio de um combo de Z** (não abrem combo; decisão do Italo). No ar, ↓ + Z abre direto.

| Comando | Golpe | O que faz |
|---|---|---|
| ← ← ou → → | Corte de lado (`side_cut`) | Vira para aquele lado, dá um passo e corta. Pega quem está atrás. Depois dele, atacar continua o combo de onde estava. |
| ↑ segurado + Z | Corte que sobe (`rising_cut`) | Na direção em que já olha; tira os pés do chão. Encerra o combo, mas ainda aceita o de baixo. |
| ↓ segurado + Z | Cravar a lâmina (`grave_stab`) | Na direção em que já olha; golpe pesado que acerta em volta. No ar, mergulha e só acerta ao pousar. Encerra o combo. |

- Cada um sai uma vez por combo. Sequência mais longa: `Z Z Z`, lado, cima, baixo.
- No ar valem o de lado e o de baixo (não há de onde subir); ↑ + Z no ar vira o golpe aéreo comum.
- **↓ + Z no ar = mergulho em diagonal** (`dive_strike`, animação `attack_dive`, pedido do Italo em 2026-12-07): leva a espada atrás do ombro e desce em linha reta para baixo e para a frente com a lâmina apontada, **até o chão**. Quem estiver no caminho apanha (cada um uma vez) e ele **não para no alvo nem quica**: o quique foi tirado porque dava para abusar (Italo, 2026-12-07). No chão: impacto (poeira, faísca e tranco curto na tela). **Um mergulho por pulo** (`Hero.dive_spent`, volta ao pisar). Abre direto do pulo/queda ou emenda num golpe aéreo. Números provisórios em `attack_state.gd` (`DIVE_VELOCITY`, `DIVE_BOX`); `AttackData.pogo > 0` marca o golpe como mergulho. Teste: `tools/tests/dive_strike.gd`. Brutos do PixelLab em `tools/art/pixellab_raw/directionals/attack_dive`.
  - Animação em 3 partes (Italo, 2026-12-07): **entrada** = `attack_dive` (espada atrás do ombro); **descida** = `dive_fall` (4 quadros em loop a 12 fps, vale de qualquer altura); **pouso** = `dive_land` (PixelLab pixminimax, 1 geração, 6 quadros a 18 fps). No pouso ele agacha, a ponta bate no chão e ele levanta, e fica **0,33 s parado** (recuperação do golpe: errar tem preço). Brutos em `tools/art/pixellab_raw/directionals/dive_land`. Segundo ↓ + Z no mesmo pulo vira o golpe aéreo comum.
- **Z segurado = assinatura do herói** (Aurélio: Atiçar, que queima 1 brasa). Ela entra no estado `Skill` com a flag `signature`, sem invulnerabilidade. Ver [[Assinatura e Brasa]].
- A seta ↑ **continua pulando** (pulo = ↑ ou Espaço). Só no meio do combo ela não pula: ali ela mira o golpe para cima (`Hero.tick` descarta o pulo que chega junto com o ↑ no estado Attack). Arquivo `controls.json` versão 3 (de um .exe de teste que tirava o ↑ do pulo) ganha o ↑ de volta (versão 4).
- Os golpes ficam em `ClassData.directionals` (Aurélio: `roster/classes/general.gd`); classe sem a chave não tem o golpe. A lógica está em `states/attack_state.gd`.
- Os dois toques de lado usam o mesmo `DoubleTap` da corrida. Cima/baixo: `Hero.held_directional()` no passo em que o Z é apertado (`Hero.tick`) ou ao abrir o combo (`HeroState.try_attack`); "cima" viaja como botão próprio (`HeroInput.UP`), separado do pulo.
- Animações próprias (PixelLab): `attack_side`, `attack_up`, `attack_down` e `attack_down_air` (a pose do mergulho). Quadros brutos em `tools/art/pixellab_raw/directionals`; `tools/art/import_directionals.py` leva para `art_src`.
- Teste: `tools/tests/combo_directional.gd`.

### Gestos (teclas 1 a 5)

Animações só para dar vida ao herói, no estilo dos gestos do LoL. Só começam com o herói **parado no chão** e qualquer ação tira ele do gesto (andar, pular, atacar, esquivar, habilidade, apanhar). Outra tecla de gesto troca de gesto.

| Tecla | Gesto do Aurélio | Como acaba |
|---|---|---|
| 1 | Guarda baixa (espada apoiada no chão) | fica até se mexer |
| 2 | Senta no chão e descansa | fica até se mexer |
| 3 | Finca a espada no chão, abre o mapa com as duas mãos e fica olhando | fica até se mexer |
| 4 | Inspeciona a própria espada | toca uma vez e volta à guarda |
| 5 | reservada para o gesto da história dele | ainda sem gesto: a tecla não faz nada |

- Os gestos de cada herói ficam na ficha (`HeroData.emotes`, um `EmoteData` por tecla; casa `null` = tecla vaga). Para o gesto 5 basta trocar o `null` em `roster/wanderer.gd` e pôr as animações na folha.
- Cada gesto tem uma **entrada** (toca uma vez, dura `intro_time`) e, se quiser, uma **pose em laço**. Animações na folha: `emote_guard_in`/`emote_guard`, `emote_sit_in`/`emote_sit`, `emote_map_in`/`emote_map`, `emote_inspect`.
- A mesma tecla de novo encerra o gesto.
- **Mapa aberto = gesto do mapa**: ao abrir a tela de mapa (M ou Tab) o herói faz o gesto 3 e, depois de fechar, continua nele até o jogador se mexer (como no gesto da tecla). Abrir andando ou no ar espera ele parar no chão. Quem pede é a `WorldMapScreen`, por `Hero.request_emote(&"map")`: o pedido entra na entrada do passo como um aperto de tecla, então o servidor e os outros jogadores veem igual. A carta é meio transparente, para o jogador ver o próprio herói olhando o mapa por trás dela. Teste: `tools/tests/map_emote.gd`.
- As teclas são ações `emote_1` a `emote_5`, trocáveis na tela de controles como as outras.
- Online: o gesto viaja como botão da entrada (`HeroInput.EMOTE_*`), o servidor roda o mesmo estado e os outros jogadores veem a mesma animação.
- Arte: quadros do PixelLab limpos por `tools/art/import_emotes.py`. Teste: `tools/tests/emotes.gd`.

### Derrubado e levantar
- **Quando cai**: qualquer golpe que pega o herói **no ar** derruba; no chão, só os golpes marcados (`Hitbox.knockdown`, ligado por `Enemy.attack_knocks_down`). Hoje derrubam o Colosso e a Mãe das Carcaças. Golpe comum no chão segue dando só o tranco (`Hurt`).
- **Como cai**: fica de frente para quem bateu e é jogado para trás com um pequeno salto; a animação `knockdown_air` segura o último quadro até tocar o chão, aí entra `knockdown` (bate e fica caído) e depois `getup`.
- **Invulnerável** do golpe até ficar de pé (fonte `down` no `Hurtbox`); a piedade de `getup_mercy` começa a contar só depois de levantar (o corpo pisca nesse resto).
- Habilidade que não se interrompe (`unstoppable`) também não é derrubada.
- Online: os dois estados viajam no retrato (`NetProtocol.HERO_STATES`) e o cliente aceita ser posto neles pelo servidor; os outros jogadores veem as mesmas animações.
- Arte: quadros do PixelLab limpos por `tools/art/import_knockdown.py`. Teste: `tools/tests/knockdown.gd`.

## Interações com outros sistemas
- **Dano**: `Hurtbox` → `HealthComponent.damaged` → `Hero` pede `Hurt`; `died` → `Dead`.
- **Visual**: estados chamam `hero.play_animation(nome)`; o sinal leva a direção em 8 vias.
- **Classes**: a classe em uso fornece a lista `combo` e as habilidades; a máquina é a mesma para todas (ver [[Classes e Habilidades]]).

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Faixa | Observação |
|-----------|---------------|-------|------------|
| `move_speed` | 70 px/s | 50–110 | Varia por classe |
| `sprint_multiplier` | 1,65x | 1,4–2,0 | Corrida: dois toques na direção, vale enquanto segurar. Sem custo de vigor |
| `DoubleTap.window` | 0,28 s | 0,2–0,35 | Tempo máximo entre os dois toques |
| `dodge_speed` / `dodge_duration` | 190 / 0,22 s | — | ~42 px (mais o deslize até parar) |
| `dodge_cooldown` | 0,45 s | 0,3–1,0 | Esquiva não é spam |
| `hurt_stun` | 0,25 s | 0,15–0,5 | |
| `knockdown_time` | 0,5 s | 0,3–1,0 | Tempo caído no chão (provisório) |
| `getup_time` | 0,5 s | 0,3–0,8 | Tempo levantando (provisório) |
| `knockdown_knockback` / `knockdown_pop` | 170 / 190 px/s | — | Empurrão para trás e salto do golpe que derruba |
| `getup_mercy` | 0,35 s | 0,2–0,7 | Invulnerabilidade que sobra depois de ficar de pé |
| Buffer de input | 0,2 s | 0,1–0,3 | `InputBuffer.buffer_window` |
| Golpe 1 (General) | 8 dano · 0,10/0,08/0,22 s | | windup/active/recovery |
| Golpe 2 | 10 dano · 0,12/0,08/0,26 s | | |
| Golpe 3 (pesado) | 18 dano · 0,22/0,10/0,40 s | | Não cancela em esquiva |

## Notas técnicas
- Código: `src/core/state_machine/` (genérico) e `src/actors/heroes/states/` (concreto).
- Estados não trocam de estado sozinhos: emitem `transition_requested` e a `StateMachine` decide.
- A máquina é genérica: inimigos usarão a mesma, com estados próprios.
- Cena de teste: o Pátio de Treino (`src/world/training/training.tscn`), com bonecos de treino. A antiga `test_arena` foi apagada em 2026-12-11.

## Questões em aberto
- Recurso de combate (stamina?) deve custar esquiva/ataque? Ver [[Questoes em Aberto]].
- Hit-stop (congelar alguns frames no impacto) para dar peso aos golpes.

## Relacionados
- [[Arquitetura do Projeto]]
- [[Classes e Habilidades]]
- [[Sistemas - Indice]]
