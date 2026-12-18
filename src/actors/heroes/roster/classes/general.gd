class_name GeneralClass
extends RefCounted
## Andarilho · General: espada longa. A única classe dele: corta, esquiva e
## emenda, com quatro habilidades que sobem de tom.
## Desenho e orçamento em docs/04_Sistemas/Classes e Habilidades.md.

const A1 := &"attack_1"
const A2 := &"attack_2"
const A3 := &"attack_3"
const RUN := &"attack_run"
const AIR := &"attack_air"
const SIDE := &"attack_side"
const UP := &"attack_up"
const DOWN := &"attack_down"
# Animações próprias dos golpes fortes e do combo aéreo (PixelLab; ver
# tools/art/import_combo_moves.py).
const THRUST := &"attack_thrust"
const LAUNCH := &"attack_launch"
const RIPOSTE := &"attack_riposte"
const SLAM := &"attack_slam"
const SWEEP := &"attack_sweep"
const AIR_2 := &"attack_air_2"
const AIR_3 := &"attack_air_3"
const HAMMER := &"attack_hammer"
const AIR_RISE := &"attack_air_rise"
const HEAVY_SPIN := &"attack_spin"
const HEAVY_RISE := &"attack_rise"
const STAKE := &"attack_stake"
const AIR_1 := &"attack_air_1"
const SPIN := &"skill_spin"
const CHARGE := &"skill_charge"
const SHEATH := &"skill_sheath"
const PLUNGE := &"skill_plunge"
const FINALE := &"skill_finale"
const STOKE := &"stoke"
const AWAKEN := &"skill_awaken"
# Peças de combo, cada uma com a própria animação (PixelLab, 2026-12-18;
# tools/art/gen_combo_moves.py + import_combo_moves.py).
const BACKDRAFT := &"skill_backdraft"
const BACKDRAFT_AIR := &"skill_backdraft_air"
const ASH_STEP := &"skill_ash_step"
const ASH_STEP_AIR := &"skill_ash_step_air"
const GRAVE_CUT_A := &"skill_graves_cut_a"
const GRAVE_CUT_B := &"skill_graves_cut_b"
const GRAVE_CUT_AIR_A := &"skill_graves_cut_air_a"
const GRAVE_CUT_AIR_B := &"skill_graves_cut_air_b"
const GRAVE_END := &"skill_graves_end"
const SINK_2 := &"skill_sink_2"
const SINK_3 := &"skill_sink_3"
## Alcance do fogo final da Pira nível 3 (era 330; o Italo achou longe demais).
const PYRE_FINALE_REACH := 165.0
## Alcance do global do F despertado: a sala inteira.
const AWAKENED_GLOBAL_REACH := 2000.0
## Protótipo (2026-12-18): as habilidades como peças de combo. A abre
## (Contrafogo), S emenda (Passo de Cinza), D fecha (Sete Covas pela nota do
## combo) e F é a suprema (Pira da Vila). Falso = o kit de antes (Corte de
## Passagem, Meia-Lua, Sete Covas, Pira). Ver
## docs/04_Sistemas/Habilidades no Combo.md.
const COMBO_KIT := true
## Custo em mana de cada peça de combo: um quarto da barra.
const PIECE_COST := 25.0


static func build() -> ClassData:
	var c := ClassData.new()
	c.id = &"general"
	c.title = "General"
	c.weapon = "espada longa"
	c.style = "Equilíbrio entre golpe e esquiva. Vive de não ser atingido."
	c.damage_type = "cortante"
	c.sheet_path = "res://assets/sprites/heroes/wanderer"
	c.trail_color = Color(0.82, 0.9, 1.0)
	c.ratings = {"dano": 3, "alcance": 3, "ritmo": 3, "defesa": 3, "controle": 3}
	c.combo = [
		HeroData.attack(&"slash_1", A1, 8, Vector3(0.10, 0.08, 0.22), 45.0, 80.0, 0.07, 0.2),
		HeroData.attack(&"slash_2", A2, 10, Vector3(0.12, 0.08, 0.26), 50.0, 95.0, 0.08, 0.25),
		HeroData.attack(&"heavy", A3, 18, Vector3(0.22, 0.10, 0.40), 85.0, 210.0, 0.12, 0.55, true),
	]
	# Nó "Quarto Golpe": depois do golpe pesado, um giro que varre em volta.
	var spin := SkillKit.shot(&"spin", SPIN, Vector3(0.08, 0.28, 0.30), [
		SkillKit.around(10, 30.0, 120.0, false, &"", 0.04),
		SkillKit.look(SkillKit.around(14, 36.0, 230.0, true, &"", 0.16), &"moon"),
	], true)
	spin.lunge_speed = 30.0
	c.combo_finishers = [spin]
	# No chão o Z também segura no ar quem já está voando (o quique do martelo,
	# o fim de um lançamento): é o que deixa emendar Z → Forte de novo.
	for attack: AttackData in c.combo:
		attack.juggle = 120.0
	c.directionals = _directionals()
	c.heavies = _heavies()
	c.air_combo = _air_combo()
	if COMBO_KIT:
		c.skills = [
			SkillKit.ranked([_backdraft(1), _backdraft(2), _backdraft(3)]),
			SkillKit.ranked([_ash_step(1), _ash_step(2), _ash_step(3)]),
			SkillKit.ranked([_graves_by_grade(1), _graves_by_grade(2), _graves_by_grade(3)]),
			_ultimate(SkillKit.ranked([_village_pyre(1), _village_pyre(2), _village_pyre(3)])),
		]
	else:
		c.skills = [
			SkillKit.ranked([_passing_cut(1), _passing_cut(2), _passing_cut(3)]),
			SkillKit.ranked([_half_moon(1), _half_moon(2), _half_moon(3)]),
			SkillKit.ranked([_seven_graves(1), _seven_graves(2), _seven_graves(3)]),
			SkillKit.ranked([_village_pyre(1), _village_pyre(2), _village_pyre(3)]),
		]
	c.signature = _ember()
	return c


