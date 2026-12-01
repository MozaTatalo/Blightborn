class_name FlayerClass
extends RefCounted
## Andarilho · Esfolador: par de facas de esfola. Rápido e frágil, alcance
## curto; o dano de verdade vem do sangramento que acumula.
## Desenho e orçamento em docs/04_Sistemas/Classes e Habilidades.md.

const A1 := &"attack_1"
const A2 := &"attack_2"
const A3 := &"attack_3"


static func build() -> ClassData:
	var c := ClassData.new()
	c.id = &"flayer"
	c.title = "Esfolador"
	c.weapon = "facas de esfola"
	c.style = "Quatro cortes curtos e muito rápidos. Cada um abre um sangramento."
	c.damage_type = "sangramento"
	c.sheet_path = "res://assets/sprites/heroes/wanderer_daggers"
	c.trail_color = Color(1.0, 0.42, 0.4)
	c.max_health = 85
	c.max_stamina = 110.0
	c.stamina_regen = 38.0
	c.move_speed = 80.0
	c.dodge_stamina_cost = 16.0
	c.reach = 12.0
	c.hit_radius = 11.0
	c.affliction = &"bleed"
	c.ratings = {"dano": 4, "alcance": 1, "ritmo": 5, "defesa": 2, "controle": 3}
	c.combo = [
		HeroData.attack(&"flay_1", A1, 4, Vector3(0.06, 0.06, 0.14), 40.0, 6.0, 40.0, 0.03, 0.12),
		HeroData.attack(&"flay_2", A2, 4, Vector3(0.06, 0.06, 0.14), 40.0, 6.0, 40.0, 0.03, 0.12),
		HeroData.attack(&"flay_3", A1, 5, Vector3(0.07, 0.06, 0.16), 45.0, 7.0, 50.0, 0.04, 0.15),
		HeroData.attack(&"flay_4", A3, 10, Vector3(0.14, 0.08, 0.28), 70.0, 12.0, 160.0, 0.09, 0.4, true),
	]
	c.skills = [
		SkillKit.skill(&"double_gash", 1, "Talho Duplo", "Dois cortes cruzados; cada um deixa a ferida aberta.", [
			SkillKit.beat(A1, Vector3(0.05, 0.06, 0.06), 50.0, [SkillKit.front(11, 13.0, 13.0, 40.0, false, &"bleed")]),
			SkillKit.beat(A2, Vector3(0.04, 0.06, 0.20), 50.0, [SkillKit.front(13, 13.0, 13.0, 60.0, false, &"bleed")]),
		]),
		SkillKit.skill(&"flayer_step", 2, "Passo do Esfolador", "Atravessa os inimigos cortando três vezes.", [
			SkillKit.beat(A1, Vector3(0.08, 0.16, 0.20), 300.0, [
				SkillKit.front(16, 10.0, 16.0, 30.0, false, &"bleed"),
				SkillKit.front(16, 10.0, 16.0, 30.0, false, &"bleed", 0.05),
				SkillKit.front(16, 10.0, 16.0, 30.0, false, &"bleed", 0.10),
			]),
		]),
		SkillKit.skill(&"bloodletting", 3, "Sangria", "Sete facadas num alvo só e uma última, funda.", _flurry(7, 10, false, 26)),
		SkillKit.skill(&"slaughterhouse", 4, "Matadouro", "Gira no meio deles sem parar. Ninguém sai inteiro.", _flurry(8, 13, true, 46)),
	]
	return c


## Rajada de [param count] cortes de [param damage] e um golpe final.
static func _flurry(count: int, damage: int, around: bool, final_damage: int) -> Array[AttackData]:
	var beats: Array[AttackData] = []
	for index: int in count:
		var hit := SkillKit.around(damage, 30.0, 30.0, false, &"bleed") if around else SkillKit.front(damage, 14.0, 15.0, 20.0, false, &"bleed")
		beats.append(SkillKit.beat(A1 if index % 2 == 0 else A2, Vector3(0.03, 0.06, 0.04), 120.0 if around else 30.0, [hit]))
	var last := SkillKit.around(final_damage, 46.0, 300.0, true, &"bleed") if around else SkillKit.front(final_damage, 14.0, 17.0, 200.0, true, &"bleed")
	beats.append(SkillKit.beat(A3, Vector3(0.13, 0.09, 0.45 if around else 0.30), 40.0, [last], true))
	return beats
