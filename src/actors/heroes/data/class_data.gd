class_name ClassData
extends RefCounted
## Uma classe de um herói: a arma que ele empunha e como luta
## com ela. Sem lógica: só dados.
##
## As classes de um herói valem o mesmo (ver "Orçamento" em
## docs/04_Sistemas/Classes e Habilidades.md): o que uma ganha num eixo,
## paga em outro. O jogador troca de classe livremente no Refúgio.

## Golpe extra para o lado dos dois toques (vira se preciso).
const SIDE := &"side"
## Fecho para cima: corte que sobe.
const UP := &"up"
## Fecho para baixo: crava a arma no chão.
const DOWN := &"down"
## ↓ + Z no ar: mergulho em diagonal; acertou, quica (ver
## [member AttackData.pogo]). Sem ela, no ar vale o [constant DOWN].
const DOWN_AIR := &"down_air"

## Golpes fortes (botão Forte, X de fábrica). Ver docs/04_Sistemas/Combate Aereo.md.
## Forte sozinho: estocada pesada que arremessa para a frente.
const HEAVY := &"heavy"
## Z → Forte: lançador (o inimigo sobe; Pular persegue).
const LAUNCH := &"launch"
## Z Z → Forte: giro pesado que arremessa e faz quicar na parede.
const HEAVY_SPIN := &"heavy_spin"
## Z Z Z → Forte e ↓ + Forte: crava, o inimigo quica no chão e sobe de novo.
const HEAVY_SLAM := &"heavy_slam"
## ↑ + Forte: corte que sobe e leva os dois para o alto.
const RISE := &"rise"
## Forte no ar: martelo para baixo; o inimigo bate no chão e quica.
const AIR_HEAVY := &"air_heavy"
## ↑ + Forte no ar: corte que sobe de novo (uma vez por combo).
const AIR_RISE := &"air_rise"
## Correndo + Forte: arrastão, atravessa o bando levando quem pega.
const RUN_HEAVY := &"run_heavy"
## ↓ + Forte no ar: estaca, cai reto e o chão estoura em volta (pega caído).
const AIR_STAKE := &"air_stake"
## Z logo depois de uma esquiva perfeita: revide que já sai lançando.
const RIPOSTE := &"riposte"

var id: StringName
var title: String
## Nome da arma, para o jogador.
var weapon: String
## Como joga, em uma frase.
var style: String
## Tipo de dano principal (texto para o jogador).
var damage_type: String
## Folha de sprites desta classe (herói com a arma), sem extensão.
var sheet_path: String
## Cor do rastro da arma e dos efeitos das habilidades.
var trail_color: Color = Color(1.0, 0.93, 0.75)

var max_health: int = 100
var move_speed: float = 105.0
## Alcance do golpe corpo a corpo (distância do hitbox ao corpo).
var reach: float = 16.0
## Raio do hitbox corpo a corpo.
var hit_radius: float = 13.0
## Luta de longe: os golpes disparam projéteis e a arma não deixa rastro.
var ranged: bool = false
## Mal que os golpes básicos deixam no alvo (vazio = nenhum).
var affliction: StringName = &""

## Notas de 1 a 5 por eixo, para o jogador comparar. A soma é igual em
## todas as classes: dano, alcance, ritmo, defesa, controle.
var ratings: Dictionary[String, int] = {}

var combo: Array[AttackData] = []
## Golpes que entram no fim do combo quando o herói pega o nó que os libera
## (chave [code]combo_finisher[/code] de [HeroStats]).
var combo_finishers: Array[AttackData] = []
## Golpes direcionais: dois toques numa seta de lado, ou atacar segurando a
## seta para cima/baixo, no meio do combo emendam um golpe extra. Chaves: [constant SIDE], [constant UP] e [constant DOWN].
## Classe sem a chave não tem aquele golpe.
var directionals: Dictionary[StringName, AttackData] = {}
## Golpes do botão Forte, nas chaves [constant HEAVY] a [constant RIPOSTE].
## Classe sem a chave não tem aquele golpe.
var heavies: Dictionary[StringName, AttackData] = {}
## Z no ar: a corrente aérea, em ordem (recomeça depois de um salto no ar).
var air_combo: Array[AttackData] = []
## Assinatura da classe: recurso próprio e "Z segurado" ([SignatureData]).
## Vazia = a classe não tem.
var signature: SignatureData
## Sempre quatro, do degrau I ao IV.
var skills: Array[SkillData] = []



## Todos os golpes básicos da classe (combo, fechos e direcionais), em ordem fixa.
func basic_attacks() -> Array[AttackData]:
	var attacks: Array[AttackData] = []
	attacks.append_array(combo)
	attacks.append_array(combo_finishers)
	for key: StringName in [SIDE, UP, DOWN, DOWN_AIR]:
		if directionals.has(key):
			attacks.append(directionals[key])
	attacks.append_array(air_combo)
	for key: StringName in [HEAVY, LAUNCH, HEAVY_SPIN, HEAVY_SLAM, RISE, AIR_HEAVY, AIR_RISE, RUN_HEAVY, AIR_STAKE, RIPOSTE]:
		if heavies.has(key):
			attacks.append(heavies[key])
	return attacks