## Assinatura do Aurélio: a Brasa (0 a 3). Golpes do combo que acertam
## aquecem; segurar Z (Atiçar) crava a lâmina e queima 1 brasa: o chão cospe
## fogo à frente e cada brasa queimada deixa os golpes 10% mais fortes por
## 10 s. Com as 3 queimadas, o F vira a Pira da Vila despertada.
## Pergunta de jogo: "queimo agora ou junto as 3 para o F?". Números provisórios.
static func _ember() -> SignatureData:
	var ember := SignatureData.new()
	ember.label = "Brasa"
	ember.command = "Atiçar"
	ember.color = Color(1.0, 0.52, 0.16)
	ember.tiers = [_stoke(1), _stoke(2), _stoke(3)]
	ember.awakened = _ultimate(_awakened_pyre()) if COMBO_KIT else _awakened_pyre()
	return ember


## Atiçar, na queima número [param burned]: ergue a espada, crava no chão de
## joelho e o chão cospe uma coluna de fogo à frente. A 2ª já lança quem está
## em cima; a 3ª acende um anel de fogo em volta.
static func _stoke(burned: int) -> SkillData:
	var damage: int = [16, 22, 30][burned - 1]
	var column := SkillKit.look(SkillKit.front(damage, 30.0, 22.0, 120.0, true, &"burn"), &"eruption")
	if burned >= 2:
		column = SkillKit.fell(column, [0.0, 220.0, 320.0][burned - 1])
	# Cada brasa queimada tem o seu som, sempre o mesmo (1ª, 2ª, 3ª).
	column.sound = StringName("ember_%d" % burned)
	var strikes: Array[SkillStrike] = [column]
	if burned >= 3:
		strikes.append(SkillKit.look(SkillKit.around(8, 56.0, 0.0, false, &"burn", 0.08), &"pyre"))
	var text := "Crava a lâmina e queima uma brasa: o chão cospe fogo à frente."
	# A lâmina acende enquanto ele ergue a espada (carga de fogo na antecipação).
	var beat := SkillKit.tune(SkillKit.beat(STOKE, Vector3(0.20, 0.06, 0.34), 0.0, strikes, true), {&"charge": &"fire"})
	return SkillKit.ignite(SkillKit.skill(&"stoke_%d" % burned, 1, "Atiçar", text, [beat]))


## Pira da Vila despertada: o F com as 3 brasas queimadas. Ergue a espada
## com as três brasas voltando para a lâmina, salta de leve e crava de
## joelho; dali saem três tiques de fogo branco-dourado em escada (pedido do
## Italo): 1) chamas curtas em volta; 2) o inferno do fim da Pira, no mesmo
## alcance; 3) o GLOBAL: pausa de impacto e a sala inteira arde (pega todo
## inimigo da sala, também no online). Cada tique lança mais alto (260, 380,
## 520) e no fim todos são cravados no chão; nada disso conta no limite de
## golpes no ar. Fogo atrás dos atores, câmera sem
## zoom. Números provisórios.
static func _awakened_pyre() -> SkillData:
	# 1º tique: chamas curtas em volta; já tira do chão.
	var first := SkillKit.fell(SkillKit.look(SkillKit.around(60, 56.0, 120.0, true, &"burn"), &"gold_pyre"), 260.0)
	# 2º tique: o inferno do fim da Pira, dourado; lança mais alto.
	var second := SkillKit.fell(SkillKit.look(SkillKit.around(110, PYRE_FINALE_REACH, 160.0, true, &"burn"), &"gold_inferno"), 380.0)
	# 3º tique: global, a sala inteira; o lançamento mais alto.
	var third := SkillKit.fell(SkillKit.look(SkillKit.around(220, AWAKENED_GLOBAL_REACH, 200.0, true, &"burn"), &"fire_global", 1.8), 520.0)
	# Fecho: no alto do global, todo mundo é cravado no chão (SLAM).
	var close := SkillKit.slam(SkillKit.look(SkillKit.around(20, AWAKENED_GLOBAL_REACH, 0.0, true, &"", 0.60), &"none"), 680.0)
	for tick: SkillStrike in [first, second, third, close]:
		tick.air_free = true
	# Cada tique é um tempo da animação: a cada um ele dá um tranco e enfia a
	# espada mais fundo no chão (lâmina mais curta, punho, mãos e ombros mais
	# baixos, brasa do chão maior). O punho só desce.
	var beats: Array[AttackData] = [
		_pose(CHARGE, 1.10, &"embers"),
		SkillKit.beat(AWAKEN, Vector3(0.12, 0.06, 0.43), 0.0, [first], true),
		SkillKit.beat(SINK_2, Vector3(0.04, 0.06, 0.55), 0.0, [second], true),
		SkillKit.beat(SINK_3, Vector3(0.04, 0.06, 1.30), 0.0, [third, close], true),
	]
	var skill := SkillKit.skill(&"village_pyre_awakened", 4, "Pira da Vila (despertada)",
		"Com as três brasas queimadas, ele crava a lâmina e a vila inteira volta a arder, até a sala toda queimar.", beats)
	return SkillKit.stage(skill, 0.92, 1.0)


