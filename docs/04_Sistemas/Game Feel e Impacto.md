---
tags: [blightborn, sistema, combate, game-feel]
status: em-progresso
---

# Game Feel e Impacto

## Objetivo
Fazer cada golpe **pesar** e cada erro **doer**, sem tirar a leitura do combate. Reforça o pilar de combate técnico (ver [[Pilares de Design]]): o jogador precisa sentir o acerto, ver o perigo chegando e entender por que morreu.

## Pesquisa (resumo, 2026-11-30)
Levantamento de boas práticas de "juice" e de leitura de ataques em jogos de ação:

| Técnica | O que a pesquisa diz | Como usamos |
|---|---|---|
| Hitstop | Desacelerar o tempo (~0,05x) por ~0,06 s no acerto vende o peso do golpe | 0,05 s leve, 0,12 s pesado, 0,10 s ao levar dano |
| Tremor por trauma | Trauma 0–1 soma por evento, decai, deslocamento = trauma² | Câmera com decaimento 2,2/s e máx. 7 px |
| Clarão de dano | Branco por ~0,12 s | Herói e inimigos piscam branco por 0,12 s |
| Esmaga/estica | Deformar o visual, nunca a colisão | No sprite do ator (`SheetVisual.squash`) |
| Variação de tom | ±8% de altura por som evita fadiga | Aplicado em todo som |
| Buffer de input | ~120–200 ms | Já existia (200 ms) |
| Telegrafar ataques | Todo ataque avisa antes; somar pistas (pose, som, efeito) | Pose + rosnado + marca vermelha no chão |
| Linguagem consistente | Uma pista = um significado | **Vermelho no chão = área de dano, sempre** |
| Janela de punição | Recuperação proporcional à espera | Inimigo: 0,55 s de aviso, 0,75 s de recuperação |
| Parar de enfeitar | Efeito demais esconde a informação | Efeitos curtos; HUD mínima |

Fontes: [Game feel checklist for Godot 4](https://forum.godotengine.org/t/game-feel-checklist-for-godot-4-hit-stop-trauma-shake-coyote-time-and-more/145340), [Enemy Attacks and Telegraphing](https://www.gamedeveloper.com/design/enemy-attacks-and-telegraphing), [Designing for Difficulty: Readability in ARPGs](https://www.gamedeveloper.com/game-platforms/designing-for-difficulty-readability-in-arpgs), [Practical Juicing for Game Devs](https://medium.com/@dvdfu/practical-juicing-for-game-devs-efe9b06c246b).

## Regras
- **Quem bate** dispara hitstop, tremor e som. **Quem apanha** dispara clarão, sangue, número de dano e empurrão. Nenhum dos dois conhece o outro.
- **Fôlego** (ver `StaminaComponent`): atacar e esquivar gastam. Dá para agir com qualquer fôlego acima de zero, mas zerar atrasa a regeneração (1,4 s contra 0,7 s).
- **Esquiva perfeita**: esquivar de um golpe durante os i-frames devolve 30 de fôlego, com som e anel no chão. A esquiva atravessa inimigos.
- **Misericórdia**: 0,7 s de invulnerabilidade depois de levar dano, para o cerco não matar em um único erro.
- **Postura do inimigo**: depois de começar um ataque, golpes leves machucam mas não interrompem; só o golpe pesado (3º do combo) quebra. Ver [[IA de Inimigos]].
- **O chão guarda a luta**: sangue e restos ficam como manchas permanentes (até 400).

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Onde | Observação |
|---|---|---|---|
| Hitstop por golpe | 0,05 / 0,06 / 0,12 s | `AttackData.hitstop` | Acima de 0,15 s começa a travar |
| Tremor por golpe | 0,2 / 0,25 / 0,55 | `AttackData.shake` | Trauma, não pixels |
| Empurrão por golpe | 80 / 95 / 210 px/s | `AttackData.knockback` | |
| Custo de fôlego | 8 / 9 / 16; esquiva 22 | `AttackData.stamina_cost`, `Hero.dodge_stamina_cost` | |
| Regeneração de fôlego | 34/s | `StaminaComponent` | |
| Tremor máximo | 7 px | `SideCamera.shake_max_offset` | |

## Notas técnicas
- Autoloads: `GameFeel` (hitstop, tremor), `Sfx` (sons por nome), `Vfx` (faíscas, sangue, poeira, números, manchas).
- Sons são **placeholder gerado em código** (`src/audio/sound_synth.gd`). Trocar por arquivos reais é mexer só em `Sfx._build_library()`.
- Efeitos entram no nó do grupo `vfx_layer`; manchas no nó `GroundDecals`.
- Atmosfera: `CanvasModulate` escuro + `FlickerLight` (lanterna do herói, braseiros) + shader `assets/shaders/atmosphere.gdshader` (neblina presa ao mundo, vinheta, vermelho de dano e de vida baixa).
- Visuais do herói e do inimigo são animados em código e escutam sinais; sprites reais substituem esses nós sem tocar na lógica (ver [[Arquitetura do Projeto]]).

## Questões em aberto
- Fôlego deve também limitar corrida/sprint?
- Esquiva perfeita merece recompensa maior (contra-ataque)?
- Fonte pixel própria para a HUD (hoje usa a fonte padrão da engine).

## Relacionados
- [[Sistemas - Indice]]
- [[Maquina de Estados do Heroi]]
- [[IA de Inimigos]]
