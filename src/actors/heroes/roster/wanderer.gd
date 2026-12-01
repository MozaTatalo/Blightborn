class_name WandererHero
extends RefCounted
## O Andarilho: espada longa, equilíbrio entre golpe e esquiva.
## Lore em docs/02_Herois/O Andarilho.md.


static func build() -> HeroData:
	var hero := HeroData.new()
	hero.id = &"wanderer"
	hero.display_name = "O Andarilho"
	hero.epithet = "enterrou a própria vila e seguiu andando"
	hero.style = "Espada rápida, esquiva barata. Vive de não ser atingido."
	hero.sheet_path = "res://assets/sprites/heroes/wanderer"
	hero.trail_color = Color(0.82, 0.9, 1.0)
	hero.glow_color = Color(1.0, 0.58, 0.18)
	hero.combo = [
		HeroData.attack(&"slash_1", &"attack_1", 8, Vector3(0.10, 0.08, 0.22), 45.0, 8.0, 80.0, 0.05, 0.2),
		HeroData.attack(&"slash_2", &"attack_2", 10, Vector3(0.12, 0.08, 0.26), 50.0, 9.0, 95.0, 0.06, 0.25),
		HeroData.attack(&"heavy", &"attack_3", 18, Vector3(0.22, 0.10, 0.40), 85.0, 16.0, 210.0, 0.12, 0.55, true),
	]
	hero.talents = [
		TalentData.make(&"edge", "Lâmina", "Fio Cuidado", "+%s%% de dano em todos os golpes", &"damage_mult", 0.08, [8, 14, 22]),
		TalentData.make(&"finisher", "Lâmina", "Golpe de Misericórdia", "+%s%% de dano no golpe pesado", &"heavy_mult", 0.20, [16, 26], &"edge"),
		TalentData.make(&"blood_price", "Lâmina", "Preço de Sangue", "Recupera %s de vida a cada abate", &"heal_on_kill", 2.0, [24, 36], &"finisher"),
		TalentData.make(&"lungs", "Estrada", "Fôlego de Estrada", "+%s de fôlego máximo", &"max_stamina", 12.0, [8, 14, 22]),
		TalentData.make(&"sidestep", "Estrada", "Passo de Lado", "Esquivar custa %s%% menos fôlego", &"dodge_discount", 0.15, [16, 26], &"lungs"),
		TalentData.make(&"reflex", "Estrada", "Reflexo de Quem Sobrou", "Esquiva perfeita devolve +%s de fôlego", &"perfect_refund", 15.0, [24, 36], &"sidestep"),
	]
	return hero