## Botão Forte (X). Sai diferente conforme onde entra (estudo do MUGEN, ver
## docs/04_Sistemas/Combate Aereo.md). Estocada, lançador, cravada, martelo,
## relançar, arrastão e revide têm animação própria do PixelLab; o giro e o
## corte que sobe usam a do golpe de habilidade e a do ↑ + Z. No Forte a
## lâmina acende (efeitos lisos de fogo).
## - Forte sozinho: estocada pesada, arremessa para a frente e quica na parede.
## - Z → Forte: lançador. O inimigo sobe; Pular (ou ↑) persegue no ar.
## - Z Z → Forte: giro pesado, dois acertos; o segundo arremessa.
## - Z Z Z → Forte (ou ↓ + Forte): crava; o inimigo quica no chão e sobe.
## - ↑ + Forte: corte que sobe e leva os dois para o alto.
## - Forte no ar: martelo; o inimigo bate no chão e quica (dá para emendar).
## - ↑ + Forte no ar: corte que sobe de novo, uma vez por combo.
## - ↓ + Forte no ar: estaca; cai reto, o chão estoura e pega até quem está caído.
## - Correndo + Forte: arrastão; atravessa levando quem pega e arremessa no fim.
## - Z logo depois de uma esquiva perfeita: revide, já sai lançando.
## Números provisórios.
static func _heavies() -> Dictionary[StringName, AttackData]:
	# Estocada: arma a espada no ombro e estoca reto; um risco de fogo
	# comprido sai da ponta e arremessa quem estiver na linha.
	var thrust := SkillKit.shot(&"heavy_thrust", THRUST, Vector3(0.14, 0.10, 0.34), [
		SkillKit.push(SkillKit.look(SkillKit.front(20, 34.0, 24.0, 220.0, true), &"fire_iaido"), 560.0, true),
	], true)
	thrust.lunge_speed = 170.0
	thrust.hitstop = 0.12
	thrust.shake = 0.5
	# Lançador: sobe a lâmina do chão; a fenda de fogo abre no corpo de quem apanha.
	var launch := SkillKit.shot(&"launcher", LAUNCH, Vector3(0.10, 0.08, 0.30), [
		SkillKit.fell(SkillKit.look(SkillKit.front(14, 14.0, 26.0, 60.0, true), &"fire_slit"), 430.0),
	], true)
	launch.lunge_speed = 30.0
	launch.jump_cancel = true
	launch.hitstop = 0.10
	# Giro: torce o tronco, dá a volta inteira e sai dela num corte largo.
	var spin := SkillKit.shot(&"heavy_spin", HEAVY_SPIN, Vector3(0.08, 0.26, 0.30), [
		SkillKit.around(8, 30.0, 60.0, false, &"", 0.02),
		SkillKit.push(SkillKit.look(SkillKit.around(14, 36.0, 200.0, true, &"", 0.16), &"fire_moon"), 480.0, true),
	], true)
	spin.lunge_speed = 40.0
	spin.hitstop = 0.10
	# Cravada: ergue com as duas mãos e bate no chão, que fica ardendo.
	var slam := SkillKit.shot(&"heavy_slam", SLAM, Vector3(0.14, 0.08, 0.34), [
		SkillKit.spike(SkillKit.look(SkillKit.front(18, 20.0, 26.0, 60.0, true), &"fire_cleave"), 520.0, 330.0),
	], true)
	slam.jump_cancel = true
	slam.hitstop = 0.12
	slam.shake = 0.45
	var rise := SkillKit.shot(&"rise_cut", HEAVY_RISE, Vector3(0.08, 0.10, 0.26), [
		SkillKit.fell(SkillKit.look(SkillKit.front(13, 14.0, 26.0, 40.0, true), &"fire_rising"), 360.0),
	], true)
	rise.lunge_speed = 30.0
	rise.rise = 320.0
	rise.jump_cancel = true
	rise.hitstop = 0.09
	var hammer := SkillKit.shot(&"air_hammer", HAMMER, Vector3(0.10, 0.10, 0.26), [
		# No ar, corte para baixo (o "cleave" racha o chão e ficaria flutuando).
		SkillKit.spike(SkillKit.look(SkillKit.front(16, 14.0, 28.0, 40.0, true), &"fire_slash"), 640.0, 230.0),
	], true)
	# O herói desce junto com o martelo: os dois chegam ao chão quase juntos
	# e dá para emendar Z → Forte no quique.
	hammer.rise = -360.0
	hammer.hitstop = 0.12
	hammer.shake = 0.45
	var air_rise := SkillKit.shot(&"air_rise", AIR_RISE, Vector3(0.06, 0.10, 0.24), [
		SkillKit.fell(SkillKit.look(SkillKit.front(12, 14.0, 26.0, 40.0, true), &"fire_rising"), 270.0),
	], true)
	# Sobe pouco: depois de um salto no ar o combo já está perto do topo da tela.
	air_rise.rise = 210.0
	air_rise.jump_cancel = true
	air_rise.hitstop = 0.09
	# Arrastão (correndo + Forte): atravessa levando quem pega na faixa de
	# fogo e fecha com uma varrida que arremessa.
	var drag := SkillKit.carry(SkillKit.look(SkillKit.front(8, 16.0, 18.0, 60.0), &"fire_comet", 0.18), 0.18)
	var sweep := SkillKit.shot(&"run_sweep", SWEEP, Vector3(0.10, 0.20, 0.30), [
		drag,
		SkillKit.push(SkillKit.look(SkillKit.front(14, 18.0, 30.0, 200.0, true, &"", 0.16), &"fire_slash"), 440.0, true),
	], true)
	sweep.hitstop = 0.10
	sweep.shake = 0.4
	# Estaca (↓ + Forte no ar): cai reto com a lâmina para baixo; no pouso o
	# chão estoura em volta e tira do chão até quem já estava caído.
	var stake := SkillKit.shot(&"air_stake", STAKE, Vector3(0.10, 0.08, 0.36), [
		SkillKit.otg(SkillKit.fell(SkillKit.look(SkillKit.around(16, 40.0, 120.0, true), &"fire_stake"), 310.0)),
	], true)
	stake.land_strike = true
	stake.jump_cancel = true
	stake.hitstop = 0.12
	stake.shake = 0.5
	# Revide (Z depois da esquiva perfeita): sai de dentro da esquiva e já lança.
	var riposte := SkillKit.shot(&"riposte", RIPOSTE, Vector3(0.04, 0.08, 0.26), [
		SkillKit.fell(SkillKit.look(SkillKit.front(16, 14.0, 30.0, 60.0, true), &"fire_slit"), 410.0),
	], true)
	riposte.lunge_speed = 60.0
	riposte.jump_cancel = true
	riposte.hitstop = 0.13
	riposte.shake = 0.4
	var all: Dictionary[StringName, AttackData] = {
		ClassData.HEAVY: thrust, ClassData.LAUNCH: launch, ClassData.HEAVY_SPIN: spin,
		ClassData.HEAVY_SLAM: slam, ClassData.RISE: rise, ClassData.AIR_HEAVY: hammer, ClassData.AIR_RISE: air_rise,
		ClassData.RUN_HEAVY: sweep, ClassData.AIR_STAKE: stake, ClassData.RIPOSTE: riposte,
	}
	# No Forte a lâmina acende: o rastro desenhado no golpe vira fogo
	# (tools/art/gen_blade_fire.py) e os efeitos saem na cor do elemento.
	for key: StringName in all:
		all[key].ablaze = true
	return all


