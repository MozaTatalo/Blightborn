class_name ArenaGate
extends Interactable
## A Brecha: passagem do Refúgio para a arena.
##
## Fica no ponto [code]&"arena_gate"[/code] do mapa. Interagir começa a
## incursão: o [code]RunRecord[/code] separa o que vai junto e a cena troca.

@export var map: ArenaMap
@export var marker: StringName = &"arena_gate"

## Meia largura (px) do arco de pedra e altura das colunas até o começo da curva.
const ARCH_HALF := 43.0
const ARCH_SIDE := 55.0

var _spore_left: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	prompt_title = "Atravessar a Brecha"
	prompt_detail = "do outro lado, as carcaças não param de se erguer"
	prompt_color = Color(0.74, 0.84, 0.36)
	super()
	if map:
		global_position = map.marker_position(marker)
	z_index = -11  # por cima do muro, atrás dos atores
	# O contorno não escurece com a noite: tem que ler de longe.
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	interacted.connect(_cross)


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	queue_redraw()
	# Esporos subindo da passagem: a praga respira do outro lado.
	_spore_left -= delta
	if _spore_left <= 0.0:
		_spore_left = randf_range(0.15, 0.5)
		Vfx.spores(global_position + Vector2(randf_range(-16.0, 16.0), randf_range(-34.0, -10.0)))


## Contorno branco do arco: a peça do muro é um bloco inteiro, então o sinal
## de "dá para interagir" é desenhado aqui, seguindo só a pedra do arco.
func _draw() -> void:
	var alpha := 0.85 + 0.15 * sin(_time * 6.0) if focused else 0.85
	var points := PackedVector2Array([Vector2(-ARCH_HALF, 0.0), Vector2(-ARCH_HALF, -ARCH_SIDE)])
	for step: int in 25:
		var angle := PI + PI * float(step) / 24.0
		points.append(Vector2(0.0, -ARCH_SIDE) + Vector2.from_angle(angle) * ARCH_HALF)
	points.append(Vector2(ARCH_HALF, 0.0))
	draw_polyline(points, Color(1, 1, 1, alpha), 1.0)


func _cross() -> void:
	Sfx.play(&"bell", -6.0)
	RunRecord.begin_run()
	SceneFlow.go_to_arena()
