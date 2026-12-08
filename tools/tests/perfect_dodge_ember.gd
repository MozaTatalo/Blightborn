extends SceneTree
## Confere que a esquiva perfeita do Aurélio dá meia brasa na casa da vez:
## 1) brasa vazia + esquiva perfeita = 0,5; 2) com 1 queimada, a meia brasa
## vai para a 2ª casa (uma de cada vez); 3) só uma vez por esquiva;
## 4) fora da esquiva, nada.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/perfect_dodge_ember.gd

var _frame: int = -1
var _hero: Node
var _results: Array = []


func _initialize() -> void:
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _evade() -> void:
	_hero.get("hurtbox").emit_signal(&"hit_evaded", null)


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero != null and not _hero.get(&"moves_free"):
		# As 3 casas da Brasa vêm da árvore: o teste libera todas.
		_hero.set(&"moves_free", true)
	if _hero == null:
		return
	_frame += 1
	root.get_node("GameFeel").set("muted", true)
	var gauge: Object = _hero.get("signature")
	match _frame:
		30:
			gauge.call("set_charge", 0.0)
			_evade()  # fora da esquiva: nada
			_results.append(["fora da esquiva", gauge.get("charge"), 0.0])
		31:
			_hero.state_machine.transition_to(&"Dodge")
		32:
			_evade()
			_evade()  # a segunda na mesma esquiva não conta
			_results.append(["esquiva perfeita", gauge.get("charge"), 0.5])
		80:
			gauge.set("burned", 1)
			gauge.set("burn_left", 6.0)
			gauge.call("set_charge", 0.0)
			_hero.state_machine.transition_to(&"Dodge")
		82:
			_evade()
			_results.append(["2ª casa", gauge.get("charge"), 0.5])
			_results.append(["queimadas seguem", gauge.get("burned"), 1])
		90:
			_report()


func _report() -> void:
	var failures := 0
	for result: Array in _results:
		if not is_equal_approx(float(result[1]), float(result[2])):
			failures += 1
			print("FALHA %s: %s (esperado %s)" % result)
	print("esquiva perfeita e brasa: %s" % ("tudo certo" if failures == 0 else "%d falhas" % failures))
	quit(1 if failures > 0 else 0)
