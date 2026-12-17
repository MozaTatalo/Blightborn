extends SceneTree
## Regras de mana do GDD docs/04_Sistemas/Dano e Defesa.md (Italo, 2026-12-17):
## só os 3 primeiros alvos de um golpe dão mana, e o socorro da habilidade
## (desfazer o último golpe) devolve a vida e tira a mana que esse golpe deu.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/hero_mana_rules.gd

var _frame: int = -1
var _failures: int = 0


func _initialize() -> void:
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	_frame += 1
	var hero := get_first_node_in_group(&"hero")
	if hero == null or _frame < 30:
		return
	physics_frame.disconnect(_on_physics_frame)
	var mana: Node = hero.get("mana")
	mana.set("infinite", false)
	mana.set("god", false)
	var rate := float(hero.get("mana_per_damage"))
	var gain_mult := 1.0 + float(hero.get("stats").call("mana_gain"))

	# Um golpe de peso 18 que pega 8 alvos: só 3 contam.
	mana.set("current", 0.0)
	hero.set("_mana_hits", 0)
	for i in 8:
		hero.call("_gain_swing_mana", 18)
	_expect_near("mana de um golpe em 8 alvos", float(mana.get("current")), 3.0 * 18.0 * rate * gain_mult)

	# Socorro: apanhar e desfazer devolve a vida e tira a mana do golpe.
	var health: Node = hero.get("health")
	health.set("undying", false)
	health.set("current_health", int(health.get("max_health")))
	mana.set("current", 40.0)
	var life_before := int(health.get("current_health"))
	health.call("take_damage", 20, null)
	var gained := float(mana.get("current")) - 40.0
	_expect_true("apanhar dá mana", gained > 0.0)
	hero.call("undo_last_hit")
	_expect_near("socorro devolve a vida", float(health.get("current_health")), float(life_before))
	_expect_near("socorro tira a mana do golpe", float(mana.get("current")), 40.0)

	if _failures == 0:
		print("OK: regras de mana do herói")
	quit(1 if _failures > 0 else 0)


func _expect_near(label: String, got: float, wanted: float) -> void:
	if absf(got - wanted) > 0.01:
		_failures += 1
		printerr("FALHOU: %s: deu %.2f, esperado %.2f" % [label, got, wanted])


func _expect_true(label: String, ok: bool) -> void:
	if not ok:
		_failures += 1
		printerr("FALHOU: %s" % label)
