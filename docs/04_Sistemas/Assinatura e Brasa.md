---
tags: [blightborn, sistemas, combate]
status: em-progresso
---

# Assinatura do herói (Z segurado) e a Brasa do Aurélio

Pedido do Italo em 2026-12-07: trocar de herói tem que mudar a gameplay. Todo herói usa os mesmos comandos, mas cada um tem uma **assinatura** no **Z segurado** e um **recurso próprio**. Proposta completa em [[Gramatica de Combos e Identidade dos Herois]]. **Todos os números são provisórios.**

## Base genérica

- `SignatureData` (`src/actors/heroes/data/signature_data.gd`): dados do recurso de um herói. Inclui carga máxima, ganho por acerto e por golpe final, esfriamento, tempo de segurar, bônus por carga queimada, duração do bônus, golpes por nível (`tiers`) e a habilidade despertada (`awakened`, `awakened_slot`).
- `SignatureGauge` (`src/actors/heroes/signature_gauge.gd`): o medidor que roda no herói. Ele esquenta com acertos, esfria depois de um tempo sem bater, dispara no Z segurado, guarda o bônus e salva/carrega o estado para a previsão da rede.
- `ClassData.signature`: a classe que tiver uma assinatura ganha tudo isso sem código novo. Um herói novo só monta o seu `SignatureData`.
- No chão, segurar Z (0,35 s) com 1 carga inteira entra no estado `Skill` com a flag `signature`. Diferente de uma habilidade, isso **não** dá invulnerabilidade nem gasta mana.
- HUD: `HudSignature` desenha 3 losangos à direita da ponta da mana, com o bônus atual (+N%), uma barrinha de tempo e "F DESPERTO".
- Rede: o servidor manda a carga (u8, carga×50) no instantâneo, e o cliente corrige a diferença como faz com a mana. Protocolo versão 66.

## Brasa (Aurélio)

**Uma brasa de cada vez** (Italo, 2026-12-07): só a casa da vez enche; a seguinte só começa depois que a anterior foi queimada com Z segurado. Na HUD cada losango tem 3 estados: vazio, enchendo (cheio pulsa, pronto) e **queimado** (branco-dourado, "em uso"). O bônus das queimadas **não some enquanto ele continuar acertando**; só cai depois de 6 s sem acertar nada (aí as queimadas voltam a zero). Difícil, mas possível: precisa lutar sem parar até queimar as 3.

| O quê | Valor provisório |
|---|---|
| Brasas | 3, enchem uma de cada vez |
| Esquenta por acerto | 0,15 da brasa da vez |
| Esquenta no golpe final (3º do combo, ↑/↓ + Z, mergulho) | 0,35 |
| Começa a esfriar (a brasa da vez) | 5 s sem acertar |
| Esfria | 0,25 brasa/s |
| Segurar Z | 0,35 s |
| Bônus por brasa queimada | +10% de dano em tudo, acumula até 3 (+30%) |
| O bônus some | depois de 6 s sem acertar (cada acerto renova) |
| Esquiva perfeita (esquivar de um golpe no último instante) | +0,5 na brasa da vez (renova o bônus; losango pisca e sai faísca de brasa no herói) |

- **Atiçar** (`stoke`, Z segurado): o Aurélio arrasta a espada no chão e levanta uma coluna de fogo na frente. O golpe cresce com o número de brasas queimadas. Com 1 brasa a coluna dá 16 de dano; com 2 dá 22 e lança para cima; com 3 dá 30, lança mais alto e acende um anel de fogo em volta.
- **F despertado**: com 3 brasas queimadas e o bônus ativo, o F vira a **Pira da Vila despertada** e gasta o bônus. Tudo em fogo **branco-dourado** (a Pira comum é laranja) e **atrás dos atores**: herói e inimigos ficam em silhueta. A tela escurece mais (0,92) e a câmera não aproxima.
  1. Carga: ergue a espada. As 3 brasas giram em volta e voam para a ponta da lâmina (`EmberOrbitFx`), com fagulhas douradas.
  2. Salta de leve e crava de joelho, com estalo de luz (animação `skill_awaken`). Dali saem **3 tiques em escada** (pedido do Italo, 2026-12-07):
     - Tique 1 (`gold_pyre`): chamas curtas em volta. Dano 60 em 56 px, lança 260.
     - Tique 2 (`gold_inferno`, +0,55 s): o inferno do fim da Pira, no mesmo alcance novo (165 px). Dano 110, lança 380.
     - Tique 3 (`fire_global`, +1,25 s): **global**. Pausa de impacto (0,30 s), maior tremor do jogo, a tela inteira arde (parede de borda a borda, coluna gigante no meio e colunas altas nas pontas) e **todo inimigo da sala** apanha (alcance 2000). Dano 220, lança 520.
     - Fecho (+1,85 s): todos são cravados no chão (`SLAM` 680, dano 20).
  - **A cada tique ele enfia a espada mais fundo** (pedido do Italo): cada tique é um tempo da habilidade (`skill_awaken`, `skill_sink_2`, `skill_sink_3`), com um tranco de 1 px e a pose seguinte. A lâmina fica mais curta, o punho desce (linhas 55, 58, 62), as mãos e os ombros baixam e a brasa no chão cresce. As poses foram feitas à mão a partir do quadro ajoelhado de `skill_plunge` (`tools/art/gen_awaken_sink.py`); o punho só desce.
  - **Cada tique lança mais alto que o anterior.** Os golpes do despertado têm `SkillStrike.air_free`, então não somam no limite de golpes no ar e o limite não corta a habilidade no meio. Chefes seguem a regra de deslocamento de sempre.
  - Fogo dourado: `tools/art/gen_fire_gold.py` troca a rampa de 6 tons das folhas de chama (`assets/vfx/fire_*_gold.png`, `PyreFx.gold`).
  - Animação: PixelLab pixminimax (2 gerações; os quadros do meio viravam de frente e foram descartados). Brutos em `tools/art/pixellab_raw/awaken`.
  - Testes: `tools/tests/awakened_ticks.gd` (3 subidas, a longe só no global, o limite não estoura, todos pousam) e `tools/tests/awakened_shots.gd` (captura lado a lado com a Pira nível 3).
- **Pira da Vila nível 3**: o fogo final (inferno) caiu de 330 para **165 px** (`PYRE_FINALE_REACH`); o visual acompanha o raio do acerto. O Italo achou que ia longe demais.
- A faixa com o nome da suprema desceu para baixo da linha dos pés (`skill_bar.gd`), para não tapar o herói na carga.

## Limite de golpes no ar (por inimigo)

Necessário para o coop: sem ele, 4 pessoas seguram um inimigo no ar para sempre.

- Cada inimigo tem `air_limit` = 20 pontos. Quando ele está no ar, cada acerto soma: golpe leve 1, pesado 3, habilidade 5.
- Ao estourar o limite, o inimigo **cai direto** (sem subir mais) e ignora novos lançamentos até pousar. Ele levanta **invulnerável por 0,6 s**.
- A conta é do inimigo, não de quem bate, então vale para o grupo todo. Ela zera quando ele pisa no chão.
- Código: `Enemy._count_air_hit`, `enemy_knockdown_state.gd` (chaves `drop`/`air_limit`). Teste: `tools/tests/air_limit.gd`.

Ver também: [[Maquina de Estados do Heroi]], [[Deslocamento de Inimigos]], [[Classes e Habilidades]].
