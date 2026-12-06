---
tags: [blightborn, bestiario]
status: rascunho
---

# Vigia

## Resumo
Guarda da muralha que a praga levou no posto. Ainda usa o elmo amassado e o que sobrou do gibão. Do antebraço cresceu um osso comprido, e é dele que ele arranca as lascas que atira. Mesma praga da [[Carcaca]] (pele morta, caroços roxos no ombro e na coxa), outra mutação: em vez de força, alcance.

## Papel no combate
O espelho da Carcaça. A Carcaça prioriza bater de perto e cospe quando dá; o Vigia prioriza atirar de longe e só bate de perto quando o herói encosta (decisão do Italo, 2026-12-06).

- **Lasca de osso:** em linha reta, rápida (300 px/s), até o peito de onde o herói estava quando a mira travou. Pega de cima para baixo e de baixo para cima, mas não faz arco nem persegue: pular, abaixar ou esquivar na hora escapa. Crava no chão ou na parede e some.
- **Aviso:** o corpo clareia, cor de osso (a Carcaça esverdeia para o cuspe), enquanto puxa o braço de osso para trás.
- **Estocada:** de perto, estoca com o osso e **salta para trás** com o tiro já pronto ao pousar (ideia aprovada pelo Italo). Quem fica colado leva a estocada; quem deixa ele se afastar leva a lasca.
- **Distância:** sem tiro pronto, recua até ~170 px em vez de chegar perto. Fica no seu andar enquanto ainda consegue acertar dali (até 160 px de altura): força o herói a subir.
- Só 1 Vigia atira por vez no mesmo alvo (os outros esperam a vez), sem tirar a vez do cuspe das Carcaças. Pouco Vigia por sala: ~1 a cada 6 ou 7 inimigos (Italo achou 4 juntos demais).
- Frágil: morre rápido, cai com golpe que derruba, como a Carcaça.

## Números iniciais (provisórios)
| Vida | Dano do tiro | Dano da estocada | Velocidade | Espera do tiro | Percebe |
|---|---|---|---|---|---|
| 18 | 16 | 10 | 54 px/s | 2,4 s | 280 px |

## Onde aparece
Hoje 1 só, no alto do morro dos Arredores da Muralha. Lugar natural: Posto Avançado e Passarela da Muralha (era o posto deles).

## Técnico
Cena `src/actors/enemies/husk/watcher.tscn` (tipo `watcher` no [[Mundo e Salas|RoomPopulation]]), golpes `moves/bone_shot.tres` (`shard = true`) e `moves/bone_stab.tres` (`recoil`), projétil `src/combat/bone_shard.gd`, `Enemy.keep_away`. Arte: PixelLab (personagem 98cae30a-2f75-481e-b4dd-ae117cc01a75), brutos em `tools/art/pixellab_raw/watcher`, montagem `python tools/art/import_watcher.py` + `pack_frames.py enemies/watcher`. Teste: `godot --headless --fixed-fps 60 -s tools/tests/watcher_ai.gd`.

## Relacionados
- [[Carcaca]]
- [[IA de Inimigos]]
