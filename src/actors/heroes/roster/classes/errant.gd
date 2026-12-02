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
		SkillKit.beat(A2, Vector3(0.14, 0.10, 0.10), 30.0, [SkillKit.around(18, 34.0, 160.0)]),
		SkillKit.beat(A1, Vector3(0.06, 0.10, 0.14), 30.0, [SkillKit.look(SkillKit.around(22, 40.0, 200.0, true), &"moon")], true),
		SkillKit.tune(SkillKit.beat(A3, Vector3(0.30, 0.10, 0.36), 60.0, [
			SkillKit.look(SkillKit.front(10, 18.0, 20.0, 120.0), &"rising"),
			SkillKit.look(SkillKit.bolt(24, 190.0, 0.0, true, true, &"", 0.0, 20.0, 340.0), &"wave"),
		], true), {&"charge": &"blade"}),
	])


## III · Sete Covas: entra correndo, abre seis riscos que ficam parados no ar,
## segura a lâmina e todos estouram juntos com o sétimo corte.
static func _seven_graves() -> SkillData:
	const CUT := Vector3(0.04, 0.05, 0.04)
	const HOLD := 0.50
	var beats: Array[AttackData] = [
		SkillKit.beat(RUN, Vector3(0.10, 0.14, 0.08), 260.0, [SkillKit.front(10, 16.0, 16.0, 60.0)]),
	]
	var cut_time := CUT.x + CUT.y + CUT.z
	for index: int in 6:
		# Cada risco dura até o instante em que o sétimo corte sai.
		var wait := (5 - index) * cut_time + CUT.y + CUT.z + HOLD + ScarFx.BURST
		beats.append(SkillKit.beat(A1 if index % 2 == 0 else A2, CUT, 55.0, [
			SkillKit.look(SkillKit.front(9, 18.0, 17.0, 20.0), &"slash" if index % 2 == 0 else &"rising"),
			SkillKit.look(SkillKit.front(0, 16.0 + 11.0 * index, 26.0, 0.0), &"scar", wait),
		]))
	beats.append(SkillKit.tune(SkillKit.beat(A3, Vector3(HOLD, 0.12, 0.50), 70.0, [
		SkillKit.front(46, 44.0, 62.0, 340.0, true),
		SkillKit.look(SkillKit.front(12, 44.0, 62.0, 0.0, false, &"", 0.05), &"none"),
		SkillKit.look(SkillKit.front(12, 44.0, 62.0, 0.0, false, &"", 0.10), &"none"),
	], true), {&"charge": &"blade"}))
	return SkillKit.stage(SkillKit.skill(&"seven_graves", 3, "Sete Covas",
		"Seis riscos que ficam no ar e um sétimo corte que estoura todos de uma vez.", beats), 0.45)


## IV · Pira da Vila: carrega o fogo, salta, crava a lâmina, dança três giros
## em chamas cada vez mais largos e termina queimando a arena inteira.
static func _village_pyre() -> SkillData:
	var beats: Array[AttackData] = [
		# Carga: o fogo vem até ele.
		SkillKit.tune(SkillKit.beat(A3, Vector3(0.90, 0.10, 0.10), 0.0, [
			SkillKit.look(SkillKit.around(20, 34.0, 200.0, true, &"burn"), &"fire_moon"),
		], true), {&"charge": &"fire"}),
		# Salto e mergulho: a lâmina crava e o chão cospe uma coluna de fogo.
		SkillKit.tune(SkillKit.beat(&"jump", Vector3(0.04, 0.34, 0.0), 40.0, []), {&"rise": 440.0}),
		SkillKit.tune(SkillKit.beat(AIR, Vector3(0.10, 0.10, 0.34), 0.0, [
			SkillKit.look(SkillKit.around(50, 52.0, 300.0, true, &"burn"), &"eruption"),
		], true), {&"rise": -620.0, &"land_strike": true}),
		# Dança: três giros em chamas, cada um mais largo.
		SkillKit.beat(A1, Vector3(0.10, 0.10, 0.16), 40.0, [
			SkillKit.look(SkillKit.around(26, 48.0, 160.0, false, &"burn"), &"fire_moon"),
			SkillKit.look(SkillKit.around(0, 60.0, 0.0, false, &"burn", 0.06), &"pyre"),
		]),
		SkillKit.beat(A2, Vector3(0.10, 0.10, 0.16), 40.0, [
			SkillKit.look(SkillKit.around(30, 58.0, 180.0, false, &"burn"), &"fire_moon"),
			SkillKit.look(SkillKit.around(0, 84.0, 0.0, false, &"burn", 0.06), &"pyre"),
		]),
		SkillKit.beat(A1, Vector3(0.10, 0.10, 0.20), 40.0, [
			SkillKit.look(SkillKit.around(34, 68.0, 220.0, true, &"burn"), &"fire_moon"),
			SkillKit.look(SkillKit.around(0, 108.0, 0.0, false, &"burn", 0.06), &"pyre"),
		], true),
		# Final: segura, puxa o fogo de volta e solta tudo.
		SkillKit.tune(SkillKit.beat(A3, Vector3(0.70, 0.14, 0.90), 0.0, [
			SkillKit.look(SkillKit.around(110, 330.0, 420.0, true, &"burn"), &"inferno"),
		], true), {&"charge": &"fire"}),
	]
	return SkillKit.stage(SkillKit.skill(&"village_pyre", 4, "Pira da Vila",
		"A lâmina acende com o fogo que queimou a vila. A tela inteira arde.", beats), 0.7, 1.25)
