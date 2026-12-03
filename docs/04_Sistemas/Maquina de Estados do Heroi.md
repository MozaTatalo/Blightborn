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
    Skill --> Hurt: dano (só degraus I e II)
    Attack --> Hurt: dano
    Hurt --> Idle: fim do stagger
    Hurt --> Dead: vida zerada
    Dead --> [*]
```

| Estado | O que faz | Sai para |
|--------|-----------|----------|
| **Idle** | Parado no chão, desacelera | Move, Air, Attack, Skill, Dodge, Emote, Hurt |
| **Move** | Anda para os lados com aceleração | Idle, Air, Attack, Skill, Dodge, Hurt |
| **Air** | No ar (pulo ou queda): controle mais frouxo, pulo curto ao soltar o botão; ver [[Visao Lateral]] | Idle/Move (ao pousar), Attack, Skill, Dodge, Hurt |
| **Attack** | Golpe em 3 fases: *windup* → *active* → *recovery* | Attack (combo), Skill, Dodge, Idle/Move, Hurt |
| **Skill** | Habilidade: fila de batidas (golpes curtos com acertos próprios); não cancela | Idle/Move, Hurt (degraus I e II) |
| **Emote** | Gesto das teclas 1 a 5 (ver abaixo); não luta nem anda | Move, Air, Attack, Skill, Dodge, Hurt, Emote (troca de gesto), Idle (gesto que acaba sozinho) |
| **Dodge** | Arranco reto para o lado com i-frames, no chão ou no ar; tem cooldown | Idle/Move/Air |
| **Hurt** | Stagger + knockback; perde o controle | Idle, Dead |
| **Dead** | Terminal; emite `Hero.died` | — |

### Ataque e combo
- **Mira**: no início de cada golpe o herói vira para o lado do movimento pedido (se não houver, mantém o lado atual). Não há mira por mouse.
- **Windup** (antecipação): o golpe ainda não acerta.
- **Active**: hitbox ligado, pequeno avanço (*lunge*).
- **Recovery**: herói vulnerável. Só a esquiva cancela, e só se `dodge_cancelable`.
- Apertar atacar durante o golpe fica no **buffer** (0,2 s); no fim da recuperação encadeia o próximo golpe. O último golpe do combo básico é pesado e **não** cancela em esquiva.
- **Habilidade** entra de parado, andando ou na recuperação de qualquer golpe (é como o combo emenda nela). Regras em [[Classes e Habilidades]].
- Classes à distância usam o mesmo estado: o golpe dispara projéteis em vez de ligar o hitbox (`AttackData.strikes`).
- Levar dano interrompe qualquer fase (exceto durante a esquiva, que é invulnerável).

### Golpes direcionais (dois toques numa seta no combo)

Durante qualquer golpe do combo (no meio ou no fim), dois toques rápidos numa seta ficam guardados e emendam um golpe extra assim que metade da recuperação passou.

| Toques | Golpe | O que faz |
|---|---|---|
| ← ← ou → → | Corte de lado (`side_cut`) | Vira para aquele lado, dá um passo e corta. Pega quem está atrás. Depois dele, atacar continua o combo de onde estava. |
| ↑ ↑ | Corte que sobe (`rising_cut`) | Na direção em que já olha; tira os pés do chão. Encerra o combo, mas ainda aceita o de baixo. |
| ↓ ↓ | Cravar a lâmina (`grave_stab`) | Na direção em que já olha; golpe pesado que acerta em volta. No ar, mergulha e só acerta ao pousar. Encerra o combo. |

- Cada um sai uma vez por combo. Sequência mais longa: `Z Z Z`, lado, cima, baixo.
- No ar valem o de lado e o de baixo (não há de onde subir).
- Os golpes ficam em `ClassData.directionals` (Aurélio: `roster/classes/general.gd`); classe sem a chave não tem o golpe. A lógica está em `states/attack_state.gd`.
- Os dois toques usam o mesmo `DoubleTap` da corrida; "cima" viaja como botão próprio (`HeroInput.UP`), separado do pulo.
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
| Buffer de input | 0,2 s | 0,1–0,3 | `InputBuffer.buffer_window` |
| Golpe 1 (General) | 8 dano · 0,10/0,08/0,22 s | | windup/active/recovery |
| Golpe 2 | 10 dano · 0,12/0,08/0,26 s | | |
| Golpe 3 (pesado) | 18 dano · 0,22/0,10/0,40 s | | Não cancela em esquiva |

## Notas técnicas
- Código: `src/core/state_machine/` (genérico) e `src/actors/heroes/states/` (concreto).
- Estados não trocam de estado sozinhos: emitem `transition_requested` e a `StateMachine` decide.
- A máquina é genérica: inimigos usarão a mesma, com estados próprios.
- Cena de teste: `src/world/test_arena/test_arena.tscn` (cena principal), com bonecos de treino.

## Questões em aberto
- Recurso de combate (stamina?) deve custar esquiva/ataque? Ver [[Questoes em Aberto]].
- Hit-stop (congelar alguns frames no impacto) para dar peso aos golpes.

## Relacionados
- [[Arquitetura do Projeto]]
- [[Classes e Habilidades]]
- [[Sistemas - Indice]]
