extends ListMenu
## Árvore de talentos do herói escolhido, aos pés da santa. Cada nível custa
## cinzas; o segundo e o terceiro talento de cada ramo exigem o anterior.


func _build() -> void:
	var hero_data := HeroRoster.find(Profile.selected_hero)
	title = "VOTOS  ·  %s" % hero_data.display_name.to_upper()
	subtitle = "cinzas guardadas: %d" % Profile.ashes
	var branch := ""
	for talent: TalentData in hero_data.talents:
		if talent.branch != branch:
			branch = talent.branch
			add_header(branch)
		var rank := Profile.talent_rank(hero_data.id, talent.id)
		var cost := Profile.talent_cost(hero_data.id, talent)
		var unlocked := Profile.talent_unlocked(hero_data.id, talent)
		var right := "completo"
		if not unlocked:
			right = "exige %s" % hero_data.find_talent(talent.requires).title
		elif cost >= 0:
			right = "%d cinzas" % cost
		var pips := "●".repeat(rank) + "○".repeat(talent.max_rank() - rank)
		add_row(talent.id, "%s  %s" % [talent.title, pips], talent.description % _amount_text(talent), right,
			cost < 0 or not unlocked or not Profile.can_afford(cost))


func _choose(row: Dictionary) -> void:
	var hero_data := HeroRoster.find(Profile.selected_hero)
	if Profile.buy_talent(hero_data.id, hero_data.find_talent(row["id"])):
		Sfx.play(&"bell", -8.0)
		refresh()


## Valor por nível como o jogador lê (frações viram porcentagem).
static func _amount_text(talent: TalentData) -> String:
	if talent.description.contains("%%"):
		return str(roundi(talent.amount * 100.0))
	if is_equal_approx(talent.amount, roundf(talent.amount)):
		return str(roundi(talent.amount))
	return ("%.2f" % talent.amount).replace(".", ",")
