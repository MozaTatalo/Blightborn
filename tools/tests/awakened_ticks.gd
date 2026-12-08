extends SceneTree
## Confere o F despertado (3 tiques): uma Carcaça a 40 px e outra a 260 px
## (fora do alcance dos tiques 1 e 2, dentro do global). Cada tique tem que
## lançar a perto mais alto que o anterior, a longe só sobe no global, as
## duas acabam cravadas no chão (SLAM) e o limite de golpes no ar não corta.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/awakened_ticks.gd

const START := 60
const FRAMES := 420

var _frame: int = -1
var _hero: Node2D
var _near: CharacterBody2D
var _far: CharacterBody2D
var _floor_y: float = 0.0
## Picos de subida da perto, um por arranque (y mínimo entre pousos).
var _near_peaks: Array[float] = []
var _near_rising: bool = false
var _far_peak: float = 0.0
var _far_first_air: int = -1
var _spent: bool = false
var _landed_both: bool = false


func _initialize() -> void:
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _husk(offset: float) -> CharacterBody2D:
	var husk := (load("res://src/actors/enemies/husk/husk.tscn") as PackedScene).instantiate() as CharacterBody2D
	current_scene.add_child(husk)
	husk.global_position = _hero.global_position + Vector2(offset, -4.0)
	husk.get_node("HealthComponent").set("max_health", 99999)
	husk.get_node("HealthComponent").set("current_health", 99999)
	husk.set("process_mode", Node.PROCESS_MODE_INHERIT)
	return husk


func _on_physics_frame() -> void:
	_frame += 1
	_hero = get_first_node_in_group(&"hero") as Node2D
	if _hero != null and not _hero.get(&"moves_free"):
		# As 3 casas da Brasa vêm da árvore: o teste libera todas.
		_hero.set(&"moves_free", true)
	if _hero == null or _frame < 30:
		return
	root.get_node("GameFeel").set("muted", true)
	if _near == null:
		_hero.global_position += Vector2(-200.0, 0.0)
		_hero.set_facing(Vector2.RIGHT)
		_floor_y = _hero.global_position.y
		_near = _husk(40.0)
		_far = _husk(260.0)
		return
	for husk: Node in [_near, _far]:
		# Sem IA: só apanha.
		husk.set("velocity", Vector2(0.0, husk.get("velocity").y))
	if _frame == START:
		_hero.state_machine.transition_to(&"Skill", {"skill": _hero.signature.data.awakened})
	if _frame < START:
		return
	var vy: float = _near.velocity.y
	var height := _floor_y - _near.global_position.y
	if vy < -50.0 and not _near_rising:
		_near_rising = true
		_near_peaks.append(0.0)
	if vy > 0.0:
		_near_rising = false
	if not _near_peaks.is_empty():
		_near_peaks[-1] = maxf(_near_peaks[-1], height)
	var far_height := _floor_y - _far.global_position.y
	if far_height > 8.0 and _far_first_air < 0:
		_far_first_air = _frame - START
	_far_peak = maxf(_far_peak, far_height)
	if bool(_near.get("air_spent")) or bool(_far.get("air_spent")):
		_spent = true
	if _frame > START + 220 and _near.is_on_floor() and _far.is_on_floor():
		_landed_both = true
	if _frame >= FRAMES:
		_report()


func _report() -> void:
	var failures := 0
	print("picos da perto: %s | longe sobe no passo %d, pico %.0f | limite estourou: %s | pousaram: %s"
		% [_near_peaks, _far_first_air, _far_peak, _spent, _landed_both])
	if _near_peaks.size() < 3:
		failures += 1
		print("FALHA a perto não subiu 3 vezes")
	if _far_first_air >= 0 and _far_first_air < 60 + 66:
		failures += 1
		print("FALHA a longe subiu antes do global")
	if _far_peak < 40.0:
		failures += 1
		print("FALHA o global não lançou a longe")
	if _spent:
		failures += 1
		print("FALHA o limite no ar cortou o despertado")
	if not _landed_both:
		failures += 1
		print("FALHA não voltaram ao chão")
	print("despertado: %s" % ("tudo certo" if failures == 0 else "%d falhas" % failures))
	quit(1 if failures > 0 else 0)
