class_name SpeakerCatalog
extends RefCounted
## Quem pode falar numa caixa de diálogo: nome e cor de cada um.
##
## O id é o mesmo do retrato em [PortraitCatalog]. Heróis vêm do
## [HeroRoster]; NPCs e criaturas são listados aqui.

const DEFAULT_COLOR := Color(0.82, 0.78, 0.70)
const OTHERS := {
	&"collector": {"name": "Abigail", "color": Color(0.45, 0.72, 0.68)},
	&"tobias": {"name": "Tobias", "color": Color(0.85, 0.55, 0.32)},
	&"matias": {"name": "Matias", "color": Color(0.72, 0.42, 0.48)},
	&"husk": {"name": "Carcaça", "color": Color(0.75, 0.9, 0.35)},
}


static func display_name(id: StringName) -> String:
	if OTHERS.has(id):
		return OTHERS[id]["name"]
	var hero := _hero(id)
	return hero.display_name if hero else String(id)


static func color(id: StringName) -> Color:
	if OTHERS.has(id):
		return OTHERS[id]["color"]
	var hero := _hero(id)
	return hero.glow_color if hero else DEFAULT_COLOR


static func _hero(id: StringName) -> HeroData:
	for hero: HeroData in HeroRoster.all():
		if hero.id == id:
			return hero
	return null
