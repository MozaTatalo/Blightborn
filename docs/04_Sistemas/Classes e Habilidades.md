---
tags: [blightborn, sistema, combate]
status: em-progresso
---

# Classes e Habilidades

> [!note] Protótipo de 2026-12-18
> As habilidades do Aurélio estão sendo refeitas como peças de combo (A abre, S emenda, D fecha, F é a Suprema), sem a escada I a IV nem recarga por degrau nas três primeiras. Ver [[Habilidades no Combo]]. O que está abaixo descreve o kit de antes, que segue no código atrás de `General.COMBO_KIT`.

## Objetivo
Dar a cada herói **quatro jeitos de lutar** sem criar um "melhor". A classe muda a arma, a velocidade, o tipo de dano, o alcance e as quatro habilidades; o herói (história, retrato, talentos) continua o mesmo. Reforça **Combate técnico** (cada arma pede uma leitura diferente da luta) e **Desvantagem constante** (toda classe paga por aquilo que tem de bom). Ver [[Pilares de Design]].

Pedido do Italo em 2026-12-01: quatro classes por herói, equiparadas, de escolha livre; quatro habilidades em escala (fraca, média, forte, suprema); barra de mana.

## Referências estudadas
Só o **desenho de sistema** serviu de inspiração. Nomes, personagens e arte são nossos.

| Jogo | O que observamos | O que levamos |
|------|------------------|---------------|
| Grand Chase | Cada personagem tem até quatro classes, cada uma com arma e golpes próprios, e o jogador entra na fase com a que quiser. A barra de mana tem degraus: quanto mais cheia, mais forte a habilidade que sai. | Quatro classes por herói com arma própria. Mana em **quartos**: o degrau N gasta N quartos. |
| Elsword | Habilidades em faixas de custo crescente e uma suprema à parte. A mana vem de **bater e apanhar**. Combos básicos emendam em habilidade. Habilidade forte congela o tempo um instante e mostra o retrato do personagem. | Mana só por combate. Habilidade cancela a recuperação do golpe. Pausa e entrada com retrato na suprema. |
| Ambos | Golpes com antecipação curta, muitos acertos rápidos, rastro largo na arma, avanço do corpo a cada golpe. | Habilidade = fila de **batidas** curtas (ver Notas técnicas), cada uma com rastro, avanço e clarão. |

O que **não** levamos: classe posterior mais forte que a anterior (nas referências a troca de classe também é progressão). Aqui as quatro valem o mesmo desde o primeiro minuto.

## Regras

- **Habilidades (A S D F) só com os pés no chão** ou numa plataforma (Italo, 2026-12-09). No ar ou na escada não saem: a casa pisca em vermelho e nada é gasto. Apertar até 0,2 s antes de pousar vale: a habilidade sai no pouso. Teste: `tools/tests/skill_ground_only.gd`.

### Classes
- Cada herói tem **4 classes**. A primeira é a de origem (a arma com que ele aparece na história).
- **Todas liberadas desde o início** e trocadas à vontade na fogueira do Refúgio: escolhe o herói, depois a arma. Não se troca no meio da incursão.
- A classe define: arma (sprite próprio), vida, velocidade, alcance, combo básico, tipo de dano e as 4 habilidades.
- **Talentos são do herói**, não da classe: o que foi comprado na Santa vale para as quatro.

### Orçamento (por que nenhuma é melhor)
Cada classe tem nota de 1 a 5 em cinco eixos e **a soma é sempre 15**. Subir um eixo obriga a descer outro. As notas aparecem no menu de escolha.

| Eixo | O que mede |
|------|------------|
| dano | dano por segundo do combo, contando sangramento/queimadura |
| alcance | de onde acerta (corpo a corpo curto até projétil) |
| ritmo | velocidade a pé e dos golpes, custo da esquiva |
| defesa | vida |
| controle | área atingida, empurrão, quebra de postura |

Regras de bolso para ajustar números:
- Quem acerta **de longe** bate cerca de 25% mais fraco que quem precisa encostar.
- Quem tem **mal** (sangramento, queimadura) tem dano direto menor: o total só empata com o alvo vivo por alguns segundos.
- **Lento** bate mais forte e em área maior, mas cada golpe errado custa mais tempo exposto.