## Z no ar: três cortes que seguram o inimigo e o herói no alto (cada acerto
## faz os dois pararem de cair e descerem devagar juntos). Acertou, Pular dá
## um salto no ar (um por pulo) e a corrente recomeça. O 1º tem clipe próprio
## (corte largo de cima pra baixo); o 2º e o 3º saem do mesmo clipe do
## PixelLab, então um emenda no outro sem pulo de pose.
static func _air_combo() -> Array[AttackData]:
	var first := HeroData.attack(&"air_1", AIR_1, 7, Vector3(0.06, 0.07, 0.15), 20.0, 30.0, 0.07, 0.15)
	var second := HeroData.attack(&"air_2", AIR_2, 8, Vector3(0.05, 0.07, 0.16), 20.0, 30.0, 0.07, 0.18)
	var third := HeroData.attack(&"air_3", AIR_3, 10, Vector3(0.07, 0.08, 0.22), 20.0, 40.0, 0.09, 0.25)
	for attack: AttackData in [first, second, third]:
		attack.hang = 95.0
		attack.juggle = 95.0
		attack.jump_cancel = true
	third.juggle = 150.0
	third.hang = 120.0
	third.ablaze = true
	return [first, second, third]


## Golpes direcionais: no meio (ou no fim) do combo, dois toques numa seta de
## lado, ou Z segurando ↑/↓ (só no meio de um combo; no ar ↓ + Z abre direto).
## Lados: um passo e um corte largo para aquele lado, e o combo segue.
## Cima: corte que sobe e tira os pés do chão. Baixo: crava a lâmina e o
## chão treme em volta. Baixo no ar: mergulho em diagonal para a frente;
## desce até o chão dando dano em quem estiver no caminho (sem quique).
static func _directionals() -> Dictionary[StringName, AttackData]:
	var side := HeroData.attack(&"side_cut", SIDE, 11, Vector3(0.07, 0.08, 0.20), 130.0, 110.0, 0.06, 0.25)
	var up := SkillKit.shot(&"rising_cut", UP, Vector3(0.08, 0.10, 0.18), [
		# O corte que sobe leva o inimigo junto para o ar.
		SkillKit.fell(SkillKit.look(SkillKit.front(14, 14.0, 24.0, 120.0), &"rising"), 300.0),
		SkillKit.look(SkillKit.front(0, 12.0, 24.0, 0.0, false, &"", 0.06), &"rising"),
	])
	up.lunge_speed = 30.0
	up.rise = 265.0
	var down := SkillKit.shot(&"grave_stab", DOWN, Vector3(0.10, 0.08, 0.40), [
		# Crava a lâmina e quem está em volta cai.
		SkillKit.fell(SkillKit.around(20, 36.0, 190.0, true)),
	], true)
	down.land_strike = true
	# No ar: leva a espada atrás do ombro e mergulha em diagonal para a frente;
	# desce até o chão; quem estiver no caminho apanha.
	var down_air := HeroData.attack(&"dive_strike", &"attack_dive", 12, Vector3(0.15, 1.2, 0.33), 0.0, 60.0, 0.05, 0.25)
	down_air.pogo = 330.0
	return {ClassData.SIDE: side, ClassData.UP: up, ClassData.DOWN: down, ClassData.DOWN_AIR: down_air}


# --- Kit de combo (protótipo): abrir, emendar, fechar e a suprema -------------
# As animações são emprestadas dos golpes que já existem; as próprias vêm
# depois de o Italo aprovar o desenho. Todos os números são provisórios.
# Cada uma tem três níveis, e o nível dá uma PROPRIEDADE (não alonga a
# encenação): o combo não pode ficar mais lento por ela ter evoluído.

## Marca uma habilidade como peça de combo: sai no chão e no ar, uma vez por
## combo, por um quarto de mana e sem recarga.
static func _piece(data: SkillData, role: StringName, hands_back: bool) -> SkillData:
	data.role = role
	data.airborne = true
	data.once_per_combo = true
	data.cost = PIECE_COST
	data.recharge = 0.0
	data.hands_back = hands_back
	return data


## Junta a forma de chão e a de ar de uma peça de combo.
static func _two_forms(ground: SkillData, air: SkillData) -> SkillData:
	ground.air_form = air
	air.ground_form = ground
	return ground


## A suprema. No Aurélio é uma ultimate à parte (Italo, 2026-12-18: no meio
## do combo ela "ficou perdida"): sai inteira, com a carga, e nenhuma peça
## cancela nela. Para um herói cuja suprema entre no combo: `chains = true`
## e `combo_skip` = batidas de carga a pular.
static func _ultimate(data: SkillData) -> SkillData:
	for version: SkillData in (data.ranks if not data.ranks.is_empty() else [data] as Array[SkillData]):
		version.role = SkillData.ULTIMATE
	return data


