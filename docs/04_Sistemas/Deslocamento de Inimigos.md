---
tags: [blightborn, sistemas, combate]
status: em-progresso
---

# Deslocamento de Inimigos

Pedido do Italo em 2026-12-04: as habilidades precisam **mexer com o corpo do inimigo**, não só dar dano. O avanço que corta tem que levar junto quem ele pega; os próximos heróis vão erguer e bater no alto, puxar, empurrar longe. Este é o sistema genérico para isso: qualquer acerto de qualquer herói pode levar um deslocamento.

Relacionados: [[Classes e Habilidades]], [[IA de Inimigos]], [[Areas de Acerto]].

## Como funciona

- Cada acerto ([`SkillStrike`]) pode levar **um deslocamento** (`displace`, classe `Displacement`). Sem ele, o acerto só empurra como sempre.
- Cada inimigo tem um **peso** (`Enemy.heft`). O deslocamento tem uma **força** (`power`): só mexe em quem pesa até ela. Quem é pesado demais leva o dano normalmente e fica no lugar.
- Vale igual no online: quem move o inimigo é o servidor, e os outros jogadores veem o corpo sendo levado.

### Tipos prontos

| Tipo | O que faz | Atalho no `SkillKit` |
|------|-----------|----------------------|
| **Arrastar** | O inimigo anda colado à frente do herói enquanto durar. Pode acompanhar também a altura (subidas e mergulhos). | `carry(acerto, tempo)` |
| **Puxar** | Traz o inimigo até a frente do herói. | `pull(acerto, velocidade, tempo)` |
| **Juntar** | Puxa todos para o centro do acerto (agrupa o bando). | `gather(acerto, velocidade, tempo)` |
| **Empurrar longe** | Voa de costas e cai derrubado. Pode **quicar na parede** e voltar. | `push(acerto, velocidade, quica)` |
| **Erguer** | Lança para cima; cai derrubado. No ar continua apanhando (combo aéreo). | `lift(acerto, velocidade)` |
| **Segurar no ar** | Fica parado onde está, sem cair, e depois despenca. | `hang(acerto, tempo)` |
| **Cravar** | Joga para baixo: do ar, bate no chão e fica caído. | `slam(acerto, velocidade)` |
| **Prender no chão** | Não anda nem bate enquanto durar. | `pin(acerto, tempo)` |

Combinam entre si em acertos seguidos: *erguer* + *segurar no ar* + golpes + *cravar* já é um combo aéreo completo; *juntar* + *empurrar longe com quique* limpa um corredor.

### Peso dos inimigos

| Peso | `heft` | Quem é hoje |
|------|--------|-------------|
| Leve | 0 | Carcaça, Saqueador |
| Médio | 1 | (ninguém ainda) |
| Pesado | 2 | Colosso, Guardião |
| Ninguém tira do lugar | 3 | A Mãe das Carcaças |

Os atalhos saem com força **média**: mexem em leves e médios. Um golpe pode pedir mais (último parâmetro) para mover um Colosso.

## O que o Aurélio usa

Só o **arrasto**, por enquanto:

- **Corte de Passagem (I)**: o avanço leva junto quem ele corta.
- **Sete Covas (III)**: quem ele pega na entrada vem junto e fica preso na frente da lâmina durante todos os cortes; o corte final derruba e solta.

## Ideias ainda não feitas

Propostas para os próximos heróis (nenhuma está no jogo):

- **Atordoar**: inimigo parado e tonto no chão, apanhando mais (diferente de prender: é um estado com ícone e bônus de dano).
- **Colidir**: inimigo empurrado que bate em outro dá dano nos dois e derruba o segundo (boliche).
- **Dano de parede e de queda**: o quique na parede e a cravada dão dano extra pela velocidade.
- **Trocar de lugar**: o herói troca de posição com o inimigo atingido.
- **Laçar**: prende dois inimigos um no outro; mexeu em um, o outro vai junto.
- **Órbita**: os inimigos atingidos giram em volta do herói por um tempo e são soltos para fora.
- **Empalar**: um projétil leva o inimigo e o prega na parede.
- **Redemoinho**: área que fica no chão puxando quem entra, por alguns segundos.
- **Enterrar**: afunda o inimigo até a cintura; ele demora a sair e não pode ser erguido.
- **Resistência parcial**: em vez de tudo ou nada, o inimigo um degrau mais pesado sofre metade do efeito.
- **Chefes com janela**: o chefe só pode ser deslocado enquanto está com a postura quebrada.

## Números

| Parâmetro | Valor | Onde |
|-----------|-------|------|
| Arrasto do Corte de Passagem | 0,20 s | `general.gd` |
| Arrasto na entrada da Sete Covas | 0,30 s | `general.gd` |
| Distância mínima do arrastado à frente | 22 px | `Displacement.gap` |
| Empurrar longe (padrão) | 520 px/s | `SkillKit.push` |
| Erguer (padrão) | 380 px/s | `SkillKit.lift` |
| Quique na parede | volta com metade da força | `enemy_knockdown_state.gd` |

Todos provisórios.

## Onde está no código

- `src/combat/displacement.gd`: os dados (tipo, força, tempo, peso máximo).
- `src/actors/heroes/data/skill_kit.gd`: os atalhos; `skill_strike.gd` e `components/hitbox.gd` carregam o deslocamento.
- `src/actors/enemies/states/enemy_held_state.gd`: estado **Held** (arrastado, puxado, juntado, suspenso, preso).
- `src/actors/enemies/states/enemy_knockdown_state.gd`: empurrão, subida, cravada e quique.
- `src/actors/enemies/enemy.gd`: `heft` e `_displace`.
- Teste: `tools/tests/displacement.gd`. Online: `--net-bot=skills`.