### Tipos de dano
| Tipo | Efeito | Quem usa |
|------|--------|----------|
| cortante | nenhum efeito extra; números equilibrados | General |
| contundente | empurrão grande; mais golpes pesados (quebram a postura de quem está atacando) | (nenhuma por enquanto) |
| perfurante | projéteis; os fortes atravessam a fileira | (nenhuma por enquanto) |
| sangramento | 1 de dano a cada 0,5 s por 3 s; **acumula até 3 vezes** (premia bater rápido) | (nenhuma por enquanto) |
| fogo | queimadura: 2 de dano a cada 0,5 s por 2 s; **não acumula** (premia espalhar) | (nenhuma por enquanto) |

Sangramento e queimadura não interrompem nem empurram o inimigo.

### Mana
- Barra de **100**, cortada em 4 quartos, abaixo da vida na HUD.
- **Não regenera sozinha.** Enche com: dano do combo básico (0,45 por ponto de dano), esquiva perfeita (+10) e dano recebido (0,3 por ponto).
- Habilidade **não** devolve mana: ninguém sustenta habilidade com habilidade.
- Começa a incursão com 25 (um quarto). No Refúgio a mana é infinita, para experimentar a classe.

### Habilidades
| Degrau | Tecla | Custo | Papel | Proteção |
|--------|-------|-------|-------|----------|
| I (fraca) | Q | 25 | ferramenta do dia a dia | invulnerável |
| II (média) | W | 50 | abre espaço ou atravessa | invulnerável |
| III (forte) | E | 75 | o grande dano da classe | invulnerável |
| IV (suprema) | R | 100 | limpa a tela em volta | invulnerável; pausa e retrato |

- **Toda habilidade deixa o herói invulnerável enquanto dura** (pedido do Italo em 2026-12-04): nenhum golpe machuca, interrompe ou derruba do primeiro ao último quadro. Acabou a habilidade, volta a apanhar na hora.
- **Aperto garantido**: se o golpe do inimigo chega junto com o aperto (mesmo quadro, ou até 0,15 s antes por causa do atraso do online), a habilidade sai mesmo assim e o dano daquele golpe volta (`Hero.skill_rescue`).
- Acertos podem **mover o inimigo** (arrastar, puxar, erguer...): ver [[Deslocamento de Inimigos]].
- No controle: RB, LT, RT e clique do analógico direito.
- Habilidade só sai de parado, andando ou **na recuperação de um golpe** (o combo emenda nela). Não cancela em esquiva: gastou, está comprometido.
- Sem mana para o degrau pedido, nada sai e toca o som de negação.
- Dano de referência num alvo só: I ≈ 25, II ≈ 55, III ≈ 100, IV ≈ 160. Habilidade de área larga fica abaixo disso por alvo.
- Os talentos de dano e de empurrão valem para as habilidades.

### As classes
**[[O Andarilho]]**

| Classe | Arma | Tipo | Vida | Velocidade | dano/alcance/ritmo/defesa/controle |
|--------|------|------|------|------------|-----------------------------------|
| General | espada longa | cortante | 100 | 70 | 3 / 3 / 3 / 3 / 3 |


As habilidades de cada classe estão na ficha do herói.

