class_name HealthComponent
extends Node
## Vida de qualquer entidade (herói, inimigo, objeto destrutível).
##
## Só guarda números e emite sinais. Quem reage (stagger, morte, HUD) escuta.

signal damaged(amount: int, source: Node)
signal healed(amount: int)
signal died

@export var max_health: int = 100
## Multiplica todo dano recebido (defesa do herói; 1 = dano cheio).
var damage_taken_mult: float = 1.0

var current_health: int
var is_dead: bool:
	get:
		return current_health <= 0


func _ready() -> void:
	current_health = max_health


## Aplica dano. Ignorado se já estiver morto ou se [param amount] <= 0.
## A defesa ([member damage_taken_mult]) abate, mas todo golpe tira ao menos 1.
func take_damage(amount: int, source: Node = null) -> void:
	if is_dead or amount <= 0:
		return
	amount = maxi(roundi(amount * damage_taken_mult), 1)
	current_health = maxi(current_health - amount, 0)
	damaged.emit(amount, source)
	if is_dead:
		died.emit()


## Cura até [member max_health]. Não revive.
func heal(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	var before := current_health
	current_health = mini(current_health + amount, max_health)
	if current_health > before:
		healed.emit(current_health - before)


## Restaura a vida cheia (inclusive de morto). Para respawn e debug.
func reset() -> void:
	current_health = max_health
