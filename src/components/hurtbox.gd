class_name Hurtbox
extends Area2D
## Área que pode ser atingida por um [Hitbox].
##
## Configure a camada de colisão (ex.: "hero_hurtbox") e ligue [member health].
## Invulnerabilidade é pedida por "fonte" (esquiva, pós-dano, spawn...): só
## volta a ser vulnerável quando todas as fontes soltarem.

signal hit_received(hitbox: Hitbox)
## Um golpe encostou, mas a área estava invulnerável (ex.: esquiva no tempo).
signal hit_evaded(hitbox: Hitbox)

@export var health: HealthComponent

var invulnerable: bool:
	get:
		return not _invulnerable_sources.is_empty()

var _invulnerable_sources: Dictionary = {}  # StringName -> true


func _ready() -> void:
	monitoring = false  # Hurtbox só é detectada; quem detecta é o Hitbox.


## Liga/desliga a invulnerabilidade pedida por [param source].
func set_invulnerable(source: StringName, enabled: bool) -> void:
	if enabled:
		_invulnerable_sources[source] = true
	else:
		_invulnerable_sources.erase(source)


func save_state() -> Dictionary:
	return _invulnerable_sources.duplicate()


func load_state(state: Dictionary) -> void:
	_invulnerable_sources = state.duplicate()


## Chamado pelo [Hitbox] que encostou. Retorna [code]true[/code] se o golpe valeu.
func receive_hit(hitbox: Hitbox) -> bool:
	if invulnerable:
		hit_evaded.emit(hitbox)
		return false
	hit_received.emit(hitbox)
	if health:
		health.take_damage(hitbox.damage, hitbox.get_attacker())
	return true
