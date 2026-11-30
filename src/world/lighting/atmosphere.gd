class_name Atmosphere
extends ColorRect
## Camada de atmosfera em tela cheia (neblina, vinheta, vermelho de dano).
## Só alimenta o shader assets/shaders/atmosphere.gdshader com o estado do jogo.

@export var hero: Hero
@export var camera: Camera2D
## Abaixo desta fração de vida a borda da tela pulsa em vermelho.
@export_range(0.0, 1.0, 0.05) var danger_threshold: float = 0.35

var _hurt: float = 0.0
var _shader: ShaderMaterial


func _ready() -> void:
	_shader = material as ShaderMaterial
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if hero:
		hero.health.damaged.connect(func(_amount: int, _source: Node) -> void: _hurt = 1.0)


func _process(delta: float) -> void:
	if _shader == null:
		return
	_hurt = maxf(_hurt - delta * 2.5, 0.0)
	_shader.set_shader_parameter(&"hurt", _hurt)
	if camera:
		_shader.set_shader_parameter(&"world_offset", camera.global_position)
	if hero:
		var ratio := float(hero.health.current_health) / float(hero.health.max_health)
		var danger := 0.0
		if ratio > 0.0 and ratio < danger_threshold:
			danger = 1.0 - ratio / danger_threshold
		_shader.set_shader_parameter(&"danger", danger)