## Interações com outros sistemas
- **[[Maquina de Estados do Heroi]]**: estado novo `Skill`; `Attack` aceita golpes que disparam acertos próprios (classes à distância).
- **[[Progressao e Recursos]]**: talentos e provisões continuam por herói e valem em todas as classes. O perfil grava a classe em uso de cada herói.
- **[[Lobby e Fluxo de Jogo]]**: a fogueira abre a escolha de herói e, em seguida, a de classe.
- **[[Game Feel e Impacto]]**: cada acerto de habilidade tem o próprio congelamento e tremor; a suprema congela 0,32 s na entrada.
- **[[IA de Inimigos]]**: sangramento e queimadura chegam como dano sem cambaleio.
- **[[Pipeline de Arte]]**: uma folha de sprites por classe (o herói com a arma dela).

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Faixa | Observação |
|-----------|---------------|-------|------------|
| Custo por degrau | 25 / 50 / 75 / 100 | — | `SkillData.TIER_COST` |
| Mana por dano causado | 0,45 | 0,3–0,6 | `Hero.mana_per_damage`; uma Carcaça (34 de vida) rende cerca de 15 |
| Mana por dano recebido | 0,3 | 0–0,5 | `Hero.mana_per_damage_taken` |
| Mana por esquiva perfeita | 10 | 5–15 | `Hero.perfect_dodge_mana` |
| Mana inicial | 25 | 0–50 | `ManaComponent.starting_mana` |
| Sangramento | 1 × 6 pulsos, até 3 pilhas | — | `Affliction.KINDS` |
| Queimadura | 2 × 4 pulsos, 1 pilha | — | `Affliction.KINDS` |
| Pausa da suprema | 0,32 s | 0,2–0,5 | `skill_state.gd` |
| Avanço que atravessa inimigos | 200 px/s ou mais | — | `skill_state.gd` |

## Notas técnicas
- **Dados** (`src/actors/heroes/data`): `ClassData` (a classe), `SkillData` (a habilidade), `SkillStrike` (um acerto: à frente, em volta ou projétil), `SkillKit` (atalhos para escrever fichas). `HeroData` guarda só identidade, classes e talentos.
- **Fichas**: uma classe por arquivo em `src/actors/heroes/roster/classes/`. O herói lista as suas em `roster/<heroi>.gd`.
- **Batidas**: uma habilidade é uma fila de `AttackData` (o mesmo dado do combo básico). Cada batida toca uma animação de golpe com seus tempos e solta os `SkillStrike` na fase ativa. Por isso o rastro da arma, o avanço e o peso funcionam sem código novo no visual, e uma rajada é só uma fila de batidas curtas.
- **Execução**: `src/combat/strike_area.gd` (`StrikeArea`, um `Hitbox` solto no mundo que some sozinho) e `src/combat/affliction.gd` (`Affliction`). `Hitbox.attacker` diz quem bateu quando o hitbox não pertence à cena do herói.
- **Recurso**: `src/components/mana_component.gd`.
- **Estado**: `src/actors/heroes/states/skill_state.gd`.
- **Tela**: `src/ui/hud/hud_bars.gd` (barra de mana e nome da classe), `src/ui/hud/skill_bar.gd` (as 4 casas, nome da habilidade e entrada da suprema), `src/ui/lobby/class_select_menu.gd`.
- **Efeito**: `src/vfx/skill_fx.gd` e filhos, desenhados à mão para a visão lateral e pedidos por `Vfx.skill()`. Cada acerto escolhe o seu pela forma (`SkillStrike.visual()`): corte (`slash`/`rising`), corte que racha o chão (`cleave`), giro (`moon`), tremor (`quake`) e pira (`pyre`). O fogo (`PyreFx`: pira, erupção, inferno) não é polígono: são chamas em pixel art animadas quadro a quadro (`tools/art/gen_fx.py`), postas lado a lado em duas fileiras, que trocam de tamanho para crescer e apagar. Giro (`MoonFx`), tremor (`QuakeFx`), carga (`ChargeFx`), concentração (`CastFx`) e a onda de corte seguem a mesma regra: folhas opacas com paleta curta e contorno, sem degradê nem transparência. As folhas de lâmina são claras e o jogo tinge com a cor da classe. Só os cortes (`SlashFx`, `ScarFx`) continuam desenhados por código. `SkillKit.look()` troca o efeito de um acerto. O começo da habilidade mostra `Vfx.cast()` e avanços rápidos deixam vultos.
- **Fogo (elemento do Aurélio)**: `SkillKit.ignite(skill)` põe fogo numa habilidade inteira sem mexer nos números. A lâmina acende (`AttackData.ablaze`): o visual do herói desenha por cima do corpo a folha `<herói>_fire.png`, gerada por `tools/art/gen_blade_fire.py` a partir da folha do próprio herói (acha o aço de cada quadro e pinta a brasa e as labaredas; o personagem não é redesenhado; rodar de novo quando a folha do herói mudar). Cada acerto troca o efeito pela versão em chamas: `fire_slash`/`fire_rising`/`fire_cleave` (`FlameSlashFx`, folhas `slash_fire_*`), `fire_moon`, `fire_scar` (risco em brasa), `fire_wave` (onda) e `fire_trail` (chamas baixas no chão). Hoje é só visual: as habilidades I, II e III do General não queimam o alvo; quem queima é a IV. No online a lâmina acesa dos outros jogadores vai num bit do retrato (`Hero.blade_ablaze()`).
- **Encenação**: as habilidades sobem de tom com o degrau (I simples e de área curta, II com desfecho, III coreografia de área grande, IV longa e de tela inteira). `SkillKit.stage()` escurece o cenário (`StageDim`) e fecha a câmera (`GameFeel.focus`). Cada batida pode saltar ou mergulhar (`rise`), esperar o chão para acertar (`land_strike`) e carregar durante a antecipação (`charge`), tudo ajustado por `SkillKit.tune()`. Efeitos extras: `scar` (risco que fica no ar e estoura depois), `wave` (onda de corte), `fire_moon`, `eruption` e `inferno`. Acerto com dano 0 é só cenografia. Exemplo completo: `roster/classes/general.gd`.
- **Níveis**: cada habilidade sobe até o nível 3 e cada nível é uma encenação mais completa (o 1 e o 2 terminam antes ou têm menos efeito). `SkillKit.ranked([nível1, nível2, nível3])` junta as versões; `SkillData.at_level()` devolve a do nível pedido e `Hero.skill_at()` já entrega a que o jogador comprou. O nível fica em `Profile` (`skill_level`, `buy_skill_level`), por herói e classe, e custa cinzas: 12 e 30 vezes o degrau. Compra-se na santa do Refúgio, página "Habilidades" do menu de votos. A barra mostra uma marca por nível em cada casa. Por enquanto só o General (Andarilho) tem os três níveis; as classes da Penitente ficam com versão única.
- **Pátio de Treino**: cena `src/world/training/training.tscn` (mapa `training_yard`), aberta por um ponto do Refúgio (`SceneFlow.go_to_training`). Tem um boneco que não cai (`TrainingDummy`, mostra a soma do dano da sequência), mana infinita e habilidades sem recarga (`Hero.free_skills`). No quadro de treino (`TrainingMenu`) o nível de cada habilidade começa no máximo e troca de graça; vale só lá dentro (`Profile.practice` e `set_practice_level`, nada vai para o disco).

