class_name ReturnBreach
extends Interactable
## A Brecha de volta: abre no círculo de giz a cada algumas ondas.
##
## Enquanto está aberta, interagir fecha a incursão com o herói vivo (as
## cinzas recolhidas vão para o Refúgio). Quando a próxima onda começa, ela
## fecha: ficar é apostar tudo de novo.

const GLOW := Color(0.74, 0.84, 0.36)

@export var director: WaveDirector
@export var map: ArenaMap
@export var marker: StringName = &"return_breach"

var _open: float = 0.0
var _time: float = 0.0
var _spore_left: float = 0.0
var _light: FlickerLight


func _ready() -> void:
	prompt_title = "Voltar ao Refúgio"
	prompt_color = GLOW
	enabled = false
	reach = 26.0
	z_index = -8  # rente ao chão, acima do cenário e abaixo dos atores
	super()
	if map:
		global_position = map.marker_position(marker)
	_light = FlickerLight.new()
	_light.color = GLOW
	_light.energy = 0.0
	_light.radius = 110.0
	_light.flicker = 0.2
	_light.position = Vector2(0, -6)
	add_child(_light)
	interacted.connect(_leave)
	if director:
		director.retreat_opened.connect(_on_retreat_opened)
		director.retreat_closed.connect(func() -> void: enabled = false)


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	_open = move_toward(_open, 1.0 if enabled else 0.0, delta * 2.5)
	_light.set_base_energy(1.1 * _open)
	prompt_detail = "com %d cinzas   ·   fecha em %d s" % [RunRecord.carried_ashes, ceili(director.rest_left())] if director else ""
	if _open > 0.0:
		_spore_left -= delta
		if _spore_left <= 0.0:
			_spore_left = randf_range(0.08, 0.25)
			var angle := randf() * TAU
			Vfx.spores(global_position + Vector2(cos(angle), sin(angle) * 0.5) * randf_range(4.0, 22.0))
	queue_redraw()


func _draw() -> void:
	if _open <= 0.0:
		return
	# Redemoinho achatado no chão: anéis girando e o miolo escuro.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 20.0 * _open, Color(0.03, 0.02, 0.05, 0.85 * _open))
	for ring: int in 3:
		var radius := (24.0 - ring * 6.0) * _open
		var start := _time * (1.4 + ring * 0.7) * (1.0 if ring % 2 == 0 else -1.0)
		for arc: int in 3:
			var from := start + arc * TAU / 3.0
			draw_arc(Vector2.ZERO, radius, from, from + 1.3, 10, Color(GLOW, (0.85 - ring * 0.2) * _open), 2.0)
	# Aro branco: o mesmo sinal de "dá para interagir" das outras peças.
	draw_arc(Vector2.ZERO, 27.0 * _open, 0.0, TAU, 28, Color(1, 1, 1, (1.0 if focused else 0.6) * _open), 1.0)
	draw_set_transform(Vector2.ZERO)


func _on_retreat_opened(_wave: int, _seconds: float) -> void:
	enabled = true
	Sfx.play(&"bell", -2.0)
	Vfx.ring(global_position, GLOW, 40.0)


func _leave() -> void:
	enabled = false
	director.stop()
	RunRecord.finish(director.wave, director.kills, true)
	Sfx.play(&"evade", -3.0)
	SceneFlow.go_to_lobby()
