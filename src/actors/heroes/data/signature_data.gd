class_name SignatureData
extends Resource
## A assinatura de um herói: o comando "Z segurado" e o recurso próprio que
## ele gasta (ver docs/04_Sistemas/Gramatica de Combos e Identidade dos Herois.md).
##
## Todo herói usa os mesmos botões; o que muda de um para outro é isto:
## - o recurso enche batendo com o combo básico (golpe comum e fecho valem
##   diferente) e esfria sozinho quando ele para de bater;
## - as cargas enchem UMA DE CADA VEZ (pedido do Italo, 2026-12-07): a
##   seguinte só começa a encher depois que a anterior foi queimada;
## - segurar o ataque queima a carga cheia: sai uma batida própria
##   ([member tiers]) e o herói ganha um bônus de dano por carga queimada, que
##   se acumula até [member max_charge] e só some se ele passar
##   [member burn_time] segundos SEM ACERTAR nada (bater mantém o bônus vivo);
## - com todas queimadas, a habilidade da casa [member awakened_slot] vira a
##   versão despertada ([member awakened]), que consome o bônus.
## Quem executa é o [SignatureGauge] do [Hero]; a batida roda no estado Skill,
## sem mana e sem recarga.
##
## Aurélio: Brasa (0 a 3), Atiçar e a Pira da Vila despertada (general.gd).
## Todos os números são provisórios.

## Nome do recurso na tela (ex.: "Brasa").
@export var label: String = ""
## Nome do comando de assinatura (ex.: "Atiçar").
@export var command: String = ""
## Cargas inteiras que cabem (e o máximo de queimas acumuladas).
@export var max_charge: int = 3
## Quanto um golpe do combo que acerta aquece (vale uma vez por golpe, não
## por inimigo), e quanto vale o fecho (último golpe do combo e os direcionais
## ↑ e ↓).
@export var hit_gain: float = 0.15
@export var finisher_gain: float = 0.35
## Esquiva perfeita (no último instante antes de um golpe) enche isto da
## casa da vez.
@export var perfect_dodge_gain: float = 0.5
## Segundos sem acertar antes de começar a esfriar, e quanto esfria por segundo.
@export var cool_delay: float = 5.0
@export var cool_rate: float = 0.25
## Segurando o ataque por este tempo (s), a assinatura sai.
@export var hold_time: float = 0.35
## Dano a mais (fração) por carga queimada, e quanto tempo (s) sem acertar
## nada o bônus aguenta (cada acerto renova).
@export var burn_bonus: float = 0.10
@export var burn_time: float = 6.0
## Casa da habilidade (0 a 3) que desperta com todas as cargas queimadas.
@export var awakened_slot: int = 3
## Cor das cargas na HUD.
@export var color: Color = Color(1.0, 0.55, 0.2)
## Batida de cada queima: [0] = 1ª carga queimada, [1] = 2ª, [2] = 3ª.
var tiers: Array[SkillData] = []
## A habilidade despertada (vazia = este herói não tem).
var awakened: SkillData


## A batida da queima número [param burned] (1 em diante; a maior que existir).
func tier(burned: int) -> SkillData:
	if tiers.is_empty() or burned < 1:
		return null
	return tiers[mini(burned, tiers.size()) - 1]