### Como criar uma classe
1. Desenhe a arma em `tools/art/weapons.py` e gere a folha (ver [[Pipeline de Arte]]).
2. Copie um arquivo de `roster/classes/`, troque os números respeitando a soma 15 e escreva as 4 habilidades com `SkillKit`.
3. Acrescente a classe na lista `hero.classes` do herói.

## Questões em aberto
- **Liberação**: as quatro classes abertas desde o início (como está) ou a 2ª, 3ª e 4ª conquistadas no jogo (cinzas, chefe, história)? O pedido foi "escolhe a que quiser", então ficou tudo aberto.
- **Habilidades compráveis**: as quatro já vêm com a classe. Devem ser liberadas ou melhoradas na Santa?
- **Talentos por classe**: hoje a árvore é do herói. Vale um ramo pequeno por classe?
- **Golpes próprios**: as classes novas reaproveitam as três animações de golpe (corte, corte invertido, golpe de cima) e a estocada/disparo. Cada arma merece animações só dela.
- **Fraquezas dos inimigos**: os tipos de dano ainda não têm resistência nem fraqueza no bestiário.
- **Nome do recurso**: "mana" é provisório? Algo ligado à praga ou à fé caberia melhor no mundo.
- **Balanceamento**: números de primeira passada, não testados em incursão longa.

## Relacionados
- [[Sistemas - Indice]]
- [[Herois - Indice]]
- [[O Andarilho]]
