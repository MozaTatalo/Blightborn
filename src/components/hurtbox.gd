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
## Um golpe encostou, mas bateu num escudo ([member blocker]): sem dano.
signal hit_blocked(hitbox: Hitbox)

@export var health: HealthComponent
## Função (hitbox) -> bool: verdadeiro quando o golpe bate num escudo e não
## vale (o portão do Colosso do Portão). Vazia = nada bloqueia.
var blocker: Callable

var invulnerable: bool:
	get:
		return not _invulnerable_sources.is_empty()

## Servidor: quantos passos esperar antes de julgar um golpe que encostou
## (função sem argumentos que devolve um inteiro). É a compensação de
## atraso: o jogador vê o golpe atrasado e a esquiva dele chega atrasada,
## então o servidor só decide quando a resposta dele já teve tempo de
## chegar. Vazio = julga na hora.
var judge_delay: Callable
## Quanto o alvo pode ter se afastado (px) do ponto do golpe e ainda apanhar.
const JUDGE_SLACK := 16.0

var _invulnerable_sources: Dictionary = {}  # StringName -> true
## Golpes esperando julgamento: { hitbox, damage, left, gap }.
var _pending: Array[Dictionary] = []


func _ready() -> void:
	add_to_group(CombatBoxes.GROUP)
	monitoring = false  # Hurtbox só é detectada; quem detecta é o Hitbox.
	set_physics_process(false)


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
	if judge_delay.is_valid():
		var wait: int = judge_delay.call()
		if wait > 0:
			_pending.append({
				"hitbox": hitbox, "damage": hitbox.damage, "left": wait, "at": hitbox.global_position,
				"gap": global_position.distance_to(hitbox.global_position),
			})
			set_physics_process(true)
			return false
	return _judge(hitbox, hitbox.damage)


func _judge(hitbox: Hitbox, damage: int) -> bool:
	if invulnerable:
		hit_evaded.emit(hitbox)
		return false
	if blocker.is_valid() and blocker.call(hitbox):
		hit_blocked.emit(hitbox)
		return false
	hit_received.emit(hitbox)
	if health:
		health.take_damage(damage, hitbox.get_attacker())
	return true


func _physics_process(_delta: float) -> void:
	var waiting: Array[Dictionary] = []
	for pending: Dictionary in _pending:
		pending["left"] = int(pending["left"]) - 1
		if int(pending["left"]) > 0:
			waiting.append(pending)
			continue
		var hitbox: Hitbox = pending["hitbox"] if is_instance_valid(pending["hitbox"]) else null
		# Quem bateu morreu antes de o golpe valer: o jogador foi mais rápido.
		if hitbox == null or not is_instance_valid(hitbox.get_attacker()):
			continue
		var attacker := hitbox.get_attacker()
		if attacker is Enemy and (attacker as Enemy).health.is_dead:
			continue
		# Saiu andando de perto do golpe nesse meio tempo: errou.
		if global_position.distance_to(pending["at"]) > float(pending["gap"]) + JUDGE_SLACK:
			continue
		_judge(hitbox, int(pending["damage"]))
	_pending = waiting
	if _pending.is_empty():
		set_physics_process(false)
