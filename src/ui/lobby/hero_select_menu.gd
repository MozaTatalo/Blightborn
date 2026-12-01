extends ListMenu
## Escolha de herói, junto à fogueira. Escolhido o herói, abre a escolha da
## classe dele ([ClassSelectMenu]); é ela que confirma e recarrega o Refúgio.

## Menu de classe que abre em seguida.
@export var class_menu: ListMenu


func _build() -> void:
	title = "QUEM ATRAVESSA A BRECHA"
	subtitle = "só um vai. os outros esperam junto ao fogo"
	for hero_data: HeroData in HeroRoster.all():
		var current := hero_data.id == Profile.selected_hero
		var hero_class := hero_data.find_class(Profile.selected_class(hero_data.id))
		add_row(hero_data.id,
			"%s%s  ·  %s" % [hero_data.display_name, "  (aqui)" if current else "", hero_data.epithet],
			"%s, %s. %s" % [hero_class.title, hero_class.weapon, hero_class.style],
			"%d classes" % hero_data.classes.size())


func _choose(row: Dictionary) -> void:
	var hero_id: StringName = row["id"]
	Sfx.play(&"step", -6.0)
	await close()
	if class_menu:
		class_menu.set(&"hero_id", hero_id)
		class_menu.open()
