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

| O quê | Valor provisório |
|---|---|
| Brasas | 3 |
| Esquenta por acerto | 0,25 brasa |
| Esquenta no golpe final (3º do combo, ↑/↓ + Z, mergulho) | 0,75 brasa |
| Começa a esfriar | 5 s sem acertar |
| Esfria | 0,25 brasa/s |
| Segurar Z | 0,35 s |
| Bônus por brasa queimada | +10% de dano em tudo, acumula até 3 (+30%) |
| Duração do bônus | 10 s sem queimar outra |

- **Atiçar** (`stoke`, Z segurado): o Aurélio arrasta a espada no chão e levanta uma coluna de fogo na frente. O golpe cresce com o número de brasas queimadas. Com 1 brasa a coluna dá 16 de dano; com 2 dá 22 e lança para cima; com 3 dá 30, lança mais alto e acende um anel de fogo em volta.
- **F despertado**: com 3 brasas queimadas e o bônus ativo, o F vira a **Pira da Vila despertada**, que gasta o bônus. HOJE É PROVISÓRIO: a Pira nível 3 com dano ×1,5, a tela mais escura e zoom. A animação épica própria espera o Italo aprovar o esboço da cena.
- Animação `stoke`: PixelLab pixminimax. Os quadros do meio foram refeitos porque a cabeça virava capacete. Fases [4,1,4]; brutos em `tools/art/pixellab_raw/directionals/stoke`.
- Teste: `tools/tests/ember.gd`.

## Limite de golpes no ar (por inimigo)

Necessário para o coop: sem ele, 4 pessoas seguram um inimigo no ar para sempre.

- Cada inimigo tem `air_limit` = 20 pontos. Quando ele está no ar, cada acerto soma: golpe leve 1, pesado 3, habilidade 5.
- Ao estourar o limite, o inimigo **cai direto** (sem subir mais) e ignora novos lançamentos até pousar. Ele levanta **invulnerável por 0,6 s**.
- A conta é do inimigo, não de quem bate, então vale para o grupo todo. Ela zera quando ele pisa no chão.
- Código: `Enemy._count_air_hit`, `enemy_knockdown_state.gd` (chaves `drop`/`air_limit`). Teste: `tools/tests/air_limit.gd`.

Ver também: [[Maquina de Estados do Heroi]], [[Deslocamento de Inimigos]], [[Classes e Habilidades]].
