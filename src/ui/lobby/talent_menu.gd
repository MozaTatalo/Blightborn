extends ListMenu
## Árvore de talentos do herói escolhido, aos pés da santa. Cada nível custa
## cinzas; o segundo e o terceiro talento de cada ramo exigem o anterior.
## A última linha troca para a página das habilidades da classe em uso: cada
## uma sobe até o nível 3, e cada nível deixa a encenação mais completa.

## Prefixo do id das linhas que são habilidade, não talento.
const SKILL_ROW := "skill:"
## Id da linha que troca de página.
const PAGE_ROW := "page"

## Falso = votos (talentos); verdadeiro = habilidades.
var _skills_page: bool = false


func _build() -> void:
	var hero_data := HeroRoster.find(Profile.selected_hero)
	title = "VOTOS  ·  %s" % hero_data.display_name.to_upper()
	subtitle = "cinzas guardadas: %d" % Profile.ashes
	if _skills_page:
		_build_skills(hero_data)
		return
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
	add_row(PAGE_ROW, "Habilidades  ›", "Subir o nível das quatro habilidades da classe em uso.")


## Página das habilidades: uma linha por habilidade, com o nível e o preço.
func _build_skills(hero_data: HeroData) -> void:
	var hero_class := hero_data.find_class(Profile.selected_class(hero_data.id))
	title = "HABILIDADES  ·  %s" % hero_class.title.to_upper()
	add_header("Cada nível deixa o golpe mais completo")
	for skill: SkillData in hero_class.skills:
		var level := Profile.skill_level(hero_data.id, hero_class.id, skill)
		var price := skill.level_cost(level)
		var marks := "●".repeat(level) + "○".repeat(skill.max_level() - level)
		add_row(SKILL_ROW + String(skill.id), "%s  %s  %s" % [skill.tier_name(), skill.title, marks],
			skill.at_level(mini(level + 1, skill.max_level())).description,
			"%d cinzas" % price if price >= 0 else "completo", price < 0 or not Profile.can_afford(price))
	add_row(PAGE_ROW, "‹  Votos", "Voltar aos talentos do herói.")


func _choose(row: Dictionary) -> void:
	var hero_data := HeroRoster.find(Profile.selected_hero)
	if String(row["id"]) == PAGE_ROW:
		_skills_page = not _skills_page
		refresh()
		selected = _first_selectable()
		return
	if String(row["id"]).begins_with(SKILL_ROW):
		var hero_class := hero_data.find_class(Profile.selected_class(hero_data.id))
		for skill: SkillData in hero_class.skills:
			if SKILL_ROW + String(skill.id) == String(row["id"]) and Profile.buy_skill_level(hero_data.id, hero_class.id, skill):
				Sfx.play(&"bell", -8.0)
				refresh()
		return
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
