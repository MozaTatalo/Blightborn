---
tags: [blightborn, sistema, ia, combate]
status: em-progresso
---

# IA de Inimigos

> [!note] Arena de ondas removida (2026-12-11)
> O `WaveDirector`, a cena `test_arena`, o `WavePanel` e a `ReturnBreach` saíram do código: eram o teste de antes das salas interligadas e nada mais chegava neles. O que este documento diz sobre ondas fica como histórico.

## Objetivo
Inimigos que ameaçam de verdade, mas são **justos de ler**. O jogador morre por erro próprio, nunca por golpe invisível (ver [[Pilares de Design]] e [[Game Feel e Impacto]]).

## Regras
Todo inimigo usa a mesma [[Maquina de Estados do Heroi|máquina de estados genérica]], com estes estados:

| Estado | O que faz | Sai para |
|---|---|---|
| Spawn | Ergue-se do chão (0,8 s), invulnerável e inofensivo | Chase |
| Idle | Sem herói vivo, fica parado | Chase |
| Chase | Persegue, escolhe o golpe do repertório pela distância e se planta para ele; sobe e desce atrás do alvo; afasta-se dos outros para não empilhar | Attack, Idle |
| Attack | Antecipação → golpe (garra, bote ou cuspe) → recuperação, com os números do golpe escolhido | Chase |
| Stagger | Interrompido e empurrado (0,3 s) | Chase |
| Knockdown | Derrubado: voa, fica caído (0,7 s) e levanta (0,5 s); continua apanhando | Chase |
| Dead | Arremessado, tomba, mancha o chão e some | — |

- **Aviso**: na antecipação o corpo recua, rosna e brilha de leve: vermelho para golpe do corpo, verde para o cuspe. Sem marca no chão (Italo, 2026-12-03).
- **Mira trava** 0,2 s antes do golpe: esquivar para o lado no fim do aviso funciona.
- **Fila de ataque**: no máximo 2 atacam ao mesmo tempo; os outros recuam um pouco e esperam a vez.
- **Postura**: durante o próprio ataque só golpe pesado interrompe.

## Ondas (arena de teste)
`WaveDirector`: onda 1 com 2 inimigos, +1 por onda (máx. 12), um surge a cada 0,5 s longe do herói. Limpar a onda cura 10 de vida e dá 4 s de descanso. A cada 3 ondas os inimigos ganham +25% de vida.

## Nas salas do mundo
Nas salas de [[Mundo e Salas]] o inimigo não sabe sempre onde o herói está:
- **Ronda** (`enemy_roam_state.gd`, no lugar do Idle): anda devagar em volta de onde mora, para, vira; não cai de beirada.
- **Descer** (pedido do Italo, 2026-12-03): com o alvo mais baixo, atravessa o andaime em que pisa; em chão maciço procura a beirada mais próxima (`Enemy.nearest_ledge`, até 260 px, sem parede no caminho), anda até ela e cai.
- **Percepção** (`aggro_range`, `aggro_height`): só persegue quem entra no alcance. Com `aggro_range` = 0 (arena) vale o comportamento antigo.
- **Desistência** (`leash_factor`): larga quem se afasta e volta para casa.
- **Degrau:** esbarrou numa parede baixa durante a perseguição, pula.
- **Chefe** (`unflinching`): golpe leve machuca mas nunca interrompe; só golpe pesado quebra.

## Repertório de golpes
Pedido do Italo em 2026-12-03: o inimigo não espera ficar colado, tem mais de um golpe e decide quando usar cada um. Cada golpe é um `EnemyMove` (`src/actors/enemies/moves/*.tres`) e o inimigo lista os seus em `Enemy.moves`. Sem lista, vale um golpe só com os números `attack_*` da cena.

| Golpe | Sai com o alvo a | Aviso | O que faz | Espera |
|---|---|---|---|---|
| Garra (`claw`) | 0 a 36 px | 70% do aviso | Golpe curto, 75% do dano | não tem |
| Bote (`pounce`) | 44 a 84 px | aviso cheio | Avança 300 px/s por 0,16 s (48 px) e bate; dano cheio, empurra mais | 3,5 s |
| Cuspe (`spit`) | 72 a 212 px | 90% do aviso, em verde | Gota ácida em arco (`AcidSpit`), 70% do dano | 5 s |

