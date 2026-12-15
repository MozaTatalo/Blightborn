class_name Atmosphere
extends ColorRect
## Camada de atmosfera em tela cheia (neblina, vinheta, vermelho de dano).
## Só alimenta o shader assets/shaders/atmosphere.gdshader com o estado do jogo.

@export var hero: Hero
@export var camera: Camera2D
## Abaixo desta fração de vida a borda da tela pulsa em vermelho.
@export_range(0.0, 1.0, 0.05) var danger_threshold: float = 0.35

const GRADE := preload("res://assets/shaders/grade.gdshader")

var _hurt: float = 0.0
var _shader: ShaderMaterial


func _ready() -> void:
	_shader = material as ShaderMaterial
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if hero:
		hero.health.damaged.connect(func(_amount: int, _source: Node) -> void: _hurt = 1.0)
	_add_finish.call_deferred()


## O acabamento que vale para toda cena com atmosfera: partículas de
## ambiente e o ajuste de cor da tela (acima da neblina, abaixo da HUD).
func _add_finish() -> void:
	var scene := get_parent().get_parent()
	var map: Node = scene.get(&"map") if scene else null
	var layout: Object = map.get(&"layout") if map else null
	var motes := AmbientMotes.new()
	motes.name = "AmbientMotes"
	# O Refúgio (sem o campo) conta como céu aberto.
	motes.open_sky = layout == null or layout.get(&"open_sky") != false
	if layout != null and layout.get(&"weather") != null:
		motes.weather = layout.get(&"weather")
	if map is Node2D:
		motes.floor_y = (map as Node2D).global_position.y
	if layout != null and layout.get(&"fog") != null and float(layout.get(&"fog")) >= 0.0 and _shader:
		_shader.set_shader_parameter(&"fog_strength", float(layout.get(&"fog")))
	scene.add_child(motes)
	var grade_layer := CanvasLayer.new()
	grade_layer.name = "Grade"
	grade_layer.layer = 6
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grade := ShaderMaterial.new()
	grade.shader = GRADE
	rect.material = grade
	grade_layer.add_child(rect)
	scene.add_child(grade_layer)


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
