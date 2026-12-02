class_name DisciplinantClass
extends RefCounted
## Penitente · Disciplinante: o flagelo da penitência. A mais rápida das
## quatro, alcance longo e fino; sangra o alvo e não aguenta troca de golpes.
## Desenho e orçamento em docs/04_Sistemas/Classes e Habilidades.md.

const A1 := &"attack_1"
const A2 := &"attack_2"
const A3 := &"attack_3"


static func build() -> ClassData:
	var c := ClassData.new()
	c.id = &"disciplinant"
	c.title = "Disciplinante"
	c.weapon = "flagelo de ganchos"
	c.style = "Chicotadas rápidas e longas que abrem feridas. Pouca defesa."
	c.damage_type = "sangramento"
	c.sheet_path = "res://assets/sprites/heroes/penitent_scourge"
	c.trail_color = Color(1.0, 0.36, 0.34)
	c.max_health = 110
	c.max_stamina = 100.0
	c.stamina_regen = 34.0
	c.move_speed = 102.0
	c.dodge_stamina_cost = 22.0
	c.reach = 28.0
	c.hit_radius = 11.0
	c.affliction = &"bleed"
	c.ratings = {"dano": 3, "alcance": 4, "ritmo": 4, "defesa": 2, "controle": 2}
	c.combo = [
		HeroData.attack(&"lash_1", A1, 6, Vector3(0.10, 0.07, 0.20), 25.0, 7.0, 50.0, 0.03, 0.15),
		HeroData.attack(&"lash_2", A2, 6, Vector3(0.10, 0.07, 0.20), 25.0, 7.0, 50.0, 0.03, 0.15),
		HeroData.attack(&"lash_3", A1, 7, Vector3(0.11, 0.07, 0.22), 30.0, 8.0, 60.0, 0.04, 0.18),
		HeroData.attack(&"lash_4", A3, 14, Vector3(0.20, 0.09, 0.36), 50.0, 14.0, 190.0, 0.10, 0.45, true),
	]
	c.skills = [
		SkillKit.skill(&"discipline", 1, "Disciplina", "Uma chicotada reta, três vezes mais longa que o golpe comum.", [
			SkillKit.beat(A1, Vector3(0.10, 0.08, 0.24), 0.0, [
				SkillKit.front(24, 18.0, 13.0, 60.0, false, &"bleed"), SkillKit.front(24, 44.0, 13.0, 60.0, false, &"bleed", 0.03),
				SkillKit.front(24, 70.0, 13.0, 60.0, false, &"bleed", 0.06),
			]),
		]),
		SkillKit.skill(&"three_knots", 2, "Três Nós", "Três tiras abertas em leque e um estalo que joga longe.", [
			SkillKit.beat(A2, Vector3(0.12, 0.08, 0.10), 0.0, [_knot(-32.0), _knot(0.0), _knot(32.0)]),
			SkillKit.beat(A1, Vector3(0.06, 0.08, 0.30), 0.0, [SkillKit.front(34, 30.0, 26.0, 280.0, true, &"bleed")], true),
		]),
		SkillKit.skill(&"via_dolorosa", 3, "Via Dolorosa", "Atravessa a fileira açoitando e fecha com um giro.", [
			SkillKit.beat(A1, Vector3(0.10, 0.16, 0.08), 280.0, [
				SkillKit.front(18, 12.0, 18.0, 30.0, false, &"bleed"), SkillKit.front(18, 12.0, 18.0, 30.0, false, &"bleed", 0.05),
				SkillKit.front(18, 12.0, 18.0, 30.0, false, &"bleed", 0.10),
			]),
			SkillKit.beat(A2, Vector3(0.06, 0.10, 0.34), 0.0, [SkillKit.around(44, 44.0, 260.0, true, &"bleed")], true),
		]),
		SkillKit.skill(&"passion", 4, "Paixão", "Oito açoites em roda, sem pausa, e o último arranca tudo.", _passion()),
	]
	return c


static func _knot(spread: float) -> SkillStrike:
	var hit := SkillKit.front(18, 34.0, 18.0, 70.0, false, &"bleed")
	hit.spread = spread
	return hit


static func _passion() -> Array[AttackData]:
	var beats: Array[AttackData] = []
	for index: int in 8:
		beats.append(SkillKit.beat(A1 if index % 2 == 0 else A2, Vector3(0.03, 0.07, 0.03), 0.0, [SkillKit.around(14, 52.0, 20.0, false, &"bleed")]))
	beats.append(SkillKit.beat(A3, Vector3(0.14, 0.10, 0.50), 0.0, [SkillKit.around(50, 64.0, 380.0, true, &"bleed")], true))
	return beats
