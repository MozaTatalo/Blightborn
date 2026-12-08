class_name TrainingMenu
extends ListMenu
## Quadro do Pátio de Treino: troca o nível de cada habilidade da classe em
## uso, de graça e só enquanto durar o treino. Confirmar numa linha passa
## para o nível seguinte e, depois do último, volta ao 1.
## As últimas linhas são de teste: mexem no nível do herói de verdade, para
## experimentar a árvore sem precisar matar centenas de inimigos.

const LEVEL_UP := &"test:level_up"
const LEVEL_RESET := &"test:level_reset"
const ASHES := &"test:ashes"
const GEAR := &"test:gear"
## Quantos níveis a linha de teste sobe de uma vez.
const LEVEL_STEP := 5
const ASHES_STEP := 200


func _build() -> void:
	var hero_data := HeroRoster.find(Profile.selected_hero)
	var hero_class := hero_data.find_class(Profile.selected_class(hero_data.id))
	title = "TREINO  ·  %s" % hero_class.title.to_upper()
	subtitle = "aqui nada custa: sem mana, sem recarga, tudo no nível máximo"
	add_header("Confirmar troca o nível da habilidade")
	for skill: SkillData in hero_class.skills:
		var level := Profile.skill_level(hero_data.id, hero_class.id, skill)
		var marks := "●".repeat(level) + "○".repeat(skill.max_level() - level)
		add_row(skill.id, "%s  %s  %s" % [skill.tier_name(), skill.title, marks], skill.at_level(level).description,
			"nível %d de %d" % [level, skill.max_level()], skill.max_level() <= 1)
	var hero_level := HeroProgress.level(hero_data.id)
	add_header("Teste (vale fora do treino)")
	add_row(LEVEL_UP, "Subir %d níveis" % LEVEL_STEP, "Para experimentar a árvore na santa do Refúgio.",
		"nível %d" % hero_level, hero_level >= LevelCurve.MAX_LEVEL)
	add_row(ASHES, "Ganhar %d cinzas" % ASHES_STEP, "Para pagar os nós da árvore.", "%d cinzas" % Profile.ashes)
	add_row(GEAR, "Ganhar equipamento de teste", "Três peças provisórias para vestir pelo inventário (%s)." % Controls.key(&"inventory"))
	add_row(LEVEL_RESET, "Voltar ao nível 1", "Zera o nível e a árvore deste herói.", "", hero_level <= 1)


func _choose(row: Dictionary) -> void:
	var hero_data := HeroRoster.find(Profile.selected_hero)
	var hero_class := hero_data.find_class(Profile.selected_class(hero_data.id))
	match row["id"]:
		LEVEL_UP:
			HeroProgress.set_level(hero_data.id, HeroProgress.level(hero_data.id) + LEVEL_STEP)
		ASHES:
			Profile.add_ashes(ASHES_STEP)
			Net.request({"do": "debug_ashes", "amount": ASHES_STEP})
		GEAR:
			Profile.add_test_gear()
		LEVEL_RESET:
			HeroProgress.reset(hero_data.id)
	if String(row["id"]).begins_with("test:"):
		Sfx.play(&"ui_confirm", -10.0)
		refresh()
		return
	for skill: SkillData in hero_class.skills:
		if skill.id == row["id"]:
			var level := Profile.skill_level(hero_data.id, hero_class.id, skill)
			Profile.set_practice_level(hero_data.id, hero_class.id, skill, level % skill.max_level() + 1)
			Sfx.play(&"ui_confirm", -10.0)
			refresh()
