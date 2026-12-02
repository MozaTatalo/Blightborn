class_name ThuriferClass
extends RefCounted
## Penitente · Turiferária: turíbulo de guerra na corrente. Golpes em arco
## largo que queimam; controla o espaço em volta dela.
## Desenho e orçamento em docs/04_Sistemas/Classes e Habilidades.md.

const A1 := &"attack_1"
const A2 := &"attack_2"
const A3 := &"attack_3"


static func build() -> ClassData:
	var c := ClassData.new()
	c.id = &"thurifer"
	c.title = "Turiferária"
	c.weapon = "turíbulo de guerra"
	c.style = "Arcos largos de brasa. Queima vários de uma vez, sem pressa."
	c.damage_type = "fogo"
	c.sheet_path = "res://assets/sprites/heroes/penitent_censer"
	c.trail_color = Color(1.0, 0.62, 0.22)
	c.max_health = 120
	c.max_stamina = 95.0
	c.stamina_regen = 30.0
	c.move_speed = 93.0
	c.dodge_stamina_cost = 26.0
	c.reach = 22.0
	c.hit_radius = 18.0
	c.affliction = &"burn"
	c.ratings = {"dano": 3, "alcance": 3, "ritmo": 2, "defesa": 4, "controle": 3}
	c.combo = [
		HeroData.attack(&"swing_1", A1, 10, Vector3(0.16, 0.10, 0.30), 30.0, 11.0, 110.0, 0.06, 0.25),
		HeroData.attack(&"swing_2", A2, 11, Vector3(0.18, 0.10, 0.32), 30.0, 12.0, 120.0, 0.06, 0.3),
		HeroData.attack(&"censer_drop", A3, 20, Vector3(0.30, 0.12, 0.46), 55.0, 18.0, 240.0, 0.12, 0.55, true),
	]
	c.skills = [
		SkillKit.skill(&"bitter_incense", 1, "Incenso Amargo", "Um giro de brasa que põe fogo em quem está perto.", [
			SkillKit.beat(A1, Vector3(0.14, 0.12, 0.28), 0.0, [SkillKit.around(20, 36.0, 120.0, false, &"burn")]),
		]),
		SkillKit.skill(&"live_coal", 2, "Brasa Viva", "Arremessa o turíbulo: ele atravessa e estoura lá na frente.", [
			SkillKit.beat(A3, Vector3(0.20, 0.08, 0.50), 0.0, [
				SkillKit.bolt(22, 110.0, 0.0, true, true, &"burn", 0.0, 12.0, 220.0),
				SkillKit.front(30, 110.0, 34.0, 220.0, true, &"burn", 0.5),
			], true),
		]),
		SkillKit.skill(&"litany", 3, "Ladainha", "Avança girando o turíbulo quatro vezes e solta no fim.", _litany()),
		SkillKit.skill(&"auto_da_fe", 4, "Auto de Fé", "Uma fogueira que cresce em volta dela, pulso a pulso.", [
			SkillKit.beat(A3, Vector3(0.36, 0.62, 0.50), 0.0, _pyre(), true),
		]),
	]
	return c


static func _litany() -> Array[AttackData]:
	var beats: Array[AttackData] = []
	for index: int in 4:
		beats.append(SkillKit.beat(A1 if index % 2 == 0 else A2, Vector3(0.06, 0.14, 0.04), 70.0, [SkillKit.around(22, 40.0, 90.0, false, &"burn")]))
	beats.append(SkillKit.beat(A3, Vector3(0.12, 0.10, 0.36), 0.0, [SkillKit.around(20, 46.0, 300.0, true)], true))
	return beats


static func _pyre() -> Array[SkillStrike]:
	var strikes: Array[SkillStrike] = []
	for index: int in 6:
		strikes.append(SkillKit.around(25, 40.0 + 8.0 * float(index), 60.0 if index < 5 else 400.0, index == 5, &"burn", 0.11 * float(index)))
	return strikes
