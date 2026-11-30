extends Label
## Mostra o estado atual do herói. Só para desenvolvimento.

@export var hero: Hero


func _ready() -> void:
	if hero == null:
		return
	hero.state_machine.state_changed.connect(_on_state_changed)
	_on_state_changed(&"", hero.state_machine.get_current_state_name())


func _on_state_changed(_from: StringName, to: StringName) -> void:
	text = "Estado: %s  |  WASD mover · J/clique atacar · Espaço esquivar" % to
