class_name ErrantClass
extends RefCounted
## Andarilho · Errante: espada longa. A classe de origem, sem ponto fraco e
## sem ponto forte: corta, esquiva e emenda.
## Desenho e orçamento em docs/04_Sistemas/Classes e Habilidades.md.

const A1 := &"attack_1"
const A2 := &"attack_2"
const A3 := &"attack_3"
const RUN := &"attack_run"
const AIR := &"attack_air"
const SPIN := &"skill_spin"
const CHARGE := &"skill_charge"
const SHEATH := &"skill_sheath"
const PLUNGE := &"skill_plunge"
const FINALE := &"skill_finale"


static func build() -> ClassData:
	var c := ClassData.new()
	c.id = &"errant"
	c.title = "Errante"
	c.weapon = "espada longa"
	c.style = "Equilíbrio entre golpe e esquiva. Vive de não ser atingido."
	c.damage_type = "cortante"
	c.sheet_path = "res://assets/sprites/heroes/wanderer"
	c.trail_color = Color(0.82, 0.9, 1.0)
	c.ratings = {"dano": 3, "alcance": 3, "ritmo": 3, "defesa": 3, "controle": 3}
	c.combo = [
		HeroData.attack(&"slash_1", A1, 8, Vector3(0.10, 0.08, 0.22), 45.0, 8.0, 80.0, 0.05, 0.2),
		HeroData.attack(&"slash_2", A2, 10, Vector3(0.12, 0.08, 0.26), 50.0, 9.0, 95.0, 0.06, 0.25),
		HeroData.attack(&"heavy", A3, 18, Vector3(0.22, 0.10, 0.40), 85.0, 16.0, 210.0, 0.12, 0.55, true),
	]
	c.skills = [_passing_cut(), _half_moon(), _seven_graves(), _village_pyre()]
	return c


# As quatro habilidades sobem de tom: a I é um corte seco, a II já tem
# desfecho, a III é uma coreografia e a IV para a arena para acontecer.

## I · Corte de Passagem: um avanço e dois cortes. Simples de propósito.
static func _passing_cut() -> SkillData:
	return SkillKit.skill(&"passing_cut", 1, "Corte de Passagem", "Avança cortando quem estiver no caminho.", [
		SkillKit.beat(RUN, Vector3(0.10, 0.16, 0.24), 250.0, [
			SkillKit.front(14, 16.0, 16.0, 120.0),
			SkillKit.look(SkillKit.front(14, 16.0, 16.0, 120.0, false, &"", 0.09), &"rising"),
		]),
	])


## II · Meia-Lua: dois giros que abrem espaço e um corte que solta uma onda.
static func _half_moon() -> SkillData:
	return SkillKit.skill(&"half_moon", 2, "Meia-Lua", "Dois giros largos e uma onda de corte que atravessa a fila.", [
		# Um giro completo do corpo, com dois acertos em volta.
		SkillKit.beat(SPIN, Vector3(0.08, 0.30, 0.10), 30.0, [
			SkillKit.around(18, 34.0, 160.0, false, &"", 0.04),
			SkillKit.look(SkillKit.around(22, 40.0, 200.0, true, &"", 0.18), &"moon"),
		], true),
		_pose(CHARGE, 0.32, &"blade"),
		SkillKit.beat(A3, Vector3(0.08, 0.10, 0.36), 60.0, [
			SkillKit.look(SkillKit.front(10, 18.0, 20.0, 120.0), &"rising"),
			SkillKit.look(SkillKit.bolt(24, 190.0, 0.0, true, true, &"", 0.0, 20.0, 340.0), &"wave"),
		], true),
	])


