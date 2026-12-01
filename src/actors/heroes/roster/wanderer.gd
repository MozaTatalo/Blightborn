class_name WandererHero
extends RefCounted
## O Andarilho: quem é e seus talentos. As armas e os golpes ficam nas quatro
## classes dele (roster/classes): Errante, Esfolador, Coveiro e Batedor.
## Lore em docs/02_Herois/O Andarilho.md.


static func build() -> HeroData:
	var hero := HeroData.new()
	hero.id = &"wanderer"
	hero.display_name = "O Andarilho"
	hero.epithet = "enterrou a própria vila e seguiu andando"
	hero.glow_color = Color(1.0, 0.58, 0.18)
	hero.classes = [ErrantClass.build(), FlayerClass.build(), GravediggerClass.build(), ScoutClass.build()]
	hero.talents = [
		TalentData.make(&"edge", "Lâmina", "Fio Cuidado", "+%s%% de dano em todos os golpes", &"damage_mult", 0.08, [8, 14, 22]),
		TalentData.make(&"finisher", "Lâmina", "Golpe de Misericórdia", "+%s%% de dano no golpe pesado", &"heavy_mult", 0.20, [16, 26], &"edge"),
		TalentData.make(&"blood_price", "Lâmina", "Preço de Sangue", "Recupera %s de vida a cada abate", &"heal_on_kill", 2.0, [24, 36], &"finisher"),
		TalentData.make(&"lungs", "Estrada", "Fôlego de Estrada", "+%s de fôlego máximo", &"max_stamina", 12.0, [8, 14, 22]),
		TalentData.make(&"sidestep", "Estrada", "Passo de Lado", "Esquivar custa %s%% menos fôlego", &"dodge_discount", 0.15, [16, 26], &"lungs"),
		TalentData.make(&"reflex", "Estrada", "Reflexo de Quem Sobrou", "Esquiva perfeita devolve +%s de fôlego", &"perfect_refund", 15.0, [24, 36], &"sidestep"),
	]
	return hero
