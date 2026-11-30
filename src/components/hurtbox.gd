class_name Hurtbox
extends Area2D
## Área que pode ser atingida por um [Hitbox].
##
## Configure a camada de colisão (ex.: "hero_hurtbox") e ligue [member health].
## [member invulnerable] é usado por esquivas (i-frames) e estados especiais.

signal hit_received(hitbox: Hitbox)

@export var health: HealthComponent

var invulnerable: bool = false


func _ready() -> void:
	monitoring = false  # Hurtbox só é detectada; quem detecta é o Hitbox.


## Chamado pelo [Hitbox] que encostou. Retorna [code]true[/code] se o golpe valeu.
func receive_hit(hitbox: Hitbox) -> bool:
	if invulnerable:
		return false
	hit_received.emit(hitbox)
	if health:
		health.take_damage(hitbox.damage, hitbox.owner)
	return true