## A · Abrir · Contrafogo. Lança um gancho de fogo (uma meia-lua pequena)
## preso à lâmina por uma corrente de brasa; ele atravessa a fila e o
## Aurélio arranca de volta, trazendo quem o gancho tocou para a frente
## dele, em pé e tonto. No ar, traz o inimigo para a altura dele.
## Pesado demais para vir (Colosso, chefe): é o Aurélio que vai até ele.
## Nível 2: quem é puxado chega queimando. Nível 3: o gancho sai para os
## dois lados.
static func _backdraft(level: int) -> SkillData:
	return _two_forms(_backdraft_form(level, false), _backdraft_form(level, true))


static func _backdraft_form(level: int, in_air: bool) -> SkillData:
	var waves: Array[SkillStrike] = []
	for turn: float in ([0.0, 180.0] if level >= 3 else [0.0]):
		var wave := SkillKit.look(SkillKit.bolt(10, 215.0, turn, true, false, &"burn" if level >= 2 else &"",
			0.0, 22.0, 580.0), &"fire_backdraft")
		wave.knockback = 0.0
		wave.sound = &"fire_dash" if is_zero_approx(turn) else &""
		var draw := Displacement.make(Displacement.Kind.PULL, 560.0, 0.6, Displacement.MEDIUM)
		draw.gap = 26.0
		draw.follow_height = in_air
		draw.stun = 0.7
		wave.displace = draw
		waves.append(wave)
	var beat := SkillKit.beat(BACKDRAFT_AIR if in_air else BACKDRAFT, Vector3(0.07, 0.10, 0.30), 0.0, waves)
	var text: String = [
		"Lança um gancho de fogo na corrente de brasa e arranca de volta: quem ele tocou vem para a frente dele.",
		"O gancho puxa quem ele tocou, e quem é puxado chega queimando.",
		"O gancho sai para os dois lados e traz todo mundo, queimando, para a frente dele.",
	][level - 1]
	var skill := SkillKit.skill(&"backdraft", 1, "Contrafogo", text, [beat])
	return _piece(SkillKit.ignite(skill), SkillData.OPEN, true)


## S · Emendar · Passo de Cinza. Ele se desfaz em cinza, reaparece colado no
## último inimigo que acertou e já sobe um corte que relança (pega até quem
## está caído). Os golpes de "uma vez por combo" voltam. Sem alvo no combo,
## é só um passo curto com o corte que sobe. Não pesa no limite do ar.
## Nível 2: o corte tira do chão até quem está caído. Nível 3: vale duas
## vezes por combo.
static func _ash_step(level: int) -> SkillData:
	return _two_forms(_ash_step_form(level, false), _ash_step_form(level, true))


static func _ash_step_form(level: int, in_air: bool) -> SkillData:
	var cut := SkillKit.fell(SkillKit.look(SkillKit.front(14, 14.0, 28.0, 40.0, true), &"fire_ash_fang"),
		250.0 if in_air else 420.0)
	cut.otg = level >= 2
	cut.air_free = true
	var beat := SkillKit.beat(ASH_STEP_AIR if in_air else ASH_STEP, Vector3(0.05, 0.10, 0.20), 70.0, [cut], true)
	if in_air:
		# No ar ele sobe um pouco, junto com quem relançou.
		beat.rise = 70.0
	var text: String = [
		"Some em cinza, reaparece no último inimigo acertado e o relança. Os golpes fortes voltam.",
		"Reaparece no último inimigo acertado e o relança, mesmo que ele esteja caído no chão.",
		"Reaparece no último inimigo acertado e o relança. Vale duas vezes no mesmo combo.",
	][level - 1]
	var skill := SkillKit.skill(&"ash_step", 2, "Passo de Cinza", text, [beat])
	skill.chase = true
	skill.per_combo = 2 if level >= 3 else 1
	return _piece(SkillKit.ignite(skill), SkillData.EXTEND, true)


## D · Fechar · Sete Covas. O número de cortes vem da nota do combo (sem
## nota 2, C 3, B 4, A 5, S 6) e o último crava o alvo no chão e estoura em
## volta: quem apanhou o combo vira a bomba para quem está perto. Da nota A
## os cortes deixam riscos no ar; na S o cenário escurece e ele segura a
## lâmina antes do sétimo. Nota B devolve meia Brasa; A e S, uma inteira.
## Nível 2: o estouro em volta fica maior. Nível 3: libera a versão da nota
## S (antes disso a nota S solta a da nota A).
static func _graves_by_grade(level: int) -> SkillData:
	var versions: Array[SkillData] = []
	var wide := 1.3 if level >= 2 else 1.0
	for grade: int in 5:
		var shown := grade if level >= 3 else mini(grade, 3)
		versions.append(_two_forms(_graves(shown, false, wide), _graves(shown, true, wide)))
	for version: SkillData in versions:
		version.by_grade = versions
	return versions[0]


