class_name WandererHero
extends RefCounted
## Aurélio, o Andarilho: quem é e seus talentos. A arma e os golpes ficam na classe
## dele (roster/classes/general.gd): General, a única.
## Lore em docs/02_Herois/O Andarilho.md.


static func build() -> HeroData:
	var hero := HeroData.new()
	hero.id = &"wanderer"
	hero.display_name = "Aurélio"
	hero.epithet = "enterrou a própria vila e seguiu andando"
	hero.glow_color = Color(1.0, 0.58, 0.18)
	hero.classes = [GeneralClass.build()]
	hero.talents = [
		TalentData.make(&"edge", "Lâmina", "Fio Cuidado", "+%s%% de dano em todos os golpes", &"damage_mult", 0.08, [8, 14, 22]),
		TalentData.make(&"finisher", "Lâmina", "Golpe de Misericórdia", "+%s%% de dano no golpe pesado", &"heavy_mult", 0.20, [16, 26], &"edge"),
		TalentData.make(&"blood_price", "Lâmina", "Preço de Sangue", "Recupera %s de vida a cada abate", &"heal_on_kill", 2.0, [24, 36], &"finisher"),
		TalentData.make(&"lungs", "Estrada", "Couro de Estrada", "+%s de vida máxima", &"max_health", 8.0, [8, 14, 22]),
		TalentData.make(&"sidestep", "Estrada", "Passo de Lado", "A esquiva recarrega %s%% mais rápido", &"dodge_haste", 0.15, [16, 26], &"lungs"),
		TalentData.make(&"reflex", "Estrada", "Reflexo de Quem Sobrou", "Esquiva perfeita devolve +%s de mana", &"perfect_mana", 6.0, [24, 36], &"sidestep"),
	]
	return hero
