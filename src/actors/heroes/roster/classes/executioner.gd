class_name ExecutionerClass
extends RefCounted
## Penitente · Carrasca: malho de duas mãos. A classe de origem: a mais lenta
## e a que mais aguenta; cada golpe é um compromisso.
## Desenho e orçamento em docs/04_Sistemas/Classes e Habilidades.md.

const A1 := &"attack_1"
const A2 := &"attack_2"
const A3 := &"attack_3"


static func build() -> ClassData:
	var c := ClassData.new()
	c.id = &"executioner"
	c.title = "Carrasca"
	c.weapon = "malho de duas mãos"
	c.style = "Lenta e pesada, muita vida. Cada golpe é um compromisso."
	c.damage_type = "contundente"
	c.sheet_path = "res://assets/sprites/heroes/penitent"
	c.trail_color = Color(1.0, 0.5, 0.28)
	c.max_health = 135
	c.max_stamina = 90.0
	c.stamina_regen = 28.0
	c.move_speed = 90.0
	c.dodge_stamina_cost = 28.0
	c.reach = 19.0
	c.hit_radius = 15.0
	c.ratings = {"dano": 5, "alcance": 2, "ritmo": 1, "defesa": 5, "controle": 2}
	c.combo = [
		HeroData.attack(&"crush_1", A1, 14, Vector3(0.18, 0.09, 0.32), 35.0, 13.0, 150.0, 0.08, 0.35),
		HeroData.attack(&"crush_2", A2, 16, Vector3(0.20, 0.09, 0.36), 40.0, 14.0, 170.0, 0.09, 0.4),
		HeroData.attack(&"slam", A3, 30, Vector3(0.34, 0.12, 0.50), 70.0, 22.0, 300.0, 0.15, 0.7, true),
	]
	c.skills = [
		SkillKit.skill(&"sentence", 1, "Sentença", "O malho desce de uma vez só.", [
			SkillKit.beat(A3, Vector3(0.22, 0.10, 0.34), 50.0, [SkillKit.front(28, 20.0, 20.0, 300.0, true)], true),
		]),
		SkillKit.skill(&"breaking_wheel", 2, "Roda do Suplício", "Dois giros completos com o malho estendido.", [
			SkillKit.beat(A1, Vector3(0.16, 0.12, 0.08), 20.0, [SkillKit.around(26, 38.0, 200.0, true)], true),
			SkillKit.beat(A2, Vector3(0.08, 0.12, 0.34), 20.0, [SkillKit.around(32, 40.0, 280.0, true)], true),
		]),
		SkillKit.skill(&"martyrdom", 3, "Martírio", "Investe de ombro e termina esmagando.", [
			SkillKit.beat(A1, Vector3(0.20, 0.22, 0.10), 250.0, [SkillKit.front(20, 14.0, 18.0, 120.0, true), SkillKit.front(20, 14.0, 18.0, 120.0, true, &"", 0.10)], true),
			SkillKit.beat(A3, Vector3(0.14, 0.12, 0.44), 40.0, [SkillKit.front(64, 22.0, 30.0, 420.0, true)], true),
		]),
		SkillKit.skill(&"last_judgment", 4, "Juízo Final", "Três marteladas. A última abre o chão em brasa.", [
			SkillKit.beat(A3, Vector3(0.34, 0.10, 0.12), 30.0, [SkillKit.front(45, 22.0, 32.0, 200.0, true, &"burn")], true),
			SkillKit.beat(A3, Vector3(0.18, 0.10, 0.12), 30.0, [SkillKit.front(50, 24.0, 40.0, 240.0, true, &"burn")], true),
			SkillKit.beat(A3, Vector3(0.20, 0.12, 0.60), 0.0, [SkillKit.around(75, 76.0, 440.0, true, &"burn")], true),
		]),
	]
	return c