static func _graves(grade: int, in_air: bool, wide: float = 1.0) -> SkillData:
	const CUT := Vector3(0.04, 0.05, 0.04)
	const DRAW := 0.08
	var cuts: int = [2, 3, 4, 5, 6][grade]
	var scars := grade >= 3
	var hold := 0.45 if grade >= 4 else 0.0
	var cut_time := CUT.x + CUT.y + CUT.z
	# Tempo que o mergulho final do ar leva até o chão (folga para o arrasto).
	var fall := 0.9 if in_air else 0.0
	# No ar a entrada é um corte: a faixa de fogo do avanço é rente ao chão.
	var entry := _hold(SkillKit.look(SkillKit.front(10, 16.0, 18.0, 60.0), &"slash" if in_air else &"fire_comet", 0.14),
		0.14 + 0.08 + CUT.x + 0.04, in_air)
	var beats: Array[AttackData] = [
		SkillKit.beat(AIR if in_air else RUN, Vector3(0.06, 0.14, 0.06), 230.0, [entry]),
	]
	for index: int in cuts:
		var grip := cut_time + 0.04
		if index == cuts - 1:
			grip += (DRAW if scars else 0.16) + (hold + POSE_TAIL if hold > 0.0 else 0.0) + fall
		var look := (&"fire_nick_down" if index % 2 == 0 else &"fire_nick_up") if scars \
			else (&"slash" if index % 2 == 0 else &"rising")
		var strikes: Array[SkillStrike] = [_hold(SkillKit.look(SkillKit.front(9, 18.0, 18.0, 20.0), look), grip, in_air)]
		if scars and not in_air:
			var wait := (cuts - 1 - index) * cut_time + CUT.y + CUT.z + DRAW + ScarFx.BURST
			if hold > 0.0:
				wait += hold + POSE_TAIL
			strikes.append(SkillKit.look(SkillKit.front(0, 16.0 + 11.0 * index, 26.0, 0.0), &"fire_grave", wait))
		var animation := (GRAVE_CUT_AIR_A if index % 2 == 0 else GRAVE_CUT_AIR_B) if in_air \
			else (GRAVE_CUT_A if index % 2 == 0 else GRAVE_CUT_B)
		beats.append(SkillKit.beat(animation, CUT, 0.0 if in_air else 55.0, strikes))
	if hold > 0.0 and not in_air:
		beats.append(_pose(SHEATH, hold, &"blade"))
	# O fecho: crava a lâmina no chão com o alvo embaixo e as covas abrem em
	# fila em volta dele (uma por corte: na nota S são sete).
	var reach: float = [34.0, 34.0, 52.0, 72.0, 100.0][grade] * wide
	var crush := SkillKit.slam(SkillKit.front([26, 30, 36, 42, 50][grade], 22.0, 30.0, 0.0, true), 700.0)
	SkillKit.look(crush, &"none")
	var burst := SkillKit.fell(SkillKit.look(SkillKit.front([8, 10, 16, 24, 36][grade], 24.0, reach, 260.0, true,
		&"burn", 0.07), &"fire_graves"))
	var finish: Array[SkillStrike] = [crush, burst]
	if in_air:
		# No ar: os cortes acontecem no alto, ele desce cravando e o fecho
		# sai no pouso.
		beats.append(SkillKit.tune(SkillKit.beat(&"attack_down_air", Vector3(0.05, 0.10, 0.0), 0.0, []),
			{&"rise": -660.0, &"land_strike": true}))
		beats.append(SkillKit.beat(PLUNGE, Vector3(0.0, 0.08, 0.42), 0.0, finish, true))
	else:
		beats.append(SkillKit.beat(GRAVE_END, Vector3(DRAW if scars else 0.14, 0.12, 0.42), 30.0, finish, true))
	var text: String = [
		"Dois cortes e um último que crava o alvo e estoura em volta. Rende mais quanto maior a nota do combo.",
		"Três cortes e um último que crava o alvo e estoura em volta.",
		"Quatro cortes; o último crava o alvo e o chão estoura em volta.",
		"Cinco riscos que ficam no ar; o último crava o alvo e estoura todos.",
		"Seis riscos no ar; ele segura a lâmina e o sétimo corte estoura todos de uma vez.",
	][grade]
	var skill := _set_ablaze(SkillKit.ignite(SkillKit.skill(&"seven_graves", 3, "Sete Covas", text, beats)))
	skill.ember_gain = [0.0, 0.0, 0.5, 1.0, 1.0][grade]
	_piece(skill, SkillData.FINISH, false)
	return SkillKit.stage(skill, 0.45 if grade >= 4 and not in_air else 0.0)


## Acerto que segura o alvo na frente do herói por [param time] s. No ar o
## alvo vem para a altura dele e desce junto no mergulho final.
static func _hold(strike: SkillStrike, time: float, in_air: bool) -> SkillStrike:
	SkillKit.carry(strike, time, Displacement.MEDIUM, in_air)
	strike.displace.level = in_air
	strike.air_free = true
	return strike


# O elemento do Aurélio é o fogo: nas três primeiras a lâmina acende e os
# cortes, o giro e os riscos saem em chamas ([method SkillKit.ignite]); a IV
# já é fogo do começo ao fim.
# As quatro habilidades sobem de tom: a I é um corte seco, a II já tem
# desfecho, a III é uma coreografia e a IV para a arena para acontecer.
# Cada uma tem três níveis: o 3 é a encenação completa, o 1 e o 2 terminam
# antes ou têm menos efeito.

## I · Corte de Passagem. Nível 1: um avanço e um corte. Nível 2: dois
## cortes. Nível 3: os cortes deixam um X no ar que estoura logo depois.
static func _passing_cut(level: int) -> SkillData:
	# O avanço leva junto quem ele pega no caminho (os menores).
	# Visual: a faixa de fogo do cometa presa ao herói durante o avanço
	# (Vfx "fire_comet"; no pixel, o corte de antes).
	var dash := SkillKit.carry(SkillKit.look(SkillKit.front(14, 16.0, 16.0, 120.0), &"fire_comet", 0.16), 0.20)
	dash.sound = &"fire_dash"  # rajada de fogo rasgando o ar no avanço
	var strikes: Array[SkillStrike] = [dash]
	if level >= 2:
		# 2º corte: a fenda abre em leque no corpo de quem foi levado (Vfx "fire_slit").
		strikes.append(SkillKit.look(SkillKit.front(14, 16.0, 16.0, 120.0, false, &"", 0.09), &"fire_slit"))
	if level >= 3:
		# Os dois cortes deixam um X de fogo que estoura junto com o último
		# acerto (Vfx "fire_x"; no liso o X fecha em cima de quem foi cortado).
		strikes.append(SkillKit.look(SkillKit.front(0, 4.0, 24.0, 0.0, false, &"", 0.02), &"fire_x", 0.50))
		strikes.append(SkillKit.look(SkillKit.front(16, 12.0, 26.0, 160.0, true, &"", 0.50), &"none"))
	var text: String = [
		"Avança cortando quem estiver no caminho.",
		"Avança com dois cortes seguidos.",
		"Avança com dois cortes que ficam no ar e estouram em seguida.",
	][level - 1]
	return _set_ablaze(SkillKit.ignite(SkillKit.skill(&"passing_cut", 1, "Corte de Passagem", text, [
		SkillKit.beat(RUN, Vector3(0.10, 0.16, 0.24 if level < 3 else 0.42), 250.0, strikes),
	])), &"singe")