- **Escolha** (`Enemy.pick_move`): o primeiro golpe da lista que cabe na distância, está fora da espera e tem vaga. Só um do bando cospe de cada vez; a fila de 2 atacantes vale para garra e bote.
- **Posição** (`Enemy.stand_off`): com o cuspe pronto e o alvo ainda longe, para e cospe antes de chegar. Depois se planta na distância do bote; com o bote em espera, chega para a garra. Sem vaga, recua para a distância do cuspe.
- **Abrir espaço** (`Enemy.back_off`, pedido do Italo em 2026-12-03: quase não cuspiam): com o cuspe pronto e o alvo colado, para de bater e recua até 84 px para cuspir. Se não consegue em 1,6 s, desiste por 2,5 s e volta a bater. A Carcaça de sala percebe o herói a 230 px (antes 150), dentro do alcance do cuspe.
- **Cuspe** (mira pedida pelo Italo em 2026-12-03): o arco é calculado até onde o alvo estava quando a mira travou (`AcidSpit.aim_at`): longe, perto, mais alto ou mais baixo (até 150 px de diferença de altura). Não persegue: sair do lugar depois da mira travar escapa. Não cospe com parede ou chão maciço no caminho (andaime a gota atravessa). A gota acerta o primeiro que tocar ou estoura no chão; quem esquiva (invulnerável) não a segura, ela passa e segue até o chão e deixa uma poça de enfeite. No online a velocidade de saída viaja no retrato do inimigo (`Enemy.spit_aim`, 2 bytes) e o cliente desenha a mesma gota.
- **Saqueador:** garra e bote, sem cuspe.
- **Colosso** (pedido do Italo em 2026-12-03: os mesmos golpes, melhores; `moves/colossus_*.tres`):
  - Garra tripla (`claws`, 0 a 72 px): 3 golpes rápidos com 0,2 s entre eles (`EnemyMove.hits`, `hit_gap`), 50% do dano cada; ele se vira para o alvo entre um e outro e só o último derruba.
  - Bote (`pounce`, 80 a 150 px): avança 76 px, dano cheio, derruba; espera 5 s.
  - Cuspe triplo (`spit`, 60 a 330 px): 3 gotas 2,2x maiores lançadas para o alto, uma a cada 0,25 s (`spit_count`, `spit_gap`, `spit_scale`, `spit_loft`); caem em fila, a do meio no alvo e as outras 64 px antes e depois (`spit_spread`); 60% do dano cada; espera 7 s.
  - Bate em quem está até 72 px acima ou abaixo (antes 44): a plataforma de 54 px da Nave não é mais lugar seguro.
- **Mãe das Carcaças** (Italo, 2026-12-03: as mesmas ideias, "mais foda"; `moves/mother_*.tres`; arte definitiva ainda por vir):
  - Garra em 5 golpes (0 a 92 px), 0,16 s entre eles, 40% do dano cada; só o último derruba.
  - Bote (100 a 210 px): avança uns 100 px, dano cheio; espera 4 s.
  - Chuva (`rain`): 6 gotas 2,6x maiores, uma a cada 0,3 s, e cada uma mira de novo em onde o alvo está (`EnemyMove.spit_track`): persegue quem corre. Espera 6 s.
  - Salva (`volley`): 5 gotas de uma vez, caindo a 80 px uma da outra (320 px de chão); aviso mais longo. Espera 9 s.
  - Alcança 90 px de altura.
- Todos os números são provisórios.

## Atirador (Vigia)
Espelho da Carcaça: prioriza o tiro, bate de perto só por oportunidade (ver [[Vigia]]).
- `EnemyMove.shard`: o "cuspe" vira lasca de osso em linha reta (`BoneShard`), mesma rede do cuspe (`spit_aim`, animação `spit_mid`; o cliente desenha a lasca se `Enemy.shoots_shards()`).
- `Enemy.keep_away`: sem tiro pronto, quer ficar a essa distância em vez de chegar perto. Não desce de andar enquanto acerta dali (`shot_height`).
- `EnemyMove.recoil`: depois do golpe salta para trás e deixa o tiro pronto em até 0,5 s (`Enemy.leap_back`).
- Vez de atirar: 1 lasca por vez por alvo; o cuspe segue um de cada vez e um não tira a vez do outro (`Enemy._spit_slot`).

## Cabeça (decisão por pontuação)
Pedido do Italo (2026-12-11): os inimigos têm que **parecer espertos**, e todo inimigo ou chefe novo já nasce com isso.

