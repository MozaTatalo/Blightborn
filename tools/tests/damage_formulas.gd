extends SceneTree
## Confere as fórmulas de dano e defesa do GDD docs/04_Sistemas/Dano e Defesa.md
## (critérios de aceite marcados [auto]): dano do golpe por nível e Brasa,
## crítico, Defesa com piso de 1, atributos do nível 80, introdução e Modo Deus.
##
## Uso: godot --headless -s tools/tests/damage_formulas.gd

var _failures: int = 0


func _initialize() -> void:
	var stats_script: GDScript = load("res://src/systems/progression/hero_stats.gd")
	var health_script: GDScript = load("res://src/components/health_component.gd")

	# Dano do golpe do herói: peso × (Poder ÷ 10) × (1 + 0,10 × brasas).
	var lv1: Object = stats_script.new()
	lv1.call("add_level", 1)
	_expect("pesado no nível 1", roundi(18 * float(lv1.call("attack_scale"))), 18)
	var lv10: Object = stats_script.new()
	lv10.call("add_level", 10)
	_expect("pesado no nível 10 com 1 brasa", roundi(18 * float(lv10.call("attack_scale")) * 1.1), 38)

	# Nível 80 sem equipamento.
	var lv80: Object = stats_script.new()
	lv80.call("add_level", 80)
	_expect("Poder no nível 80", roundi(float(lv80.call("value", &"attack_power"))), 89)
	_expect("Defesa no nível 80", roundi(float(lv80.call("value", &"defense"))), 79)
	_expect("vida extra no nível 80", roundi(float(lv80.call("value", &"max_health"))), 395)

	# Defesa: máx(arred(dano × 100 ÷ (100 + Defesa)), 1).
	_expect("Defesa 0, golpe de 41", _damage_taken(health_script, 1.0, 41), 41)
	_expect("Defesa 100, golpe de 41", _damage_taken(health_script, 100.0 / 200.0, 41), 21)
	_expect("Defesa 10000, golpe de 1", _damage_taken(health_script, 100.0 / 10100.0, 1), 1)
	var negative: Object = stats_script.new()
	negative.call("add", &"defense", -50.0)
	_expect_true("Defesa negativa vale 0", is_equal_approx(float(negative.call("damage_taken_mult")), 1.0))

	# Crítico.
	_expect("chance 0 nunca dá crítico", _crit_tiers(stats_script, 0.0).max(), 0)
	var always_one := _crit_tiers(stats_script, 1.0)
	_expect_true("chance 1,0 sempre 1º nível", always_one.min() == 1 and always_one.max() == 1)
	var always_three := _crit_tiers(stats_script, 3.5)
	_expect_true("chance 3,5 sempre 3º nível", always_three.min() == 3 and always_three.max() == 3)
	_expect("3º nível com +100% em golpe de 10", int(stats_script.call("crit_amount", 10, 3, 1.0)), 80)
	var capped: Object = stats_script.new()
	capped.call("add", &"crit_damage", 5.0)
	_expect_true("bônus do crítico com teto de +100%", is_equal_approx(float(capped.call("crit_damage")), 1.0))
	# Todo crítico soma pelo menos 1 por nível (Italo, 2026-12-17).
	_expect("crítico de 1º nível com +5% no corte de 8", int(stats_script.call("crit_amount", 8, 1, 0.05)), 9)
	_expect("crítico de 3º nível com +5% no corte de 8", int(stats_script.call("crit_amount", 8, 3, 0.05)), 11)

	# Introdução (vida para em 1) e Modo Deus (vida não desce, o sinal sai).
	var intro: Node = health_script.new()
	intro.set("max_health", 30)
	intro.set("current_health", 30)
	intro.set("floor_one", true)
	intro.call("take_damage", 500)
	_expect("introdução segura a vida em 1", int(intro.get("current_health")), 1)
	intro.free()
	var god: Node = health_script.new()
	god.set("max_health", 30)
	god.set("current_health", 30)
	god.set("undying", true)
	var signalled := [0]
	god.connect(&"damaged", func(amount: int, _source: Node) -> void: signalled[0] = amount)
	god.call("take_damage", 12)
	_expect("Modo Deus não perde vida", int(god.get("current_health")), 30)
	_expect("Modo Deus ainda avisa o dano", signalled[0], 12)
	god.free()

	if _failures == 0:
		print("OK: fórmulas de dano e defesa")
	quit(1 if _failures > 0 else 0)


func _damage_taken(health_script: GDScript, mult: float, amount: int) -> int:
	var health: Node = health_script.new()
	health.set("max_health", 1000)
	health.set("current_health", 1000)
	health.set("damage_taken_mult", mult)
	health.call("take_damage", amount)
	var taken := 1000 - int(health.get("current_health"))
	health.free()
	return taken


func _crit_tiers(stats_script: GDScript, chance: float) -> Array[int]:
	var tiers: Array[int] = []
	for i in 1000:
		tiers.append(int(stats_script.call("roll_crit", chance)))
	return tiers


func _expect(label: String, got: int, wanted: int) -> void:
	if got != wanted:
		_failures += 1
		printerr("FALHOU: %s: deu %d, esperado %d" % [label, got, wanted])


func _expect_true(label: String, ok: bool) -> void:
	if not ok:
		_failures += 1
		printerr("FALHOU: %s" % label)
