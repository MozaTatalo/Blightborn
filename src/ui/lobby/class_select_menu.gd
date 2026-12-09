class_name ClassSelectMenu
extends ListMenu
## Escolha da classe (arma e jeito de lutar) do herói [member hero_id].
##
## As classes do herói estão sempre liberadas e valem o mesmo: a nota de cada
## eixo aparece abaixo da lista (a soma é igual), ao lado das quatro
## habilidades da classe sob o cursor. Confirmar troca herói e classe e
## recarrega o Refúgio.

## Herói cujas classes aparecem (o menu de heróis preenche antes de abrir).
var hero_id: StringName = &""


## O que recarrega a cena depois da troca (o Refúgio; no acampamento, a sala).
var reload: Callable = func() -> void: SceneFlow.go_to_lobby()


func _build() -> void:
	var hero_data := HeroRoster.find(hero_id if hero_id != &"" else Profile.selected_hero)
	hero_id = hero_data.id
	title = "COM QUE ARMA"
	subtitle = "%s · quatro jeitos de lutar. nenhum é melhor: muda o que você paga" % hero_data.display_name
	var current := Profile.selected_class(hero_id)
	for hero_class: ClassData in hero_data.classes:
		var in_use := hero_id == Profile.selected_hero and hero_data.find_class(current) == hero_class
		add_row(hero_class.id,
			"%s%s  ·  %s" % [hero_class.title, "  (em uso)" if in_use else "", hero_class.weapon],
			hero_class.style,
			"%s  ·  vida %d" % [hero_class.damage_type, hero_class.max_health])


func _draw() -> void:
	super()
	if selected < 0 or selected >= rows.size():
		return
	var hero_class := HeroRoster.find(hero_id).find_class(rows[selected]["id"])
	var panel := Rect2(((size - PANEL_SIZE) * 0.5).round(), PANEL_SIZE)
	var left := panel.position.x + 14.0
	var top := panel.position.y + ROWS_TOP + ROW_HEIGHT * rows.size() + 8.0
	draw_line(Vector2(left, top - 4.0), Vector2(panel.end.x - 14.0, top - 4.0), BORDER)
	# Notas por eixo: cinco marcas, cheias até a nota.
	var y := top + 9.0
	for axis: String in hero_class.ratings:
		_text(axis, Vector2(left, y), 60.0, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
		for pip: int in 5:
			var filled: bool = pip < hero_class.ratings[axis]
			draw_rect(Rect2(left + 48.0 + pip * 7.0, y - 6.0, 5.0, 5.0), EMBER if filled else Color(TEXT_OFF, 0.5))
		y += 11.0
	# As quatro habilidades, do degrau I ao IV.
	var skills_left := left + 100.0
	var skills_width := panel.end.x - 14.0 - skills_left
	y = top + 9.0
	for skill: SkillData in hero_class.skills:
		_text("%s  %s" % [skill.tier_name(), skill.title], Vector2(skills_left, y), skills_width, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER)
		_text(skill.description, Vector2(skills_left + 12.0, y + 9.0), skills_width - 12.0, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
		y += 21.0


func _choose(row: Dictionary) -> void:
	var class_id: StringName = row["id"]
	var same := hero_id == Profile.selected_hero and HeroRoster.find(hero_id).find_class(Profile.selected_class(hero_id)).id == class_id
	close()
	if same:
		return
	Profile.select_hero(hero_id)
	Profile.select_class(hero_id, class_id)
	Sfx.play(&"ui_confirm", -8.0)
	reload.call()
