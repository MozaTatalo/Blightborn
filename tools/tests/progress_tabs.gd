extends SceneTree
## Confere a evolução em três abas (Habilidades, Golpes, Atributos): todo nó
## mora numa aba conhecida; os quatro golpes (lado, ↑+Z, ↓+Z, mergulho)
## nascem trancados e se liberam com um grau só, todos pelo mesmo custo; a
## Defesa abate o dano recebido e nunca zera o golpe.
##
## Uso: godot --headless -s tools/tests/progress_tabs.gd

var _failures: int = 0


func _initialize() -> void:
	var roster: GDScript = load("res://src/actors/heroes/roster/hero_roster.gd")
	var talent_script: GDScript = load("res://src/actors/heroes/data/talent_data.gd")
	var stats_script: GDScript = load("res://src/systems/progression/hero_stats.gd")
	var loadout_script: GDScript = load("res://src/actors/heroes/data/hero_loadout.gd")
	var hero_data: RefCounted = roster.call("find", &"wanderer")
	var hero_class: RefCounted = hero_data.get("classes")[0]
	var tabs: Array = talent_script.get_script_constant_map()["TABS"]

	var per_tab := {}
	var unlocks: Array = []
	for node: RefCounted in hero_data.call("tree", hero_class):
		_check(node.get("tab") in tabs, "nó %s sem aba" % node.get("id"))
		per_tab[node.get("tab")] = int(per_tab.get(node.get("tab"), 0)) + 1
		_check(node.get("levels").size() == node.get("costs").size() and node.call("max_rank") > 0, "graus de %s" % node.get("id"))
		if node.get("directional") != &"":
			unlocks.append(node)
	for tab: StringName in tabs:
		_check(int(per_tab.get(tab, 0)) >= 4, "aba %s com poucos nós" % tab)
	_check(unlocks.size() == 4, "deviam ser 4 golpes para liberar, são %d" % unlocks.size())
	for node: RefCounted in unlocks:
		_check(node.call("max_rank") == 1, "%s devia ter um grau só" % node.get("id"))
		_check(node.get("costs") == unlocks[0].get("costs") and node.get("levels") == unlocks[0].get("levels"), "%s com custo diferente" % node.get("id"))

	var bare: RefCounted = stats_script.call("compute", hero_data, loadout_script.new())
	for stat: StringName in [&"unlock_side", &"unlock_rising", &"unlock_stab", &"unlock_dive"]:
		_check(is_zero_approx(bare.call("value", stat)), "%s devia nascer trancado" % stat)
	_check(is_equal_approx(bare.call("damage_taken_mult"), 1.0), "defesa sem graus")

	var loadout: RefCounted = loadout_script.new()
	loadout.get("ranks").merge({&"move_dive": 1, &"guard": 10, &"hide": 10, &"edge": 10})
	var grown: RefCounted = stats_script.call("compute", hero_data, loadout)
	_check(is_equal_approx(grown.call("value", &"unlock_dive"), 1.0), "mergulho liberado")
	_check(is_zero_approx(grown.call("value", &"unlock_side")), "o de lado segue trancado")
	_check(is_equal_approx(grown.call("damage_taken_mult"), 0.7), "defesa 10 graus = -30%")
	_check(is_equal_approx(grown.call("value", &"max_health"), 100.0), "vida 10 graus = +100")
	_check(is_equal_approx(grown.call("value", &"damage_mult"), 0.4), "ataque 10 graus = +40%")

	var health: Node = load("res://src/components/health_component.gd").new()
	health.set("max_health", 100)
	health.call("_ready")
	health.set("damage_taken_mult", 0.7)
	health.call("take_damage", 10)
	health.call("take_damage", 1)
	_check(health.get("current_health") == 92, "defesa no dano: sobrou %d" % health.get("current_health"))
	health.free()

	print("abas de evolução: %s" % ("tudo certo" if _failures == 0 else "%d falhas" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FALHA ", what)
