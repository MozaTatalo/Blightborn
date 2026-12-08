extends SceneTree
## Confere a evolução: a árvore em duas abas (Habilidades, Golpes) só
## destrava; os quatro golpes (lado, ↑+Z, ↓+Z, mergulho) nascem trancados e
## se liberam com um grau só, todos pelo mesmo custo. E os nove atributos
## (docs/04_Sistemas/Atributos do Heroi.md): o que o nível dá, a Defesa em
## número, o crítico em três níveis, os tetos.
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
	_check(tabs.size() == 2, "a árvore devia ter 2 abas")
	for tab: StringName in tabs:
		_check(int(per_tab.get(tab, 0)) >= 4, "aba %s com poucos nós" % tab)
	var allowed := [&"skill_level", &"signature_slots", &"combo_finisher", &"double_jump",
		&"unlock_side", &"unlock_rising", &"unlock_stab", &"unlock_dive"]
	for node: RefCounted in hero_data.get("talents"):
		_check(node.get("stat") in allowed, "nó %s dá atributo (%s): a árvore só destrava" % [node.get("id"), node.get("stat")])
	_check(unlocks.size() == 4, "deviam ser 4 golpes para liberar, são %d" % unlocks.size())
	for node: RefCounted in unlocks:
		_check(node.call("max_rank") == 1, "%s devia ter um grau só" % node.get("id"))
		_check(node.get("costs") == unlocks[0].get("costs") and node.get("levels") == unlocks[0].get("levels"), "%s com custo diferente" % node.get("id"))

	var bare: RefCounted = stats_script.call("compute", hero_data, loadout_script.new())
	for stat: StringName in [&"unlock_side", &"unlock_rising", &"unlock_stab", &"unlock_dive"]:
		_check(is_zero_approx(bare.call("value", stat)), "%s devia nascer trancado" % stat)
	# Nível 1: Ataque e Especial 10, Defesa 0, crítico 0% com bônus +5%.
	_check(is_equal_approx(bare.call("value", &"attack_power"), 10.0), "ataque no nível 1")
	_check(is_equal_approx(bare.call("value", &"special_power"), 10.0), "especial no nível 1")
	_check(is_equal_approx(bare.call("damage_taken_mult"), 1.0), "defesa 0 no nível 1")
	_check(is_zero_approx(bare.call("crit_chance")), "crítico nasce em 0%")
	_check(is_equal_approx(bare.call("crit_damage"), 0.05), "dano crítico nasce em +5%")
	_check(is_equal_approx(bare.call("attack_scale"), 1.0), "peso escondido: nível 1 = dano da ficha")

	var loadout: RefCounted = loadout_script.new()
	loadout.set("level", 11)
	loadout.get("ranks").merge({&"move_dive": 1})
	var grown: RefCounted = stats_script.call("compute", hero_data, loadout)
	_check(is_equal_approx(grown.call("value", &"unlock_dive"), 1.0), "mergulho liberado")
	_check(is_zero_approx(grown.call("value", &"unlock_side")), "o de lado segue trancado")
	_check(is_equal_approx(grown.call("value", &"max_health"), 50.0), "nível 11 = +50 de vida")
	_check(is_equal_approx(grown.call("value", &"attack_power"), 20.0), "nível 11 = ataque 20")
	_check(is_equal_approx(grown.call("value", &"defense"), 10.0), "nível 11 = defesa 10")
	_check(is_zero_approx(grown.call("value", &"mana_gain")), "mana não sobe por nível")

	# Defesa: dano × 100 / (100 + Defesa).
	var tough: RefCounted = stats_script.new()
	tough.call("add", &"defense", 100.0)
	_check(is_equal_approx(tough.call("damage_taken_mult"), 0.5), "100 de defesa = metade")
	# Tetos: dano crítico +100%, mana +100%, cooldown 100% (= 2x), recuperação 1%/s.
	var capped: RefCounted = stats_script.new()
	for stat: StringName in [&"crit_damage", &"mana_gain", &"cooldown", &"regen"]:
		capped.call("add", stat, 5.0)
	capped.call("add", &"crit_chance", 2.5)
	_check(is_equal_approx(capped.call("crit_damage"), 1.0), "teto do dano crítico")
	_check(is_equal_approx(capped.call("mana_gain"), 1.0), "teto do ganho de mana")
	_check(is_equal_approx(capped.call("cooldown_divisor"), 2.0), "cooldown 100% = recarga 2x mais rápida")
	_check(is_equal_approx(capped.call("regen"), 0.01), "teto da recuperação")
	_check(is_equal_approx(capped.call("crit_chance"), 2.5), "crítico sem teto")
	# Crítico em níveis: 100% = sempre o 1º; 250% = sempre o 2º e 50% de 3º.
	var tiers := {}
	for i: int in 400:
		var tier: int = stats_script.call("roll_crit", 2.5)
		tiers[tier] = int(tiers.get(tier, 0)) + 1
	_check(tiers.keys().all(func(t: int) -> bool: return t == 2 or t == 3), "250%% só dá 2º ou 3º nível: %s" % tiers)
	_check(int(tiers.get(3, 0)) > 120 and int(tiers.get(3, 0)) < 280, "metade de 3º nível: %s" % tiers)
	_check(stats_script.call("roll_crit", 1.0) == 1, "100% = sempre crítico")
	_check(stats_script.call("roll_crit", 0.0) == 0, "0% = nunca")
	_check(stats_script.call("roll_crit", 9.0) == 3, "o nível para no 3º")
	_check(stats_script.call("crit_amount", 10, 1, 1.0) == 20, "crítico com +100% = 2x")
	_check(stats_script.call("crit_amount", 10, 3, 1.0) == 80, "3º nível com +100% = 8x")
	_check(stats_script.call("crit_amount", 10, 0, 1.0) == 10, "sem crítico")

	var health: Node = load("res://src/components/health_component.gd").new()
	health.set("max_health", 100)
	health.call("_ready")
	health.set("damage_taken_mult", 0.5)
	health.call("take_damage", 10)
	health.call("take_damage", 1)
	_check(health.get("current_health") < 100 and health.get("current_health") >= 93, "defesa no dano: sobrou %d" % health.get("current_health"))
	health.free()

	print("evolução e atributos: %s" % ("tudo certo" if _failures == 0 else "%d falhas" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FALHA ", what)
