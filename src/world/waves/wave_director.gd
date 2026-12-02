class_name WaveDirector
extends Node
## Controla as ondas de inimigos da arena.
##
## Ciclo: espera -> surge a onda (um inimigo por vez) -> luta até limpar ->
## descanso curto -> próxima onda, maior. A cada [member waves_per_tier]
## ondas os inimigos ficam mais resistentes. Para quando o herói morre.
## HUD e outros sistemas só escutam os sinais.

signal wave_started(wave: int, enemy_count: int)
signal wave_cleared(wave: int)
signal kills_changed(kills: int)
## A Brecha de volta abriu: o herói tem [param seconds] para sair ou ficar.
signal retreat_opened(wave: int, seconds: float)
signal retreat_closed

enum Phase { WAITING, SPAWNING, FIGHTING, STOPPED }

@export var enemy_scene: PackedScene
## Onde os inimigos entram (o nó dos atores).
@export var spawn_parent: Node2D
@export var hero: Hero
## Mapa da arena. Com ele os inimigos só surgem em chão livre e alcançável;
## sem ele vale [member spawn_half_width] em volta da origem.
@export var map: ArenaMap

@export_group("Ritmo")
@export var first_wave_delay: float = 2.5
@export var rest_time: float = 4.0
@export var spawn_interval: float = 0.5
@export var base_count: int = 2
@export var count_per_wave: int = 1
@export var max_count: int = 12
## Vida recuperada ao limpar uma onda (pouca, de propósito).
@export var heal_on_clear: int = 10
## A cada quantas ondas a Brecha de volta abre (0 = nunca).
@export var retreat_every: int = 3
## Quanto tempo (s) a Brecha fica aberta antes da próxima onda.
@export var retreat_time: float = 14.0

@export_group("Escalada")
@export var waves_per_tier: int = 3
## Vida extra dos inimigos por patamar (0.25 = +25%).
@export var health_per_tier: float = 0.25

@export_group("Área")
## Meia-largura (px) da área de surgimento quando não há mapa.
@export var spawn_half_width: float = 260.0
## Distância mínima (px em tela) do herói para surgir.
@export var min_hero_distance: float = 110.0
## Distância máxima (px em tela) do herói para surgir: perto o bastante para
## aparecer na tela ou logo fora dela.
@export var max_hero_distance: float = 330.0

var wave: int = 0
var kills: int = 0

var _phase: Phase = Phase.WAITING
var _timer: float = 0.0
var _to_spawn: int = 0
var _alive: int = 0
var _retreat_open: bool = false


func _ready() -> void:
	_timer = first_wave_delay
	if hero:
		hero.died.connect(stop)


## Para as ondas de vez (herói morreu ou foi embora).
func stop() -> void:
	_phase = Phase.STOPPED


func _process(delta: float) -> void:
	match _phase:
		Phase.WAITING:
			_timer -= delta
			if _timer <= 0.0:
				_start_wave()
		Phase.SPAWNING:
			_timer -= delta
			if _timer <= 0.0:
				_spawn_enemy()
				_to_spawn -= 1
				_timer = spawn_interval
				if _to_spawn <= 0:
					_phase = Phase.FIGHTING
		Phase.FIGHTING:
			if _alive <= 0:
				_clear_wave()


## A Brecha de volta está aberta agora.
func is_retreat_open() -> bool:
	return _retreat_open


## Segundos até a próxima onda (0 fora do descanso).
func rest_left() -> float:
	return maxf(_timer, 0.0) if _phase == Phase.WAITING else 0.0


func _start_wave() -> void:
	if _retreat_open:
		_retreat_open = false
		retreat_closed.emit()
	wave += 1
	_to_spawn = mini(base_count + (wave - 1) * count_per_wave, max_count)
	_timer = 0.0
	_phase = Phase.SPAWNING
	Sfx.play(&"bell", -3.0)
	wave_started.emit(wave, _to_spawn)


func _clear_wave() -> void:
	_phase = Phase.WAITING
	_timer = rest_time
	if hero and not hero.health.is_dead:
		hero.health.heal(heal_on_clear + roundi(hero.stats.value(&"wave_heal")))
	wave_cleared.emit(wave)
	if retreat_every > 0 and wave % retreat_every == 0:
		_timer = retreat_time
		_retreat_open = true
		retreat_opened.emit(wave, retreat_time)


func _spawn_enemy() -> void:
	if enemy_scene == null or spawn_parent == null:
		return
	var enemy := enemy_scene.instantiate() as Enemy
	@warning_ignore("integer_division")
	var tier := (wave - 1) / waves_per_tier
	var enemy_health := enemy.get_node(^"HealthComponent") as HealthComponent
	enemy_health.max_health = int(enemy_health.max_health * (1.0 + health_per_tier * tier))
	# Mais resistente, vale mais experiência na mesma proporção.
	enemy.xp_reward = roundi(enemy.xp_reward * (1.0 + health_per_tier * tier))
	enemy.died.connect(_on_enemy_died)
	enemy.position = _pick_spawn_position()
	spawn_parent.add_child(enemy)
	_alive += 1


func _pick_spawn_position() -> Vector2:
	if map:
		var avoid := hero.global_position if hero else Vector2.ZERO
		return spawn_parent.to_local(map.random_spawn_point(avoid, min_hero_distance, max_hero_distance))
	var best := Vector2.ZERO
	for attempt: int in 12:
		best = Vector2(randf_range(-spawn_half_width, spawn_half_width), 0.0)
		if hero == null or best.distance_to(hero.global_position) >= min_hero_distance:
			break
	return best


func _on_enemy_died(_enemy: Enemy) -> void:
	_alive -= 1
	kills += 1
	if hero:
		hero.notify_kill()
	kills_changed.emit(kills)
