class_name SkillData
extends RefCounted
## Habilidade de uma classe. Sem lógica: só dados.
##
## Uma habilidade é uma sequência de [b]batidas[/b]. Cada batida é um
## [AttackData] comum (animação, antecipação, ativo, recuperação, avanço) com
## os acertos que nascem na fase ativa: assim o visual, o rastro da arma e o
## peso dos golpes funcionam igual ao combo básico, e uma rajada é só uma
## fila de batidas curtas.

## Custo em mana de cada degrau (I, II, III, IV): um quarto da barra por degrau.
const TIER_COST: Array[float] = [25.0, 50.0, 75.0, 100.0]
## Tempo de recarga (s) de cada degrau, contado a partir do momento em que a
## habilidade é solta. Soma-se ao custo em mana: precisa dos dois para sair.
const TIER_COOLDOWN: Array[float] = [3.0, 6.0, 10.0, 18.0]
## Preço em cinzas para subir ao nível 2 e ao 3, multiplicado pelo degrau.
const LEVEL_COST: Array[int] = [12, 30]
const TIER_NAMES: Array[String] = ["I", "II", "III", "IV"]

var id: StringName
var title: String
## Uma linha para o jogador.
var description: String
## Degrau de força: 1 (fraca), 2 (média), 3 (forte), 4 (suprema).
var tier: int = 1
var beats: Array[AttackData] = []
## Nível desta versão (1 a 3). Cada nível é uma encenação mais completa.
var level: int = 1
## As versões por nível, da 1 em diante (ver [method SkillKit.ranked]).
## Vazio = a habilidade só tem esta versão.
var ranks: Array[SkillData] = []
## Quanto o cenário escurece enquanto a habilidade dura (0 = nada, 1 = breu).
var dim: float = 0.0
## Zoom da câmera durante a habilidade (1 = normal).
var zoom: float = 1.0
## Habilidade de fogo: a lâmina acende e a concentração inicial é de brasa.
var ablaze: bool = false

## Papel no combo (ver docs/04_Sistemas/Habilidades no Combo.md): vazio é a
## habilidade de sempre; [constant OPEN] abre, [constant EXTEND] emenda,
## [constant FINISH] fecha e [constant ULTIMATE] é a suprema (a bomba).
const OPEN := &"open"
const EXTEND := &"extend"
const FINISH := &"finish"
const ULTIMATE := &"ultimate"
var role: StringName = &""
## Sai também no ar, com o herói pairando enquanto ela dura.
var airborne: bool = false
## A forma que ela toma quando sai no ar (mesmo id, mesmo papel, outras
## batidas). Vazio = no ar sai esta mesma.
var air_form: SkillData
## Na forma de ar, a forma de chão de onde ela veio.
var ground_form: SkillData
## Sai uma vez por combo ([ComboMeter]), no lugar da recarga.
var once_per_combo: bool = false
## Quantas vezes por combo, quando [member once_per_combo] vale.
var per_combo: int = 1
## Custo em mana e recarga (s) próprios; negativo = os do degrau.
var cost: float = -1.0
var recharge: float = -1.0
## Acertou: a recuperação da última batida pode ser cortada por golpe, pulo
## ou outra habilidade (Abrir e Emendar devolvem o controle).
var hands_back: bool = false
## Emendar: antes da primeira batida o herói reaparece colado no último
## inimigo que acertou, e os golpes de "uma vez por combo" voltam.
var chase: bool = false
## Fechar: as versões pela nota do combo, da sem nota (0) à S (4). Vazio =
## sempre esta.
var by_grade: Array[SkillData] = []
## Fechar: fração de uma casa da assinatura (Brasa) devolvida se acertar.
var ember_gain: float = 0.0
## Suprema que entra no combo: uma peça que acertou cancela nela. Falso =
## ultimate à parte, que só sai da guarda (o Aurélio, a pedido do Italo).
var chains: bool = false
## Batidas do começo que são puladas quando ela sai no meio de um combo
## (a carga inicial de uma suprema que entra no combo, [member chains]).
var combo_skip: int = 0
## Ícone emprestado: nome do arquivo em assets/ui/skills (sem .png) enquanto
## a habilidade não tem arte própria. Vazio = o do próprio id.
var icon: StringName = &""


func max_level() -> int:
	return maxi(ranks.size(), 1)


## A versão desta habilidade no nível [param wanted] (preso entre 1 e o máximo).
func at_level(wanted: int) -> SkillData:
	return ranks[clampi(wanted, 1, ranks.size()) - 1] if not ranks.is_empty() else self


## Cinzas para sair do nível [param from] para o seguinte; -1 se já é o último.
func level_cost(from: int) -> int:
	return LEVEL_COST[from - 1] * tier if from < max_level() and from <= LEVEL_COST.size() else -1


func mana_cost() -> float:
	return cost if cost >= 0.0 else TIER_COST[tier - 1]


func cooldown() -> float:
	return recharge if recharge >= 0.0 else TIER_COOLDOWN[tier - 1]


## Peça de combo (abrir, emendar ou fechar), e não a habilidade de sempre.
func is_combo_piece() -> bool:
	return role in [OPEN, EXTEND, FINISH]


## A versão desta habilidade para a nota [param grade] do combo (0 a 4).
func for_grade(grade: int) -> SkillData:
	return by_grade[clampi(grade, 0, by_grade.size() - 1)] if not by_grade.is_empty() else self


## A forma desta habilidade no chão ou no ar ([param in_air]).
func form(in_air: bool) -> SkillData:
	if in_air:
		return air_form if air_form != null else self
	return ground_form if ground_form != null else self


func tier_name() -> String:
	return TIER_NAMES[tier - 1]


## Degrau III em diante não é interrompido por dano.
func is_unstoppable() -> bool:
	return tier >= 3


## A suprema (degrau IV) tem entrada própria: pausa, tremor e retrato.
## Invulnerável toda habilidade é, enquanto dura (ver SkillState).
func is_ultimate() -> bool:
	return tier >= 4


func total_duration() -> float:
	var total := 0.0
	for beat: AttackData in beats:
		total += beat.total_duration()
	return total
