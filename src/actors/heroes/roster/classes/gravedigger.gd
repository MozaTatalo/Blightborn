class_name GravediggerClass
extends RefCounted
## Andarilho · Coveiro: a pá com que enterrou a vila. Lento e pesado, golpes
## largos que quebram a postura e jogam longe.
## Desenho e orçamento em docs/04_Sistemas/Classes e Habilidades.md.

const A1 := &"attack_1"
const A2 := &"attack_2"
const A3 := &"attack_3"


static func build() -> ClassData:
	var c := ClassData.new()
	c.id = &"gravedigger"
	c.title = "Coveiro"
	c.weapon = "pá de cova"
	c.style = "Golpes largos e lentos que derrubam. Errar custa caro."
	c.damage_type = "contundente"
	c.sheet_path = "res://assets/sprites/heroes/wanderer_shovel"
	c.trail_color = Color(0.92, 0.8, 0.58)
	c.max_health = 120
	c.max_stamina = 90.0
	c.stamina_regen = 28.0
	c.move_speed = 62.0
	c.dodge_stamina_cost = 26.0
	c.reach = 22.0
	c.hit_radius = 17.0
	c.ratings = {"dano": 4, "alcance": 3, "ritmo": 1, "defesa": 4, "controle": 3}
	c.combo = [
		HeroData.attack(&"dig_1", A1, 13, Vector3(0.20, 0.09, 0.34), 35.0, 13.0, 160.0, 0.08, 0.35),
		HeroData.attack(&"dig_2", A2, 15, Vector3(0.22, 0.09, 0.38), 40.0, 14.0, 190.0, 0.09, 0.4, true),
		HeroData.attack(&"bury", A3, 30, Vector3(0.36, 0.12, 0.52), 70.0, 22.0, 320.0, 0.15, 0.7, true),
	]
	c.skills = [
		SkillKit.skill(&"lime_shovel", 1, "Pá de Cal", "Um golpe de lado que arremessa o que acertar.", [
			SkillKit.beat(A1, Vector3(0.18, 0.10, 0.30), 50.0, [SkillKit.front(26, 22.0, 22.0, 280.0, true)], true),
		]),
		SkillKit.skill(&"shallow_grave", 2, "Cova Rasa", "Crava a pá no chão: o tremor derruba quem está em volta.", [
			SkillKit.beat(A3, Vector3(0.30, 0.12, 0.40), 0.0, [SkillKit.around(50, 44.0, 340.0, true)], true),
		]),
		SkillKit.skill(&"six_feet", 3, "Sete Palmos", "Salta para a frente e desce com o peso todo.", [
			SkillKit.beat(A3, Vector3(0.26, 0.16, 0.44), 240.0, [SkillKit.front(82, 24.0, 34.0, 400.0, true, &"", 0.14)], true),
		]),
		SkillKit.skill(&"mass_burial", 4, "Enterro Coletivo", "Três pancadas no chão, cada uma mais larga que a anterior.", [
			SkillKit.beat(A3, Vector3(0.30, 0.10, 0.14), 0.0, [SkillKit.around(40, 40.0, 200.0, true)], true),
			SkillKit.beat(A3, Vector3(0.16, 0.10, 0.14), 0.0, [SkillKit.around(50, 58.0, 260.0, true)], true),
			SkillKit.beat(A3, Vector3(0.16, 0.12, 0.55), 0.0, [SkillKit.around(70, 80.0, 420.0, true)], true),
		]),
	]
	return c
