extends ListMenu
## Escolha de herói, junto à fogueira. Trocar recarrega o Refúgio com o
## herói escolhido.


func _build() -> void:
	title = "QUEM ATRAVESSA A BRECHA"
	subtitle = "só um vai. os outros esperam junto ao fogo"
	for hero_data: HeroData in HeroRoster.all():
		var current := hero_data.id == Profile.selected_hero
		add_row(hero_data.id,
			"%s%s  ·  %s" % [hero_data.display_name, "  (aqui)" if current else "", hero_data.epithet],
			hero_data.style,
			"vida %d  fôlego %d" % [hero_data.max_health, int(hero_data.max_stamina)])


func _choose(row: Dictionary) -> void:
	var hero_id: StringName = row["id"]
	if hero_id == Profile.selected_hero:
		close()
		return
	Profile.select_hero(hero_id)
	Sfx.play(&"bell", -8.0)
	close()
	SceneFlow.go_to_lobby()
