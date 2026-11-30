class_name ArenaGate
extends Interactable
## A Brecha: passagem do Refúgio para a arena.
##
## Fica no ponto [code]&"arena_gate"[/code] do mapa. Interagir começa a
## incursão: o [code]RunRecord[/code] separa o que vai junto e a cena troca.

@export var map: ArenaMap
@export var marker: StringName = &"arena_gate"

var _spore_left: float = 0.0


func _ready() -> void:
	prompt_title = "Atravessar a Brecha"
	prompt_detail = "do outro lado, as carcaças não param de se erguer"
	prompt_color = Color(0.74, 0.84, 0.36)
	super()
	if map:
		global_position = map.marker_position(marker)
	interacted.connect(_cross)


func _process(delta: float) -> void:
	super(delta)
	# Esporos subindo da passagem: a praga respira do outro lado.
	_spore_left -= delta
	if _spore_left <= 0.0:
		_spore_left = randf_range(0.15, 0.5)
		Vfx.spores(global_position + Vector2(randf_range(-16.0, 16.0), randf_range(-34.0, -10.0)))


func _cross() -> void:
	Sfx.play(&"bell", -6.0)
	RunRecord.begin_run()
	SceneFlow.go_to_arena()
