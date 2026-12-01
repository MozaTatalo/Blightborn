---
tags: [blightborn, sistemas, arte]
status: em-progresso
---
# Import de Sprites

## Objetivo
Dizer exatamente como entregar sprites de personagem feitos fora do gerador (PixelLab, Aseprite, à mão) para o jogo usar sem mexer em código: tamanho do quadro, pivô, lista de animações, nomes de pasta e de arquivo. O jogo é de **plataforma em visão lateral 2D** (ver [[Visao Lateral]]): cada animação é desenhada **uma vez só, de lado, olhando para a direita**. Complementa o [[Pipeline de Arte]] (que descreve o gerador próprio) e os [[Retratos e Dialogos]].

## Mecânica
Você solta PNGs soltos, um por quadro, numa pasta de trabalho (`art_src/`). Um montador junta tudo na folha que o jogo lê e escreve o JSON dela:

```
python tools/art/pack_frames.py heroes/wanderer    # um personagem
python tools/art/pack_frames.py                     # todos
```

Ele grava `assets/sprites/<grupo>/<nome>.png` e `.json`. As cenas já apontam para esses caminhos, então trocar a arte é só rodar o montador e abrir o jogo.

## Especificações

### Pastas e nomes
```
art_src/
  heroes/
    wanderer/                 <- nome do personagem (minúsculo, sem acento)
      meta.json               <- opcional (pivô, fps, fases)
      idle/                   <- nome da animação
        00.png                <- quadros, olhando para a DIREITA
        01.png
        ...
      move/
      attack_1/
      ...
    penitent/
  enemies/
    husk/
  npcs/
    collector/
```

- **Quadros**: PNG com fundo transparente, todos do mesmo tamanho no personagem inteiro. O nome só precisa ordenar certo (`00.png`, `01.png`, ...).
- **Personagens atuais**: `heroes/wanderer`, `heroes/penitent`, `enemies/husk`, `npcs/collector`. Classes novas: `heroes/wanderer_<arma>` (ver [[Classes e Habilidades]]).
- A pasta `art_src/` não entra no jogo (tem um `.gdignore`); só o que o montador grava em `assets/`.

### Direção: uma só
O personagem é visto **de lado (perfil), olhando para a direita**. O jogo espelha o quadro quando ele vira para a esquerda, então não existe mais `south`, `north` nem diagonais.

| Entrega | O que o montador faz |
|---|---|
| Quadros direto na pasta da animação (`idle/00.png`) | Usa como estão (têm que olhar para a direita) |
| Subpasta `east` ou `right` (`idle/east/00.png`) | Usa como está. É como algumas ferramentas exportam |
| Subpasta `west` ou `left` | Espelha para a direita |
| Outras subpastas (`south`, `north`...) | Ignora |

Consequência do espelho: o personagem troca de mão ao virar (a espada passa da direita para a esquerda, a ombreira muda de lado). É o normal em jogo de visão lateral e ninguém repara em movimento.

No PixelLab: gerar o personagem em vista **side** (de lado) e exportar só a direção **east**.

### Tamanho do quadro e pivô
| Item | Recomendado | Observação |
|---|---|---|
| Quadro | **128×128 px** | Qualquer tamanho serve, desde que igual em todos os quadros do personagem. 64×64 também funciona (personagem fica menor na tela) |
| Altura do personagem | cerca de **64 px** dos pés ao topo da cabeça, num quadro de 128 | Sobra espaço para a arma e a capa nos golpes. Num quadro de 64, cerca de 40 px |
| Posição | pés no **centro horizontal**, na mesma linha em todos os quadros | Em 128×128: pés em (64, 100). Se os pés mudam de lugar entre quadros, o personagem "patina" |
| Pivô | o pixel dos pés | O montador adivinha (centro, logo acima do último pixel opaco do primeiro quadro de `idle`), mas capa e arma enganam: **confirme no `meta.json`** |
| Escala | 1 pixel do sprite = 1 pixel do jogo | Não entregar ampliado (2x, 4x). A tela do jogo é 640×360 |
| Estilo | contorno escuro, sem suavização (anti-aliasing), fundo transparente | Para combinar com o cenário |

Referências de tamanho no jogo hoje: o muro do fundo tem de 40 a 100 px de altura, um braseiro 40 px, os andaimes ficam a 54 px do chão e o pulo sobe uns 68 px.

### Animações
Os nomes das pastas têm que ser exatamente estes. A quantidade de quadros é livre: o jogo estica ou encolhe o tempo conforme a jogabilidade. A coluna "sugerido" é um bom ponto de partida para arte feita quadro a quadro.

**Heróis**

