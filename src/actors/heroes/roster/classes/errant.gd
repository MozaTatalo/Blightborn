class_name ErrantClass
extends RefCounted
## Andarilho · Errante: espada longa. A classe de origem, sem ponto fraco e
## sem ponto forte: corta, esquiva e emenda.
## Desenho e orçamento em docs/04_Sistemas/Classes e Habilidades.md.

const A1 := &"attack_1"
const A2 := &"attack_2"
const A3 := &"attack_3"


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
	c.skills = [
		SkillKit.skill(&"passing_cut", 1, "Corte de Passagem", "Avança cortando quem estiver no caminho.", [
			SkillKit.beat(A1, Vector3(0.10, 0.14, 0.22), 230.0, [SkillKit.front(14, 16.0, 16.0, 120.0), SkillKit.front(14, 16.0, 16.0, 120.0, false, &"", 0.08)]),
		]),
		SkillKit.skill(&"half_moon", 2, "Meia-Lua", "Dois giros largos que abrem espaço em volta.", [
			SkillKit.beat(A2, Vector3(0.14, 0.10, 0.10), 30.0, [SkillKit.around(24, 34.0, 180.0)]),
			SkillKit.beat(A1, Vector3(0.06, 0.10, 0.26), 30.0, [SkillKit.look(SkillKit.around(30, 38.0, 240.0, true), &"moon")], true),
		]),
		SkillKit.skill(&"seven_graves", 3, "Sete Covas", "Seis cortes rápidos e um último, de cima para baixo.", _seven_graves()),
		SkillKit.skill(&"village_pyre", 4, "Pira da Vila", "A lâmina acende com o fogo que queimou a vila. Tudo em volta arde.", [
			SkillKit.beat(A3, Vector3(0.30, 0.12, 0.20), 0.0, [SkillKit.around(60, 48.0, 260.0, true, &"burn")], true),
			SkillKit.beat(A3, Vector3(0.14, 0.12, 0.50), 0.0, [SkillKit.around(90, 72.0, 380.0, true, &"burn")], true),
		]),
	]
	return c


static func _seven_graves() -> Array[AttackData]:
	var beats: Array[AttackData] = []
	for index: int in 6:
		beats.append(SkillKit.beat(A1 if index % 2 == 0 else A2, Vector3(0.05, 0.06, 0.05), 40.0, [SkillKit.look(SkillKit.front(11, 18.0, 17.0, 40.0), &"slash" if index % 2 == 0 else &"rising")]))
	beats.append(SkillKit.beat(A3, Vector3(0.16, 0.10, 0.36), 90.0, [SkillKit.front(36, 20.0, 22.0, 320.0, true)], true))
	return beats
