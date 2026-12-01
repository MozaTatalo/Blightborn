class_name PenitentHero
extends RefCounted
## A Penitente: malho de duas mãos, lenta, aguenta e devolve em dobro.
## Lore em docs/02_Herois/A Penitente.md.


static func build() -> HeroData:
	var hero := HeroData.new()
	hero.id = &"penitent"
	hero.display_name = "A Penitente"
	hero.epithet = "abriu a porta do convento para a praga"
	hero.style = "Malho lento e pesado, muita vida. Cada golpe é um compromisso."
	hero.sheet_path = "res://assets/sprites/heroes/penitent"
	hero.trail_color = Color(1.0, 0.5, 0.28)
	hero.glow_color = Color(1.0, 0.72, 0.3)
	hero.max_health = 135
	hero.max_stamina = 90.0
	hero.stamina_regen = 28.0
	hero.move_speed = 60.0
	hero.dodge_stamina_cost = 28.0
	hero.reach = 19.0
	hero.hit_radius = 15.0
	hero.combo = [
		HeroData.attack(&"crush_1", &"attack_1", 14, Vector3(0.18, 0.09, 0.32), 35.0, 13.0, 150.0, 0.08, 0.35),
		HeroData.attack(&"crush_2", &"attack_2", 16, Vector3(0.20, 0.09, 0.36), 40.0, 14.0, 170.0, 0.09, 0.4),
		HeroData.attack(&"slam", &"attack_3", 30, Vector3(0.34, 0.12, 0.50), 70.0, 22.0, 300.0, 0.15, 0.7, true),
	]
	hero.talents = [
		TalentData.make(&"scars", "Penitência", "Cicatrizes", "+%s de vida máxima", &"max_health", 12.0, [8, 14, 22]),
		TalentData.make(&"endure", "Penitência", "Suportar", "+%s s de invulnerabilidade depois de apanhar", &"mercy", 0.25, [16, 26], &"scars"),
		TalentData.make(&"mortify", "Penitência", "Mortificação", "Recupera +%s de vida ao limpar uma onda", &"wave_heal", 6.0, [24, 36], &"endure"),
		TalentData.make(&"weight", "Fé Morta", "Peso do Malho", "+%s%% de dano em todos os golpes", &"damage_mult", 0.10, [8, 14, 22]),
		TalentData.make(&"shatter", "Fé Morta", "Quebrar", "+%s%% de empurrão nos golpes", &"knockback_mult", 0.25, [16, 26], &"weight"),
		TalentData.make(&"tithe", "Fé Morta", "Dízimo das Cinzas", "+%s%% de cinzas recolhidas", &"ash_mult", 0.15, [24, 36], &"shatter"),
	]
	return hero