## II · Meia-Lua. Nível 1: um giro com dois acertos. Nível 2: mais um corte
## para cima. Nível 3: ele carrega a lâmina e o corte solta uma onda.
static func _half_moon(level: int) -> SkillData:
	var beats: Array[AttackData] = [
		# Um giro completo do corpo, com dois acertos em volta.
		SkillKit.beat(SPIN, Vector3(0.08, 0.30, 0.10 if level > 1 else 0.24), 30.0, [
			# A lua de fogo acompanha o giro inteiro, fecha num anel em volta
			# dele e deixa chamas no chão (folha do PixelLab, Vfx "fire_halfmoon").
			SkillKit.look(SkillKit.around(18, 34.0, 160.0, false, &"", 0.04), &"fire_halfmoon"),
			SkillKit.look(SkillKit.around(22, 40.0, 200.0, true, &"", 0.18), &"none"),
		], true),
	]
	if level >= 3:
		beats.append(_pose(CHARGE, 0.32, &"blade"))
	if level >= 2:
		var finish: Array[SkillStrike] = [SkillKit.look(SkillKit.front(16 if level == 2 else 10, 18.0, 20.0, 160.0), &"rising")]
		if level >= 3:
			finish.append(SkillKit.look(SkillKit.bolt(24, 190.0, 0.0, true, true, &"", 0.0, 20.0, 340.0), &"wave"))
		beats.append(SkillKit.beat(A3, Vector3(0.12 if level == 2 else 0.08, 0.10, 0.36), 60.0, finish, true))
	var text: String = [
		"Um giro largo que abre espaço em volta.",
		"Um giro largo e um corte para cima.",
		"Um giro largo e uma onda de corte que atravessa a fila.",
	][level - 1]
	return _set_ablaze(SkillKit.ignite(SkillKit.skill(&"half_moon", 2, "Meia-Lua", text, beats)))


## III · Sete Covas. Nível 1: entra correndo, três cortes e o corte final.
## Nível 2: seis cortes que deixam riscos no ar e estouram com o sétimo.
## Nível 3: o cenário escurece e ele segura a lâmina antes de estourar tudo.
static func _seven_graves(level: int) -> SkillData:
	const CUT := Vector3(0.04, 0.05, 0.04)
	const DRAW := 0.08
	var hold := 0.50 if level >= 3 else 0.0
	var cuts := 3 if level == 1 else 6
	var beats: Array[AttackData] = [
		# Quem ele pega na entrada vem junto e fica preso na frente dos cortes.
		SkillKit.beat(RUN, Vector3(0.10, 0.14, 0.08), 260.0, [SkillKit.carry(SkillKit.look(SkillKit.front(10, 16.0, 16.0, 60.0),
			&"fire_comet", 0.14), 0.14 + 0.08 + CUT.x + 0.04)]),
	]
	var cut_time := CUT.x + CUT.y + CUT.z
	for index: int in cuts:
		# Cada corte segura o inimigo na frente até o próximo; o último, até
		# o corte final (que derruba e solta).
		var grip := cut_time + 0.04
		if index == cuts - 1:
			grip += (DRAW if level >= 2 else 0.16) + (hold + POSE_TAIL if hold > 0.0 else 0.0)
		var strikes: Array[SkillStrike] = [
			SkillKit.carry(SkillKit.look(SkillKit.front(9, 18.0, 17.0, 20.0), _grave_cut(level, index)), grip),
		]
		if level >= 2:
			# Cada risco dura até o instante em que o último corte sai.
			var wait := (cuts - 1 - index) * cut_time + CUT.y + CUT.z + DRAW + ScarFx.BURST
			if hold > 0.0:
				wait += hold + POSE_TAIL
			# Risco em brasa que, no estouro, vira uma chama de vela de cova.
			strikes.append(SkillKit.look(SkillKit.front(0, 16.0 + 11.0 * index, 26.0, 0.0), &"fire_grave", wait))
		beats.append(SkillKit.beat(A1 if index % 2 == 0 else A2, CUT, 55.0, strikes))
	if hold > 0.0:
		beats.append(_pose(SHEATH, hold, &"blade"))
	var reach := 30.0 if level == 1 else 62.0
	var finish: Array[SkillStrike] = [SkillKit.fell(SkillKit.front(46, reach * 0.7, reach, 340.0, true))]
	if level >= 2:
		# O 7º corte é o risco longo que atravessa a constelação (no pixel, a lua pesada).
		SkillKit.look(finish[0], &"fire_iaido")
	if level >= 2:
		finish.append(SkillKit.look(SkillKit.front(12, reach * 0.7, reach, 0.0, false, &"", 0.05), &"none"))
	if level >= 3:
		finish.append(SkillKit.look(SkillKit.front(12, reach * 0.7, reach, 0.0, false, &"", 0.10), &"none"))
	beats.append(SkillKit.beat(A3, Vector3(DRAW if level >= 2 else 0.16, 0.12, 0.50), 70.0, finish, true))
	var text: String = [
		"Três cortes rápidos e um último, de cima para baixo.",
		"Seis riscos que ficam no ar e um sétimo corte que estoura todos.",
		"Seis riscos no ar; ele segura a lâmina e o sétimo corte estoura todos de uma vez.",
	][level - 1]
	return SkillKit.stage(_set_ablaze(SkillKit.ignite(SkillKit.skill(&"seven_graves", 3, "Sete Covas", text, beats))),
		0.45 if level >= 3 else 0.0)


