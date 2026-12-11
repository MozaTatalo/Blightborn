class_name RoomGate
extends StaticBody2D
## O portão levadiço que fecha a passagem da frente de uma sala de raid até
## o último morador cair. É parede enquanto está descido; aberto, a grade
## sobe para dentro do arco e fica lá, e a parede recua para o fundo do vão: dá para entrar nele e
## esperar o grupo, mas não para sair andando.
##
## [param rect] é o vão da passagem, em coordenadas da sala. No servidor só
## a colisão importa ([member collision_only]).

## A grade do portão levadiço, quadro a quadro: do chão (0) até erguida
## (último). Feita por tools/art/gen_raid_gate.py a partir da fachada
## [code]gate_raid[/code]; cada quadro tem o tamanho da fachada.
const SHEET := preload("res://assets/stage/raid_gate.png")
const FRAMES := 10
## Tempo (s) que a grade leva para subir.
const RISE_TIME := 1.1

var collision_only: bool = false

var _rect: Rect2
var _shape: CollisionShape2D
## Quanto já subiu, de 0 (fechada) a 1 (sumiu).
var _risen: float = 0.0
var _opening: bool = false


func setup(rect: Rect2) -> void:
	_rect = rect
	_shape = CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	_shape.shape = box
	_shape.position = rect.get_center()
	add_child(_shape)
	set_process(false)


## Abre a passagem. [param instant]: já estava aberta quando se chegou.
func open(instant: bool = false) -> void:
	if _opening:
		return
	_opening = true
	# A parede recua para o fundo do vão.
	var step := RoomLayout.GATE_STEP
	var deep := Rect2(_rect.position.x + (0.0 if _rect.end.x <= 0.0 else step), _rect.position.y,
		_rect.size.x - step, _rect.size.y)
	(_shape.shape as RectangleShape2D).set_deferred(&"size", deep.size)
	_shape.set_deferred(&"position", deep.get_center())
	if collision_only:
		return
	if instant:
		_risen = 1.0
		queue_redraw()
		return
	Sfx.play(&"gate_open", -6.0)
	set_process(true)


func _process(delta: float) -> void:
	_risen = minf(_risen + delta / RISE_TIME, 1.0)
	queue_redraw()
	if _risen >= 1.0:
		set_process(false)


func _draw() -> void:
	if collision_only:
		return
	# A grade desliza dentro do arco da fachada (a mesma peça, cortada pela
	# borda da sala): o quadro é do tamanho da fachada e fica em cima dela.
	var frame_size := Vector2(SHEET.get_width() / float(FRAMES), SHEET.get_height())
	var eased := _risen * _risen * (3.0 - 2.0 * _risen)
	var frame := clampi(roundi(eased * (FRAMES - 1)), 0, FRAMES - 1)
	var edge := _rect.end.x if _rect.end.x <= 0.0 else _rect.position.x
	var corner := Vector2(roundf(edge - frame_size.x * 0.5), _rect.end.y - frame_size.y)
	draw_texture_rect_region(SHEET, Rect2(corner, frame_size), Rect2(Vector2(frame * frame_size.x, 0.0), frame_size))
