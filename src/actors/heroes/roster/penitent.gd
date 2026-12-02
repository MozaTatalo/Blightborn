class_name PenitentHero
extends RefCounted
## A Penitente: quem é e seus talentos. As armas e os golpes ficam nas quatro
## classes dela (roster/classes): Carrasca, Turiferária, Disciplinante e Veladora.
## Lore em docs/02_Herois/A Penitente.md.


static func build() -> HeroData:
	var hero := HeroData.new()
	hero.id = &"penitent"
	hero.display_name = "A Penitente"
	hero.epithet = "abriu a porta do convento para a praga"
	hero.glow_color = Color(1.0, 0.72, 0.3)
	hero.classes = [ExecutionerClass.build(), ThuriferClass.build(), DisciplinantClass.build(), VigilKeeperClass.build()]
	hero.talents = [
		TalentData.make(&"scars", "Penitência", "Cicatrizes", "+%s de vida máxima", &"max_health", 12.0, [8, 14, 22]),
		TalentData.make(&"endure", "Penitência", "Suportar", "+%s s de invulnerabilidade depois de apanhar", &"mercy", 0.25, [16, 26], &"scars"),
		TalentData.make(&"mortify", "Penitência", "Mortificação", "Recupera +%s de vida ao limpar uma onda", &"wave_heal", 6.0, [24, 36], &"endure"),
		TalentData.make(&"weight", "Fé Morta", "Peso do Malho", "+%s%% de dano em todos os golpes", &"damage_mult", 0.10, [8, 14, 22]),
		TalentData.make(&"shatter", "Fé Morta", "Quebrar", "+%s%% de empurrão nos golpes", &"knockback_mult", 0.25, [16, 26], &"weight"),
		TalentData.make(&"tithe", "Fé Morta", "Dízimo das Cinzas", "+%s%% de cinzas recolhidas", &"ash_mult", 0.15, [24, 36], &"shatter"),
	]
	return hero