## III · Sete Covas: entra correndo, abre seis riscos que ficam parados no ar,
## segura a lâmina e todos estouram juntos com o sétimo corte.
static func _seven_graves() -> SkillData:
	const CUT := Vector3(0.04, 0.05, 0.04)
	const HOLD := 0.50
	const DRAW := 0.08
	var beats: Array[AttackData] = [
		SkillKit.beat(RUN, Vector3(0.10, 0.14, 0.08), 260.0, [SkillKit.front(10, 16.0, 16.0, 60.0)]),
	]
	var cut_time := CUT.x + CUT.y + CUT.z
	for index: int in 6:
		# Cada risco dura até o instante em que o sétimo corte sai.
		var wait := (5 - index) * cut_time + CUT.y + CUT.z + HOLD + POSE_TAIL + DRAW + ScarFx.BURST
		beats.append(SkillKit.beat(A1 if index % 2 == 0 else A2, CUT, 55.0, [
			SkillKit.look(SkillKit.front(9, 18.0, 17.0, 20.0), &"slash" if index % 2 == 0 else &"rising"),
			SkillKit.look(SkillKit.front(0, 16.0 + 11.0 * index, 26.0, 0.0), &"scar", wait),
		]))
	beats.append(_pose(SHEATH, HOLD, &"blade"))
	beats.append(SkillKit.tune(SkillKit.beat(A3, Vector3(DRAW, 0.12, 0.50), 70.0, [
		SkillKit.front(46, 44.0, 62.0, 340.0, true),
		SkillKit.look(SkillKit.front(12, 44.0, 62.0, 0.0, false, &"", 0.05), &"none"),
		SkillKit.look(SkillKit.front(12, 44.0, 62.0, 0.0, false, &"", 0.10), &"none"),
	], true), {}))
	return SkillKit.stage(SkillKit.skill(&"seven_graves", 3, "Sete Covas",
		"Seis riscos que ficam no ar e um sétimo corte que estoura todos de uma vez.", beats), 0.45)


## IV · Pira da Vila: carrega o fogo, salta, crava a lâmina, dança três giros
## em chamas cada vez mais largos e termina queimando a arena inteira.
static func _village_pyre() -> SkillData:
	var beats: Array[AttackData] = [
		# Carga: o fogo vem até ele.
		_pose(CHARGE, 0.90, &"fire"),
		# Salto e mergulho: ele cai de joelho cravando a lâmina e o chão cospe
		# uma coluna de fogo.
		SkillKit.tune(SkillKit.beat(&"jump", Vector3(0.04, 0.34, 0.0), 40.0, []), {&"rise": 440.0}),
		SkillKit.tune(SkillKit.beat(AIR, Vector3(0.10, 0.10, 0.0), 0.0, []), {&"rise": -620.0, &"land_strike": true}),
		SkillKit.beat(PLUNGE, Vector3(0.03, 0.08, 0.50), 0.0, [
			SkillKit.look(SkillKit.around(50, 52.0, 300.0, true, &"burn"), &"eruption"),
		], true),
		# Dança: giro, corte e giro em chamas, cada um mais largo.
		SkillKit.beat(SPIN, Vector3(0.06, 0.26, 0.06), 40.0, [
			SkillKit.look(SkillKit.around(26, 48.0, 160.0, false, &"burn", 0.06), &"fire_moon"),
			SkillKit.look(SkillKit.around(0, 60.0, 0.0, false, &"burn", 0.12), &"pyre"),
		]),
		SkillKit.beat(A2, Vector3(0.10, 0.10, 0.16), 40.0, [
			SkillKit.look(SkillKit.around(30, 58.0, 180.0, false, &"burn"), &"fire_moon"),
			SkillKit.look(SkillKit.around(0, 84.0, 0.0, false, &"burn", 0.06), &"pyre"),
		]),
		SkillKit.beat(SPIN, Vector3(0.06, 0.26, 0.10), 40.0, [
			SkillKit.look(SkillKit.around(34, 68.0, 220.0, true, &"burn", 0.06), &"fire_moon"),
			SkillKit.look(SkillKit.around(0, 108.0, 0.0, false, &"burn", 0.12), &"pyre"),
		], true),
		# Final: segura, puxa o fogo de volta, ergue a espada e solta tudo.
		_pose(CHARGE, 0.70, &"fire"),
		SkillKit.beat(FINALE, Vector3(0.05, 0.14, 1.00), 0.0, [
			SkillKit.look(SkillKit.around(110, 330.0, 420.0, true, &"burn"), &"inferno"),
		], true),
	]
	return SkillKit.stage(SkillKit.skill(&"village_pyre", 4, "Pira da Vila",
		"A lâmina acende com o fogo que queimou a vila. A tela inteira arde.", beats), 0.7, 1.25)


## Segundos que uma pose leva para terminar depois de segurada.
const POSE_TAIL := 0.04


## Batida sem acerto: o herói só segura a pose [param animation] por
## [param hold] segundos, com o efeito de carga [param charge].
static func _pose(animation: StringName, hold: float, charge: StringName = &"") -> AttackData:
	return SkillKit.tune(SkillKit.beat(animation, Vector3(hold, POSE_TAIL * 0.5, POSE_TAIL * 0.5), 0.0, []), {&"charge": charge})