## Desenho de cada corte da Sete Covas. Nível 1: a lua de sempre. Nível 2+:
## o corte é o próprio risco que fica no ar (fire_nick: no estilo liso o
## risco da constelação, ver Vfx._grave_constellation; no pixel, a lua).
static func _grave_cut(level: int, index: int) -> StringName:
	if level == 1:
		return &"slash" if index % 2 == 0 else &"rising"
	return &"fire_nick_down" if index % 2 == 0 else &"fire_nick_up"


## IV · Pira da Vila. Nível 1: carrega o fogo, salta e crava a lâmina numa
## coluna de fogo. Nível 2: emenda três giros em chamas cada vez mais
## largos. Nível 3: segura de novo, ergue a espada e a tela inteira arde.
static func _village_pyre(level: int) -> SkillData:
	var beats: Array[AttackData] = [
		# Carga: o fogo vem até ele.
		_pose(CHARGE, 0.90 if level >= 3 else 0.60, &"fire"),
		# Salto e mergulho: ele cai de joelho cravando a lâmina e o chão cospe
		# uma coluna de fogo.
		SkillKit.tune(SkillKit.beat(&"jump", Vector3(0.04, 0.34, 0.0), 40.0, []), {&"rise": 440.0}),
		SkillKit.tune(SkillKit.beat(AIR, Vector3(0.10, 0.10, 0.0), 0.0, []), {&"rise": -620.0, &"land_strike": true}),
		SkillKit.beat(PLUNGE, Vector3(0.03, 0.08, 0.50 if level > 1 else 0.80), 0.0, [
			# A coluna de fogo joga para cima quem está em cima dela.
			SkillKit.fell(SkillKit.look(SkillKit.around(50 if level > 1 else 80, 52.0, 300.0, true, &"burn"), &"eruption"), 340.0),
		], true),
	]
	if level >= 2:
		beats.append_array(_fire_dance())
	if level >= 3:
		# Final: segura, puxa o fogo de volta, ergue a espada e solta tudo.
		beats.append(_pose(CHARGE, 0.70, &"fire"))
		beats.append(SkillKit.beat(FINALE, Vector3(0.05, 0.14, 1.00), 0.0, [
			SkillKit.fell(SkillKit.look(SkillKit.around(110, PYRE_FINALE_REACH, 420.0, true, &"burn"), &"inferno")),
		], true))
	var text: String = [
		"Salta e crava a lâmina: uma coluna de fogo sobe do chão.",
		"Crava a lâmina em fogo e dança três giros em chamas.",
		"A lâmina acende com o fogo que queimou a vila. A tela inteira arde.",
	][level - 1]
	return SkillKit.stage(SkillKit.skill(&"village_pyre", 4, "Pira da Vila", text, beats),
		[0.5, 0.6, 0.7][level - 1], 1.25 if level >= 3 else 1.0)


## Dança da Pira: giro, corte e giro em chamas, cada um mais largo.
## As chamas do chão vão mais longe que o giro: quem só encosta nelas não
## leva o corte, mas pega fogo (1 de dano e a queimadura).
static func _fire_dance() -> Array[AttackData]:
	return [
		SkillKit.beat(SPIN, Vector3(0.06, 0.26, 0.06), 40.0, [
			SkillKit.look(SkillKit.around(26, 48.0, 160.0, false, &"burn", 0.06), &"fire_moon"),
			SkillKit.look(SkillKit.around(1, 60.0, 0.0, false, &"burn", 0.12), &"pyre"),
		]),
		SkillKit.beat(A2, Vector3(0.10, 0.10, 0.16), 40.0, [
			SkillKit.look(SkillKit.around(30, 58.0, 180.0, false, &"burn"), &"fire_moon"),
			SkillKit.look(SkillKit.around(1, 84.0, 0.0, false, &"burn", 0.06), &"pyre"),
		]),
		SkillKit.beat(SPIN, Vector3(0.06, 0.26, 0.10), 40.0, [
			SkillKit.look(SkillKit.around(34, 68.0, 220.0, true, &"burn", 0.06), &"fire_moon"),
			SkillKit.look(SkillKit.around(1, 108.0, 0.0, false, &"burn", 0.12), &"pyre"),
		], true),
	]


## Fogo que queima de verdade (pedido do Italo, 2026-12-09: a II e a III
## tinham que parecer que QUEIMAM): todo acerto com dano deixa o inimigo em
## chamas ([Affliction] "burn", o corpo arde por uns segundos). Chamar depois
## do [method SkillKit.ignite], que já fixou o efeito de cada acerto.
## A I (pedido do Italo, 2026-12-09) usa a chamuscada: [code]&"singe"[/code],
## mais curta e fraca; II e III a queimadura inteira.
static func _set_ablaze(data: SkillData, kind: StringName = &"burn") -> SkillData:
	for beat: AttackData in data.beats:
		for strike: SkillStrike in beat.strikes:
			if strike.damage > 0:
				strike.affliction = kind
	return data


## Segundos que uma pose leva para terminar depois de segurada.
const POSE_TAIL := 0.04


## Batida sem acerto: o herói só segura a pose [param animation] por
## [param hold] segundos, com o efeito de carga [param charge].
static func _pose(animation: StringName, hold: float, charge: StringName = &"") -> AttackData:
	return SkillKit.tune(SkillKit.beat(animation, Vector3(hold, POSE_TAIL * 0.5, POSE_TAIL * 0.5), 0.0, []), {&"charge": charge})
