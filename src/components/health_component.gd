class_name HealthComponent
extends Node
## Vida de qualquer entidade (herói, inimigo, objeto destrutível).
##
## Só guarda números e emite sinais. Quem reage (stagger, morte, HUD) escuta.

signal damaged(amount: int, source: Node)
signal healed(amount: int)
signal died

@export var max_health: int = 100

var current_health: int
## Modo Deus (teste): o golpe entra (tranco, derrubada, número na tela), mas a
## vida não desce.
var undying: bool = false
## Introdução: a vida desce normalmente, mas para em 1 (ninguém morre
## aprendendo a jogar).
var floor_one: bool = false
## Multiplica todo dano recebido (defesa do herói; 1 = dano cheio).
var damage_taken_mult: float = 1.0
var is_dead: bool:
	get:
		return current_health <= 0


func _ready() -> void:
	current_health = max_health


## Aplica dano. Ignorado se já estiver morto ou se [param amount] <= 0.
func take_damage(amount: int, source: Node = null) -> void:
	if is_dead or amount <= 0:
		return
	# A defesa abate, mas todo golpe tira ao menos 1.
	amount = maxi(roundi(amount * damage_taken_mult), 1)
	if not undying:
		current_health = maxi(current_health - amount, 1 if floor_one else 0)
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
