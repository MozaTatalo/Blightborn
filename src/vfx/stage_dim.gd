class_name StageDim
extends Node2D
## Escurece o cenário atrás dos atores enquanto uma habilidade grande
## acontece. Entra na árvore logo antes do nó dos atores, então o mapa fica
## no escuro e herói, inimigos e efeitos continuam acesos.

const FADE_IN := 0.18
const FADE_OUT := 0.35
const TINT := Color(0.02, 0.01, 0.03)

## Opacidade máxima (0 a 1).
var strength: float = 0.6
## Segundos no escuro, sem contar a saída.
var hold: float = 1.0
## Segundos para escurecer e para voltar (a parada da suprema apaga de uma vez).
var fade_in: float = FADE_IN
var fade_out: float = FADE_OUT

var _time: float = 0.0


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


func _process(delta: float) -> void:
	_time += delta
	if _time >= hold + fade_out:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var alpha := strength * clampf(_time / fade_in, 0.0, 1.0) * clampf((hold + fade_out - _time) / fade_out, 0.0, 1.0)
	var camera := get_viewport().get_camera_2d()
	var center := camera.get_screen_center_position() if camera else global_position
	draw_rect(Rect2(to_local(center) - Vector2(700, 500), Vector2(1400, 1000)), Color(TINT, alpha))
