extends ListMenu
## Escolha de herói, junto à fogueira. Escolhido o herói, abre a escolha da
## classe dele ([ClassSelectMenu]); é ela que confirma e recarrega o Refúgio.
## Herói de classe única pula essa escolha e já troca.

## Menu de classe que abre em seguida.
@export var class_menu: ListMenu

## O que recarrega a cena depois da troca (o Refúgio; no acampamento, a sala).
var reload: Callable = func() -> void: SceneFlow.go_to_lobby()


func _build() -> void:
	title = "QUEM ATRAVESSA A BRECHA"
	subtitle = "só um vai. os outros esperam junto ao fogo"
	for hero_data: HeroData in HeroRoster.all():
		var current := hero_data.id == Profile.selected_hero
		var hero_class := hero_data.find_class(Profile.selected_class(hero_data.id))
		add_row(hero_data.id,
			"%s%s  ·  %s" % [hero_data.display_name, "  (aqui)" if current else "", hero_data.epithet],
			"%s, %s. %s" % [hero_class.title, hero_class.weapon, hero_class.style],
			"%d classes" % hero_data.classes.size() if hero_data.classes.size() > 1 else "")


func _choose(row: Dictionary) -> void:
	var hero_id: StringName = row["id"]
	Sfx.play(&"ui_confirm", -6.0)
	await close()
	var hero_data := HeroRoster.find(hero_id)
	if hero_data.classes.size() == 1:
		if hero_id != Profile.selected_hero:
			Profile.select_hero(hero_id)
			Profile.select_class(hero_id, hero_data.classes[0].id)
			Sfx.play(&"ui_confirm", -8.0)
			reload.call()
		return
	if class_menu:
		class_menu.set(&"hero_id", hero_id)
		class_menu.set(&"reload", reload)
		class_menu.open()
