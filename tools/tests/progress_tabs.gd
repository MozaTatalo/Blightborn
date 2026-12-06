extends SceneTree
## Confere a evolução em três abas: todo nó mora numa aba conhecida, o combo
## do Z tem quatro golpes sem precisar de nó, os golpes direcionais nascem
## trancados e sobem de dano por grau, e a Defesa abate o dano recebido.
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
	for node: RefCounted in hero_data.call("tree", hero_class):
		_check(node.get("tab") in tabs, "nó %s sem aba" % node.get("id"))
		per_tab[node.get("tab")] = int(per_tab.get(node.get("tab"), 0)) + 1
		_check(node.get("levels").size() == node.get("costs").size() and node.call("max_rank") > 0, "graus de %s" % node.get("id"))
	for tab: StringName in tabs:
		_check(int(per_tab.get(tab, 0)) >= 4, "aba %s com poucos nós" % tab)
	_check(hero_class.get("combo").size() == 4, "o combo do Z devia ter 4 golpes")

	# Sem graus: nada de golpe direcional nem de defesa.
	var bare: RefCounted = stats_script.call("compute", hero_data, loadout_script.new())
	for key: StringName in [&"side", &"up", &"down"]:
		_check(bare.call("directional_rank", key) == 0, "%s devia nascer trancado" % key)
	_check(is_equal_approx(bare.call("damage_taken_mult"), 1.0), "defesa sem graus")

	# Com graus: liberado, dano por grau a mais, defesa e vida.
	var loadout: RefCounted = loadout_script.new()
	loadout.get("ranks").merge({&"dir_side": 1, &"dir_up": 3, &"guard": 10, &"hide": 10, &"edge": 10})
	var grown: RefCounted = stats_script.call("compute", hero_data, loadout)
	_check(grown.call("directional_rank", &"side") == 1 and is_zero_approx(grown.call("directional_bonus", &"side")), "grau 1 só libera")
	_check(is_equal_approx(grown.call("directional_bonus", &"up"), 0.30), "dois graus a mais = +30%")
	_check(grown.call("directional_rank", &"down") == 0, "o de baixo segue trancado")
	_check(is_equal_approx(grown.call("damage_taken_mult"), 0.7), "defesa 10 graus = -30%")
	_check(is_equal_approx(grown.call("value", &"max_health"), 100.0), "vida 10 graus = +100")
	_check(is_equal_approx(grown.call("value", &"damage_mult"), 0.4), "ataque 10 graus = +40%")

	# A vida aplica a defesa e nunca zera o golpe.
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