| Pasta | O que é | Sugerido | Obrigatória? | Tempo no jogo |
|---|---|---|---|---|
| `idle` | parado, respirando | 4 a 8 | sim | em laço |
| `move` | andar | 6 a 8 | sim | em laço |
| `run` | correr (dois toques na seta) | 6 a 8 | opcional | em laço; sem ela o herói usa `move` 50% mais rápido |
| `jump` | no ar: subindo, no topo, caindo | 3 a 4 | recomendada | para no último quadro; sem ela o herói usa `move` no ar |
| `attack_1` | 1º golpe do combo | 6 | sim | segue as fases do golpe |
| `attack_2` | 2º golpe (volta) | 6 | sim | segue as fases do golpe |
| `attack_3` | golpe pesado | 8 | sim | segue as fases do golpe |
| `dodge` | esquiva / rolamento | 4 a 6 | sim | dura o tempo da esquiva |
| `hurt` | levando dano | 2 a 3 | sim | dura o atordoamento |
| `dead` | morrendo, até cair | 6 | sim | para no último quadro |

Se faltar uma animação, o herói simplesmente não troca de pose naquele momento (não quebra).

**Golpes: as três fases.** Cada golpe tem antecipação (arma indo para trás), ativo (o corte, quando acerta) e recuperação (voltando). O jogo precisa saber quantos quadros são de cada fase, nessa ordem. Sem `meta.json`, o montador divide em cerca de 30%, 20% e 50%. Para 6 quadros o natural é `[2, 1, 3]`; para 8, `[3, 2, 3]`. Dica de animação: mais quadros na antecipação e na volta, poucos no corte.

**Carcaça (inimigo)**

| Pasta | O que é | Sugerido |
|---|---|---|
| `spawn` | saindo do chão | 6 |
| `idle` | parada | 4 a 8 |
| `chase` | andando atrás do herói | 6 a 8 |
| `windup` | armando o golpe (aviso) | 4 |
| `strike` | o golpe | 2 a 3 |
| `recover` | recolhendo depois do golpe | 2 a 4 |
| `stagger` | atordoada | 2 |
| `dead` | morrendo | 6 |

**Coletora (NPC)**: só `idle` (4 a 8 quadros).

### meta.json (opcional)
```json
{
	"pivot": [64, 100],
	"animations": {
		"idle": { "fps": 6 },
		"move": { "fps": 10 },
		"attack_1": { "phases": [2, 1, 3] },
		"attack_2": { "phases": [2, 1, 3] },
		"attack_3": { "phases": [3, 2, 3] }
	}
}
```
Padrões quando não há `meta.json`: `idle` 6 fps, `move` 10 fps, `dead` 9 fps; pivô adivinhado; fases divididas em 30/20/50.

### Retratos
Rosto de cada personagem para a HUD e os diálogos: `assets/portraits/<nome>.png` (`wanderer`, `penitent`, `husk`, `collector`), **64×64 px**, direto na pasta (não passam pelo montador). Guia em [[Retratos e Dialogos]].

## Regras
- **A jogabilidade manda no tempo.** A arte não define a duração do golpe, só as poses; mudar os números do combate não exige redesenhar.
- **Mesmo tamanho de quadro e mesmos pés** em todas as animações de um personagem. É a regra que mais dá problema quando quebrada.
- **Efeitos presos à arma ficam desligados** em sprites importados: o rastro que segue a lâmina e a luz da lanterna usam marcadores que só o gerador próprio grava. O golpe continua acertando normalmente; só o efeito visual some até definirmos como marcar esses pontos (ver Pendências).
- O montador sobrescreve a folha em `assets/sprites/`. A arte antiga continua no histórico do git.

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Observação |
|-----------|---------------|------------|
| Tamanho do quadro | 128×128 | Livre; o jogo lê do JSON |
| Altura do personagem | ~64 px | Hurtbox e barra de vida não dependem disso, mas a leitura da tela sim |
| Direções entregues | 1 (de lado, olhando para a direita) | O jogo espelha a esquerda |
| fps de `idle` / `move` | 6 / 10 | `meta.json` |
| Fases dos golpes | 30% / 20% / 50% | `meta.json`, por golpe |

## Dependências
- [[Visao Lateral]] (por que é uma direção só)
- [[Pipeline de Arte]] (formato da folha e do JSON, `ActorSheet`)
- [[Retratos e Dialogos]]
- [[Maquina de Estados do Heroi]] (quando cada animação toca)
- `tools/art/pack_frames.py`

## Pendências / Questões
- Limites do PixelLab (tamanho máximo de quadro, quantos quadros por animação, nome da pasta na exportação) precisam ser conferidos na conta do Italo; o montador aceita quadros soltos ou dentro de `east`/`right`/`west`/`left`.
- Os sprites atuais (do gerador próprio) são provisórios: foram feitos para a câmera isométrica e o jogo usa só a pose "olhando para a direita" deles, vista um pouco de cima. Os do PixelLab substituem.
- Como marcar ponta da arma e fonte de luz em sprites importados, para religar o rastro e o clarão.
- Decidir se os sprites do gerador próprio ficam como reserva ou saem do repositório.