- `EnemyBrain` (`src/actors/enemies/brain/enemy_brain.gd`) dá nota a quatro posturas, 5 vezes por segundo, e fica no mínimo 0,45 s na escolhida: **segurar**, **avançar**, **recuar**, **partir para cima**. Só decide onde ficar; o golpe continua vindo do repertório.
- Os pesos ficam num `EnemyTemper` (`brain/*.tres`), apontado em `Enemy.temper`. Sem temperamento, vale a perseguição simples de antes.
- O que ele olha hoje: distância e altura do alvo, se o tiro alcança e tem linha livre, parede ou beirada atrás, cansaço de recuar e há quanto tempo está sem tiro.
- **Vigia** (primeiro a usar): dentro do alcance do tiro, para e atira; só recua se o herói entra no espaço dele, em passo curto; recuando mais de ~1,1 s seguido, planta o pé por 3 s e, com o herói colado, dá a estocada; nunca recua para fora de uma beirada nem salta para trás sem chão; não desce do alto atrás do herói antes de 4 s sem tiro possível.
- **Carcaça** (briga de perto, `husk_temper.tres`): com o bando todo de um lado, a de trás **dá a volta** para o outro lado do herói (uma por vez, 6 s de descanso entre tentativas); quando o herói usa a atadura por perto, 50% de chance de **fúria** por 2,2 s (vem sem hesitar, não recua para cuspir); com o herói **caído** (invulnerável), espera à distância em vez de bater no vazio.
- **Colosso e Guardião** (`colossus_temper.tres`): não dão a volta (são lentos); fúria com 80% de chance; esperam o herói caído.
- A atadura é instantânea, então a fúria é reação, não interrupção: o jogador sempre consegue se curar, mas paga com pressão.
- **Coveiro** (`gravedigger_temper.tres`, primeiro chefe com escolha de golpe por nota, `EnemyTemper.scores_moves`): entre os golpes que cabem, dá nota pelo momento em vez de pegar o primeiro da lista. Evita repetir o último, dá vez ao que não sai há tempo, prefere golpe de longe com o herói longe, só levanta os mortos quando está sem lacaios, evita golpe rente ao chão com o herói no ar, e com o herói recém-curado escolhe o mais rápido. Depois de 2 ou 3 golpes seguidos **respira** 0,9 s (0,5 s abaixo de meia vida): é a janela do jogador. Dentro da sequência o golpe seguinte sai quase sem hesitar. Com lacaios vivos fica a ~170 px, atrás do bando; sozinho vem para cima. Não espera vaga dos lacaios para bater. Teste: `tools/tests/boss_mind.gd`.
- Carrasco, Mãe das Carcaças e Saqueador ainda sem temperamento (`temper = null`). Saqueador fica de fora até existir de verdade (Italo, 2026-12-11).
- Testes: `tools/tests/enemy_brain.gd` (Vigia) e `tools/tests/pack_tactics.gd` (bando).

## Derrubada e ar
Pedido do Italo em 2026-12-03: alguns golpes do herói derrubam o inimigo.
- **Quem derruba** é o golpe, não o inimigo: `knocks_down` e `launch` (px/s para cima) em `AttackData` e `SkillStrike` (`SkillKit.fell(golpe, launch)`). Hoje no Aurélio: ↑ + Z (lança 300), ↓ + Z, o fim das Sete Covas, a erupção da Pira (lança 340) e o final do inferno.
- **Estado** `enemy_knockdown_state.gd`: no ar (`knockdown_air`), caído (`knockdown`, `knockdown_time`), levantando (`getup`, `getup_time`). Sem `launch` dá um pulinho (`knockdown_pop`). Apanha o tempo todo: dá para emendar golpes.
- **Quem cai**: só o inimigo cuja cena tem o estado Knockdown (hoje a Carcaça). Chefe (`unflinching`) nunca cai.
- **Pulo e queda**: fora do chão na perseguição, mostra `jump` subindo e `fall` descendo (`Enemy._show_air`).
- Animações da Carcaça feitas no PixelLab (3 gerações); `tools/art/import_husk_air.py` leva de `tools/art/pixellab_raw/husk_air` para `art_src`.

## Parâmetros ajustáveis
Todos exportados em `Enemy` (`src/actors/enemies/enemy.gd`) e `WaveDirector` (`src/world/waves/wave_director.gd`).

## Notas técnicas
- Estados em `src/actors/enemies/states/`. Novos tipos de inimigo: nova cena com outros números ou estados.
- Primeiro inimigo: [[Carcaca]] (`src/actors/enemies/husk/husk.tscn`).

## Questões em aberto
- Inimigo de elite com padrões de 2 golpes.
- Reação a barulho/luz em vez de sempre saber onde o herói está.

## Relacionados
- [[Sistemas - Indice]]
- [[Bestiario - Indice]]
