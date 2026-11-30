class_name HeroRoster
extends RefCounted
## Lista dos heróis jogáveis. Herói novo = script em roster/ + uma linha aqui.

static var _heroes: Array[HeroData] = []


static func all() -> Array[HeroData]:
	if _heroes.is_empty():
		_heroes = [WandererHero.build(), PenitentHero.build()]
	return _heroes


## Ficha do herói [param hero_id]; se não existir, devolve o primeiro.
static func find(hero_id: StringName) -> HeroData:
	for hero: HeroData in all():
		if hero.id == hero_id:
			return hero
	return all()[0]
