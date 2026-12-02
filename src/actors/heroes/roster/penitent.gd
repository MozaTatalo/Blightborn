class_name PenitentHero
extends RefCounted
## A Penitente: quem é e os nós da árvore dela. As armas e os golpes ficam nas quatro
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
		TalentData.make(&"scars", "Penitência", "Cicatrizes", "+%s de vida máxima", &"max_health", 12.0, 5, 2),
		TalentData.make(&"endure", "Penitência", "Suportar", "+%s s sem levar dano depois de apanhar", &"mercy", 0.25, 2, 6, &"scars"),
		TalentData.make(&"mortify", "Penitência", "Mortificação", "Recupera %s de vida a cada abate", &"heal_on_kill", 2.0, 2, 10, &"endure"),
		TalentData.make(&"weight", "Fé Morta", "Peso do Malho", "+%s%% de dano em todos os golpes", &"damage_mult", 0.06, 5, 2),
		TalentData.make(&"shatter", "Fé Morta", "Quebrar", "+%s%% de empurrão nos golpes", &"knockback_mult", 0.25, 2, 6, &"weight"),
		TalentData.make(&"tithe", "Fé Morta", "Dízimo das Cinzas", "+%s%% de cinzas recolhidas", &"ash_mult", 0.15, 2, 10, &"shatter"),
		TalentData.make(&"censer", "Brasa", "Brasa Guardada", "+%s%% de mana ganha", &"mana_gain", 0.10, 3, 3),
		TalentData.make(&"fervor", "Brasa", "Fervor", "+%s%% de dano nas habilidades", &"skill_mult", 0.06, 5, 5),
		TalentData.make(&"litany", "Brasa", "Ladainha", "Habilidades recarregam %s%% mais rápido", &"cooldown_discount", 0.06, 3, 9, &"censer"),
	]
	return hero
