class_name EnemyState
extends State
## Base dos estados de inimigo: acesso tipado ao [Enemy].

var enemy: Enemy


func _setup() -> void:
	enemy = actor as Enemy
	assert(enemy != null, "%s precisa de um Enemy como actor." % name)
