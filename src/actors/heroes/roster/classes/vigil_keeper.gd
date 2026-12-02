class_name VigilKeeperClass
extends RefCounted
## Penitente · Veladora: círio processional. Luta de longe com chamas votivas
## lentas e fortes; tem uma só ferramenta para sair de um cerco.
## Desenho e orçamento em docs/04_Sistemas/Classes e Habilidades.md.

const A1 := &"attack_1"
const A2 := &"attack_2"
const A3 := &"attack_3"


static func build() -> ClassData:
	var c := ClassData.new()
	c.id = &"vigil_keeper"
	c.title = "Veladora"
	c.weapon = "círio processional"
	c.style = "Chamas votivas de longe, lentas e fortes. Ruim de perto."
	c.damage_type = "fogo"
	c.sheet_path = "res://assets/sprites/heroes/penitent_candle"
	c.trail_color = Color(1.0, 0.8, 0.4)
	c.max_health = 105
	c.max_stamina = 95.0
	c.stamina_regen = 30.0
	c.move_speed = 90.0
	c.dodge_stamina_cost = 24.0
	c.ranged = true
	c.ratings = {"dano": 3, "alcance": 5, "ritmo": 2, "defesa": 2, "controle": 3}
	c.combo = [
		SkillKit.shot(&"flame_1", A1, Vector3(0.18, 0.06, 0.30), 10.0, [SkillKit.bolt(9, 140.0, 0.0, false, false, &"", 0.0, 7.0, 260.0)]),
		SkillKit.shot(&"flame_2", A2, Vector3(0.18, 0.06, 0.30), 10.0, [SkillKit.bolt(9, 140.0, 0.0, false, false, &"", 0.0, 7.0, 260.0)]),
		SkillKit.shot(&"flame_3", A3, Vector3(0.32, 0.07, 0.46), 16.0, [SkillKit.bolt(17, 150.0, 0.0, false, true, &"burn", 0.0, 9.0, 260.0)], true),
	]
	c.skills = [
		SkillKit.skill(&"votive_flame", 1, "Chama Votiva", "Uma chama grande que queima o primeiro que tocar.", [
			SkillKit.beat(A1, Vector3(0.16, 0.06, 0.26), 0.0, [SkillKit.bolt(22, 170.0, 0.0, false, true, &"burn", 0.0, 9.0, 280.0)], true),
		]),
		SkillKit.skill(&"candle_ring", 2, "Círculo de Velas", "Bate o círio no chão: um anel de fogo empurra todos para longe.", [
			SkillKit.beat(A3, Vector3(0.24, 0.12, 0.36), 0.0, [SkillKit.around(42, 50.0, 400.0, true, &"burn")], true),
		]),
		SkillKit.skill(&"procession", 3, "Procissão", "Três chamas lentas, uma atrás da outra, que atravessam a fileira.", [
			SkillKit.beat(A1, Vector3(0.12, 0.06, 0.14), 0.0, [_slow_flame()], true),
			SkillKit.beat(A2, Vector3(0.12, 0.06, 0.14), 0.0, [_slow_flame()], true),
			SkillKit.beat(A3, Vector3(0.12, 0.06, 0.34), 0.0, [_slow_flame()], true),
		]),
		SkillKit.skill(&"vigil_of_the_dead", 4, "Vigília dos Mortos", "Acende as velas de todos que ela deixou morrer. O fogo sai para todo lado.", [
			SkillKit.beat(A3, Vector3(0.34, 0.40, 0.50), 0.0, _nova(), true),
		]),
	]
	return c


static func _slow_flame() -> SkillStrike:
	return SkillKit.bolt(30, 180.0, 0.0, true, true, &"burn", 0.0, 11.0, 200.0)


static func _nova() -> Array[SkillStrike]:
	var strikes: Array[SkillStrike] = [SkillKit.around(40, 36.0, 300.0, true, &"burn")]
	for wave: int in 2:
		for index: int in 8:
			strikes.append(SkillKit.bolt(55, 160.0, 45.0 * float(index) + 22.5 * float(wave), true, wave == 0, &"burn", 0.05 + 0.28 * float(wave), 12.0, 230.0))
	return strikes
